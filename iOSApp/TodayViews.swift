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
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: 10) {
                                dateLine
                                DayPartChip(part: part)
                            }
                            VStack(alignment: .leading, spacing: 6) {
                                dateLine
                                DayPartChip(part: part)
                            }
                        }
                        .id("todayTop")
                        let order = TodayLayout.order(part, painLogged: !model.painAssessments.isEmpty || !model.stalePainEntries.isEmpty)
                        if sizeClass == .regular {
                            AdaptiveColumns {
                                cards(order.filter(TodayLayout.isLeading))
                            } trailing: {
                                cards(order.filter { !TodayLayout.isLeading($0) })
                            }
                        } else {
                            cards(order)
                        }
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
                .navigationTitle("Today")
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
                .sheet(item: $model.shownExplanation) { explanation in
                    NavigationStack {
                        MetricInfoView(explanation: explanation)
                            .toolbar {
                                ToolbarItem(placement: .confirmationAction) {
                                    Button("Done") { model.shownExplanation = nil }
                                }
                            }
                    }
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
    }

    private var dateLine: some View {
        Text(model.shownDay.formatted(.dateTime.weekday(.wide).day().month(.wide)))
            .font(.subheadline)
            .foregroundStyle(Theme.secondary)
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
        case .checkIn: checkInCard
        case .readiness: readinessCard.id("readinessCard")
        case .advice: MatchDayAbove { adviceCard }
        case .planToday: PlanTodayCard()
        case .teamWeek: TeamWeekCard()
        case .scheduleSuggestion: ScheduleSuggestionCard()
        case .addTraining: AddTrainingCard()
        case .afterTraining: TodayAfterTrainingCard()
        case .weekReview: WeekReviewCard()
        case .nextMatch: nextMatchCard
        case .load: loadCard
        case .body: TodayBodyNote()
        case .bedtime:
            if let plan = model.bedtimePlan {
                BedtimeCard(plan: plan)
            }
        }
    }

    private var adviceCard: some View {
        let advice = model.advice
        return Card {
            HStack {
                Text("SUGGESTED TODAY").font(.caption.weight(.bold)).kerning(0.8).foregroundStyle(Theme.secondary)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                MetricInfoButton(explanation: MetricGuide.dayAdvice(limits: model.trainingMemory.limits))
                    .padding(.vertical, -12)
            }
            Text(advice.type.title).font(.title.bold())
            Text(advice.type.detail).font(.subheadline).foregroundStyle(Theme.secondary)
            VStack(alignment: .leading, spacing: 6) {
                ForEach(advice.reasons, id: \.self) { reason in
                    Label(reason, systemImage: "arrow.turn.down.right")
                        .font(.subheadline)
                }
            }
            if let target = model.loadTarget(for: advice) {
                Divider().overlay(Theme.divider)
                TargetLoadRow(target: target, outcome: model.loadOutcome(target))
            }
            // An emergency or a knock to the head in the pain log, or a day marked ill ("rest today"): no training
            // suggestion of any kind, the warm-up included.
            if !model.painBlocksSuggestions && !model.readiness.ill {
                Divider().overlay(Theme.divider)
                Button {
                    model.showWarmUp = true
                } label: {
                    AdaptiveStack {
                        Label("FIFA 11+ warm-up", systemImage: "figure.cooldown")
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text("\(model.warmUpsThisWeek) of \(FIFA11Plus.sessionsPerWeek) this week")
                            .foregroundStyle(Theme.secondary)
                    }
                    .font(.subheadline.weight(.semibold))
                }
                TeamWarmUpRow()
            }
            Text("A suggestion, not a rule: you know your body best.")
                .font(.caption)
                .foregroundStyle(Theme.secondary)
        }
    }

    private var readinessCard: some View {
        let readiness = model.readiness
        return Card {
            TrailingRow {
                Text(L10n.score.name).font(.headline).accessibilityAddTraits(.isHeader)
                MetricInfoButton(explanation: MetricGuide.readiness)
                    .padding(.vertical, -12)
            } trailing: {
                ReadinessBadge(level: readiness.level, ill: readiness.ill)
            }
            ReadinessScoreSection(report: model.readinessScoreReport(for: readiness), readiness: readiness)
            Divider().overlay(Theme.divider)
            ForEach(readiness.components) { component in
                HStack(alignment: .top, spacing: 10) {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: icon(component))
                            .foregroundStyle(color(component))
                            .frame(width: 20)
                            .accessibilityLabel(statusLabel(component))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(component.title).font(.subheadline.weight(.semibold))
                            Text(component.detail).font(.footnote).foregroundStyle(Theme.secondary)
                            if !component.affected, let hint = model.personalHint(component: component.id) {
                                Text(hint).font(.footnote.weight(.semibold)).foregroundStyle(Theme.heartZones[3])
                            }
                        }
                    }
                    .accessibilityElement(children: .combine)
                    Spacer(minLength: 0)
                    if let info = MetricGuide.explanation(forComponent: component.id) {
                        MetricInfoButton(explanation: info)
                            .padding(.vertical, -10)
                    }
                }
            }
            ForEach(Array(readiness.notes.enumerated()), id: \.offset) { index, note in
                Text(note)
                    .font(index == 0 && readiness.ill ? Font.footnote.weight(.semibold) : Font.footnote)
                    .foregroundStyle(index == 0 && readiness.ill ? Theme.text : Theme.secondary)
            }
            Text("Each sign is compared with your own usual values. Two or more off means take it easy.")
                .font(.caption)
                .foregroundStyle(Theme.secondary)
            Button {
                model.showHRV = true
            } label: {
                Label("Measure morning HRV with a chest strap", systemImage: "waveform.path.ecg")
                    .font(.subheadline.weight(.semibold))
            }
        }
    }

    private var checkInCard: some View {
        Card {
            TrailingRow {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 0) {
                        Text("Morning check-in").font(.headline).accessibilityAddTraits(.isHeader)
                        MetricInfoButton(explanation: MetricGuide.checkIn)
                            .padding(.vertical, -12)
                    }
                    Text(model.todayCheckIn.map { String(localized: "Today \($0.total)/25") } ?? String(localized: "Five quick questions, ten seconds."))
                        .font(.footnote).foregroundStyle(Theme.secondary)
                }
            } trailing: {
                Button {
                    model.showCheckIn = true
                } label: {
                    (model.todayCheckIn == nil ? Text("Start") : Text("Edit"))
                        .font(.subheadline.weight(.bold))
                        .padding(.horizontal, 16)
                        .frame(minHeight: 40)
                        .background(Theme.accentFill, in: Capsule())
                        .foregroundStyle(Theme.onAccent)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(model.todayCheckIn == nil ? Text("Start the morning check-in") : Text("Edit the morning check-in"))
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
                    TrailingRow {
                        Text("Next match").font(.headline)
                    } trailing: {
                        Text(fixture.kickoff(in: .current).formatted(.relative(presentation: .named)))
                            .font(.footnote)
                            .foregroundStyle(Theme.secondary)
                        Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary)
                            .accessibilityHidden(true)
                    }
                    HStack(spacing: 8) {
                        Text(fixture.opponent).font(.title3.bold()).lineLimit(2)
                        SideBadge(isHome: fixture.isHome)
                    }
                    Text(FixtureRow.detail(fixture)).font(.footnote).foregroundStyle(Theme.secondary)
                    Text("The suggestion plans your week around your fixtures.").font(.footnote).foregroundStyle(Theme.secondary)
                }
            }
            .buttonStyle(.plain)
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

    private func icon(_ component: ReadinessComponent) -> String {
        component.affected ? "circle.dashed" : icon(component.status)
    }

    private func color(_ component: ReadinessComponent) -> Color {
        component.affected ? Theme.secondary : color(component.status)
    }

    private func statusLabel(_ component: ReadinessComponent) -> Text {
        component.affected ? Text(verbatim: EveningStrings.current.affectedTag) : Text(statusName(component.status))
    }

    private func icon(_ status: ComponentStatus) -> String {
        switch status {
        case .normal: "checkmark.circle.fill"
        case .expected: "checkmark.circle"
        case .deviation: "exclamationmark.triangle.fill"
        case .insufficientData: "hourglass"
        }
    }

    private func statusName(_ status: ComponentStatus) -> LocalizedStringKey {
        switch status {
        case .normal: "Usual"
        case .expected: "Expected"
        case .deviation: "Off your usual"
        case .insufficientData: "Still learning"
        }
    }

    private func color(_ status: ComponentStatus) -> Color {
        switch status {
        case .normal: Theme.accent
        case .expected: Theme.secondary
        case .deviation: Theme.heartZones[3]
        case .insufficientData: Theme.secondary
        }
    }
}

/// The part of the day Today is ordered for, next to the date.
struct DayPartChip: View {
    let part: DayPart

    var body: some View {
        Label(part.title, systemImage: part.symbol)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(part.tint)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(part.tint.opacity(0.16), in: Capsule())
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
    @State private var values: [Int] = [3, 3, 3, 3, 3]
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
                    Text("How do you feel this morning? 5 is the best.").foregroundStyle(Theme.secondary)
                    MetricInfoButton(explanation: MetricGuide.checkIn, label: "Why these five questions?")
                    ForEach(items.indices, id: \.self) { index in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(items[index].title).font(.headline)
                            HStack(spacing: 6) {
                                ForEach(1...5, id: \.self) { value in
                                    Button {
                                        values[index] = value
                                    } label: {
                                        Text("\(value)")
                                            .font(.headline)
                                            .frame(maxWidth: .infinity, minHeight: 44)
                                            .background(values[index] == value ? Theme.accentFill : Theme.surface,
                                                        in: RoundedRectangle(cornerRadius: 12))
                                            .foregroundStyle(values[index] == value ? Theme.onAccent : Theme.text)
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("\(items[index].title) \(value)")
                                    .accessibilityAddTraits(values[index] == value ? .isSelected : [])
                                }
                            }
                            HStack {
                                Text(items[index].low)
                                Spacer()
                                Text(items[index].high)
                            }
                            .font(.caption)
                            .foregroundStyle(Theme.secondary)
                        }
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
            .navigationTitle("Check-in")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        model.saveCheckIn(entryToSave())
                        dismiss()
                    }
                    .bold()
                }
            }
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

    private func entryToSave() -> WellnessEntry {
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
