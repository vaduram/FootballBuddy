import AppCore
import SwiftUI

// Supplements: what the player has at home, when to take it, the card on Today and the reminders. The rules and texts are in
// AppCore; the evidence is in docs/research/SUPPLEMENTS.md. Known adults only.

extension AppModel {
    var supplementAccess: SupplementAccess {
        SupplementAccess.of(birthYear: settings.birthYear, now: Date(), calendar: .current)
    }

    /// Kickoffs with a known time and the ends of the team trainings, today and the days ahead.
    var supplementFootball: SupplementDay {
        let calendar = Calendar.current
        if demoScreen == "supplementstoday" {
            return SupplementDay(kickoffs: [calendar.startOfDay(for: Date()).addingTimeInterval(14 * 3600)], caffeineCutoffMinutes: 14 * 60)
        }
        let cutoff = SleepPlanner.caffeineCutoff(nights: sleepNights, wellness: wellness, today: Date(), calendar: calendar,
                                                 context: readinessContext)
        return SupplementDay(
            kickoffs: fixtures.filter(\.hasKickoffTime).map(\.kickoff),
            trainingEnds: weekPlan.flatMap { day in
                day.teamSessions.compactMap { session in
                    settings.schedule.start(of: session, on: day.day, calendar: calendar)?
                        .addingTimeInterval(Double(session.durationMinutes) * 60)
                }
            },
            caffeineCutoffMinutes: cutoff.map { $0.hour * 60 + $0.minute } ?? SupplementPlanner.fallbackCutoffMinutes)
    }

    func updateSupplements(_ change: (inout SupplementSettings) -> Void) {
        updateWithoutReindex { change(&$0.supplements) }
        rescheduleSupplementReminders()
    }

    /// `day` is the day the ticks belong to: a reminder of an earlier day must not overwrite today's.
    func setSupplementsTaken(_ supplements: Set<Supplement>, _ on: Bool, day: Date) {
        guard Calendar.current.isDateInToday(day) else { return }
        updateSupplements { $0.setTaken(supplements, on, day: day, calendar: .current) }
    }

    func rescheduleSupplementReminders() {
        guard !demo else { return }
        guard supplementAccess == .adult, settings.supplements.notifications, !settings.supplements.planned.isEmpty else {
            Reminders.scheduleSupplements([])
            return
        }
        Reminders.scheduleSupplements(SupplementPlanner.reminders(now: Date(), settings: settings.supplements, football: supplementFootball,
                                                                  calendar: .current))
    }

    /// The one-time question on Today.
    var offersSupplements: Bool {
        guard supplementAccess == .adult else { return false }
        if demo { return demoScreen == "supplementsoffer" }
        let supplements = settings.supplements
        return supplements.atHome.isEmpty && supplements.noticeRead == nil && !supplements.offerDismissed
    }

    func seedDemoSupplements(noticeRead: Bool) {
        updateWithoutReindex {
            for supplement in [Supplement.creatine, .caffeine, .protein, .carbs, .vitaminD, .magnesium] {
                $0.supplements.setAtHome(supplement, true)
            }
            $0.supplements.reminders.insert(.caffeine)
            if demoScreen == "supplementstoday" {
                for supplement in [Supplement.iron, .multivitamin, .calcium] {
                    $0.supplements.setAtHome(supplement, true)
                    $0.supplements.setReminder(supplement, true)
                }
            }
            $0.supplements.noticeRead = noticeRead ? Date() : nil
            $0.supplements.setTaken([.creatine], noticeRead, day: Date(), calendar: .current)
        }
    }
}

/// On Today: what to take and when, with a tick for each, or the one-time question. Nothing on a day with nothing to take.
struct SupplementsTodayCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if model.offersSupplements {
            offer
        } else if model.supplementAccess == .adult, !model.settings.supplements.planned.isEmpty {
            plan
        }
    }

    @ViewBuilder
    private var plan: some View {
        let day = model.shownDay
        let settings = model.settings.supplements
        let football = model.supplementFootball
        let doses = SupplementPlanner.doses(on: day, settings: settings, football: football, calendar: .current)
        let late = SupplementPlanner.leavesOutCaffeine(on: day, settings: settings, football: football, calendar: .current)
        let close = SupplementPlanner.tooCloseToIron(on: day, settings: settings, football: football, calendar: .current)
        if !doses.isEmpty || late {
            let s = SupplementStrings.current
            let taken = settings.taken(on: day, calendar: .current)
            Card {
                HStack {
                    header(s.todayTitle)
                    Spacer(minLength: 0)
                    let why = reasons(doses, s)
                    if !why.isEmpty { InfoTextButton(title: s.todayTitle, lines: why) }
                }
                ForEach(doses) { dose in
                    row(dose, done: taken.contains(dose.supplement), s)
                }
                if late {
                    note(s.lateCaffeine)
                }
                if doses.contains(where: { $0.supplement == .iron }) {
                    note(s.ironDoctor)
                    if SupplementPlanner.ironLacksTimeBeforeBreakfast(settings) { note(s.ironTooEarly) }
                }
                if !close.isEmpty {
                    note("\(s.tooCloseToIron) \(close.map(s.name).joined(separator: ", "))")
                }
                NavigationLink(value: Route.supplements) {
                    Text(verbatim: s.change).frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                }
                .font(.subheadline.weight(.semibold))
            }
        }
    }

    private func note(_ text: String) -> some View {
        Text(verbatim: text).font(.footnote).foregroundStyle(Theme.secondary).fixedSize(horizontal: false, vertical: true)
    }

    private func reasons(_ doses: [SupplementDose], _ s: SupplementStrings) -> [String] {
        var lines = doses.compactMap { dose in s.reason(dose.supplement).map { "\(s.name(dose.supplement)): \($0)" } }
        if doses.contains(where: { $0.supplement == .iron }),
           doses.contains(where: { SupplementSpacing.keptApart(.iron, $0.supplement) }) {
            lines.append(s.apartNote)
        }
        return lines
    }

    private func header(_ title: String) -> some View {
        Label {
            Text(verbatim: title)
        } icon: {
            Image(systemName: "pills.fill").foregroundStyle(Theme.accent)
        }
        .font(.headline)
        .accessibilityAddTraits(.isHeader)
    }

    private func row(_ dose: SupplementDose, done: Bool, _ s: SupplementStrings) -> some View {
        Button {
            model.setSupplementsTaken([dose.supplement], !done, day: Date())
        } label: {
            HStack(spacing: 12) {
                Image(systemName: done ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(done ? Theme.accent : Theme.secondary)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: s.name(dose.supplement)).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.text)
                    Text(verbatim: "\(Self.time(dose.due)) · \(s.hint(dose.supplement) ?? s.when(dose.timing))")
                        .font(.footnote).foregroundStyle(Theme.secondary)
                }
                Spacer(minLength: 0)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.press)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(done ? .isSelected : [])
        .sensoryFeedback(.selection, trigger: done)
    }

    private static func time(_ date: Date) -> String {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
        return ScheduleFormat.time(minutes: (parts.hour ?? 0) * 60 + (parts.minute ?? 0), language: .current)
    }

    private var offer: some View {
        let s = SupplementStrings.current
        return Card {
            header(s.title)
            Text(verbatim: s.offer).font(.subheadline).fixedSize(horizontal: false, vertical: true)
            AdaptiveStack(spacing: 12) {
                NavigationLink(value: Route.supplements) {
                    Text(verbatim: s.offerOpen).frame(minHeight: 32)
                }
                .buttonStyle(.action(.primary))
                Button {
                    withAnimation { model.updateSupplements { $0.offerDismissed = true } }
                } label: {
                    Text(verbatim: s.offerDismiss).frame(minHeight: 32)
                }
                .buttonStyle(.action(.secondary))
            }
            .font(.subheadline.weight(.semibold))
        }
    }
}

/// The questionnaire: a tick for what is at home, advice for each, the times and the notifications.
struct SupplementsView: View {
    @Environment(AppModel.self) private var model
    @State private var opened: Set<Supplement> = []

    private var settings: SupplementSettings { model.settings.supplements }

    var body: some View {
        let s = SupplementStrings.current
        List {
            switch model.supplementAccess {
            case .adult:
                adultSections(s)
            case .minor:
                Text(verbatim: s.adultsOnly)
            case .unknownAge:
                Section {
                    Text(verbatim: s.needsBirthYear)
                    NavigationLink(value: Route.settings(.profile)) { Text(verbatim: SettingsGroup.profile.title) }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .readableWidth()
        .background(Theme.background)
        .navigationTitle(Text(verbatim: s.title))
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func adultSections(_ s: SupplementStrings) -> some View {
        let noticeRead = settings.noticeRead != nil
        if !noticeRead { safety(s, confirms: true) }
        ForEach(Supplement.Verdict.allCases, id: \.self) { verdict in
            Section {
                ForEach(Supplement.allCases.filter { $0.verdict == verdict }) { item($0, s) }
            } header: {
                VStack(alignment: .leading, spacing: 8) {
                    if verdict == .worthIt {
                        Text(verbatim: s.intro).font(.subheadline).foregroundStyle(Theme.secondary).textCase(nil)
                    }
                    Text(verbatim: s.verdict(verdict))
                }
            }
        }
        if !settings.planned.isEmpty {
            times(s)
            Section {
                Toggle(isOn: Binding(get: { settings.notifications }, set: { on in model.updateSupplements { $0.notifications = on } })) {
                    Text(verbatim: s.notifications)
                }
            } footer: {
                Text(verbatim: s.notificationsNote)
            }
        }
        if noticeRead { safety(s, confirms: false) }
        Section {
            Text(verbatim: SupplementStrings.sources).font(.footnote).foregroundStyle(Theme.secondary)
        } header: {
            Text(verbatim: s.sourcesTitle)
        }
    }

    /// The advice shows for what is at home, and for the others after a tap on the info button.
    @ViewBuilder
    private func item(_ supplement: Supplement, _ s: SupplementStrings) -> some View {
        let home = settings.atHome.contains(supplement)
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                Button {
                    model.updateSupplements { $0.setAtHome(supplement, !home) }
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: home ? "checkmark.square.fill" : "square")
                            .font(.title3)
                            .foregroundStyle(home ? Theme.accent : Theme.secondary)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: s.name(supplement)).foregroundStyle(Theme.text)
                            if let hint = s.hint(supplement) {
                                Text(verbatim: hint).font(.footnote).foregroundStyle(Theme.secondary)
                            }
                        }
                        Spacer(minLength: 0)
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint(Text(verbatim: s.atHome))
                .accessibilityAddTraits(home ? .isSelected : [])
                if let reason = s.reason(supplement) {
                    InfoTextButton(title: s.name(supplement), lines: home ? [reason] : [reason, s.advice(supplement)])
                } else if !home {
                    Button {
                        withAnimation { opened.formSymmetricDifference([supplement]) }
                    } label: {
                        Image(systemName: "info.circle").frame(minWidth: 44, minHeight: 44)
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel(Text("About \(s.name(supplement))"))
                }
            }
            if home || opened.contains(supplement) {
                Text(verbatim: s.advice(supplement)).font(.subheadline).foregroundStyle(Theme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if home && supplement.canRemind {
                Toggle(isOn: Binding(
                    get: { settings.reminders.contains(supplement) },
                    set: { on in model.updateSupplements { $0.setReminder(supplement, on) } }
                )) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: s.remind).font(.subheadline.weight(.semibold))
                        Text(verbatim: s.when(SupplementSpacing.slot(for: supplement, settings: settings)?.timing ?? supplement.timing))
                            .font(.footnote).foregroundStyle(Theme.secondary)
                    }
                }
            }
        }
        .padding(.vertical, 2)
    }

    @ViewBuilder
    private func times(_ s: SupplementStrings) -> some View {
        let used = settings.planned.flatMap { [$0.timing, SupplementSpacing.slot(for: $0, settings: settings)?.timing ?? $0.timing] }
        let morning = used.contains(.breakfast) || used.contains(.beforeBreakfast)
        let evening = used.contains(.dinner)
        if morning || evening {
            Section {
                if morning { time(s.morning, \.morningMinutes) }
                if evening { time(s.evening, \.eveningMinutes) }
            } header: {
                Text(verbatim: s.timesTitle)
            }
        }
    }

    private func time(_ title: String, _ path: WritableKeyPath<SupplementSettings, Int> & Sendable) -> some View {
        let calendar = Calendar.current
        let minutes = settings[keyPath: path]
        return DatePicker(selection: Binding(
            get: { calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: Date()) ?? Date() },
            set: { date in
                let parts = calendar.dateComponents([.hour, .minute], from: date)
                model.updateSupplements { $0[keyPath: path] = (parts.hour ?? 0) * 60 + (parts.minute ?? 0) }
            }
        ), displayedComponents: .hourAndMinute) {
            Text(verbatim: title)
        }
    }

    private func safety(_ s: SupplementStrings, confirms: Bool) -> some View {
        Section {
            ForEach(s.safety, id: \.self) { line in
                Label {
                    Text(verbatim: line).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: "checkmark.shield").foregroundStyle(Theme.accent)
                }
            }
            if confirms {
                Button {
                    withAnimation { model.updateSupplements { $0.noticeRead = Date() } }
                } label: {
                    Text(verbatim: s.safetyConfirm).frame(maxWidth: .infinity, minHeight: 32)
                }
                .buttonStyle(.action(.primary))
                .accessibilityIdentifier("supplements.confirm")
            }
        } header: {
            Text(verbatim: s.safetyTitle)
        }
    }
}

/// Settings → Body: the way to the questionnaire. Under 18 it is not shown.
struct SupplementSettingsSection: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if model.supplementAccess != .minor {
            Section {
                NavigationLink(value: Route.supplements) {
                    Label {
                        Text(verbatim: SupplementStrings.current.title)
                    } icon: {
                        Image(systemName: "pills.fill").foregroundStyle(Theme.accent)
                    }
                }
            }
        }
    }
}
