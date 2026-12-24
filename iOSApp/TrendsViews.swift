import AppCore
import Charts
import SwiftUI

/// The Form tab: the season, load, recovery, records and badges. Tests moved to Training and the weekly review to Sessions.
struct TrendsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.calendar) private var calendar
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
        // The chart prints these values in its legend as they are.
        let training = String(localized: "Training"), match = String(localized: "Match")
        let weekCalendar = Trends.chartCalendar(device: calendar)
        return Card {
            CardHeader(title: "Weekly load")
            Picker("Time range", selection: $weeks) {
                Text("4 weeks").tag(4)
                Text("12 weeks").tag(12)
                Text("Season").tag(Self.season)
            }
            .pickerStyle(.segmented)
            Text("Effort × minutes, summed per week").font(.footnote).foregroundStyle(Theme.secondary)
            Chart {
                ForEach(data, id: \.start) { week in
                    let weekName = String(localized: "Week of \(week.start.formatted(.dateTime.day().month(.wide)))")
                    BarMark(x: .value("Week", week.start, unit: .weekOfYear, calendar: weekCalendar), y: .value("Load", week.training))
                        .foregroundStyle(by: .value("Kind", training))
                        .accessibilityLabel(Text(verbatim: weekName))
                        .accessibilityValue(Text("Training \(Int(week.training.rounded()))"))
                    BarMark(x: .value("Week", week.start, unit: .weekOfYear, calendar: weekCalendar), y: .value("Load", week.match))
                        .foregroundStyle(by: .value("Kind", match))
                        .accessibilityLabel(Text(verbatim: weekName))
                        .accessibilityValue(Text("Match \(Int(week.match.rounded()))"))
                }
            }
            .chartForegroundStyleScale([training: Theme.seriesA, match: Theme.seriesB])
            .chartLegend(position: .top, alignment: .leading)
            .environment(\.calendar, weekCalendar)
            .frame(height: 160)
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
                Chart {
                    ForEach(Array(recent.enumerated()), id: \.offset) { index, summary in
                        LineMark(x: .value("Session", index), y: .value("km/h", summary.robustTopSpeed * 3.6))
                            .foregroundStyle(Theme.speedZones[3])
                            .accessibilityHidden(true)
                        PointMark(x: .value("Session", index), y: .value("km/h", summary.robustTopSpeed * 3.6))
                            .foregroundStyle(Theme.speedZones[3])
                            .accessibilityLabel(Text(verbatim: "\(Fmt.day(summary.startDate)), \(summary.name)"))
                            .accessibilityValue(Text(verbatim: Spoken.kmh(summary.robustTopSpeed)))
                    }
                    if let best {
                        RuleMark(y: .value("Record", best))
                            .foregroundStyle(Theme.divider)
                            .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                            .accessibilityLabel(Text("Record"))
                            .accessibilityValue(Text(verbatim: Spoken.measurement(best, UnitSpeed.kilometersPerHour, digits: 1)))
                            .annotation(position: .top, alignment: .trailing) {
                                Text("Record \(Fmt.number(best, digits: 1))").font(.caption).foregroundStyle(Theme.secondary)
                            }
                    }
                }
                .chartXAxis(.hidden)
                .chartYScale(domain: .automatic(includesZero: false))
                .frame(height: 150)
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
                Chart {
                    ForEach(Array(matches.enumerated()), id: \.offset) { index, summary in
                        BarMark(x: .value("Match", index), y: .value("km", summary.meters / 1000))
                            .foregroundStyle(index == matches.count - 1 ? Theme.speedZones[4] : Theme.speedZones[1])
                            .cornerRadius(3)
                            .accessibilityLabel(Text(verbatim: "\(Fmt.day(summary.startDate)), \(summary.name)"))
                            .accessibilityValue(Text(verbatim: Spoken.km(summary.meters)))
                    }
                }
                .chartXAxis {
                    AxisMarks(values: Array(matches.indices)) { value in
                        AxisValueLabel {
                            if let index = value.as(Int.self), matches.indices.contains(index) {
                                Text(Fmt.day(matches[index].startDate))
                            }
                        }
                    }
                }
                .frame(height: 140)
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

    var body: some View {
        NavigationLink(value: route) {
            LinkRowLabel(symbol: symbol, title: title, subtitle: subtitle, spark: spark, sparkTint: sparkTint).zoomSource(route)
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

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol).foregroundStyle(Theme.accent).frame(width: 24)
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
                            note(area).font(.footnote).foregroundStyle(Theme.secondary).fixedSize(horizontal: false, vertical: true)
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
        .sensoryFeedback(.selection, trigger: picked)
        .task { yearNights = await model.sleepNightsOfYear() }
    }

    private func note(_ area: RecordArea) -> Text {
        switch area {
        case .match, .training, .run:
            Text("Records use every recorded session. GPS glitches can inflate a top speed; delete the session if one looks wrong.")
        case .gym: Text(verbatim: RecordStrings.current.gymNote)
        case .sleep: Text(verbatim: RecordStrings.current.sleepNote)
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
        case .match: Theme.accent
        case .training: Theme.seriesB
        case .run: Theme.seriesA
        case .gym: Theme.heart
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
        record.previous != nil && record.date > Date().addingTimeInterval(-14 * 86_400)
    }

    private func shown(_ value: Double, _ text: String?) -> String {
        text ?? [Fmt.number(value, digits: record.digits), Fmt.unit(record.unit)].filter { !$0.isEmpty }.joined(separator: " ")
    }

    var body: some View {
        AdaptiveStack {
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
                if let previous = record.previous {
                    Text(verbatim: RecordStrings.current.before(shown(previous.value, previous.text), Fmt.day(previous.date)))
                        .font(.caption).foregroundStyle(Theme.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            VStack(alignment: typeSize.isAccessibilitySize ? .leading : .trailing, spacing: 3) {
                if isNew {
                    Text(verbatim: RecordStrings.current.new).font(.caption2.bold())
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(area.tint.opacity(0.2), in: Capsule())
                        .foregroundStyle(Theme.text)
                }
                Text(verbatim: Fmt.day(record.date))
                if !record.detail.isEmpty {
                    Text(verbatim: record.detail).multilineTextAlignment(typeSize.isAccessibilitySize ? .leading : .trailing)
                }
            }
            .font(.footnote)
            .foregroundStyle(Theme.secondary)
        }
        .padding(16)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.row))
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
