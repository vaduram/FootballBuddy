import AppCore
import Charts
import SwiftUI

/// The Form tab: the season, load, recovery, records and badges. Tests moved to Training and the weekly review to Sessions.
struct TrendsView: View {
    @Environment(AppModel.self) private var model
    @State private var weeks = 12

    var body: some View {
        @Bindable var model = model
        NavigationStack(path: $model.formPath) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    AdaptiveColumns {
                        SeasonCompactCard()
                        TrainingStatusCard(status: model.trainingStatus, weeks: model.weekly(weeks: 8) { $0.load }, usual: model.loadTrend.usual)
                        recordsLink
                        recoveryLink
                        TrendsLink(route: .watchNumbers, symbol: "applewatch", title: LocalizedStringKey(WatchNumberStrings.current.title),
                                   subtitle: WatchNumberStrings.current.subtitle)
                        if model.settings.body.enabled {
                            TrendsLink(route: .body, symbol: "scalemass", title: "Body", subtitle: model.bodyTrendsSubtitle)
                        }
                        TrendsLink(route: .achievements, symbol: "rosette", title: "Achievements", subtitle: achievementsSubtitle)
                        if model.settings.habitQuestions || model.habitMornings > 0 {
                            TrendsLink(route: .habits, symbol: "list.bullet.clipboard", title: "Habits in your data",
                                       subtitle: String(localized: "Mornings with answers in 90 days: \(model.habitMornings)"))
                        }
                        loadCard
                    } trailing: {
                        fitnessCard
                        topSpeedCard
                        matchDistanceCard
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
                // The cards read the clock themselves; a new day gives them new identities, as on Today.
                .id(model.shownDay)
            }
            .background(Theme.background)
            .modifier(DemoScrollTo(id: model.demoScreen == "trendsweek" ? "weeklyLoad" : nil))
            .navigationTitle("Form")
            .navigationDestination(for: Route.self) { RouteView(route: $0) }
        }
        .zoomStack()
    }

    @ViewBuilder private var recordsLink: some View {
        if model.records.isEmpty {
            TrendsLink(route: .records, symbol: "trophy", title: "Personal records", subtitle: nil)
        } else {
            RecordsTilesLink(records: model.records)
        }
    }

    @ViewBuilder private var recoveryLink: some View {
        if let sleep = model.recoverySeries("sleep"), let heart = model.recoverySeries("restingHR"), !sleep.points.isEmpty, !heart.points.isEmpty {
            RecoveryTrendsLink(sleep: sleep, heart: heart, subtitle: recoverySubtitle)
        } else {
            TrendsLink(route: .recovery, symbol: "bed.double", title: "Recovery", subtitle: recoverySubtitle)
        }
    }

    /// "Earned: 32 · 1 of 3 done" (this month's challenges).
    private var achievementsSubtitle: String? {
        guard let report = model.achievementReport else { return nil }
        let s = L10n.motivation
        let month = report.challenges
        let earned = s.earnedTotal(report.earned)
        return month.challenges.isEmpty ? earned : "\(earned) · \(s.monthResult(month.completed, month.challenges.count))"
    }

    private var recoverySubtitle: String {
        let off = model.recoveryTrends.reduce(0) { $0 + $1.deviations }
        return off == 0
            ? String(localized: "Check-in, sleep, resting heart rate, HRV · 4 weeks")
            : String(localized: "\(off) signs off your usual in 4 weeks")
    }

    /// The picker's tag for "Season": the weeks since the season began (`Trends.seasonWeeks`).
    private static let season = 0

    private var loadCard: some View {
        let data = model.weekly(weeks: weeks == Self.season ? Trends.seasonWeeks(now: Date()) : weeks) { $0.load }
        return Card {
            CardHeader(title: "Weekly load").id("weeklyLoad")
            Picker("Time range", selection: $weeks) {
                Text("4 weeks").tag(4)
                Text("12 weeks").tag(12)
                Text("Season").tag(Self.season)
            }
            .pickerStyle(.segmented)
            WeeklyLoadChart(weeks: data, demoWeek: model.demoScreen == "trendsweek" ? data.dropLast(3).last?.start : nil)
            HStack(spacing: 0) {
                Text(model.trainingMemory.ledgerLines().first ?? "").font(.subheadline.weight(.semibold))
                MetricInfoButton(explanation: MetricGuide.hardDays(limits: model.trainingMemory.limits))
                    .padding(.vertical, -12)
                Spacer()
            }
            Text(L10n.load.ledgerNote).font(.caption).foregroundStyle(Theme.secondary)
        }
    }

    /// Heart rate at the player's reference speed from steady runs (warm-up jogs, running drills).
    private var fitnessCard: some View {
        let s = L10n.fitness
        let trend = model.trainingStatus.heartRateAtSpeed
        return Card {
            HStack {
                Text(verbatim: trend.map { s.heartRateAt(FitnessStrings.kmh($0.referenceKmh)) } ?? s.steadyTitle).font(.headline)
                Text("BETA").font(.caption2.bold()).padding(.horizontal, 6).padding(.vertical, 2)
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(Theme.divider))
                    .foregroundStyle(Theme.secondary)
                Spacer()
            }
            Text(verbatim: s.steadyExplain)
                .font(.footnote)
                .foregroundStyle(Theme.secondary)
            if let trend, let text = s.steadyTrendText(trend, language: .current) {
                Text(verbatim: text).font(.subheadline)
            } else {
                Text(verbatim: s.steadyNeedsMore).font(.subheadline).foregroundStyle(Theme.secondary)
            }
            if let trend, trend.points.count >= 2 {
                Chart {
                    if let band = trend.usualBand, let first = trend.points.first?.date, let last = trend.points.last?.date {
                        RectangleMark(xStart: .value("From", first), xEnd: .value("To", last),
                                      yStart: .value("Low", band.lowerBound), yEnd: .value("High", band.upperBound))
                            .foregroundStyle(Theme.secondary.opacity(0.18))
                            .accessibilityHidden(true)
                    }
                    ForEach(Array(trend.points.enumerated()), id: \.offset) { _, point in
                        PointMark(x: .value("Date", point.date), y: .value("bpm", point.bpm))
                            .foregroundStyle(Theme.heart)
                            .accessibilityLabel(Text(verbatim: Fmt.day(point.date)))
                            .accessibilityValue(Text(verbatim: Spoken.bpm(point.bpm)))
                    }
                }
                .chartYScale(domain: .automatic(includesZero: false))
                .frame(height: 130)
                if let band = trend.usualBand {
                    Text(verbatim: ReminderPlanStrings.current.usualBand(Int(band.lowerBound.rounded()), Int(band.upperBound.rounded())))
                        .font(.caption).foregroundStyle(Theme.secondary)
                }
            }
            if trend?.source == .watch {
                Text(verbatim: s.steadyWatchSensor).font(.caption).foregroundStyle(Theme.secondary)
            }
        }
    }

    /// Sessions without GPS have no top speed and stay off the line; the record line is the personal
    /// record, the number the Personal records link above shows.
    private var topSpeedCard: some View {
        let recent = Array(model.summaries.filter { $0.robustTopSpeed > 0 }.prefix(12).reversed())
        let best = model.records.first { $0.id == "topSpeed" }?.value
        return Card {
            CardHeader(title: "Top speed per session", trailing: "km/h", spokenTrailing: Spoken.kmhUnit)
            if recent.isEmpty {
                Text("No sessions yet.").foregroundStyle(Theme.secondary)
            } else {
                TopSpeedChart(sessions: recent, best: best)
            }
        }
    }

    private var matchDistanceCard: some View {
        let matches = SeasonCalculator.recentDistanceMatches(model.summaries)
        let average = matches.isEmpty ? 0 : matches.reduce(0) { $0 + $1.meters } / Double(matches.count) / 1000
        return Card {
            CardHeader(title: "Distance per match", trailing: matches.isEmpty ? nil : "avg \(Fmt.number(average, digits: 2)) km",
                       spokenTrailing: String(localized: "average \(Spoken.measurement(average, UnitLength.kilometers, digits: 2))"))
            if matches.isEmpty {
                Text("No matches yet.").foregroundStyle(Theme.secondary)
            } else {
                MatchDistanceChart(matches: matches)
            }
        }
    }
}

struct TrendsLink: View {
    let route: Route
    let symbol: String
    let title: LocalizedStringKey
    let subtitle: String?
    var spark: [Double] = []
    var sparkTint: Color = Theme.accent
    var symbolTint: Color = Theme.accent

    var body: some View {
        NavigationLink(value: route) {
            LinkRowLabel(symbol: symbol, title: title, subtitle: subtitle, spark: spark, sparkTint: sparkTint,
                         symbolTint: symbolTint).zoomSource(route)
        }
        .buttonStyle(.press)
    }
}

/// The look of `TrendsLink`, also for a button that opens a screen another way (a sheet's choice, the split view's list).
struct LinkRowLabel: View {
    let symbol: String
    let title: LocalizedStringKey
    let subtitle: String?
    var spark: [Double] = []
    var sparkTint: Color = Theme.accent
    var symbolTint: Color = Theme.accent

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol).foregroundStyle(symbolTint).frame(width: 24)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                if let subtitle {
                    Text(subtitle).font(.footnote).foregroundStyle(Theme.secondary)
                }
            }
            Spacer()
            if spark.count >= 2 {
                Sparkline(values: spark, tint: sparkTint).frame(width: 56, height: 28)
            }
            Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(Theme.secondary)
                .accessibilityHidden(true)
        }
        .padding(16)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.row))
    }
}

/// One area at a time: matches, training, runs, gym or sleep (`RecordBook`).
struct RecordsView: View {
    @Environment(AppModel.self) private var model
    @State private var picked: RecordArea?
    /// The nights of the last year, read from Health for this screen only; the model keeps about three months.
    @State private var yearNights: [SleepNight]?

    var body: some View {
        let groups = RecordBook.groups(summaries: model.summaries, runs: model.guidedRuns.runs, gym: model.gymLog,
                                       nights: yearNights ?? model.sleepNights)
        let area = picked ?? groups.first { !$0.records.isEmpty }?.area ?? .match
        let records = groups.first { $0.area == area }?.records ?? []
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(RecordArea.allCases) { option in
                                RecordAreaChip(area: option, selected: option == area) {
                                    picked = option
                                    withAnimation { proxy.scrollTo(option, anchor: .center) }
                                }
                                .id(option)
                                .accessibilityIdentifier("records.area.\(option.rawValue)")
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                    Group {
                        if records.isEmpty {
                            Card { Text(verbatim: RecordStrings.current.empty(area)).foregroundStyle(Theme.secondary) }
                        } else {
                            let half = (records.count + 1) / 2
                            AdaptiveColumns(spacing: 8) {
                                ForEach(records.prefix(half)) { row($0, area) }
                            } trailing: {
                                ForEach(records.dropFirst(half)) { row($0, area) }
                            }
                            if area == .sleep {
                                Text(verbatim: RecordStrings.current.sleepNote)
                                    .font(.footnote).foregroundStyle(Theme.secondary).fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                }
                .padding(.bottom, 24)
            }
            .onAppear {
                guard picked == nil, let demo = model.demoRecordArea else { return }
                picked = demo
                proxy.scrollTo(demo, anchor: .center)
            }
        }
        .background(Theme.background)
        .navigationTitle("Personal records")
        .toolbar {
            if area != .sleep {
                InfoTextButton(title: String(localized: "Personal records"), lines: [note(area)])
            }
        }
        .sensoryFeedback(.selection, trigger: picked)
        .task { yearNights = await model.sleepNightsOfYear() }
    }

    private func note(_ area: RecordArea) -> String {
        switch area {
        case .match, .training, .run:
            String(localized: "Records use every recorded session. GPS glitches can inflate a top speed; delete the session if one looks wrong.")
        case .gym: RecordStrings.current.gymNote
        case .sleep: RecordStrings.current.sleepNote
        }
    }

    @ViewBuilder private func row(_ record: PersonalRecord, _ area: RecordArea) -> some View {
        if let exercise = record.exercise {
            NavigationLink(value: Route.gymExercise(exercise)) { RecordRow(record: record, area: area) }.buttonStyle(.press)
        } else if let session = record.sessionID {
            NavigationLink(value: Route.summary(session)) { RecordRow(record: record, area: area) }.buttonStyle(.press)
        } else {
            RecordRow(record: record, area: area)
        }
    }
}

extension RecordArea {
    var symbol: String {
        switch self {
        case .match: "soccerball"
        case .training: "figure.indoor.soccer"
        case .run: "figure.run"
        case .gym: "dumbbell.fill"
        case .sleep: "bed.double.fill"
        }
    }

    var tint: Color {
        switch self {
        case .match: Theme.activity(.match)
        case .training: Theme.activity(.training)
        case .run: Theme.activity(.run)
        case .gym: Theme.activity(.gym)
        case .sleep: Theme.sleepCore
        }
    }
}

private struct RecordAreaChip: View {
    let area: RecordArea
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label { Text(verbatim: RecordStrings.current.areaTitle(area)) } icon: { Image(systemName: area.symbol) }
                .font(.subheadline.weight(.semibold))
                .fixedSize()
                .padding(.horizontal, 14)
                .frame(minHeight: 40)
                .background(selected ? Theme.text : Theme.surface, in: Capsule())
                .foregroundStyle(selected ? Theme.background : Theme.text)
        }
        .buttonStyle(.press)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

private struct RecordRow: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let record: PersonalRecord
    let area: RecordArea

    /// A record of the last two weeks is marked; the length is a design choice.
    private var isNew: Bool {
        record.steps.count > 1 && record.date > Date().addingTimeInterval(-14 * 86_400)
    }

    private var hasStairs: Bool { record.steps.count >= RecordBook.minimumSteps }

    private func shown(_ value: Double, _ text: String?) -> String {
        text ?? [Fmt.number(value, digits: record.digits), Fmt.unit(record.unit)].filter { !$0.isEmpty }.joined(separator: " ")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if hasStairs {
                TrailingRow(alignment: .top) { values } trailing: { badges }
                RecordStairs(values: record.steps.map(\.value), first: record.steps.first.map { shown($0.value, $0.text) } ?? "",
                             spoken: spokenSteps)
                footer
            } else {
                AdaptiveStack {
                    values.frame(maxWidth: .infinity, alignment: .leading)
                    aside
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.row))
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var values: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(verbatim: record.title).font(.subheadline).foregroundStyle(Theme.secondary)
            Group {
                if let text = record.text {
                    Text(verbatim: text).font(.title2.bold()).monospacedDigit()
                } else {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(verbatim: Fmt.number(record.value, digits: record.digits)).font(.title2.bold()).monospacedDigit()
                        Text(verbatim: Fmt.unit(record.unit)).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.secondary)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(verbatim: Spoken.value(record.value, unit: record.unit, digits: record.digits)))
                }
            }
            if !hasStairs, let previous = record.previous {
                Text(verbatim: RecordStrings.current.before(shown(previous.value, previous.text), Fmt.day(previous.date)))
                    .font(.caption).foregroundStyle(Theme.secondary)
            }
        }
    }

    private var newBadge: some View {
        Text(verbatim: RecordStrings.current.new).font(.caption2.bold())
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(area.tint.opacity(0.2), in: Capsule())
            .foregroundStyle(Theme.text)
    }

    /// Without the staircase: "New", the day and the detail beside the value.
    private var aside: some View {
        VStack(alignment: typeSize.isAccessibilitySize ? .leading : .trailing, spacing: 3) {
            if isNew { newBadge }
            Text(verbatim: Fmt.day(record.date))
            if !record.detail.isEmpty {
                Text(verbatim: record.detail).multilineTextAlignment(typeSize.isAccessibilitySize ? .leading : .trailing)
            }
        }
        .font(.footnote)
        .foregroundStyle(Theme.secondary)
    }

    /// The difference to the step before, in gold like the last step.
    private var badges: some View {
        VStack(alignment: typeSize.isAccessibilitySize ? .leading : .trailing, spacing: 4) {
            if let gain {
                Text(verbatim: gain).font(.footnote.bold()).monospacedDigit()
                    .padding(.horizontal, 10).padding(.vertical, 3)
                    .background(RecordStairs.goldFill, in: Capsule())
                    .foregroundStyle(Theme.onAccent)
            }
            if isNew { newBadge }
        }
    }

    private var footer: some View {
        Text(verbatim: [Fmt.day(record.date), record.detail].filter { !$0.isEmpty }.joined(separator: ", "))
            .font(.footnote)
            .foregroundStyle(Theme.secondary)
    }

    /// Between the two values as they are written, so the pill adds up with the steps.
    private var gain: String? {
        if record.text != nil { return record.gain }
        guard record.steps.count > 1 else { return nil }
        let scale = pow(10, Double(record.digits))
        let now = (record.value * scale).rounded(), before = (record.steps[record.steps.count - 2].value * scale).rounded()
        return "+" + Fmt.number((now - before) / scale, digits: record.digits)
    }

    private var spokenSteps: String {
        let steps = record.steps.map { "\(shown($0.value, $0.text)), \(Fmt.day($0.date))" }
        return "\(RecordStrings.current.grew): " + steps.joined(separator: "; ")
    }
}

/// The record's earlier values as rising steps, the last one gold and thicker.
private struct RecordStairs: View {
    static let goldFill = Color(hex: 0xF2C94C)
    private static let gold = Color(hex: 0xD9A514)

    let values: [Double]
    let first: String
    let spoken: String
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            if typeSize.isAccessibilitySize { label }
            GeometryReader { proxy in
                let points = levels(proxy.size)
                let width = proxy.size.width / CGFloat(max(1, values.count))
                ZStack(alignment: .topLeading) {
                    Path { path in
                        for (index, y) in points.dropLast().enumerated() {
                            let point = CGPoint(x: CGFloat(index) * width, y: y)
                            if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
                            path.addLine(to: CGPoint(x: point.x + width, y: y))
                        }
                        if let y = points.last {
                            path.addLine(to: CGPoint(x: CGFloat(points.count - 1) * width, y: y))
                        }
                    }
                    .stroke(Theme.accent, style: StrokeStyle(lineWidth: 4, lineJoin: .round))
                    Path { path in
                        guard let y = points.last else { return }
                        path.move(to: CGPoint(x: proxy.size.width - width, y: y))
                        path.addLine(to: CGPoint(x: proxy.size.width - 3, y: y))
                    }
                    .stroke(Self.gold, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    if !typeSize.isAccessibilitySize, let start = points.first {
                        label.offset(y: max(0, start - 22))
                    }
                }
            }
            .frame(height: 64)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: spoken))
    }

    private var label: some View {
        Text(verbatim: first).font(.caption).monospacedDigit().foregroundStyle(Theme.secondary)
    }

    /// One height per step: the first at the bottom, the record at the top, the rest by their value.
    private func levels(_ size: CGSize) -> [CGFloat] {
        guard let low = values.first, let high = values.last else { return [] }
        let top: CGFloat = 5, bottom = size.height - 5
        return values.map { high > low ? bottom - (bottom - top) * CGFloat(($0 - low) / (high - low)) : top }
    }
}
