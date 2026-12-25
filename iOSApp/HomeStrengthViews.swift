import AppCore
import SwiftUI

// Home strength by area: the setup, today's routine, the card on Today and the reminder. The rules and texts are in AppCore
// (HomeStrength*.swift, docs/research/HOME_STRENGTH.md). The pain log can only block an area there and never leads here.

extension AppModel {
    /// The rules' view for home strength. The demo screens get an empty week, so their routine does not depend on the weekday.
    var homePlanner: WorkoutPlanner {
        guard demoScreen?.hasPrefix("homestrength") == true else { return workoutPlanner }
        return WorkoutPlanner(today: Date(), calendar: .current, matchDays: [], schedule: WeeklySchedule(sessions: []), readiness: .green)
    }

    /// `ask` when the player turns the reminder on.
    func updateHomeStrength(ask: Bool = false, _ change: (inout HomeStrengthSettings) -> Void) {
        updateWithoutReindex { change(&$0.homeStrength) }
        rescheduleHomeStrengthReminders(ask: ask)
    }

    /// Built again whenever the choices, the log, the pain log, the check-in or the fixtures change.
    func rescheduleHomeStrengthReminders(ask: Bool = false) {
        guard !demo else { return }
        let home = settings.homeStrength
        guard home.reminder, home.isOn else {
            Reminders.scheduleHomeStrength([], ask: false)
            return
        }
        Reminders.scheduleHomeStrength(HomeReminder.dates(planner: workoutPlanner, settings: home, kickoffs: Reminders.kickoffs), ask: ask)
    }

    /// "Start on watch": today's routine as a guided plan. A watch app from before home strength cannot read it and asks to
    /// be updated.
    func sendHomeStrengthToWatch() async -> GuidedLaunchOutcome {
        if demo {
            noteSentToWatch(.homeRoutine)
            return .opened
        }
        guard receiver.isPaired else { return .notPaired }
        guard let routine = homePlanner.homeSession(settings.homeStrength).routine else { return .appMissing }
        let plan = routine.guidedPlan(maxHeartRate: workoutAnchors.maxHeartRate)
        guard receiver.send(plan) else { return .appMissing }
        noteSentToWatch(.homeRoutine)
        return await WatchAppLauncher.open(plan.activity)
    }

    /// "Done" on the phone, so the levels move on without a watch. A watch result of the day that came in without an effort
    /// takes this one.
    func logHomeStrength(_ tag: HomeStrengthTag, minutes: Int, effort: Int) {
        let id = WorkoutID.homeRoutine
        let entry = ActivityLogEntry(day: Date(), kind: id.workout.logKind, done: true, workout: id, minutes: minutes, effort: effort,
                                     home: tag)
        let unrated = activityLog.first { $0.awaitsRating && $0.workout == id && Calendar.current.isDateInToday($0.day) }
        let updated = entry.addingDone(to: activityLog, calendar: .current)
        guard updated != activityLog else { return }
        replaceActivityLog(updated)
        if let unrated, !demo { EffortReminder.cancelGuided(id, end: unrated.day) }
    }

    /// The `homestrength…` demo screens.
    func seedDemoHomeStrength() {
        updateWithoutReindex {
            $0.homeStrength = HomeStrengthSettings(areas: [.knee, .ankle], equipment: [.longBand, .household], reminder: true)
        }
    }
}

private extension HomeStrengthStrings {
    static var current: HomeStrengthStrings { strings(.current) }
}

private struct HomeLogTarget: Identifiable {
    let id = UUID()
    let tag: HomeStrengthTag
    let minutes: Int
}

/// Today's session: what to do, the swaps, "Start on watch" and Done.
struct HomeStrengthView: View {
    @Environment(AppModel.self) private var model
    @State private var swapping: HomeLine?
    @State private var technique: ExerciseAnimationID?
    @State private var logging: HomeLogTarget?
    @State private var openingOnWatch = false
    @State private var launch: GuidedLaunchOutcome?

    var body: some View {
        let s = HomeStrengthStrings.current
        let settings = model.settings.homeStrength
        let planner = model.homePlanner
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if !settings.isOn {
                    Card {
                        Text(verbatim: s.intro).font(.headline)
                        Text(verbatim: s.sameForEveryone + " " + s.withWhat).font(.subheadline).foregroundStyle(Theme.secondary)
                    }
                    setupLink(s.buildMine)
                } else {
                    if let done = planner.homeDoneToday {
                        doneCard(done, s)
                    } else {
                        session(planner, settings: settings, s)
                    }
                    setupLink(s.changeSetup)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background(Theme.background)
        .navigationTitle(Text(verbatim: s.title))
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $technique) { ExerciseAnimationSheet(id: $0) }
        .sheet(item: $swapping) { HomeSwapSheet(line: $0) }
        .sheet(item: $logging) { target in
            let workout = WorkoutID.homeRoutine.workout
            WorkoutLogSheet(workout: workout, minutes: target.minutes, effort: workout.targetEffort.upperBound) { minutes, effort in
                model.logHomeStrength(target.tag, minutes: minutes, effort: effort)
            }
        }
        .task {
            guard model.demoScreen == "homestrengthswap",
                  let routine = model.homePlanner.homeSession(model.settings.homeStrength).routine else { return }
            swapping = HomeStrength.lines(routine).first { !$0.swaps.isEmpty }
        }
    }

    private func setupLink(_ title: String) -> some View {
        NavigationLink(value: Route.homeStrengthSetup) {
            Label { Text(verbatim: title) } icon: { Image(systemName: "slider.horizontal.3") }
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.action(.secondary))
    }

    private func doneCard(_ entry: ActivityLogEntry, _ s: HomeStrengthStrings) -> some View {
        Card {
            Label { Text(verbatim: s.doneToday) } icon: { Image(systemName: "checkmark.circle.fill") }
                .font(.headline)
                .foregroundStyle(Theme.accent)
            if let home = entry.home {
                Text(verbatim: HomeStrength.areaList(home.areas)).font(.subheadline)
            }
            if let minutes = entry.minutes {
                Text(verbatim: L10n.workouts.duration("\(minutes)")).font(.footnote).foregroundStyle(Theme.secondary)
            }
        }
    }

    @ViewBuilder
    private func session(_ planner: WorkoutPlanner, settings: HomeStrengthSettings, _ s: HomeStrengthStrings) -> some View {
        let w = L10n.workouts
        let session = planner.homeSession(settings)
        if let routine = session.routine {
            Card {
                Text(verbatim: HomeStrength.areaList(routine.areas)).font(.title3.bold())
                ForEach(routine.areas, id: \.self) { area in
                    Text(verbatim: area.title() + " · " + w.level(routine.tag.level(of: area) ?? 1, HomeStrength.levelCount))
                        .font(.footnote).foregroundStyle(Theme.secondary)
                }
                Text(verbatim: w.duration("\(routine.plannedMinutes)")).font(.subheadline.weight(.semibold)).monospacedDigit()
                Text(verbatim: s.effortNote).font(.footnote)
            }
            if planner.homeIsNew {
                Card {
                    safetyHeader(w.safety)
                    Text(verbatim: s.askFirst).font(.footnote).fixedSize(horizontal: false, vertical: true)
                }
            }
            Card {
                TrailingRow(alignment: .firstTextBaseline) {
                    Text(verbatim: s.warmUpName).font(.subheadline.weight(.semibold))
                } trailing: {
                    Text(verbatim: w.duration("2")).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.accent)
                }
                Text(verbatim: s.warmUpNote).font(.footnote).foregroundStyle(Theme.secondary)
            }
            ForEach(HomeStrength.lines(routine)) { exercise($0, s) }
            Card {
                safetyHeader(w.safety)
                ForEach(HomeStrength.safety(settings.equipment) + [s.stopNote], id: \.self) { line in
                    Text(verbatim: line).font(.footnote).fixedSize(horizontal: false, vertical: true)
                }
            }
            actions(routine)
        }
        if !session.blocked.isEmpty {
            Card {
                Text(verbatim: w.notToday).font(.headline)
                ForEach(settings.areas.filter { session.blocked[$0] != nil }, id: \.self) { area in
                    if let block = session.blocked[area] {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: area.title()).font(.subheadline.weight(.semibold))
                            Text(verbatim: block.text()).font(.footnote).foregroundStyle(Theme.secondary)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
    }

    private func safetyHeader(_ title: String) -> some View {
        Label { Text(verbatim: title) } icon: { Image(systemName: "exclamationmark.shield") }
            .font(.headline)
    }

    private func exercise(_ line: HomeLine, _ s: HomeStrengthStrings) -> some View {
        Card {
            TrailingRow(alignment: .firstTextBaseline, spacing: 8, minSpacer: 8, stackedSpacing: 3) {
                Text(verbatim: line.name).font(.subheadline.weight(.semibold))
            } trailing: {
                Text(verbatim: line.dose)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                    .monospacedDigit()
                    .multilineTextAlignment(.trailing)
            }
            ForEach(line.tempo, id: \.self) { Text(verbatim: $0).font(.footnote) }
            if let note = line.loadNote {
                Label { Text(verbatim: note) } icon: { Image(systemName: "scalemass") }.font(.footnote)
            }
            Text(verbatim: line.instruction).font(.footnote).fixedSize(horizontal: false, vertical: true)
            Text(verbatim: line.form).font(.footnote).foregroundStyle(Theme.secondary).fixedSize(horizontal: false, vertical: true)
            if let animation = ExerciseAnimationID(exercise: line.exercise) {
                Button {
                    technique = animation
                } label: {
                    Label { Text(verbatim: L10n.exerciseAnimation.howTo) } icon: { Image(systemName: "figure.walk.motion") }
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                        .frame(minHeight: 32)
                }
                .buttonStyle(.press)
            }
            if line.swaps.isEmpty {
                Text(verbatim: s.noSwap).font(.caption).foregroundStyle(Theme.secondary)
            } else {
                Button {
                    swapping = line
                } label: {
                    Label { Text(verbatim: s.swap) } icon: { Image(systemName: "arrow.left.arrow.right") }
                        .font(.footnote.weight(.semibold))
                        .frame(minHeight: 32)
                }
                .buttonStyle(.action(.secondary))
            }
        }
    }

    @ViewBuilder
    private func actions(_ routine: HomeRoutine) -> some View {
        let sent = model.sentToWatchToday(.homeRoutine)
        StartOnWatchButton(sentToday: sent, tried: model.triedOnWatchToday(.homeRoutine), opening: openingOnWatch, outcome: launch) {
            openingOnWatch = true
            Task {
                launch = await model.sendHomeStrengthToWatch()
                openingOnWatch = false
            }
        }
        if sent {
            Text(verbatim: L10n.guided.doneAfterWatch).font(.footnote).foregroundStyle(Theme.secondary)
        }
        Button {
            logging = HomeLogTarget(tag: routine.tag, minutes: routine.plannedMinutes)
        } label: {
            Text(verbatim: L10n.workouts.done)
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.action(sent ? .secondary : .primary))
    }
}

/// The same movement with the player's other equipment; the choice stays for this slot.
private struct HomeSwapSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let line: HomeLine

    var body: some View {
        let s = HomeStrengthStrings.current
        NavigationStack {
            List {
                Section {
                    ForEach(line.swaps) { other in
                        Button {
                            model.updateHomeStrength { $0.swap(line.slot, to: other.track) }
                            dismiss()
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(verbatim: other.equipment).font(.caption.weight(.semibold)).foregroundStyle(Theme.accent)
                                Text(verbatim: other.name).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.text)
                                Text(verbatim: other.dose).font(.footnote).foregroundStyle(Theme.secondary).monospacedDigit()
                                if let note = other.loadNote {
                                    Text(verbatim: note).font(.footnote).foregroundStyle(Theme.secondary)
                                }
                            }
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        }
                    }
                } header: {
                    Text(verbatim: s.swapTitle)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle(Text(verbatim: line.name))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

/// Areas, what is at home and the reminder.
struct HomeStrengthSetupView: View {
    @Environment(AppModel.self) private var model

    private var settings: HomeStrengthSettings { model.settings.homeStrength }

    var body: some View {
        let s = HomeStrengthStrings.current
        List {
            Section {
                ForEach(HomeStrength.areas, id: \.self) { area in
                    Toggle(isOn: Binding(
                        get: { settings.areas.contains(area) },
                        set: { on in
                            model.updateHomeStrength { home in
                                home.areas.removeAll { $0 == area }
                                if on { home.areas.append(area) }
                            }
                        }
                    )) {
                        Text(verbatim: area.title())
                    }
                }
            } header: {
                Text(verbatim: s.areasTitle)
            } footer: {
                Text(verbatim: [s.intro, s.sameForEveryone, settings.isOn ? nil : s.pickArea].compactMap { $0 }.joined(separator: " "))
            }
            Section {
                ForEach(HomeEquipment.allCases) { item in
                    Toggle(isOn: Binding(
                        get: { settings.equipment.contains(item) },
                        set: { on in
                            model.updateHomeStrength { home in
                                if on { _ = home.equipment.insert(item) } else { _ = home.equipment.remove(item) }
                            }
                        }
                    )) {
                        Text(verbatim: s.equipment(item))
                    }
                }
            } header: {
                Text(verbatim: s.equipmentTitle)
            } footer: {
                Text(verbatim: s.ownWeightEnough)
            }
            Section {
                Toggle(isOn: Binding(
                    get: { settings.reminder },
                    set: { on in model.updateHomeStrength(ask: on) { $0.reminder = on } }
                )) {
                    Text(verbatim: s.reminderToggle)
                }
                if settings.reminder {
                    reminderTime(s)
                }
            } footer: {
                Text(verbatim: s.reminderNote)
            }
            Section {
                ForEach([s.askFirst] + HomeStrength.safety(settings.equipment) + [s.stopNote], id: \.self) { line in
                    Text(verbatim: line).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                }
            } header: {
                Text(verbatim: L10n.workouts.safety)
            }
            if settings.isOn {
                Section {
                    NavigationLink(value: Route.homeStrength) { Text(verbatim: s.showToday) }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .readableWidth()
        .background(Theme.background)
        .navigationTitle(Text(verbatim: s.title))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func reminderTime(_ s: HomeStrengthStrings) -> some View {
        let calendar = Calendar.current
        let minutes = settings.reminderMinutes
        return DatePicker(selection: Binding(
            get: { calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: Date()) ?? Date() },
            set: { date in
                let parts = calendar.dateComponents([.hour, .minute], from: date)
                model.updateHomeStrength { $0.reminderMinutes = (parts.hour ?? 0) * 60 + (parts.minute ?? 0) }
            }
        ), displayedComponents: .hourAndMinute) {
            Text(verbatim: s.reminderTime)
        }
    }
}

/// On Today, only when an area is picked and a session fits.
struct HomeStrengthTodayCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let settings = model.settings.homeStrength
        if settings.isOn {
            let planner = model.homePlanner
            if planner.homeDoneToday == nil, let routine = planner.homeSession(settings).routine {
                NavigationLink(value: Route.homeStrength) {
                    Card {
                        HStack {
                            Label {
                                Text(verbatim: HomeStrengthStrings.current.title)
                            } icon: {
                                Image(systemName: "figure.strengthtraining.functional")
                            }
                            .font(.headline)
                            Spacer()
                            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary)
                                .accessibilityHidden(true)
                        }
                        Text(verbatim: HomeStrength.areaList(routine.areas)).font(.subheadline.weight(.semibold))
                        Text(verbatim: L10n.workouts.duration("\(routine.plannedMinutes)"))
                            .font(.footnote).foregroundStyle(Theme.secondary)
                    }
                }
                .buttonStyle(.press)
            }
        }
    }
}

/// The way in from the Training tab: the setup the first time, today's routine after that.
struct HomeStrengthLink: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let s = HomeStrengthStrings.current
        let settings = model.settings.homeStrength
        TrendsLink(route: settings.isOn ? .homeStrength : .homeStrengthSetup, symbol: "figure.strengthtraining.functional",
                   title: LocalizedStringKey(settings.isOn ? s.title : s.buildMine),
                   subtitle: settings.isOn ? HomeStrength.areaList(settings.areas) : s.sameForEveryone)
    }
}

/// The same way in as a list row, above the body-area cards of "All trainings".
struct HomeStrengthListSection: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let s = HomeStrengthStrings.current
        let settings = model.settings.homeStrength
        Section {
            NavigationLink(value: settings.isOn ? Route.homeStrength : Route.homeStrengthSetup) {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: settings.isOn ? s.title : s.buildMine).font(.headline)
                        Text(verbatim: settings.isOn ? HomeStrength.areaList(settings.areas) : s.sameForEveryone)
                            .font(.footnote).foregroundStyle(Theme.secondary)
                    }
                } icon: {
                    Image(systemName: "figure.strengthtraining.functional")
                }
            }
        }
    }
}

/// Settings → Body: changing the areas, the equipment and the reminder.
struct HomeStrengthSettingsSection: View {
    var body: some View {
        Section {
            NavigationLink(value: Route.homeStrengthSetup) {
                Label {
                    Text(verbatim: HomeStrengthStrings.current.title)
                } icon: {
                    Image(systemName: "figure.strengthtraining.functional").foregroundStyle(Theme.accent)
                }
            }
        }
    }
}
