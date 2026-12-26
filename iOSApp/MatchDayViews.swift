import AppCore
import SwiftUI

// The match-day card on Today, the player's own routine, goal and cue word, and their Settings (package D3a,
// docs/research/DAY_PLANNING.md "Match-day card"). The words stay on this iPhone and in the player's own backup.

extension AppModel {
    /// The clock the card reads: the demo screens fix it to a time on the demo match day.
    func matchDayNow(_ real: Date) -> Date {
        MatchDayDemo.clock(demoScreen, real: real) ?? real
    }

    /// A match the player's last match type suggests is a league match: the league notice about the watch applies.
    private func isCompetitiveMatch(_ fixture: Fixture) -> Bool {
        if demoScreen == "matchdaykeeper" { return true }
        return MatchDefaults.setup(before: fixture.kickoff, in: summaries).type == .league
    }

    /// The card for now; `nil` while it is off or has nothing to show. No warm-up step on a day marked ill or after a pain-log
    /// emergency or head knock, as on the advice card.
    func matchDayPlan(now: Date) -> MatchDayPlan? {
        MatchDayCard.plan(now: now, fixtures: fixtures, settings: settings.matchDay, checkInDone: todayCheckIn != nil,
                          warmUpAllowed: matchDayWarmUpAllowed, competitive: isCompetitiveMatch,
                          calendar: .current)
    }

    var matchDayWarmUpAllowed: Bool { !painBlocksSuggestions && !readiness.ill }

    func matchDayOffers(now: Date) -> Bool {
        MatchDayCard.offers(now: now, fixtures: fixtures, settings: settings.matchDay, calendar: .current)
    }

    func setMatchDayCard(_ on: Bool) {
        updateWithoutReindex { $0.matchDay.enabled = on }
    }

    func dismissMatchDayOffer() {
        updateWithoutReindex { $0.matchDay.offerDismissed = true }
    }

    /// "Delete all data": the player's own words go, the switch stays.
    func clearMatchDayWords() {
        updateWithoutReindex { $0.matchDay.clearWords() }
    }

    func setMatchDayWords(routine: String, goal: String, cue: String) {
        updateWithoutReindex {
            $0.matchDay.routine = MatchDaySettings.clipped(routine, limit: MatchDaySettings.routineLimit)
            $0.matchDay.processGoal = MatchDaySettings.clipped(goal, limit: MatchDaySettings.goalLimit)
            $0.matchDay.cueWord = MatchDaySettings.clipped(cue, limit: MatchDaySettings.cueLimit)
        }
    }
}

/// On Today, at the top: the card, or the one line that offers it on a match day, above `content`. The minute clock wraps
/// both, so a day with neither adds no row and no spacing to the column.
struct MatchDayAbove<Content: View>: View {
    @Environment(AppModel.self) private var model
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        TimelineView(.everyMinute) { context in
            VStack(alignment: .leading, spacing: 14) {
                MatchDayCardBody(now: model.matchDayNow(context.date))
                BloodOxygenMatchRow(now: model.matchDayNow(context.date))
                content
            }
        }
    }
}

private struct MatchDayCardBody: View {
    @Environment(AppModel.self) private var model
    @State private var editing = false
    let now: Date

    var body: some View {
        Group {
            if let plan = model.matchDayPlan(now: now) {
                card(plan)
            } else if model.matchDayOffers(now: now) {
                offer
            }
        }
        .sheet(isPresented: $editing) { MatchDayEditor() }
        .task {
            if model.demoScreen == "matchdayedit" { editing = true }
        }
    }

    private func card(_ plan: MatchDayPlan) -> some View {
        let s = MatchDayStrings.current
        return Card {
            Label {
                Text(verbatim: s.title)
            } icon: {
                Image(systemName: "sportscourt")
            }
            .font(.headline)
            .accessibilityAddTraits(.isHeader)
            axis(plan)
            Button {
                editing = true
            } label: {
                Text(verbatim: s.editRow)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            }
            .font(.subheadline.weight(.semibold))
        }
    }

    private func axis(_ plan: MatchDayPlan) -> some View {
        let entries = MatchDayTimeline.entries(steps: plan.steps, now: now, kickoff: plan.fixture.kickoff(in: .current),
                                               hasKickoffTime: plan.fixture.hasKickoffTime,
                                               warmUpAllowed: model.matchDayWarmUpAllowed, calendar: .current)
        let lastTime = model.matchDayLastTime(now: now)
        let showsTimes = entries.contains { $0.time != nil }
        return VStack(alignment: .leading, spacing: 0) {
            ForEach(entries) { entry in
                MatchDayTimelineRow(entry: entry, showsTimes: showsTimes, isLast: entry.id == entries.last?.id) {
                    switch entry.kind {
                    case .step(let step): MatchDayStepRow(step: step, lastTime: lastTime)
                    case .kickoff: Text("Kickoff").font(.subheadline.weight(.bold)).padding(.top, 7)
                    }
                }
            }
        }
    }

    private var offer: some View {
        let s = MatchDayStrings.current
        return Card {
            Text(verbatim: s.offer)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 24) {
                Button {
                    model.setMatchDayCard(true)
                } label: {
                    Text(verbatim: s.offerTurnOn)
                        .font(.subheadline.weight(.bold))
                        .frame(minHeight: 44)
                }
                Button {
                    model.dismissMatchDayOffer()
                } label: {
                    Text(verbatim: s.offerDismiss)
                        .font(.subheadline)
                        .frame(minHeight: 44)
                }
                .foregroundStyle(Theme.secondary)
            }
        }
    }
}

/// One step: a short title and note, or the player's own words. A step that leads somewhere is one button; VoiceOver reads
/// its whole sentence.
private struct MatchDayStepRow: View {
    @Environment(AppModel.self) private var model
    let step: MatchDayStep
    /// "Last time you wrote: ..." from the newest match's "next time" answer; shown under the goal, never copied into it.
    var lastTime: String?

    var body: some View {
        let s = MatchDayStrings.current
        switch step {
        case .routine: routineText.padding(.top, 7)
        case .goalAndCue: goalAndCueText.padding(.top, 7)
        case .checkIn:
            Button { model.showCheckIn = true } label: { short(leads: true) }.modifier(leading(s.checkInAction))
        case .breathing:
            NavigationLink(value: Route.mobilityExercise(.longExhale)) { short(leads: true) }.modifier(leading(s.breathingAction))
        case .warmUp:
            Button { model.showWarmUp = true } label: { short(leads: true) }.modifier(leading(s.warmUpAction))
        case .watchRules:
            NavigationLink(value: Route.aboutReferee) { short(leads: true) }.modifier(leading(s.watchRulesAction))
        case .afterMatch:
            Button { model.tab = .sessions } label: { short(leads: true) }.modifier(leading(s.afterMatchAction))
        case .eveningBefore, .meal, .drink, .tried, .eveningAfter:
            short(leads: false)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: sentenceText))
        }
    }

    /// The whole sentence, with the goalkeeper's note about the watch where there is one.
    private var sentenceText: String {
        [MatchDayStrings.current.text(step, .current), positionNote].compactMap { $0 }.joined(separator: " ")
    }

    private var positionNote: String? {
        step == .watchRules ? WatchPlayStrings.current.positionNote(for: model.settings.position) : nil
    }

    private func leading(_ action: String) -> MatchDayStepAction {
        MatchDayStepAction(label: sentenceText, hint: action)
    }

    private func short(leads: Bool) -> some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                if let words = MatchDayTimelineStrings.current.words(step) {
                    Text(verbatim: words.title).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.text)
                    if let note = words.note {
                        Text(verbatim: note).font(.footnote).foregroundStyle(Theme.secondary)
                    }
                } else {
                    Text(verbatim: sentenceText).font(.subheadline)
                }
                if let positionNote {
                    Text(verbatim: positionNote).font(.footnote).foregroundStyle(Theme.secondary)
                }
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            if leads {
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary)
            }
        }
        .frame(maxWidth: .infinity, minHeight: leads ? 44 : 34, alignment: .leading)
        .contentShape(Rectangle())
    }

    private var routineText: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(verbatim: MatchDayStrings.current.routineTitle).font(.subheadline.weight(.semibold))
            Text(verbatim: model.settings.matchDay.routine)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder private var goalAndCueText: some View {
        let s = MatchDayStrings.current
        let words = model.settings.matchDay
        VStack(alignment: .leading, spacing: 4) {
            if words.hasGoalOrCue {
                VStack(alignment: .leading, spacing: 4) {
                    if MatchDaySettings.filled(words.processGoal) {
                        Text(verbatim: "\(s.goalLabel): \(words.processGoal)").font(.subheadline)
                    }
                    if MatchDaySettings.filled(words.cueWord) {
                        Text(verbatim: "\(s.cueLabel): \(words.cueWord)").font(.subheadline)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            } else {
                Text(verbatim: s.goalPrompt).font(.subheadline).fixedSize(horizontal: false, vertical: true)
            }
            if let lastTime {
                Text(verbatim: lastTime).font(.footnote).foregroundStyle(Theme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

private struct MatchDayStepAction: ViewModifier {
    let label: String
    let hint: String

    func body(content: Content) -> some View {
        content
            .buttonStyle(.press)
            .accessibilityLabel(Text(verbatim: label))
            .accessibilityHint(Text(verbatim: hint))
    }
}

/// The player's own words: the routine (a few lines), one goal for how they play and one cue word. Saved when the screen closes.
struct MatchDayWordsForm: View {
    @Environment(AppModel.self) private var model
    @State private var routine = ""
    @State private var goal = ""
    @State private var cue = ""

    var body: some View {
        Form {
            routineSection
            goalSection
            cueSection
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .onAppear(perform: load)
        .onDisappear(perform: save)
        .onChange(of: routine) { routine = MatchDaySettings.clipped(routine, limit: MatchDaySettings.routineLimit) }
        .onChange(of: goal) { goal = MatchDaySettings.clipped(goal, limit: MatchDaySettings.goalLimit) }
        .onChange(of: cue) { cue = MatchDaySettings.clipped(cue, limit: MatchDaySettings.cueLimit) }
    }

    private func load() {
        let words = model.settings.matchDay
        routine = words.routine
        goal = words.processGoal
        cue = words.cueWord
    }

    private func save() {
        model.setMatchDayWords(routine: routine, goal: goal, cue: cue)
    }

    private func counter(_ text: String, _ limit: Int) -> some View {
        Text(verbatim: "\(text.count)/\(limit)")
            .font(.footnote)
            .monospacedDigit()
            .foregroundStyle(Theme.secondary)
    }

    private var routineSection: some View {
        let s = MatchDayStrings.current
        return Section {
            TextEditor(text: $routine)
                .accessibilityIdentifier("matchday.routine")
                .frame(minHeight: 120)
                .overlay(alignment: .topLeading) {
                    if routine.isEmpty {
                        Text(verbatim: s.routinePlaceholder)
                            .foregroundStyle(.tertiary)
                            .padding(.top, 8)
                            .padding(.leading, 5)
                            .allowsHitTesting(false)
                    }
                }
        } header: {
            Text(verbatim: s.routineTitle)
        } footer: {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: s.routineHint)
                counter(routine, MatchDaySettings.routineLimit)
            }
        }
    }

    private var goalSection: some View {
        let s = MatchDayStrings.current
        return Section {
            TextField(s.goalPlaceholder, text: $goal)
        } header: {
            Text(verbatim: s.goalHeader)
        } footer: {
            counter(goal, MatchDaySettings.goalLimit)
        }
    }

    private var cueSection: some View {
        let s = MatchDayStrings.current
        return Section {
            TextField(s.cuePlaceholder, text: $cue)
        } header: {
            Text(verbatim: s.cueHeader)
        } footer: {
            VStack(alignment: .leading, spacing: 4) {
                counter(cue, MatchDaySettings.cueLimit)
                Text(verbatim: s.privacy)
            }
        }
    }
}

/// The words in a sheet, from the card.
private struct MatchDayEditor: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            MatchDayWordsForm()
                .navigationTitle(Text(verbatim: MatchDayStrings.current.editTitle))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                    }
                }
        }
    }
}

/// Settings: the switch (off by default) and the player's own words.
struct MatchDaySettingsSection: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let s = MatchDayStrings.current
        Section {
            Toggle(isOn: Binding(get: { model.settings.matchDay.enabled }, set: { model.setMatchDayCard($0) })) {
                Text(verbatim: s.settingsToggle)
            }
            .id("matchday")
            NavigationLink {
                MatchDayWordsForm()
                    .navigationTitle(Text(verbatim: s.editTitle))
                    .navigationBarTitleDisplayMode(.inline)
            } label: {
                Text(verbatim: s.settingsRoutineRow)
            }
        } header: {
            SettingsHeader(about: s.settingsToggle, [s.settingsFooter])
        } footer: {
            Text(verbatim: MeStrings.current.notMedical)
        }
    }
}

/// The `matchday…` demo screens: a match at 15:00 today and a fixed clock, so the shot does not depend on the hour CI runs at.
enum MatchDayDemo {
    static let screens: Set<String> = ["matchdaymorning", "matchdayoffer", "matchdaykickoff", "matchdayedit", "matchdaysettings",
                                       "matchdaykeeper"]
    /// The screens that show the hour before the kickoff, with the player's own words filled in.
    private static let kickoffScreens = ["matchdaykickoff", "matchdayedit", "matchdaysettings", "matchdaykeeper"]

    /// The other demo screens keep Today as it was: the offer is the `matchdayoffer` screen's.
    static func settings(_ screen: String?) -> MatchDaySettings {
        var words = MatchDaySettings()
        guard let screen, screens.contains(screen) else {
            words.offerDismissed = true
            return words
        }
        words.enabled = screen != "matchdayoffer"
        if kickoffScreens.contains(screen) {
            words.routine = "Boots on, music off.\nThree slow breaths.\nFirst word to the team."
            words.processGoal = "Look up before every pass"
            words.cueWord = "Calm"
        }
        return words
    }

    static func fixture(_ screen: String?, now: Date) -> Fixture? {
        guard let screen, screens.contains(screen),
              let kickoff = Calendar.current.date(bySettingHour: 15, minute: 0, second: 0, of: now) else { return nil }
        return Fixture(id: "demo-match-day", kickoff: kickoff, opponent: "TJ Slavoj Krásná", isHome: true,
                       competition: DemoData.competition)
    }

    /// 10:00 on the match day, or 14:00 for the hour before the kickoff.
    static func clock(_ screen: String?, real: Date) -> Date? {
        guard let screen, screens.contains(screen) else { return nil }
        let hour = kickoffScreens.contains(screen) ? 14 : 10
        return Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: real)
    }
}
