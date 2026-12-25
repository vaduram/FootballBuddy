import AppCore
import Foundation
import UserNotifications

/// The iPhone's reminders; their identifiers and what a tap opens are in AppCore (`PhoneReminder`). Each kind is rebuilt
/// whole: its pending requests are removed, then the new ones added.
enum Reminders {
    /// The rebuilds of one kind run one after another. They await between removing and adding, so two overlapping ones
    /// (a restore, new fixtures right after launch) would both remove first and both add, keeping an outdated reminder
    /// next to the new one.
    @MainActor private static var queues: [String: Task<Void, Never>] = [:]

    @MainActor static func enqueue(_ kind: String, _ work: @escaping @Sendable () async -> Void) {
        let previous = queues[kind]
        queues[kind] = Task {
            await previous?.value
            await work()
        }
    }

    /// The kickoffs of the schedule the quiet hour counts for (`QuietBeforeKickoff`); the model sets them when the fixtures change.
    @MainActor static var kickoffs: [Date] = []

    private static func quietKickoffs() async -> [Date] {
        await MainActor.run { Reminders.kickoffs }
    }

    /// `dates` of `kind` without any inside the hour before a kickoff: moved earlier or dropped as the kind says.
    private static func outsideQuietHour(_ kind: ReminderKind, _ dates: [Date]) async -> [Date] {
        let kickoffs = await quietKickoffs()
        return QuietBeforeKickoff.apply(kind, to: dates, kickoffs: kickoffs, now: Date())
    }

    /// The reminder counts and the thinning rule (P36) live on the main actor; the schedulers below are not.
    private static func thin(_ kind: ReminderKind, _ dates: [Date]) async -> [Date] {
        await MainActor.run { ReminderEngagementStore.shared.thinned(kind, dates) }
    }

    /// What now waits for `kind` (nothing when the reminder is off or not allowed).
    private static func record(_ kind: ReminderKind, _ items: [(identifier: String, fires: Date)]) async {
        await MainActor.run { ReminderEngagementStore.shared.setPending(kind, identifiers: items) }
    }

    /// The daily morning check-in reminder: the check-in only helps when it is filled in regularly. `ask` when the player
    /// turns it on; the top-up when the app opens (`ask: false`) never shows the permission prompt.
    @MainActor static func scheduleCheckIn(hour: Int?, ask: Bool) {
        enqueue(PhoneReminder.checkInIdentifier) { await Reminders.addCheckIn(hour: hour, ask: ask) }
    }

    /// Days of one-off check-in reminders while the daily one is thinned: a repeating trigger cannot skip a day.
    private static let thinnedCheckInDays = 10

    private static func addCheckIn(hour: Int?, ask: Bool) async {
        let center = UNUserNotificationCenter.current()
        let old = await center.pendingNotificationRequests().map(\.identifier)
            .filter { $0 == PhoneReminder.checkInIdentifier || $0.hasPrefix(PhoneReminder.checkInOneOffPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: old)
        guard let hour else {
            await MainActor.run {
                ReminderEngagementStore.shared.update { $0.setRepeatingCheckIn(hour: nil, now: Date()); $0.setPending(.checkIn, []) }
            }
            return
        }
        var allowed = true
        if ask {
            allowed = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        } else {
            let status = await center.notificationSettings().authorizationStatus
            allowed = status == .authorized || status == .provisional
        }
        guard allowed else {
            await MainActor.run {
                ReminderEngagementStore.shared.update { $0.setRepeatingCheckIn(hour: nil, now: Date()); $0.setPending(.checkIn, []) }
            }
            return
        }

        let content = UNMutableNotificationContent()
        content.title = String(localized: "Morning check-in")
        content.body = String(localized: "Five quick questions about how you feel today.")
        let thinned = await MainActor.run { () -> Bool in
            let store = ReminderEngagementStore.shared
            store.update { $0.settle(now: Date(), calendar: .current) }
            return store.isThinned(.checkIn)
        }
        // A repeating trigger cannot skip or move a day: while a kickoff's quiet hour holds the check-in time, the days are one-off.
        let now = Date()
        let days = (0..<thinnedCheckInDays).compactMap { Calendar.current.date(byAdding: .day, value: $0, to: now) }
        let everyDay = days.compactMap { Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: $0) }.filter { $0 > now }
        let kickoffs = await quietKickoffs()
        let quietDay = everyDay.contains { QuietBeforeKickoff.isQuiet($0, kickoffs: kickoffs) }
        if thinned || quietDay {
            let candidates = QuietBeforeKickoff.apply(.checkIn, to: everyDay, kickoffs: kickoffs, now: now)
            let kept = await thin(.checkIn, candidates)
            var scheduled: [(identifier: String, fires: Date)] = []
            for date in kept {
                let time = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
                let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: false)
                let id = PhoneReminder.identifier(PhoneReminder.checkInOneOffPrefix, at: date)
                try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
                scheduled.append((identifier: id, fires: date))
            }
            await MainActor.run {
                ReminderEngagementStore.shared.update { $0.setRepeatingCheckIn(hour: nil, now: Date()); $0.setPending(.checkIn, scheduled) }
            }
        } else {
            var time = DateComponents()
            time.hour = hour
            time.minute = 0
            let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: true)
            try? await center.add(UNNotificationRequest(identifier: PhoneReminder.checkInIdentifier, content: content, trigger: trigger))
            await MainActor.run {
                ReminderEngagementStore.shared.update { $0.setPending(.checkIn, []); $0.setRepeatingCheckIn(hour: hour, now: Date()) }
            }
        }
    }

    /// One-off reminders, rebuilt whenever the warm-up count or the training days change. One the evening before an early
    /// training (L13) says "tomorrow morning".
    @MainActor static func scheduleWarmUps(_ reminders: [FIFA11Plus.WarmUpReminder]) {
        enqueue(PhoneReminder.warmUpPrefix) { await Reminders.addWarmUps(reminders) }
    }

    private static func addWarmUps(_ reminders: [FIFA11Plus.WarmUpReminder]) async {
        let center = UNUserNotificationCenter.current()
        let old = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(PhoneReminder.warmUpPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: old)
        await record(.warmUp, [])
        let kickoffs = await quietKickoffs()
        let reminders = QuietBeforeKickoff.apply(warmUps: reminders, kickoffs: kickoffs, now: Date())
        guard !reminders.isEmpty else { return }
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        guard granted else { return }

        let kept = await thin(.warmUp, reminders.map(\.date))
        var scheduled: [(identifier: String, fires: Date)] = []
        for reminder in reminders where kept.contains(reminder.date) {
            let content = UNMutableNotificationContent()
            content.title = String(localized: "FIFA 11+ warm-up")
            content.body = reminder.eveningBefore
                ? String(localized: "Training tomorrow morning? Start with the 20-minute FIFA 11+ warm-up.")
                : String(localized: "Training today? Start with the 20-minute FIFA 11+ warm-up.")
            let time = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: reminder.date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: false)
            let id = PhoneReminder.identifier(PhoneReminder.warmUpPrefix, at: reminder.date)
            try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
            scheduled.append((identifier: id, fires: reminder.date))
        }
        await record(.warmUp, scheduled)
    }

    /// One-off evening reminders, rebuilt whenever sleep, check-ins or fixtures change the bedtime.
    @MainActor static func scheduleBedtimes(_ items: [(date: Date, body: String)]) {
        enqueue(PhoneReminder.bedtimePrefix) { await Reminders.addBedtimes(items) }
    }

    private static func addBedtimes(_ items: [(date: Date, body: String)]) async {
        let center = UNUserNotificationCenter.current()
        let old = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(PhoneReminder.bedtimePrefix) }
        center.removePendingNotificationRequests(withIdentifiers: old)
        await record(.bedtime, [])
        let outside = await outsideQuietHour(.bedtime, items.map(\.date))
        let allowed = Set(outside)
        let items = items.filter { allowed.contains($0.date) }
        guard !items.isEmpty else { return }
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        guard granted else { return }

        let kept = await thin(.bedtime, items.map(\.date))
        var scheduled: [(identifier: String, fires: Date)] = []
        for item in items where kept.contains(item.date) {
            let content = UNMutableNotificationContent()
            content.title = L10n.plan.reminderTitle
            content.body = item.body
            let time = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: item.date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: false)
            let id = PhoneReminder.identifier(PhoneReminder.bedtimePrefix, at: item.date)
            try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
            scheduled.append((identifier: id, fires: item.date))
        }
        await record(.bedtime, scheduled)
    }

    /// One-off Sunday reminders with a fixed text: no numbers that could be stale by Sunday, nothing from the
    /// pain log. The reminder is on by default, so until the player allows notifications it is delivered
    /// quietly (provisional) instead of asking at launch; `ask` (turned on in Settings) shows the prompt.
    @MainActor static func scheduleWeeklyReview(at dates: [Date], ask: Bool) {
        enqueue(PhoneReminder.weeklyReviewPrefix) { await Reminders.addWeeklyReview(at: dates, ask: ask) }
    }

    private static func addWeeklyReview(at dates: [Date], ask: Bool) async {
        let center = UNUserNotificationCenter.current()
        let old = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(PhoneReminder.weeklyReviewPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: old)
        await record(.weeklyReview, [])
        let dates = await outsideQuietHour(.weeklyReview, dates)
        guard !dates.isEmpty else { return }
        let status = await center.notificationSettings().authorizationStatus
        guard status != .denied else { return }
        if status == .notDetermined || (ask && status == .provisional) {
            let options: UNAuthorizationOptions = ask ? [.alert, .sound] : [.alert, .sound, .provisional]
            let granted = (try? await center.requestAuthorization(options: options)) ?? false
            guard granted else { return }
        }

        let strings = L10n.weekReview
        let kept = await thin(.weeklyReview, dates)
        var scheduled: [(identifier: String, fires: Date)] = []
        for date in dates where kept.contains(date) {
            let content = UNMutableNotificationContent()
            content.title = strings.title
            content.body = strings.notificationBody
            let time = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: false)
            let id = PhoneReminder.identifier(PhoneReminder.weeklyReviewPrefix, at: date)
            try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
            scheduled.append((identifier: id, fires: date))
        }
        await record(.weeklyReview, scheduled)
    }

    /// The one quiet reminder of the "when and where" plan (P52): no sound, passive, one a week at most. Until the player
    /// allows notifications it is delivered quietly (provisional) instead of asking.
    @MainActor static func schedulePlan(_ plan: WhenWherePlan?, matchDays: [Date]) {
        enqueue(PhoneReminder.planPrefix) { await Reminders.addPlan(plan, matchDays: matchDays) }
    }

    private static func addPlan(_ plan: WhenWherePlan?, matchDays: [Date]) async {
        let center = UNUserNotificationCenter.current()
        let old = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(PhoneReminder.planPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: old)
        await record(.plan, [])
        guard let plan else { return }
        let dates = await outsideQuietHour(.plan, WhenWherePlan.reminderDates(plan, now: Date(), calendar: Trends.weekCalendar(), matchDays: matchDays))
        guard !dates.isEmpty else { return }
        let status = await center.notificationSettings().authorizationStatus
        guard status != .denied else { return }
        if status == .notDetermined {
            let granted = (try? await center.requestAuthorization(options: [.alert, .provisional])) ?? false
            guard granted else { return }
        }

        let strings = ReminderPlanStrings.current
        let kept = await thin(.plan, dates)
        var scheduled: [(identifier: String, fires: Date)] = []
        for date in dates where kept.contains(date) {
            let content = UNMutableNotificationContent()
            content.title = strings.planNotificationTitle
            content.body = PlanText.summary(plan, strings) + "\n" + PlanText.fallback(plan, strings)
            content.sound = nil
            content.interruptionLevel = .passive
            let time = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: false)
            let id = PhoneReminder.identifier(PhoneReminder.planPrefix, at: date)
            try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
            scheduled.append((identifier: id, fires: date))
        }
        await record(.plan, scheduled)
    }

    private static let supplementCategory = "supplements"
    static let supplementTakenAction = "supplements.taken"
    private static let supplementsKey = "supplements"

    /// The "Taken" button on a supplement reminder; it does not open the app.
    static func registerCategories() {
        let taken = UNNotificationAction(identifier: supplementTakenAction, title: SupplementStrings.current.taken)
        UNUserNotificationCenter.current().setNotificationCategories([
            UNNotificationCategory(identifier: supplementCategory, actions: [taken], intentIdentifiers: []),
        ])
    }

    static func supplements(in content: UNNotificationContent) -> Set<Supplement> {
        Set((content.userInfo[supplementsKey] as? [String] ?? []).compactMap(Supplement.init(rawValue:)))
    }

    /// What to take, one-off for the coming days (`SupplementPlanner.reminders`, already outside the quiet hour).
    @MainActor static func scheduleSupplements(_ reminders: [SupplementReminder]) {
        enqueue(PhoneReminder.supplementPrefix) { await Reminders.addSupplements(reminders) }
    }

    private static func addSupplements(_ reminders: [SupplementReminder]) async {
        let center = UNUserNotificationCenter.current()
        let old = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(PhoneReminder.supplementPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: old)
        await record(.supplements, [])
        guard !reminders.isEmpty else { return }
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        guard granted else { return }

        let strings = SupplementStrings.current
        var scheduled: [(identifier: String, fires: Date)] = []
        for reminder in reminders {
            let content = UNMutableNotificationContent()
            content.title = strings.title
            content.body = strings.list(reminder.supplements)
            content.categoryIdentifier = supplementCategory
            content.userInfo = [supplementsKey: reminder.supplements.map(\.rawValue)]
            let time = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: reminder.date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: false)
            let id = PhoneReminder.identifier(PhoneReminder.supplementPrefix, at: reminder.date)
            try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
            scheduled.append((identifier: id, fires: reminder.date))
        }
        await record(.supplements, scheduled)
    }

    /// The days a home strength session is expected to fit (`HomeReminder.dates`). `ask` when the player turns it on; a
    /// later rebuild never shows the permission prompt.
    @MainActor static func scheduleHomeStrength(_ dates: [Date], ask: Bool) {
        enqueue(PhoneReminder.homeStrengthPrefix) { await Reminders.addHomeStrength(dates, ask: ask) }
    }

    private static func addHomeStrength(_ dates: [Date], ask: Bool) async {
        let center = UNUserNotificationCenter.current()
        let old = await center.pendingNotificationRequests().map(\.identifier)
            .filter { $0.hasPrefix(PhoneReminder.homeStrengthPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: old)
        await record(.homeStrength, [])
        // Before the empty check: turning the reminder on asks, also when no day fits yet.
        if ask { _ = try? await center.requestAuthorization(options: [.alert, .sound]) }
        let dates = await outsideQuietHour(.homeStrength, dates)
        guard !dates.isEmpty else { return }
        let status = await center.notificationSettings().authorizationStatus
        guard status == .authorized || status == .provisional else { return }

        let strings = HomeStrengthStrings.strings(.current)
        let kept = await thin(.homeStrength, dates)
        var scheduled: [(identifier: String, fires: Date)] = []
        for date in dates where kept.contains(date) {
            let content = UNMutableNotificationContent()
            content.title = strings.title
            content.body = strings.reminderBody
            let time = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: false)
            let id = PhoneReminder.identifier(PhoneReminder.homeStrengthPrefix, at: date)
            try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
            scheduled.append((identifier: id, fires: date))
        }
        await record(.homeStrength, scheduled)
    }

    /// The break plan's strict nudges (`BreakMissed.reminders`): an evening one on a planned day with the session open, a morning one
    /// after a missed day. They are rebuilt whenever the log, the plan or the fixtures change, so logging a session removes its
    /// pending ones. Like the weekly review, they arrive quietly (provisional) until notifications are allowed.
    @MainActor static func scheduleMissedDay(_ items: [MissedDayReminder]) {
        enqueue(PhoneReminder.missedDayPrefix) { await Reminders.addMissedDay(items) }
    }

    private static func addMissedDay(_ items: [MissedDayReminder]) async {
        let center = UNUserNotificationCenter.current()
        let old = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(PhoneReminder.missedDayPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: old)
        guard !items.isEmpty else { return }
        let status = await center.notificationSettings().authorizationStatus
        guard status != .denied else { return }
        if status == .notDetermined {
            let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .provisional])) ?? false
            guard granted else { return }
        }
        for item in items.prefix(PhoneReminder.missedDayLimit) {
            let content = UNMutableNotificationContent()
            content.title = item.title
            content.body = item.body
            let time = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: item.date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: item.identifier, content: content, trigger: trigger))
        }
    }
}

/// Opens the screen a tapped reminder belongs to. Set as the delegate at launch, so a tap that started
/// the app is not lost; it waits until the model is there.
final class NotificationRouter: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationRouter()

    @MainActor private var pending: String?
    @MainActor var onOpen: ((String) -> Void)? {
        didSet { flush() }
    }
    @MainActor var onSupplementsTaken: (@MainActor (Set<Supplement>, Date) -> Void)?

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let identifier = response.notification.request.identifier
        let delivered = response.notification.date
        let opened = response.actionIdentifier == UNNotificationDefaultActionIdentifier
        if response.actionIdentifier == Reminders.supplementTakenAction {
            let supplements = Reminders.supplements(in: response.notification.request.content)
            Task { @MainActor in
                ReminderEngagementStore.shared.tapped(identifier: identifier, firedAt: delivered)
                self.onSupplementsTaken?(supplements, delivered)
                completionHandler()
            }
            return
        }
        Task { @MainActor in
            if opened { ReminderEngagementStore.shared.tapped(identifier: identifier, firedAt: delivered) }
            self.pending = identifier
            self.flush()
            completionHandler()
        }
    }

    /// A reminder that comes while the app is open still shows. With a delegate that leaves this out, iOS behaves as if
    /// it passed no options and the reminder is silent (UNUserNotificationCenterDelegate documentation).
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        let isGymRest = PhoneReminder(identifier: notification.request.identifier) == .gymRest
        Task { @MainActor in
            completionHandler(isGymRest && GymRestReminder.ringOnScreen ? [] : [.banner, .list, .sound])
        }
    }

    @MainActor private func flush() {
        guard let pending, let onOpen else { return }
        self.pending = nil
        onOpen(pending)
    }
}

extension AppModel {
    /// P36: counts the reminders whose time has come since the app was last open. A reminder counts as acted on when the player
    /// did what it asks, tapped or not: a check-in saved that day, a warm-up logged within 24 hours, the session rated (a
    /// recorded one or a guided workout the watch logged). The weekly review is marked when its screen opens
    /// (`reminderOpened`); a supplement ticked off that day counts, and those reminders, bedtime and the plan are never thinned.
    func settleReminders() {
        guard !demo else { return }
        let calendar = Calendar.current
        let days = Set(wellness.map { calendar.startOfDay(for: $0.day) })
        let warmUpTimes = self.warmUps
        let rated = Set(summaries.filter { $0.effort != nil }.map(\.id))
        let log = activityLog
        let supplements = settings.supplements
        ReminderEngagementStore.shared.update { engagement in
            engagement.settle(now: Date(), calendar: calendar) { sent in
                switch sent.kind {
                case .checkIn:
                    return days.contains(calendar.startOfDay(for: sent.at))
                case .warmUp:
                    return warmUpTimes.contains { $0 >= sent.at && $0.timeIntervalSince(sent.at) <= 24 * 3600 }
                case .effort:
                    switch PhoneReminder(identifier: sent.identifier) {
                    case .effort(let id)?: return rated.contains(id)
                    case .guidedEffort(let workout, let end)?:
                        return log.contains { $0.workout == workout && abs($0.day.timeIntervalSince(end)) < 1 && !$0.awaitsRating }
                    default: return false
                    }
                case .supplements:
                    return !supplements.taken(on: sent.at, calendar: calendar).isEmpty
                case .homeStrength:
                    return log.contains { $0.home != nil && $0.done && calendar.isDate($0.day, inSameDayAs: sent.at) }
                case .weeklyReview, .bedtime, .plan:
                    return false
                }
            }
        }
    }

    /// The weekly review screen was opened: the reminder for it that came in the last 24 hours is acted on. What has come due
    /// is settled first.
    func reminderOpened(_ kind: ReminderKind) {
        guard !demo else { return }
        settleReminders()
        ReminderEngagementStore.shared.update { $0.opened(kind, now: Date()) }
    }

    /// The `remindercounts` demo screen: made-up counts, never written down.
    func seedDemoReminderCounts() {
        let store = ReminderEngagementStore.shared
        store.isDemo = true
        let now = Date()
        store.update { engagement in
            for day in 1...12 {
                let fires = Calendar.current.date(bySettingHour: 22, minute: 0, second: 0,
                                                  of: now.addingTimeInterval(-Double(day) * 86_400)) ?? now
                let id = PhoneReminder.identifier(PhoneReminder.warmUpPrefix, at: fires)
                engagement.addPending(.warmUp, identifier: id, fires: fires)
                if (4...8).contains(day) { engagement.acted(identifier: id, firedAt: fires, now: fires) }
            }
            engagement.settle(now: now, calendar: .current)
        }
    }

    /// The break plan's missed-day nudges for the coming days, from the plan's own weeks (`BreakMissed.reminders`).
    func rescheduleMissedDayReminders() {
        guard !demo else { return }
        guard settings.missedDayReminder, let plan = settings.trainingPlan, let setup = plan.breakSetup, let snapshot = planSnapshot,
              snapshot.isRunning else {
            Reminders.scheduleMissedDay([])
            return
        }
        let calendar = Trends.weekCalendar()
        let weeks = BreakPlanner.timeline(plan, setup: setup, count: snapshot.weekIndex + 3, calendar: calendar)
            .filter { (snapshot.weekIndex...(snapshot.weekIndex + 1)).contains($0.index) && ![.rest, .away].contains($0.phase.phase) }
        let items = BreakMissed.reminders(weeks: weeks.map { (start: $0.start, days: $0.days, scale: $0.scale) }, now: Date(),
                                          eligibleFrom: BreakMissed.eligibleFrom(plan, weekIndex: snapshot.weekIndex),
                                          log: activityLog, matchDays: phoneDay.scheduledMatchDays,
                                          focus: weeks.first.flatMap { BreakPlanner.weekFocuses($0.phase, setup: setup).first },
                                          calendar: calendar, language: .current)
        Reminders.scheduleMissedDay(items)
    }

    /// `ask` when the player turns the reminder on or picks its hour. The top-up each time the app opens puts it back after
    /// notifications were allowed later in iOS Settings, after the phone was restored and in a newly chosen app language.
    func rescheduleCheckInReminder(ask: Bool = false) {
        guard !demo else { return }
        Reminders.scheduleCheckIn(hour: settings.checkInReminderHour, ask: ask)
    }

    /// U2: whether iOS Settings has notifications for the app turned off. Read each time the app becomes active, so the row
    /// in Settings goes when the player comes back with notifications allowed (and appears after a refused prompt).
    func refreshNotificationStatus() {
        guard !demo else { return }
        Task { @MainActor [weak self] in
            let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
            self?.notificationsDenied = status == .denied
        }
    }

    /// A tapped reminder opens its screen. Before the onboarding is done nothing opens, as for Siri and the controls.
    func openNotification(_ identifier: String) {
        guard settings.onboardingDone, let reminder = PhoneReminder(identifier: identifier) else { return }
        switch reminder {
        case .checkIn:
            tab = .today
            if todayCheckIn == nil { showCheckIn = true }
        case .warmUp:
            tab = .today
            // As on Today: no warm-up on a day marked ill or after a pain-log emergency or head knock. The evening reminder
            // before an early training (L13) opens Today only, so "Done" is not logged on the evening before.
            if hasTeamTrainingToday && !painBlocksSuggestions && !readiness.ill { showWarmUp = true }
        case .bedtime:
            tab = .today
            todayPath = [.bedtime]
        case .weeklyReview, .plan:
            tab = .today
            todayPath = [.weekReview]
        case .supplements:
            tab = .today
            todayPath = []
            todayScrollTarget = "supplementsCard"
        case .homeStrength:
            tab = .training
            trainingPath = [.homeStrength]
        case .missedDay:
            tab = .training
            trainingPath = [.plans]
        case .gymRest:
            // An open session screen holds the rest's state, so it comes back to the front instead of a second one.
            if todayPath.last == .gymSession {
                tab = .today
            } else if sessionsPath.last == .gymSession {
                tab = .sessions
            } else {
                tab = .training
                if trainingPath.last != .gymSession { trainingPath = gymSession == nil ? [.gym] : [.gym, .gymSession] }
            }
        case .effort(let id):
            tab = .sessions
            // A session deleted since leaves the player on the list.
            sessionsPath = summary(id) == nil ? [] : [.summary(id), .details(id)]
        case .guidedEffort(let workout, let end):
            tab = .today
            // Rated meanwhile (Done on the workout's page) or undone: Today only.
            guidedEffort = activityLog.first {
                $0.awaitsRating && $0.workout == workout && Calendar.current.isDate($0.day, inSameDayAs: end)
            }.map { GuidedEffortTarget(entry: $0) }
        }
    }
}
