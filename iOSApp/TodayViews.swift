import AppCore
import SwiftUI

struct TodayView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.scenePhase) private var scenePhase
    /// When the order was last chosen: on opening the tab and on coming back to the app, not while the player reads.
    @State private var orderedAt = Date()

    var body: some View {
        @Bindable var model = model
        NavigationStack(path: $model.todayPath) {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        let part = model.dayPart(at: orderedAt)
                        header(part)
                            .id("todayTop")
                        MatchTodayBoard()
                        floors(TodayLayout.floors(part, painLogged: !model.painAssessments.isEmpty || !model.stalePainEntries.isEmpty,
                                                  beforeMatch: model.isBeforeMatchToday(now: orderedAt),
                                                  bedtimePlanned: model.bedtimePlan != nil,
                                                  attention: model.todayAttention, done: model.todayDoneCards))
                        NavigationLink {
                            MetricGuideView()
                        } label: {
                            Label("How readiness and load work", systemImage: "book")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        }
                        SafetyCardLink()
                        Text("Football Buddy describes your training and recovery. It does not predict or diagnose injuries; if something hurts, ask a professional.")
                            .font(.footnote)
                            .foregroundStyle(Theme.secondary)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
                    // The cards read the clock themselves; a new day gives them new identities, so each one redraws.
                    .id(model.shownDay)
                }
                .background(Theme.background)
                // The navigation bar is hidden, so the cards must not scroll under the clock.
                .safeAreaInset(edge: .top, spacing: 0) {
                    Color.clear.frame(height: 0).background(Theme.background)
                }
                .navigationTitle("Today")
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: Route.self) { RouteView(route: $0) }
                .refreshable {
                    await model.refreshHealth()
                    await model.refreshFixtures(force: true)
                }
                .task { await model.refreshHealth() }
                .onAppear { orderedAt = Date() }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active { orderedAt = Date() }
                }
                .task {
                    guard model.scrollToReadiness else { return }
                    model.scrollToReadiness = false
                    try? await Task.sleep(for: .milliseconds(400))
                    proxy.scrollTo("readinessCard", anchor: .top)
                }
                .task {
                    guard let target = model.todayScrollTarget else { return }
                    model.todayScrollTarget = nil
                    try? await Task.sleep(for: .milliseconds(400))
                    proxy.scrollTo(target, anchor: .top)
                }
                // A tapped reminder while Today already shows; the task above runs only when Today appears.
                .onChange(of: model.todayScrollTarget) { _, target in
                    guard let target else { return }
                    model.todayScrollTarget = nil
                    Task {
                        try? await Task.sleep(for: .milliseconds(400))
                        withAnimation { proxy.scrollTo(target, anchor: .top) }
                    }
                }
                // U3: a widget tap shows Today from its top.
                .onChange(of: model.todayTopRequests) {
                    withAnimation { proxy.scrollTo("todayTop", anchor: .top) }
                }
                .sheet(isPresented: $model.showCheckIn) {
                    CheckInView()
                }
                .sheet(isPresented: $model.showHRV) {
                    HRVMeasurementView()
                }
                .overlay(alignment: .top) {
                    if let celebration = model.celebration {
                        AchievementToast(celebration: celebration) { model.openAchievements() }
                            .padding(.horizontal, 20)
                            .padding(.top, 6)
                            .transition(.move(edge: .top).combined(with: .opacity))
                            .task(id: celebration.id) {
                                // The demo screen keeps it for the screenshot.
                                guard !model.demo else { return }
                                try? await Task.sleep(for: .seconds(6))
                                withAnimation { model.celebration = nil }
                            }
                    }
                }
                .animation(.spring(duration: 0.45), value: model.celebration?.id)
                .sensoryFeedback(.success, trigger: model.celebration?.id) { _, new in new != nil }
            }
        }
        .zoomStack()
    }

    private var dateLine: some View {
        Text(model.shownDay.formatted(.dateTime.weekday(.wide).day().month(.wide)))
            .font(.subheadline)
            .foregroundStyle(Theme.secondary)
    }

    /// The date small above the big title, the day part on the title's right; under it at the largest text sizes.
    private func header(_ part: DayPart) -> some View {
        let title = Text("Today").font(.largeTitle.weight(.bold)).accessibilityAddTraits(.isHeader)
        return VStack(alignment: .leading, spacing: 2) {
            dateLine
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) {
                    title
                    Spacer(minLength: 8)
                    DayPartChip(part: part)
                }
                VStack(alignment: .leading, spacing: 6) {
                    title
                    DayPartChip(part: part)
                }
            }
        }
        .padding(.top, 8)
    }

    @ViewBuilder
    private func floors(_ floors: TodayFloors) -> some View {
        if let now = floors.now {
            cards(floors.safety)
            if sizeClass == .regular {
                AdaptiveColumns {
                    nowFloor(now)
                    laterFloor(floors.later)
                } trailing: {
                    stateFloor(floors.state)
                }
            } else {
                nowFloor(now)
                stateFloor(floors.state)
                laterFloor(floors.later)
            }
        } else if sizeClass == .regular {
            let order = floors.later.map(\.card)
            AdaptiveColumns {
                cards(order.filter(TodayLayout.isLeading))
            } trailing: {
                cards(order.filter { !TodayLayout.isLeading($0) })
            }
        } else {
            cards(floors.later.map(\.card))
        }
    }

    @ViewBuilder
    private func nowFloor(_ id: TodayCardID) -> some View {
        TodayFloorHeading(text: TodayFloorStrings.current.now)
        if id == .advice {
            MatchDayAbove { TodayPlanCard(isNow: true) }.id("trainingTodayCard")
        } else {
            card(id)
        }
    }

    /// The night with its chart, the readiness and the recovery, whole at any hour.
    @ViewBuilder
    private func stateFloor(_ ids: [TodayCardID]) -> some View {
        TodayFloorHeading(text: TodayFloorStrings.current.state)
        ForEach(ids, id: \.self) { _ in
            MorningGlance(part: .morning).id("readinessCard")
        }
    }

    @ViewBuilder
    private func laterFloor(_ items: [TodayItem]) -> some View {
        TodayFloorHeading(text: TodayFloorStrings.current.later)
        ForEach(items, id: \.card) { later($0) }
    }

    @ViewBuilder
    private func later(_ item: TodayItem) -> some View {
        switch (item.card, item.form) {
        case (_, .whole):
            card(item.card)
        case (.checkIn, _):
            if let summary = model.todayRow(item.card) {
                Button { model.showCheckIn = true } label: {
                    TodayRowLabel(summary: summary, done: true, chevron: "chevron.right")
                }
                .buttonStyle(.press)
                .accessibilityLabel(Text("Edit the morning check-in"))
            }
        case (.advice, _):
            // The match-day steps stay above the folded plan.
            MatchDayAbove { foldedRow(item) }.id("trainingTodayCard")
        case (.load, _):
            foldedRow(item).id("loadCard")
        case (.supplements, _):
            foldedRow(item).id("supplementsCard")
        case (.homeStrength, _):
            foldedRow(item).id("homeStrengthCard")
        default:
            foldedRow(item)
        }
    }

    @ViewBuilder
    private func foldedRow(_ item: TodayItem) -> some View {
        if let summary = model.todayRow(item.card) {
            TodayLaterRow(summary: summary, done: item.form == .tick,
                          startsOpen: item.card == .load && model.demoScreen == "todayload") {
                if item.card == .advice {
                    TodayPlanCard()
                } else {
                    card(item.card)
                }
            }
        }
    }

    private func cards(_ ids: [TodayCardID]) -> some View {
        ForEach(ids, id: \.self) { card($0) }
    }

    @ViewBuilder
    private func card(_ id: TodayCardID) -> some View {
        switch id {
        case .welcomeBack: WelcomeBackCard()
        case .illnessStopped: IllnessStoppedNote()
        case .illnessReturn: IllnessReturnCard()
        case .pain: PainTodayCard()
        case .checkIn: EmptyView()
        case .readiness: MorningGlance(part: model.dayPart(at: orderedAt),
                                       beforeMatch: model.isBeforeMatchToday(now: orderedAt)).id("readinessCard")
        case .advice: MatchDayAbove { TodayPlanCard() }.id("trainingTodayCard")
        case .planToday: PlanTodayCard()
        case .supplements: SupplementsTodayCard().id("supplementsCard")
        case .homeStrength: HomeStrengthTodayCard().id("homeStrengthCard")
        case .fitnessInvite: FitnessInviteCard()
        case .teamWeek: EmptyView()
        case .scheduleSuggestion: ScheduleSuggestionCard()
        case .addTraining: AddTrainingCard()
        case .afterTraining: TodayAfterTrainingCard()
        case .weekReview: WeekReviewCard()
        case .nextMatch: nextMatchCard.id("nextMatchCard")
        case .load: loadCard.id("loadCard")
        case .body: TodayBodyNote()
        case .bedtime:
            if let plan = model.bedtimePlan {
                BedtimeCard(plan: plan)
            }
        }
    }

    private var loadCard: some View {
        let trend = model.loadTrend
        return Card {
            CardHeader(title: "Load, last 7 days", trailing: "effort × minutes", info: MetricGuide.load)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("\(Int(trend.lastSevenDays.rounded()))").scaledFont(size: 32, weight: .bold).monospacedDigit()
                if let usual = trend.usual {
                    Text("usually \(Int(usual.rounded()))").font(.subheadline).foregroundStyle(Theme.secondary)
                }
            }
            .accessibilityElement(children: .combine)
            LoadDayBars(days: ReadinessCalculator.dailyLoads(model.trainingMemory.loads, now: Date()))
            if let unrated = TodayTraining.awaitingEffort(log: model.activityLog, on: Date()) {
                TrailingRow {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: unrated.trainingTitle).font(.subheadline.weight(.semibold))
                        Text("Not in the load until you add the effort.").font(.footnote).foregroundStyle(Theme.secondary)
                    }
                } trailing: {
                    Button("Add effort") { model.guidedEffort = GuidedEffortTarget(entry: unrated) }
                        .font(.subheadline.weight(.semibold))
                        .buttonStyle(.action(.secondary))
                }
            }
            Text(trend.comparisonSentence).font(.footnote).foregroundStyle(Theme.secondary)
            if trend.includesEstimate {
                Text(verbatim: L10n.insights.ldIncludesEstimate).font(.footnote).foregroundStyle(Theme.secondary)
            }
            if trend.lateRated > 0 {
                Text(verbatim: L10n.srpe.lateCount(trend.lateRated)).font(.footnote).foregroundStyle(Theme.secondary)
            }
            Divider().overlay(Theme.divider)
            HStack(spacing: 0) {
                Text(L10n.load.hardDaysTitle).font(.subheadline.weight(.semibold))
                MetricInfoButton(explanation: MetricGuide.hardDays(limits: model.trainingMemory.limits))
                    .padding(.vertical, -12)
                Spacer()
            }
            ForEach(model.trainingMemory.ledgerLines(load: trend), id: \.self) { line in
                Text(line).font(.footnote)
            }
            Text(L10n.load.ledgerNote).font(.caption).foregroundStyle(Theme.secondary)
        }
    }

    @ViewBuilder
    private var nextMatchCard: some View {
        if let next = model.nextFixture {
            fixtureCard(next)
        } else {
            manualMatchCard
        }
    }

    private func fixtureCard(_ fixture: Fixture) -> some View {
        Card {
            NavigationLink(value: Route.fixtures) {
                VStack(alignment: .leading, spacing: 12) {
                    AdaptiveStack(verticalAlignment: .top, spacing: 12) {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Next match").font(.headline)
                                Spacer(minLength: 0)
                                Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary)
                                    .accessibilityHidden(true)
                            }
                            HStack(spacing: 8) {
                                Text(fixture.opponent).font(.title3.bold()).lineLimit(2)
                                SideBadge(isHome: fixture.isHome)
                            }
                            Text(FixtureRow.detail(fixture)).font(.footnote).foregroundStyle(Theme.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        MatchCountdownPitch(kickoff: fixture.kickoff(in: .current))
                    }
                    Text("The suggestion plans your week around your fixtures.").font(.footnote).foregroundStyle(Theme.secondary)
                }
            }
            .buttonStyle(.press)
            ImportantMatchToggle(day: fixture.kickoff(in: .current))
            SafetyCardLink(card: .collapse)
        }
    }

    private var manualMatchCard: some View {
        Card {
            TrailingRow {
                Text("Next match").font(.headline).accessibilityAddTraits(.isHeader)
            } trailing: {
                if let date = model.settings.nextMatchDate {
                    DatePicker("Next match", selection: Binding(get: { MatchSchedule.manualDate(date, calendar: .current) }, set: { model.setNextMatch($0) }),
                               in: Calendar.current.startOfDay(for: Date())..., displayedComponents: .date)
                        .labelsHidden()
                    Button {
                        model.setNextMatch(nil)
                    } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.secondary)
                    }
                    .accessibilityLabel("Clear next match")
                } else {
                    Button("Set date") {
                        model.setNextMatch(Calendar.current.date(byAdding: .day, value: 3, to: Date()))
                    }
                }
            }
            Text("The suggestion plans your week around it.").font(.footnote).foregroundStyle(Theme.secondary)
            if let date = model.settings.nextMatchDate {
                ImportantMatchToggle(day: MatchSchedule.manualDate(date, calendar: .current))
            }
            NavigationLink(value: Route.club) {
                Label("Load your club's fixtures", systemImage: "calendar.badge.plus")
                    .font(.subheadline.weight(.semibold))
            }
            SafetyCardLink(card: .collapse)
        }
    }
}

/// The part of the day Today is ordered for, next to the date.
struct DayPartChip: View {
    let part: DayPart

    var body: some View {
        Label {
            Text(part.title).foregroundStyle(Theme.text)
        } icon: {
            Image(systemName: part.symbol).foregroundStyle(part.tint)
        }
        .font(.footnote.weight(.semibold))
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Theme.card, in: Capsule())
        .overlay(Capsule().stroke(Theme.divider, lineWidth: 1))
    }
}

extension DayPart {
    var title: String {
        switch self {
        case .morning: String(localized: "Morning")
        case .day: String(localized: "During the day")
        case .evening: String(localized: "Evening")
        }
    }

    var symbol: String {
        switch self {
        case .morning: "sunrise.fill"
        case .day: "sun.max.fill"
        case .evening: "moon.stars.fill"
        }
    }

    var tint: Color {
        switch self {
        case .morning: Theme.heart
        case .day: Theme.accent
        case .evening: Theme.sleepCore
        }
    }
}

extension LoadTrend {
    /// The week against the usual one, on Today's load card and in the weekly review.
    var comparisonSentence: String {
        if let pause = pauseSentence() { return pause }
        guard let ratio else {
            return String(localized: "Your usual week appears after four weeks of sessions.")
        }
        if isWellAbove {
            return String(localized: "Well above your usual week (\(Int((ratio * 100).rounded())) %). A description of your training, not a warning.")
        }
        if isWellBelow {
            return String(localized: "Lighter than your usual week (\(Int((ratio * 100).rounded())) %).")
        }
        return String(localized: "Close to your usual week (\(Int((ratio * 100).rounded())) %).")
    }
}

struct ReadinessBadge: View {
    let level: ReadinessLevel
    /// The player marked today as ill: the badge says rest.
    var ill = false

    var body: some View {
        Label(title, systemImage: symbol)
            .font(.subheadline.weight(.bold))
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(background, in: Capsule())
            .foregroundStyle(level == .unknown ? Theme.text : Theme.onAccent)
    }

    private var title: String { Self.title(level, ill: ill) }

    static func title(_ level: ReadinessLevel, ill: Bool) -> String {
        if ill { return String(localized: "Rest today") }
        return switch level {
        case .green: String(localized: "Ready")
        case .orange: String(localized: "Go easier")
        case .red: String(localized: "Easy day")
        case .unknown: String(localized: "Learning")
        }
    }

    private var symbol: String {
        if ill { return "bed.double.fill" }
        return switch level {
        case .green: "checkmark"
        case .orange: "minus"
        case .red: "exclamationmark"
        case .unknown: "hourglass"
        }
    }

    private var background: Color {
        switch level {
        case .green: Theme.accentFill
        case .orange: Theme.warningFill
        case .red: Theme.heartFill
        case .unknown: Theme.raised
        }
    }
}

struct CheckInView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    /// Empty until answered: a preset would be saved as an answer.
    @State private var values = [Int?](repeating: nil, count: 5)
    @State private var alcohol: AlcoholAmount?
    @State private var lateCaffeine: Bool?
    @State private var outsideStress: Int?
    @State private var ill = false
    @State private var illness: IllnessLevel?
    @State private var evening = EveningAnswers()
    @State private var cycle = false
    @State private var painSheet: PainSheet?

    private let items: [(title: String, low: String, high: String)] = [
        (String(localized: "Fatigue"), String(localized: "Very tired"), String(localized: "Fresh")),
        (String(localized: "Sleep quality"), String(localized: "Poor"), String(localized: "Great")),
        (String(localized: "Muscle soreness"), String(localized: "Very sore"), String(localized: "None")),
        (String(localized: "Tension, nervousness"), String(localized: "Very stressed"), String(localized: "Relaxed")),
        (String(localized: "Mood"), String(localized: "Low"), String(localized: "Great")),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("How do you feel this morning?").foregroundStyle(Theme.secondary)
                    MetricInfoButton(explanation: MetricGuide.checkIn, label: "Why these five questions?")
                    ForEach(items.indices, id: \.self) { index in
                        CheckInFaces(title: items[index].title, low: items[index].low, high: items[index].high, value: $values[index])
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Toggle("I feel ill", isOn: $ill)
                            .font(.headline)
                            .tint(Theme.accent)
                        Text("Cold, fever or an upset stomach. Today stays out of your usual values and readiness says rest.")
                            .font(.caption)
                            .foregroundStyle(Theme.secondary)
                        if ill { IllnessLevelPicker(level: $illness).padding(.top, 6) }
                    }
                    if model.settings.eveningMarks || model.settings.cycleMark {
                        EveningContextSection(evening: $evening, cycle: $cycle).id("evening")
                    }
                    if model.settings.habitQuestions {
                        Divider().overlay(Theme.divider)
                        HabitQuestions(alcohol: $alcohol, lateCaffeine: $lateCaffeine, outsideStress: $outsideStress,
                                       caffeineCutoff: model.caffeineCutoffText)
                    }
                    Divider().overlay(Theme.divider)
                    PainCheckInSection { painSheet = $0 }
                }
                .padding(20)
            }
            .modifier(DemoScrollTo(id: model.demoScreen == "evening" ? "evening" : nil))
            .background(Theme.background)
            .sheet(item: $painSheet) { PainFlowSheet(start: $0) }
            .sensoryFeedback(.selection, trigger: values)
            .navigationTitle("Check-in")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .saveBar(String(localized: "Save"), reason: values.contains(nil) ? FeedbackStrings.current.needsAnswers : nil,
                     save: { if let entry = entryToSave() { model.saveCheckIn(entry) } }, finish: { dismiss() })
            .onAppear {
                if let entry = model.todayCheckIn {
                    values = [entry.fatigue, entry.sleepQuality, entry.soreness, entry.stress, entry.mood]
                    alcohol = entry.alcohol
                    lateCaffeine = entry.lateCaffeine
                    outsideStress = entry.outsideStress
                    ill = entry.ill ?? false
                    illness = entry.illness
                    evening = EveningAnswers(coldWater: entry.coldWater, sauna: entry.sauna)
                    cycle = entry.cycleAffects == true
                }
            }
        }
    }

    private func entryToSave() -> WellnessEntry? {
        let values = self.values.compactMap { $0 }
        guard values.count == items.count else { return nil }
        var entry = WellnessEntry(
            day: Calendar.current.startOfDay(for: Date()),
            fatigue: values[0], sleepQuality: values[1], soreness: values[2], stress: values[3], mood: values[4],
            alcohol: alcohol, lateCaffeine: lateCaffeine, outsideStress: outsideStress, ill: ill ? true : nil,
            illness: ill ? illness : nil
        )
        entry.coldWater = evening.coldWater
        entry.sauna = evening.sauna
        entry.cycleAffects = cycle ? true : nil
        return entry
    }
}
