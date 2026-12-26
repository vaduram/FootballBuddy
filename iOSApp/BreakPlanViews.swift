import AppCore
import SwiftUI

// The off-season questionnaire and plan (docs/research/LEVEL_AND_OFFSEASON.md parts 2–3); the planning rules live
// in AppCore (BreakPlan.swift).

extension AppModel {
    /// The questionnaire's first answers: the running break's; otherwise fresh dates from the season (its last match,
    /// the next fixture when it can be the first match) with an earlier break's preferences or the places the
    /// player's extras point to.
    func breakSetupDraft() -> BreakPlanSetup {
        let now = Date()
        if demoScreen == "breakquiz" { return AppModel.demoBreakSetup(now: now) }
        if demoScreen == "breakgoals" {
            // The goal step with every goal picked, one after another.
            var setup = AppModel.demoBreakSetup(now: now)
            setup.focus = .endurance
            setup.moreFocus = [.strength, .speed]
            setup.mix = .blocks
            return setup
        }
        let recorded = summaries.filter { $0.kind == .match }.map(\.startDate)
        let played = fixtures.map { $0.kickoff(in: .current) }.filter { $0 < now }
        return BreakPlanner.draft(current: settings.trainingPlan, today: now, lastMatch: (recorded + played).filter { $0 < now }.max(),
                                  nextMatch: nextMatchDay, places: BreakPlace.defaults(for: settings.extraActivities))
    }

    /// Changed answers keep a running break's start and baseline week; a finished break is replaced by a new one.
    func startBreakPlan(_ setup: BreakPlanSetup) {
        startPlan(BreakPlanner.replan(setup, current: settings.trainingPlan, today: Date(), nextMatch: nextMatchDay))
    }

    /// The demo screens' break: a regional player three weeks after the last match, working on speed.
    static func demoBreakPlan(now: Date, allGoals: Bool = false) -> TrainingPlan {
        var setup = demoBreakSetup(now: now)
        if allGoals {
            setup.focus = .endurance
            setup.moreFocus = [.strength, .speed]
        }
        return BreakPlanner.plan(setup, today: setup.lastMatch ?? now)
    }

    /// The `breakmissed` demo: two plan days a week, the first one yesterday (missed, nothing logged), so the running week shows the
    /// missed day and the session that moved on from it. Needs yesterday in the same Monday week; on a Monday it shows the plain week.
    static func demoMissedPlan(now: Date) -> TrainingPlan {
        var setup = demoBreakSetup(now: now)
        let calendar = Calendar.current
        let yesterday = calendar.component(.weekday, from: calendar.date(byAdding: .day, value: -1, to: now) ?? now)
        setup.focus = .endurance
        setup.weakerFoot = false
        setup.daysPerWeek = 2
        setup.weekdays = [yesterday, (yesterday + 2) % 7 + 1]
        return BreakPlanner.plan(setup, today: setup.lastMatch ?? now)
    }

    /// The demo answers: last match about three weeks ago, team start in about six weeks, first match in about three months.
    static func demoBreakSetup(now: Date) -> BreakPlanSetup {
        let calendar = Calendar.current
        var setup = BreakPlanSetup()
        setup.lastMatch = calendar.date(byAdding: .day, value: -24, to: now)
        setup.teamStart = calendar.date(byAdding: .day, value: 40, to: now)
        setup.firstMatch = calendar.date(byAdding: .day, value: 100, to: now)
        setup.goal = .improve
        setup.focus = .speed
        setup.weakerFoot = true
        setup.minutes = 45
        setup.places = [.gym, .pitch, .hill, .ballWall]
        setup.test = .camera
        return setup
    }
}

/// One question per screen, then the plan's weeks and its first week before it starts (§3.1, §4.3).
struct BreakQuestionnaireView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var setup: BreakPlanSetup
    @State private var step = 0

    enum Question: CaseIterable {
        case dates, goal, focus, days, minutes, places, sport, away, test, preview
    }

    init(setup: BreakPlanSetup, startsAtGoals: Bool = false) {
        _setup = State(initialValue: setup)
        _step = State(initialValue: startsAtGoals ? 2 : 0)
    }

    private var questions: [Question] {
        Question.allCases.filter { $0 != .focus || setup.goal == .improve }
    }

    var body: some View {
        let s = BreakStrings.current
        let list = questions
        let current = list[min(step, list.count - 1)]
        NavigationStack {
            Form {
                if current != .preview {
                    Text(s.stepOf(min(step, list.count - 2) + 1, list.count - 1))
                        .font(.footnote)
                        .foregroundStyle(Theme.secondary)
                        .listRowBackground(Color.clear)
                }
                switch current {
                case .dates: dates(s)
                case .goal: goal(s)
                case .focus: focus(s)
                case .days: days(s)
                case .minutes: minutes(s)
                case .places: places(s)
                case .sport: sport(s)
                case .away: away(s)
                case .test: test(s)
                case .preview: preview(s)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle(current == .preview ? s.previewTitle : s.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    if step == 0 {
                        Button("Cancel") { dismiss() }
                    } else {
                        Button(s.back) { step -= 1 }
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if current == .preview {
                        Button(s.start) {
                            model.startBreakPlan(setup)
                            dismiss()
                        }
                        .bold()
                    } else {
                        Button(s.next) {
                            if current == .focus && setup.focus == nil { setup.focus = .endurance }
                            step = min(step + 1, list.count - 1)
                        }
                        .bold()
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func dates(_ s: BreakStrings) -> some View {
        Section {
            let earliest = BreakPlanner.earliestReturn(after: setup.lastMatch, today: Date())
            OptionalDateRow(title: s.lastMatch, date: $setup.lastMatch, suggested: Calendar.current.startOfDay(for: Date()))
            OptionalDateRow(title: s.teamStart, date: $setup.teamStart,
                            suggested: BreakPlanner.suggestedTeamStart(setup, today: Date()), earliest: earliest)
            OptionalDateRow(title: s.firstMatch, date: $setup.firstMatch,
                            suggested: BreakPlanner.suggestedFirstMatch(setup, today: Date()), earliest: earliest)
        } header: {
            Text(s.datesQuestion)
        } footer: {
            Text(s.datesFooter)
        }
        // A later last match must not leave the break ending before it starts.
        .onChange(of: setup.lastMatch) { _, lastMatch in
            let earliest = BreakPlanner.earliestReturn(after: lastMatch, today: Date())
            if let date = setup.teamStart, date < earliest { setup.teamStart = earliest }
            if let date = setup.firstMatch, date < earliest { setup.firstMatch = earliest }
        }
    }

    @ViewBuilder
    private func goal(_ s: BreakStrings) -> some View {
        Section {
            Picker(s.goalQuestion, selection: $setup.goal) {
                ForEach(BreakGoal.allCases) { goal in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(s.goalTitle(goal))
                        Text(s.goalDetail(goal)).font(.footnote).foregroundStyle(Theme.secondary)
                    }
                    .tag(goal)
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } header: {
            Text(s.goalQuestion)
        }
    }

    @ViewBuilder
    private func focus(_ s: BreakStrings) -> some View {
        let chosen = Set(setup.focus.map { [$0] + setup.moreFocus } ?? [.endurance])
        Section {
            // One goal or more, listed in the order the plan trains them; each row toggles, the last one stays.
            ForEach(BreakFocus.allCases.sorted { $0.sequence < $1.sequence }) { focus in
                Button {
                    if setup.focus == nil { setup.focus = .endurance }
                    setup.toggleFocus(focus)
                } label: {
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Image(systemName: chosen.contains(focus) ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(chosen.contains(focus) ? Theme.accent : Theme.secondary)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(s.focusTitle(focus)).foregroundStyle(Theme.text)
                            Text(s.focusDetail(focus)).font(.footnote).foregroundStyle(Theme.secondary)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.press)
                .accessibilityAddTraits(chosen.contains(focus) ? .isSelected : [])
            }
        } header: {
            Text(s.focusQuestion)
        } footer: {
            Text(s.focusHint)
        }
        if chosen.count > 1 {
            Section {
                Picker(s.mixQuestion, selection: $setup.mix) {
                    ForEach(BreakMix.allCases) { mix in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(s.mixTitle(mix))
                            Text(s.mixDetail(mix)).font(.footnote).foregroundStyle(Theme.secondary)
                        }
                        .tag(mix)
                    }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            } header: {
                Text(s.mixQuestion)
            }
        }
        Section {
            Toggle(isOn: $setup.weakerFoot) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(s.weakerFoot)
                    Text(s.weakerFootDetail).font(.footnote).foregroundStyle(Theme.secondary)
                }
            }
        }
    }

    @ViewBuilder
    private func days(_ s: BreakStrings) -> some View {
        Section {
            Stepper(value: Binding(
                get: { setup.daysPerWeek },
                set: { value in
                    setup.daysPerWeek = value
                    setup.weekdays = []
                }
            ), in: BreakPlanSetup.days) {
                LabeledContent(s.daysQuestion, value: s.daysValue(setup.daysPerWeek))
            }
        } header: {
            Text(s.daysQuestion)
        }
        Section {
            ForEach([2, 3, 4, 5, 6, 7, 1], id: \.self) { weekday in
                Toggle(Calendar.current.weekdaySymbols[weekday - 1].capitalized, isOn: Binding(
                    get: { setup.weekdays.contains(weekday) },
                    set: { on in
                        setup.weekdays.removeAll { $0 == weekday }
                        if on { setup.weekdays.append(weekday) }
                        if !setup.weekdays.isEmpty { setup.daysPerWeek = BreakPlanner.weekdays(setup).count }
                    }
                ))
            }
        } footer: {
            Text(s.weekdaysHint)
        }
    }

    @ViewBuilder
    private func minutes(_ s: BreakStrings) -> some View {
        Section {
            Picker(s.minutesQuestion, selection: $setup.minutes) {
                ForEach(BreakPlanSetup.minuteChoices, id: \.self) { value in
                    Text(s.minutesValue(value)).tag(value)
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } header: {
            Text(s.minutesQuestion)
        }
    }

    @ViewBuilder
    private func places(_ s: BreakStrings) -> some View {
        Section {
            ForEach(BreakPlace.allCases) { place in
                Toggle(s.placeTitle(place), isOn: Binding(
                    get: { setup.places.contains(place) },
                    set: { on in
                        if on { setup.places.insert(place) } else { setup.places.remove(place) }
                    }
                ))
            }
        } header: {
            Text(s.placesQuestion)
        }
    }

    @ViewBuilder
    private func sport(_ s: BreakStrings) -> some View {
        Section {
            Picker(s.sportQuestion, selection: $setup.sport) {
                Text(s.sportNone).tag(BreakSport?.none)
                ForEach(BreakSport.allCases) { sport in
                    Text(s.sportTitle(sport)).tag(BreakSport?.some(sport))
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
            if let sport = setup.sport {
                Stepper(value: $setup.sportPerWeek, in: BreakPlanSetup.sportsPerWeek) {
                    LabeledContent(s.sportTitle(sport), value: s.sportPerWeek(setup.sportPerWeek))
                }
            }
        } header: {
            Text(s.sportQuestion)
        } footer: {
            Text(s.sportFooter)
        }
    }

    /// The plan's weeks as they would run without any week away, to pick the away weeks from.
    private func planWithoutAway() -> TrainingPlan {
        var copy = setup
        copy.awayWeeks = []
        return savedPlan(copy)
    }

    /// The plan "Start" saves: a running break being changed keeps its start.
    private func savedPlan(_ answers: BreakPlanSetup) -> TrainingPlan {
        BreakPlanner.replan(answers, current: model.settings.trainingPlan, today: Date(), nextMatch: model.nextMatchDay)
    }

    @ViewBuilder
    private func away(_ s: BreakStrings) -> some View {
        let plan = planWithoutAway()
        let calendar = Trends.weekCalendar()
        let starts = (0..<(plan.weeks ?? 8)).compactMap { calendar.date(byAdding: .day, value: 7 * $0, to: plan.start) }
        Section {
            ForEach(starts, id: \.self) { start in
                Toggle(isOn: Binding(
                    get: { setup.awayWeeks.contains { calendar.isDate($0, equalTo: start, toGranularity: .weekOfYear) } },
                    set: { on in
                        setup.awayWeeks.removeAll { calendar.isDate($0, equalTo: start, toGranularity: .weekOfYear) }
                        if on { setup.awayWeeks.append(start) }
                    }
                )) {
                    Text(start.formatted(.dateTime.day().month(.abbreviated)))
                }
            }
        } header: {
            Text(s.awayQuestion)
        } footer: {
            Text(s.awayFooter)
        }
    }

    @ViewBuilder
    private func test(_ s: BreakStrings) -> some View {
        Section {
            Picker(s.testQuestion, selection: $setup.test) {
                ForEach(BreakTest.allCases) { test in
                    Text(s.testTitle(test)).tag(test)
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } header: {
            Text(s.testQuestion)
        } footer: {
            Text(s.testFooter)
        }
    }

    @ViewBuilder
    private func preview(_ s: BreakStrings) -> some View {
        let plan = savedPlan(setup)
        let timeline = BreakPlanner.timeline(plan, setup: plan.breakSetup ?? setup)
        Section {
            BreakEndRow(plan: plan)
            BreakTimelineRows(timeline: timeline, current: nil)
        } header: {
            Text(s.timelineHeader)
        }
        if let first = timeline.first(where: { $0.phase.phase != .rest && $0.phase.phase != .away }) {
            Section {
                BreakDayRows(days: first.days, minutes: first.minutes, links: false)
            } header: {
                Text(verbatim: "\(L10n.plans().week(first.index + 1)) · \(s.phaseTitle(first.phase.phase))")
            } footer: {
                Text(s.basis)
            }
        }
    }
}

/// A date the player may not know yet: a switch, and the picker once it is on.
private struct OptionalDateRow: View {
    let title: String
    @Binding var date: Date?
    /// The date the picker opens on.
    let suggested: Date
    var earliest: Date?

    var body: some View {
        Toggle(title, isOn: Binding(
            get: { date != nil },
            set: { on in date = on ? (date ?? suggested) : nil }
        ))
        if let value = date {
            // A date chosen earlier stays in the range, or the picker would show another day than the plan uses.
            DatePicker(title, selection: Binding(get: { value }, set: { date = $0 }),
                       in: (earliest.map { min($0, value) } ?? .distantPast)..., displayedComponents: .date)
                .labelsHidden()
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
    }
}

/// "Ends at your first team training on 11 Jan", five weeks before the first match, or open-ended: as the plan was built.
struct BreakEndRow: View {
    let plan: TrainingPlan

    var body: some View {
        let s = BreakStrings.current
        Group {
            switch BreakPlanner.end(of: plan) {
            case .teamStart(let date): Text(s.endsAt(date.formatted(.dateTime.day().month(.wide))))
            case .beforeFirstMatch(let date): Text(s.endsBeforeMatch(date.formatted(.dateTime.day().month(.wide))))
            case .openEnded: Text(s.openEnded)
            }
        }
        .font(.subheadline.weight(.semibold))
    }
}

/// The break week by week: phase, start date and the test planned in it.
struct BreakTimelineRows: View {
    let timeline: [BreakWeekPlan]
    let current: Int?

    var body: some View {
        let s = BreakStrings.current
        ForEach(timeline) { week in
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Image(systemName: week.index == current ? "play.circle.fill" : "circle.dotted")
                    .foregroundStyle(week.index == current ? Theme.accent : Theme.secondary)
                    .frame(width: 22)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: "\(L10n.plans().week(week.index + 1)) · \(s.phaseTitle(week.phase.phase))")
                        .font(.subheadline.weight(.semibold))
                    if let test = week.test {
                        Text(s.testThisWeek(s.testTitle(test))).font(.footnote).foregroundStyle(Theme.accent)
                    }
                }
                Spacer()
                Text(week.start.formatted(.dateTime.day().month(.abbreviated)))
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
            }
            .accessibilityElement(children: .combine)
            // The running week shows only as the filled play symbol.
            .accessibilityValue(week.index == current ? Text("This week") : Text(verbatim: ""))
        }
    }
}

/// The days of one break week with their library workouts and minutes.
struct BreakDayRows: View {
    let days: [BreakDay]
    let minutes: (BreakSession) -> Int
    let links: Bool

    var body: some View {
        let s = BreakStrings.current
        // One row per session, so each library link is its own row.
        ForEach(days.filter { !$0.sessions.isEmpty }, id: \.weekday) { day in
            Text(Calendar.current.weekdaySymbols[day.weekday - 1].capitalized)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.secondary)
                .id(day.weekday == days.first?.weekday ? "breakDays" : "breakDay\(day.weekday)")
            ForEach(Array(day.sessions.enumerated()), id: \.offset) { _, session in
                sessionRow(session, s)
            }
        }
    }

    /// A missed day (colour and cross), the session that moved on from it, or one left out for lack of room.
    private static func mark(_ session: BreakSession) -> (symbol: String, text: String, color: Color)? {
        let t = MissedDayStrings.current
        if session.missed {
            return ("xmark.circle.fill", session.dropped ? "\(t.missedMark) · \(t.droppedMark)" : t.missedMark, Theme.heart)
        }
        if session.dropped { return ("minus.circle.fill", t.droppedMark, Theme.secondary) }
        if let from = session.movedFrom {
            return ("arrow.uturn.right.circle.fill", t.movedFrom(Calendar.current.shortWeekdaySymbols[from - 1]), Theme.seriesB)
        }
        return nil
    }

    @ViewBuilder
    private func sessionRow(_ session: BreakSession, _ s: BreakStrings) -> some View {
        let mark = Self.mark(session)
        let label = HStack(alignment: .firstTextBaseline) {
            if let mark {
                Image(systemName: mark.symbol)
                    .foregroundStyle(mark.color)
                    .frame(width: 22)
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(session.workout?.title() ?? s.slotTitle(session.slot))
                    .font(.subheadline)
                    .strikethrough(session.missed)
                Text(s.slotTitle(session.slot)).font(.footnote).foregroundStyle(Theme.secondary)
                if let mark {
                    Text(verbatim: mark.text).font(.footnote.weight(.semibold)).foregroundStyle(mark.color)
                }
            }
            Spacer()
            Text(L10n.schedule().minutes(minutes(session))).font(.footnote).foregroundStyle(Theme.secondary).monospacedDigit()
        }
        .accessibilityElement(children: .combine)
        if links, session.isOpenPlan, let workout = session.workout {
            NavigationLink(value: Route.workout(workout)) { label }
        } else {
            label
        }
    }
}

/// The goals of a week with several goals, as coloured chips.
struct BreakGoalChips: View {
    let focuses: [BreakFocus]

    var body: some View {
        let s = BreakStrings.current
        HStack(spacing: 8) {
            ForEach(focuses) { focus in
                Label(s.focusTitle(focus), systemImage: focus.symbol)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(focus.color)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(focus.color.opacity(0.15), in: Capsule())
            }
        }
        .accessibilityElement(children: .combine)
    }
}

extension BreakFocus {
    var symbol: String {
        switch self {
        case .endurance: "figure.run"
        case .strength: "dumbbell.fill"
        case .speed: "bolt.fill"
        }
    }

    var color: Color {
        switch self {
        case .endurance: Theme.activity(.run)
        case .strength: Theme.activity(.gym)
        case .speed: Theme.accent
        }
    }
}

/// The running break on the plan screen: this week's days, the end and the tests still to come, and a way back to the
/// answers. The weeks themselves are the plan screen's week list (their focus is the phase).
struct BreakPlanSections: View {
    let snapshot: PlanSnapshot
    let setup: BreakPlanSetup
    let edit: () -> Void

    var body: some View {
        let s = BreakStrings.current
        let timeline = BreakPlanner.timeline(snapshot.plan, setup: setup, count: snapshot.weekIndex + 2)
        let tests = timeline.filter { $0.test != nil && $0.index >= snapshot.weekIndex }
        if snapshot.isRunning, let layout = snapshot.target.layout {
            Section {
                if setup.effectiveFocuses.count > 1, let week = timeline.first(where: { $0.index == snapshot.weekIndex }) {
                    BreakGoalChips(focuses: BreakPlanner.weekFocuses(week.phase, setup: setup))
                        .id("breakGoals")
                }
                BreakDayRows(days: layout, minutes: { snapshot.target.minutes($0) }, links: true)
            } header: {
                Text(s.thisWeekHeader)
            }
        }
        Section {
            BreakEndRow(plan: snapshot.plan)
            if !snapshot.isFinished {
                BreakTimelineRows(timeline: tests, current: snapshot.isRunning ? snapshot.weekIndex : nil)
            }
            Button(s.editAnswers, action: edit)
        } footer: {
            Text(s.basis)
        }
    }
}
