import AppCore
import SwiftUI

extension AppModel {
    /// The running training plan for today, or `nil` when the player has none. Worked out once per change of its key;
    /// Today reads it four times per redraw.
    var planSnapshot: PlanSnapshot? {
        guard let stored = settings.trainingPlan else { return nil }
        let plan = anchoredPlan(stored)
        let fitnessNow = plan.anchor?.fitnessAtStart == nil ? nil
            : HeartRateAtSpeedTrend.compute(summaries: summaries, now: Date())?.recentMean
        let key = PlanKey(adjustment: adjustmentKey, calibration: loadCalibration, fitnessNow: fitnessNow,
                          weekCalendar: Trends.weekCalendar())
        if let planCache, planCache.key == key { return planCache.snapshot }
        let snapshot = TrainingPlanner.snapshot(plan, today: Date(), teamPerWeek: settings.schedule.perWeek,
                                                readiness: readiness.level, loadWellAbove: loadTrend.isWellAbove,
                                                log: activityLog, history: planHistory(plan), adjustment: trainingAdjustment,
                                                ambition: settings.ambition, matchDays: demoScreen == "breakmissed" ? [] : phoneDay.scheduledMatchDays)
        planCache = (key, snapshot)
        return snapshot
    }

    /// Everything the snapshot reads (PERFORMANCE.md V8). The step's key holds the check-ins, Health and strap values, the
    /// matches over by now, the day, the hour, the calendar and the language, the loads, summaries, extras, fixtures, the
    /// settings (the plan itself, the team's week, the ambition) and the next match day. The calibration gives the match
    /// load and the baseline of a plan saved without one. Heart rate at speed now counts runs in windows that end at the
    /// clock itself, so its value goes in the key. The plan's weeks follow the Monday-week calendar of the device's time
    /// zone; its other uses of the clock are by day: the week, and the mornings from the plan's start or 63 days back.
    struct PlanKey: Equatable {
        var adjustment: AdjustmentKey
        var calibration: LoadCalibration
        var fitnessNow: Double?
        var weekCalendar: Calendar
    }

    /// This week's target for the week plan; `nil` without a plan, after it ended or before it begins.
    var activePlanTarget: PlanWeekTarget? {
        planSnapshot.flatMap { $0.isRunning ? $0.target : nil }
    }

    /// The plan the fixture calendar points to, unless it already runs or was turned down lately.
    var planSuggestion: PlanSuggestion? {
        TrainingPlanner.suggest(today: Date(), fixtures: fixtures,
                                recordedMatches: summaries.filter { $0.kind == .match }.map(\.startDate),
                                lastFootball: summaries.first?.startDate, current: settings.trainingPlan,
                                dismissed: settings.dismissedPlanSuggestion)
    }

    func startPlan(_ plan: TrainingPlan) {
        let anchored = anchoredPlan(plan)
        updateClub { settings in
            settings.trainingPlan = anchored
            settings.dismissedPlanSuggestion = nil
            settings.suggestExtraActivities = true
            if settings.extraActivities.isEmpty {
                settings.extraActivities = [.gymStrength, .easyRun, .mobility]
            }
        }
    }

    func stopPlan() {
        updateClub { $0.trainingPlan = nil }
    }

    func dismissPlanSuggestion(_ suggestion: PlanSuggestion) {
        updateClub { $0.dismissedPlanSuggestion = PlanDismissal(kind: suggestion.plan.kind, day: Date()) }
    }
}

extension PlanWeekProgress.State {
    var symbol: String {
        switch self {
        case .done: "checkmark.circle.fill"
        case .partial: "circle.lefthalf.filled"
        case .missed: "circle"
        case .current: "play.circle.fill"
        case .upcoming: "circle.dotted"
        case .rest: "moon.zzz"
        case .away: "airplane"
        }
    }

    /// The state in words for VoiceOver; the symbol shows it on screen.
    var spokenName: Text {
        switch self {
        case .done: Text("Done")
        case .partial: Text("Partly done")
        case .missed: Text("Missed")
        case .current: Text("This week")
        case .upcoming: Text("Upcoming")
        case .rest: Text(verbatim: BreakStrings.current.weekRest)
        case .away: Text(verbatim: BreakStrings.current.weekAway)
        }
    }

    var tint: Color {
        switch self {
        case .done, .partial, .current: Theme.accent
        case .missed, .upcoming, .rest, .away: Theme.secondary
        }
    }
}

/// Choose a plan, see this week's goal and the weeks so far.
struct PlansView: View {
    /// The way back after an injury or illness is about safety and free for everybody.
    private func isOpen(_ kind: TrainingPlanKind) -> Bool { kind == .comeback || model.allows(.trainingPlan) }

    @Environment(AppModel.self) private var model
    @State private var choosing: TrainingPlanKind?
    @State private var confirmStop = false
    @State private var planningBreak = false
    @State private var plus: PlusFeature?

    var body: some View {
        let snapshot = model.planSnapshot
        let suggestion = model.planSuggestion
        ScrollViewReader { proxy in
        List {
            if let suggestion {
                PlanSuggestionSection(suggestion: suggestion, planBreak: { planningBreak = true },
                                      locked: isOpen(suggestion.plan.kind) ? nil : { plus = .trainingPlan })
            }
            if let snapshot {
                currentSection(snapshot)
                if let setup = snapshot.plan.breakSetup {
                    BreakPlanSections(snapshot: snapshot, setup: setup, edit: { planningBreak = true })
                }
                if !snapshot.isFinished {
                    thisWeekSection
                }
                weeksSection(snapshot)
                Section {
                    Button("Stop plan", role: .destructive) { confirmStop = true }
                }
            }
            Section {
                ForEach(TrainingPlanKind.allCases) { kind in
                    Button {
                        if !isOpen(kind) { plus = .trainingPlan } else if kind == .seasonBreak { planningBreak = true } else { choosing = kind }
                    } label: {
                        PlanKindRow(kind: kind, active: snapshot.map { $0.plan.kind == kind && !$0.isFinished } ?? false)
                    }
                    .buttonStyle(.press)
                }
            } header: {
                SettingsHeader(snapshot == nil ? String(localized: "Choose a plan") : String(localized: "Other plans"), planNotes)
            }
        }
        .task {
            // Demo screens: `breakplangoals` (this week's goals and days), `breakmissed` (the missed day and the session that
            // moved on) and `planstart` (the rows with Start).
            let target: (id: String, anchor: UnitPoint)
            switch model.demoScreen {
            case "breakplangoals": target = ("breakGoals", .top)
            case "breakmissed": target = ("breakDays", .top)
            case "planstart": target = ("thisWeekEnd", .bottom)
            default: return
            }
            try? await Task.sleep(for: .milliseconds(600))
            proxy.scrollTo(target.id, anchor: target.anchor)
        }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle("Training plan")
        .plusSheet($plus)
        .sheet(item: $choosing) { kind in
            PlanStartSheet(kind: kind, suggested: suggestion?.plan.kind == kind ? suggestion?.plan : nil)
        }
        .sheet(isPresented: $planningBreak) {
            BreakQuestionnaireView(setup: model.breakSetupDraft(), startsAtGoals: model.demoScreen == "breakgoals")
        }
        .onAppear {
            if model.demoScreen == "breakquiz" || model.demoScreen == "breakgoals" { planningBreak = true }
        }
        .confirmationDialog("Stop the plan?", isPresented: $confirmStop, titleVisibility: .visible) {
            Button("Stop plan", role: .destructive) { model.stopPlan() }
        } message: {
            Text("Your done and skipped activities stay in the week plan.")
        }
    }

    private var planNotes: [String] {
        var lines = [String(localized: "Plans only change the extra activities you picked; team training and matches stay as they are. Start or stop any time.")]
        for kind in TrainingPlanKind.allCases {
            lines.append(TrainingPlanner.title(kind, start: Date()) + ". " + kind.summary())
        }
        return lines
    }

    private func currentSection(_ snapshot: PlanSnapshot) -> some View {
        Section {
            VStack(alignment: .leading, spacing: 6) {
                TrailingRow(alignment: .firstTextBaseline) {
                    Text(snapshot.title).font(.title3.weight(.bold))
                } trailing: {
                    Text(snapshot.isFinished ? L10n.plans().finished : snapshot.weekText())
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                }
                if !snapshot.isFinished {
                    Text(snapshot.week.focus.title()).font(.headline)
                    Text(snapshot.week.focus.detail())
                    PlanNoteRows(notes: snapshot.notes)
                }
            }
            .padding(.vertical, 4)
            MetricInfoButton(explanation: MetricGuide.trainingPlan, label: LocalizedStringKey(MetricGuide.trainingPlan.title))
            if let ease = snapshot.ease {
                Label(ease.message(), systemImage: "arrow.down.right.circle")
                    .font(.footnote)
                    .foregroundStyle(Theme.heart)
            }
            if !snapshot.isFinished {
                PlanTargetRows(target: model.weekGoal ?? snapshot.target,
                               goals: snapshot.isRunning ? model.weekProgress(model.weekPlan).goals : nil)
                if let current = snapshot.weeks.first(where: { $0.state == .current }) {
                    let count = model.weekCount(current)
                    VStack(alignment: .leading, spacing: 6) {
                        ProgressView(value: Double(count.done), total: Double(max(count.planned, 1)))
                            .tint(Theme.accent)
                        Text(L10n.plans().doneOf(count.done, count.planned))
                            .font(.footnote)
                            .foregroundStyle(Theme.secondary)
                            .monospacedDigit()
                    }
                }
            }
        } header: {
            SettingsHeader(String(localized: "Your plan"), [snapshot.plan.kind.basis()])
        }
    }

    private var thisWeekSection: some View {
        let calendar = Trends.weekCalendar()
        let week = Trends.week(containing: Date(), calendar: calendar)
        let upcoming = model.weekPlan.filter { week?.contains($0.day) ?? false }.flatMap(\.suggestions)
        let logged = model.activityLog.filter { week?.contains($0.day(in: calendar)) ?? false }
            .sorted { $0.day(in: calendar) < $1.day(in: calendar) }
        return Section {
            if upcoming.isEmpty && logged.isEmpty {
                Text("Nothing left this week. The week plan shows the next days.")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
            }
            ForEach(logged, id: \.self) { entry in
                TrailingRow {
                    Label(entry.healthRun == nil && entry.home == nil ? entry.kind.title() : entry.trainingTitle, systemImage: entry.logSymbol)
                        .foregroundStyle(entry.done && !entry.isAbortedAttempt ? Theme.accent : Theme.secondary)
                        // VoiceOver skips a label's icon, which is the only thing that shows done or not.
                        .accessibilityValue(entry.isAbortedAttempt ? Text("Cut short") : entry.done ? Text("Done") : Text("Missed"))
                } trailing: {
                    Text(entry.day(in: calendar).formatted(.dateTime.weekday(.abbreviated)))
                        .font(.footnote)
                        .foregroundStyle(Theme.secondary)
                    if entry.awaitsRating {
                        Button("Add effort") { model.guidedEffort = GuidedEffortTarget(entry: entry) }
                            .font(.footnote)
                            .buttonStyle(.borderless)
                    }
                    Button("Undo") { model.undoActivity(entry) }
                        .font(.footnote)
                        .buttonStyle(.borderless)
                }
            }
            ForEach(upcoming) { suggestion in
                VStack(alignment: .leading, spacing: 4) {
                    Text(suggestion.day.formatted(.dateTime.weekday(.wide)))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.secondary)
                    SuggestionRow(suggestion: suggestion)
                }
            }
            NavigationLink(value: Route.week) {
                Label("Week plan", systemImage: "calendar")
            }
            .id("thisWeekEnd")
        } header: {
            Text("This week")
        }
    }

    private func weeksSection(_ snapshot: PlanSnapshot) -> some View {
        Section {
            ForEach(snapshot.weeks) { week in
                TrailingRow(spacing: 12) {
                    Image(systemName: week.state.symbol)
                        .foregroundStyle(week.state.tint)
                        .frame(width: 22)
                        .accessibilityLabel(week.state.spokenName)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: "\(L10n.plans().week(week.index + 1)) · \(week.focus.title())"
                             + (week.repeated ? " · \(L10n.planning().repeatedWeek)" : ""))
                            .font(.subheadline.weight(.semibold))
                        Text(Format.dayMonth(week.start))
                            .font(.footnote)
                            .foregroundStyle(Theme.secondary)
                    }
                } trailing: {
                    Group {
                        if week.state == .upcoming {
                            Text("\(week.planned) planned")
                        } else if week.state == .rest || week.state == .away {
                            week.state.spokenName
                        } else {
                            let count = week.state == .current ? model.weekCount(week) : (done: week.done, planned: week.planned)
                            Text(L10n.plans().doneOf(count.done, count.planned))
                        }
                    }
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
                    .monospacedDigit()
                }
                .accessibilityElement(children: .combine)
            }
        } header: {
            Text("Week by week")
        }
    }
}

/// The week's extras per slot, with the interval and shorter-session notes.
struct PlanTargetRows: View {
    let target: PlanWeekTarget
    /// This week's circles; `nil` for a week that is not running, which gets the plain counts.
    var goals: [WeekGoal]? = nil

    var body: some View {
        let s = L10n.plans()
        let slots = goals.map { $0.map(\.slot) } ?? ActivitySlot.allCases.filter { target.count($0) > 0 }
        ForEach(slots, id: \.self) { slot in
            TrailingRow(alignment: .firstTextBaseline) {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(s.slotTitle(slot))
                        if slot == .conditioning && target.intervals {
                            Text(s.withIntervals).font(.footnote).foregroundStyle(Theme.secondary)
                        }
                    }
                } icon: {
                    Image(systemName: slot.symbol)
                }
            } trailing: {
                if let goal = goals?.first(where: { $0.slot == slot }) {
                    WeekGoalDots(done: goal.done, planned: goal.planned)
                } else {
                    Text(verbatim: "\(target.count(slot))×").font(.headline).monospacedDigit()
                }
            }
        }
        if target.minutesScale < 0.99 {
            Text(s.shorterSessions(Int(((1 - target.minutesScale) * 100).rounded())))
                .font(.footnote)
                .foregroundStyle(Theme.secondary)
        }
        if target.teamPaused {
            Text(s.teamPaused).font(.footnote).foregroundStyle(Theme.secondary)
        }
        if target.hardSessions >= 2 {
            Text(L10n.planning().hardSessions(target.hardSessions)).font(.footnote).foregroundStyle(Theme.secondary)
        }
    }
}

struct PlanKindRow: View {
    let kind: TrainingPlanKind
    let active: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(TrainingPlanner.title(kind, start: Date())).font(.headline)
                if active {
                    Text("Active")
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Theme.accentFill, in: Capsule())
                        .foregroundStyle(Theme.onAccent)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary).accessibilityHidden(true)
            }
            // The comeback summary says what to do after an injury, so it stays in the row.
            if kind == .comeback {
                Text(kind.summary()).font(.footnote)
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
}

struct PlanSuggestionSection: View {
    @Environment(AppModel.self) private var model
    let suggestion: PlanSuggestion
    /// A suggested break opens the questionnaire instead of starting the plain template.
    var planBreak: (() -> Void)? = nil
    /// The plan belongs to Plus and the player has none: the buttons lead there.
    var locked: (() -> Void)? = nil

    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: 8) {
                Label(suggestion.title, systemImage: "sparkles").font(.headline)
                if suggestion.plan.kind == .comeback {
                    Text(suggestion.reason)
                    Text(suggestion.plan.kind.summary()).font(.footnote)
                } else {
                    InfoLine(suggestion.reason, title: suggestion.title, [suggestion.plan.kind.summary()])
                }
                HStack(spacing: 10) {
                    if suggestion.plan.kind == .seasonBreak, let planBreak {
                        Button(BreakStrings.current.planIt, action: locked ?? planBreak)
                            .buttonStyle(.action(.primary))
                    } else {
                        Button("Start plan") { if let locked { locked() } else { model.startPlan(suggestion.plan) } }
                            .buttonStyle(.action(.primary))
                    }
                    Button("Not now") { model.dismissPlanSuggestion(suggestion) }
                        .buttonStyle(.action(.secondary))
                }
                .font(.footnote.weight(.semibold))
            }
            .padding(.vertical, 4)
        } header: {
            Text("Suggested from your fixtures")
        }
    }
}

/// What the plan does, its length and its weeks, before it starts.
struct PlanStartSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let kind: TrainingPlanKind
    let suggested: TrainingPlan?
    @State private var weeks = 0

    private var range: ClosedRange<Int>? {
        switch kind {
        // After a planned break the hand-over may suggest up to 10 weeks (LEVEL_AND_OFFSEASON.md L5).
        case .preseason: (suggested?.weeks ?? 0) > TrainingPlanKind.preseasonWeeks.upperBound
            ? TrainingPlanKind.preseasonWeeksAfterBreak : TrainingPlanKind.preseasonWeeks
        case .comeback: TrainingPlanKind.comebackWeeks
        case .inSeason, .seasonBreak: nil
        }
    }

    /// `nil` for an open-ended plan.
    private var length: Int? {
        range != nil ? weeks : suggested?.weeks
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    InfoLine(kind.summary(), title: TrainingPlanner.title(kind, start: Date()), [kind.basis()])
                }
                Section {
                    if let range {
                        Stepper(value: $weeks, in: range) {
                            LabeledContent("Length", value: String(localized: "\(weeks) weeks"))
                        }
                    } else if let length {
                        LabeledContent("Length", value: String(localized: "\(length) weeks"))
                    } else {
                        Text("Open-ended: runs until you stop it or the fixtures change.")
                    }
                } footer: {
                    Text("Week 1 starts this week.")
                }
                Section("Week by week") {
                    ForEach(0..<min(length ?? 2, kind == .inSeason ? 1 : 6), id: \.self) { index in
                        let week = TrainingPlanner.week(kind, index: index, of: length, teamPerWeek: model.settings.schedule.perWeek,
                                                        ambition: model.settings.ambition)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: "\(L10n.plans().week(index + 1)) · \(week.focus.title())").font(.subheadline.weight(.semibold))
                            Text(week.focus.detail()).font(.footnote).foregroundStyle(Theme.secondary)
                        }
                    }
                }
                Section {
                    ActivityChips(selection: Binding(
                        get: { model.settings.extraActivities },
                        set: { value in model.updateClub { $0.extraActivities = value } }
                    ))
                } header: {
                    Text("What you can do")
                } footer: {
                    Text("The plan only suggests activities you pick here.")
                }
            }
            .navigationTitle(TrainingPlanner.title(kind, start: Date()))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Start") {
                        model.startPlan(TrainingPlan(kind: kind, start: suggested?.start ?? Date(), weeks: length))
                        dismiss()
                    }
                    .bold()
                }
            }
            .onAppear {
                weeks = suggested?.weeks ?? kind.defaultWeeks ?? 0
                if let range { weeks = min(max(weeks, range.lowerBound), range.upperBound) }
            }
        }
    }
}

/// On Today: the plan's week and progress, or a suggested plan for players who use extra activities. A finished plan
/// gives way to the next suggestion and leaves Today a week after its end.
struct PlanTodayCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let suggestion = model.settings.suggestExtraActivities ? model.planSuggestion : nil
        if let snapshot = model.planSnapshot, !snapshot.isFinished || (suggestion == nil && snapshot.showsOnToday) {
            NavigationLink(value: Route.plans) {
                Card {
                    HStack {
                        Text(snapshot.title).font(.headline)
                        Spacer()
                        Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary).accessibilityHidden(true)
                    }
                    Text(verbatim: snapshot.isFinished ? L10n.plans().finished : "\(snapshot.weekText()) · \(snapshot.week.focus.title())")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                    if let current = snapshot.weeks.first(where: { $0.state == .current }) {
                        let count = model.weekCount(current)
                        ProgressView(value: Double(count.done), total: Double(max(count.planned, 1)))
                            .tint(Theme.accent)
                        Text(L10n.plans().doneOf(count.done, count.planned))
                            .font(.footnote)
                            .foregroundStyle(Theme.secondary)
                            .monospacedDigit()
                    }
                    if let ease = snapshot.ease {
                        Text(ease.message()).font(.footnote).foregroundStyle(Theme.heart)
                    }
                }
            }
            .buttonStyle(.press)
        } else if let suggestion {
            NavigationLink(value: Route.plans) {
                Card {
                    HStack {
                        Label("Suggested plan", systemImage: "sparkles").font(.headline)
                        Spacer()
                        Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary).accessibilityHidden(true)
                    }
                    Text(suggestion.title).font(.subheadline.weight(.semibold))
                    Text(suggestion.reason).font(.footnote).foregroundStyle(Theme.secondary)
                }
            }
            .buttonStyle(.press)
        }
    }
}

/// Top of the week plan and the settings' training week: the running plan, or a way to pick one.
struct PlanLinkRow: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        NavigationLink(value: Route.plans) {
            if let snapshot = model.planSnapshot {
                LabeledContent {
                    Text(snapshot.isFinished ? L10n.plans().finished : snapshot.weekText())
                } label: {
                    Label(snapshot.title, systemImage: "chart.line.uptrend.xyaxis")
                }
            } else {
                LabeledContent {
                    Text("Not set")
                } label: {
                    Label("Training plan", systemImage: "chart.line.uptrend.xyaxis")
                }
            }
        }
    }
}
