import AppCore
import Charts
import SwiftUI

/// Kilometres per week. No axis on the side: the average is written on its line and a finger on a week gives its numbers.
struct WeeklyDistanceCard: View {
    let weeks: [WeekTotal]
    /// Taller at large text sizes so the axis labels do not run into each other.
    @ScaledMetric(relativeTo: .caption) private var chartHeight: CGFloat = 150
    /// Room right of the last bar for the average's value.
    @ScaledMetric(relativeTo: .caption) private var labelWidth: CGFloat = 52
    @Environment(\.calendar) private var calendar
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var selection: Date?

    var body: some View {
        let data = WeeklyDistanceChartData(weeks: weeks)
        let shown = data.weeks
        let training = String(localized: "Training"), match = String(localized: "Match"), run = String(localized: "Run")
        let weekCalendar = Trends.chartCalendar(device: calendar)
        let selected = selection.flatMap { data.week(at: $0) }
        func name(_ kind: WeeklyDistanceChartData.Kind) -> String {
            switch kind {
            case .training: training
            case .match: match
            case .run: run
            }
        }
        // The legend names only what is drawn, so a filtered list has no colours for hidden rows.
        let drawn = WeeklyDistanceChartData.Kind.allCases.filter { kind in data.segments.contains { $0.kind == kind } }
        func color(_ kind: WeeklyDistanceChartData.Kind) -> Color {
            switch kind {
            case .training: Theme.activity(.training)
            case .match: Theme.activity(.match)
            case .run: Theme.activity(.run)
            }
        }
        return Card {
            CardHeader(title: "Distance per week")
            ChartReadout(title: selected.map(Self.weekName), value: selected.map { "\(Fmt.number($0.total, digits: 1)) km" }) {
                if let selected {
                    ForEach(data.segments.filter { $0.week == selected.start }, id: \.kind) { part in
                        Text(verbatim: "\(name(part.kind)) \(Fmt.number(part.km, digits: 1))")
                    }
                }
            } resting: {
                Text("Touch a week for its numbers")
            }
            Chart {
                ForEach(data.segments, id: \.self) { part in
                    BarMark(x: .value("Week", part.week, unit: .weekOfYear, calendar: weekCalendar),
                            yStart: .value("km", part.low), yEnd: .value("km", part.high))
                        .foregroundStyle(by: .value("Kind", name(part.kind)))
                        .opacity(selected == nil || selected?.start == part.week ? 1 : 0.35)
                        .cornerRadius(5)
                        .accessibilityLabel(Text(verbatim: String(localized: "Week of \(part.week.formatted(.dateTime.day().month(.wide)))")))
                        .accessibilityValue(Text(verbatim: "\(name(part.kind)) \(Spoken.measurement(part.km, UnitLength.kilometers, digits: 1))"))
                }
                if let average = data.average, let label = data.averageLabel() {
                    RuleMark(y: .value("km", average))
                        .foregroundStyle(Theme.text.opacity(0.7))
                        .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                        .annotation(position: .top, alignment: .trailing, spacing: 2) {
                            Text(verbatim: label).font(.caption.weight(.semibold)).monospacedDigit().foregroundStyle(Theme.text)
                        }
                        .accessibilityLabel(Text("average \(Spoken.measurement(average, UnitLength.kilometers, digits: 1))"))
                }
            }
            .chartForegroundStyleScale(domain: drawn.map(name), range: drawn.map(color))
            .chartLegend(position: .top, alignment: .leading)
            .chartYAxis(.hidden)
            .chartYScale(domain: 0...data.top)
            .chartXScale(range: .plotDimension(endPadding: data.average == nil ? 0 : labelWidth))
            .chartXSelection(value: $selection)
            .chartXAxis {
                // At accessibility sizes only the first and the last week, in digits and inside the chart: a date
                // centred under the last bar was cut off at the edge. The last label ends at the chart's end.
                if typeSize.isAccessibilitySize, let first = shown.first?.start, let last = shown.last?.start,
                   let end = weekCalendar.date(byAdding: .weekOfYear, value: 1, to: last) {
                    AxisMarks(values: [first, end]) { value in
                        AxisValueLabel(anchor: value.index == 0 ? .topLeading : .topTrailing) {
                            Text(value.index == 0 ? first : last, format: Format.dayMonthStyle())
                        }
                    }
                } else {
                    AxisMarks(values: .stride(by: .weekOfYear, count: 2, calendar: weekCalendar)) { _ in
                        AxisValueLabel(format: Format.dayMonthStyle())
                    }
                }
            }
            .environment(\.calendar, weekCalendar)
            .frame(height: chartHeight)
            .sensoryFeedback(.selection, trigger: selected?.start)
        }
    }

    private static func weekName(_ week: WeekTotal) -> String {
        String(localized: "Week of \(week.start.formatted(.dateTime.day().month(.wide)))")
    }
}

struct SessionSummaryView: View {
    let id: UUID
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(AppModel.self) private var model
    @State private var exportURL: URL?
    @State private var gpxURL: URL?
    @State private var askConsent = false
    /// Taller at large text sizes so the axis labels do not run into each other.
    @ScaledMetric(relativeTo: .caption) private var heartRateChartHeight: CGFloat = 140
    private static let heartRateCard = "heartRate"
    private static let fitnessCard = "fitnessResult"

    var body: some View {
        Group {
            if let session = model.session(id), let summary = model.summary(id) {
                ScrollViewReader { proxy in
                    content(record: session.record, analysis: session.analysis, summary: summary)
                        .task {
                            if model.scrollToFitnessResult {
                                model.scrollToFitnessResult = false
                                try? await Task.sleep(for: .milliseconds(400))
                                withAnimation { proxy.scrollTo(Self.fitnessCard, anchor: .top) }
                                return
                            }
                            guard model.scrollToHeartRate else { return }
                            model.scrollToHeartRate = false
                            try? await Task.sleep(for: .milliseconds(400))
                            withAnimation { proxy.scrollTo(Self.heartRateCard, anchor: .top) }
                        }
                }
            } else {
                ContentUnavailableView("Session not found", systemImage: "exclamationmark.triangle")
            }
        }
        .toolbar {
            Menu {
                Button {
                    model.shareCard = .session(id)
                } label: {
                    Label("Share card", systemImage: "photo")
                }
                if let gpxURL {
                    ShareLink("GPX for other apps", item: gpxURL)
                }
                if let exportURL {
                    RecordingShareEntry(file: exportURL, askConsent: $askConsent)
                }
            } label: {
                Label("Export", systemImage: "square.and.arrow.up")
            }
        }
        .sheet(isPresented: $askConsent) {
            RecordingConsentSheet(files: exportURL.map { [$0] } ?? [])
        }
        .task(id: id) {
            exportURL = model.exportFile(id)
            gpxURL = model.exportGPX(id)
        }
    }

    /// Offered, never applied without the player's tap.
    private func halfTimeSuggestion(_ split: HalfTimeSplit) -> some View {
        let breakMinutes = max(1, Int(((split.breakEnd - split.breakStart) / 60).rounded()))
        return Card {
            Label("Half-time at \(split.minute)′?", systemImage: "circle.lefthalf.filled")
                .font(.headline)
            Text("We found \(breakMinutes) min without movement in the middle of the match. Split it into two halves there?")
                .font(.subheadline)
                .foregroundStyle(Theme.secondary)
            FittingStack(spacing: 8, stackedSpacing: 8) {
                Button("Split into halves") { model.applyHalfTimeSplit(split, to: id) }
                    .buttonStyle(.action(.primary))
                Button("Not a break") { model.dismissHalfTimeSplit(id) }
                    .buttonStyle(.action(.secondary))
            }
        }
    }

    private func content(record: SessionRecord, analysis: SessionAnalysis, summary: SessionSummary) -> some View {
        let movement = analysis.report.movement
        return ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if record.kind == .match {
                    MatchHeader(id: id, record: record, analysis: analysis, subtitle: subtitle(record: record))
                } else {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 8) {
                            KindChip(kind: record.kind)
                            Text(subtitle(record: record)).font(.footnote).foregroundStyle(Theme.secondary)
                        }
                        Text(record.details.name).font(.largeTitle.bold())
                    }
                }

                AdaptiveStack(spacing: 8) {
                    NavigationLink(value: Route.details(id)) {
                        Label(record.details.effort.map { String(localized: "Details · effort \($0)") } ?? String(localized: "Add effort"),
                              systemImage: "pencil")
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.button))
                    }
                    if !hidesComparisons(record) {
                        NavigationLink(value: Route.compare(id)) {
                            Label("Compare", systemImage: "arrow.left.arrow.right")
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.button))
                        }
                    }
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.text)

                if let split = model.halfTimeSplit(id) {
                    halfTimeSuggestion(split)
                }

                if RecordingEdit.showsStretches(record) {
                    StretchesCard(id: id, record: record)
                }

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10),
                                         count: sizeClass == .regular ? 4 : typeSize.isAccessibilitySize ? 1 : 2),
                          spacing: 10) {
                    StatTile(label: "Distance", value: Fmt.km(movement.meters), unit: "km", spoken: Spoken.km(movement.meters),
                             usual: usual(record, summary, digits: 1) { $0.meters / 1000 })
                    StatTile(label: "Top speed", value: Fmt.kmh(movement.sustainedTopSpeed), unit: "km/h",
                             spoken: Spoken.kmh(movement.sustainedTopSpeed),
                             usual: usual(record, summary, digits: 1) { $0.robustTopSpeed * 3.6 })
                    NavigationLink(value: Route.sprints(id)) {
                        StatTile(label: "Sprints", value: "\(movement.sprints.count)", showsChevron: true,
                                 usual: usual(record, summary, digits: 0) { Double($0.sprints) })
                    }
                    .buttonStyle(.press)
                    StatTile(label: "Avg heart rate",
                             value: analysis.report.heartRate.map { "\(Int($0.average.rounded()))" } ?? "--", unit: "bpm",
                             spoken: analysis.report.heartRate.map { Spoken.bpm($0.average) },
                             usual: usual(record, summary, digits: 0) { $0.averageHeartRate })
                }
                if usual(record, summary, digits: 1, { $0.meters / 1000 }) != nil { UsualBandLegend() }

                if record.kind == .match {
                    MatchDiaryCard(id: id, details: record.details)
                }

                if let gps = GPSQuality.assess(share: analysis.report.gpsShare, hasGPS: movement.meters > 0) {
                    GPSQualityRow(quality: gps.quality, percent: gps.percent)
                }

                if let outcome = summary.fitnessTest {
                    FitnessResultCard(summary: summary, outcome: outcome).id(Self.fitnessCard)
                } else if WeatherConditionsView.shows(record, wait: model.weatherWait(record)) {
                    Card { WeatherConditionsView(id: id) }
                }
                SessionRecoveryCard(record: record)
                if !hidesComparisons(record) {
                    if let note = LiteratureBenchmarks.matchNote(position: model.settings.position, summary: summary,
                                                                 values: model.settings.referenceValues) {
                        BenchmarkNoteCard(note: note)
                    }
                }

                AdaptiveColumns(spacing: 16) {
                    // A match has its pitch at the top.
                    if record.kind != .match || analysis.heatmap == nil {
                        Card {
                            TrailingRow {
                                Text("Heatmap").font(.headline)
                            } trailing: {
                                NavigationLink("Full pitch", value: Route.pitch(id)).font(.subheadline)
                            }
                            PitchCanvas(heatmap: analysis.heatmap, orientation: .horizontal, drawing: analysis.pitchDrawing)
                            if let heatmap = analysis.heatmap {
                                HeatmapLegend(heatmap: heatmap)
                            }
                            if !analysis.pitchIsEstimated {
                                HStack {
                                    Text("Own goal")
                                    Spacer()
                                    Text("Attacking →")
                                }
                                .font(.footnote)
                                .foregroundStyle(Theme.secondary)
                                .accessibilityElement(children: .ignore)
                                .accessibilityLabel(Text("Own goal on the left, attacking to the right"))
                            }
                        }
                    }

                    speedZones(movement, thresholds: analysis.thresholds)
                    speedChanges(movement, summary: summary)
                } trailing: {
                    heartRate(record: record, analysis: analysis)
                        .id(Self.heartRateCard)
                    if analysis.periods.count == 2 && record.kind == .match {
                        halves(analysis.periods)
                    } else if analysis.periods.count > 1 {
                        periodBars(analysis.periods, isMatch: record.kind == .match)
                    }
                    if !record.marks.isEmpty {
                        marks(record)
                    }
                    kicks(record)
                }

                // Rarely needed, so it closes the summary instead of standing above the numbers.
                if !RecordingEdit.showsStretches(record), RecordingEdit.isEditable(record) {
                    EditRecordingLink(id: id)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 32)
        }
        .background(Theme.background)
        .navigationBarTitleDisplayMode(.inline)
    }

    /// "I play for fun" (decision P11): a match's summary shows no comparison with references or with other matches.
    private func hidesComparisons(_ record: SessionRecord) -> Bool {
        record.kind == .match && model.settings.playForFun
    }

    /// This match's value against the player's usual one; `nil` for a training and while there are too few matches.
    private func usual(_ record: SessionRecord, _ summary: SessionSummary, digits: Int,
                       _ value: (SessionSummary) -> Double?) -> (value: Double, range: UsualRange, digits: Int)? {
        guard record.kind == .match, !hidesComparisons(record), summary.meters > 0, let now = value(summary),
              let range = UsualRange.matches(before: summary, in: model.summaries, value) else { return nil }
        return (now, range, digits)
    }

    private func subtitle(record: SessionRecord) -> String {
        var text = Fmt.day(record.startDate)
        if record.kind == .match, let minutes = record.plannedPeriodMinutes {
            text += " · " + String(localized: "\(record.plannedPeriods) × \(minutes) min")
        } else {
            text += " · " + Format.duration(record.activeSeconds)
        }
        return text
    }

    private func speedZones(_ movement: MovementSummary, thresholds: SpeedThresholds) -> some View {
        let bands = movement.zones.map(\.band)
        return Card {
            TrailingRow {
                Text("Speed zones").font(.headline).accessibilityAddTraits(.isHeader)
            } trailing: {
                InfoTextButton(title: String(localized: "Speed zones"), lines: [L10n.metrics.thresholdsLine(thresholds)])
                    .padding(.vertical, -10)
            }
            StackedBar(segments: movement.zones.enumerated().map { ($1.meters, Theme.speedRuler[$0 % 5]) })
            VStack(spacing: 4) {
                ForEach(Array(movement.zones.enumerated()), id: \.offset) { index, zone in
                    LegendRow(color: Theme.speedRuler[index % 5], title: zone.band.title,
                              detail: Fmt.range(bands, index: index) + (index == 0 ? " km/h" : ""),
                              value: "\(Fmt.km(zone.meters)) km", secondary: Format.duration(zone.seconds),
                              spoken: [Fmt.spokenRange(bands, index: index, unit: Spoken.kmhUnit), Spoken.km(zone.meters),
                                       Spoken.duration(zone.seconds)].joined(separator: ", "))
                }
            }
        }
    }

    /// Decelerations stay in the data only: 1 Hz GPS measures them even worse than accelerations.
    private func speedChanges(_ movement: MovementSummary, summary: SessionSummary) -> some View {
        let usual = AccelerationHistory.usual(before: summary, in: model.summaries).map { Int($0.rounded()) }
        let rule = SpeedChangeRule()
        return Card {
            CardHeader(title: "Accelerations", trailing: LocalizedStringKey(L10n.metrics.accelerationBadge(rule)),
                       spokenTrailing: String(localized: "\(Spoken.measurement(rule.minGain * 3.6, UnitSpeed.kilometersPerHour, digits: 0)) or more within \(Spoken.seconds(rule.windowSeconds, digits: 0))"))
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(verbatim: "\(movement.accelerations.count)").scaledFont(size: 28, weight: .bold).monospacedDigit()
                    Spacer()
                    InfoTextButton(title: String(localized: "Accelerations"), lines: [L10n.metrics.accelerationRule(rule)])
                        .padding(.vertical, -10)
                }
                Group {
                    if let usual, summary.kind == .match {
                        Text("Your usual in matches: \(usual)")
                    } else if let usual {
                        Text("Your usual in training: \(usual)")
                    }
                }
                .font(.footnote)
                .foregroundStyle(Theme.secondary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.raised, in: RoundedRectangle(cornerRadius: Corner.button, style: .continuous))
            .accessibilityElement(children: .contain)
        }
    }

    private func heartRate(record: SessionRecord, analysis: SessionAnalysis) -> some View {
        let points = HeartRateProfile.valid(record.heartRates).compactMap { sample -> HeartRatePoint? in
            guard let period = record.period(at: sample.time) ?? (record.intervals.isEmpty ? 0 : nil) else { return nil }
            let clock = record.intervals.isEmpty ? sample.time : record.matchClock(at: sample.time)
            return HeartRatePoint(minute: clock / 60, bpm: sample.bpm, period: period)
        }
        let zones = analysis.report.heartRate?.zones ?? []
        let bands = zones.map(\.band)
        return Card {
            CardHeader(title: "Heart rate", trailing: analysis.report.heartRate.map {
                "avg \(Int($0.average.rounded())) · max \(Int($0.maximum.rounded())) bpm"
            }, spokenTrailing: analysis.report.heartRate.map { Self.spokenHeartRate($0) })
            if points.isEmpty {
                Text("No heart rate in this session.").font(.subheadline).foregroundStyle(Theme.secondary)
            } else {
                Chart(points) { point in
                    LineMark(x: .value("Minute", point.minute), y: .value("bpm", point.bpm), series: .value("Period", point.period))
                        .foregroundStyle(Theme.heart)
                        .interpolationMethod(.monotone)
                }
                .chartYScale(domain: HeartRateAnalyzer.chartDomain(points.map(\.bpm)))
                .chartXAxisLabel("minute")
                .frame(height: heartRateChartHeight)
                // A point per few seconds is too many to swipe through; the summary says what the line shows.
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text("Heart rate over the session"))
                .accessibilityValue(Text(verbatim: analysis.report.heartRate.map { Self.spokenHeartRate($0) } ?? ""))
                HeartZoneBarsView(bands: bands, seconds: zones.map(\.seconds)) {
                    highHeartRate(analysis)
                }
                if let coverage = analysis.heartRateCoverage {
                    let strings = HeartRateTrustStrings.current
                    HeartRateWhyRow(label: strings.coverageLine(coverage), whyTitle: strings.whyTitle,
                                    why: [strings.coverageWhy, strings.wearAdvice, strings.wearWhy])
                }
            }
        }
    }

    static func spokenHeartRate(_ heartRate: HeartRateSummary) -> String {
        String(localized: "average \(Int(heartRate.average.rounded())), maximum \(Spoken.bpm(heartRate.maximum))")
    }

    /// Minutes above 85 % and 90 % of maximum: the football-relevant intensity numbers, listed under the zone limits. The
    /// 90 % number is shown only with a chest strap or a measured maximum (`HeartRateTrust`); otherwise it says what is needed.
    @ViewBuilder
    private func highHeartRate(_ analysis: SessionAnalysis) -> some View {
        let strings = L10n.metrics
        let trust = HeartRateTrustStrings.current
        let shows90 = analysis.showsMinutesAbove90
        if let above85 = analysis.secondsAbove85, let above90 = analysis.secondsAbove90 {
            Divider().overlay(Theme.divider)
            highHeartRateRow(strings.aboveShare(85), seconds: above85, mutedHint: nil)
            highHeartRateRow(strings.aboveShare(90), seconds: shows90 ? above90 : nil, mutedHint: trust.minutesNeed)
            if !shows90 {
                Text(trust.minutesNeed).font(.footnote).foregroundStyle(Theme.secondary)
                HeartRateWhyRow(label: nil, whyTitle: trust.whyTitle, why: [trust.minutesWhy])
            }
        }
        if let note = strings.maxHeartRateNote(analysis.maxHeartRateBasis, source: model.settings.maxHeartRateSource) {
            Text(note).font(.footnote).foregroundStyle(Theme.secondary)
        }
    }

    /// `seconds == nil` is the muted row: a dash instead of the number, read aloud as `mutedHint`.
    private func highHeartRateRow(_ title: String, seconds: Double?, mutedHint: String?) -> some View {
        TrailingRow {
            Text(title).foregroundStyle(Theme.secondary)
        } trailing: {
            Text(seconds.map { Format.duration($0) } ?? "--").fontWeight(.bold).monospacedDigit()
                .accessibilityLabel(Text(verbatim: seconds.map { Spoken.duration($0) } ?? mutedHint ?? ""))
        }
        .font(.subheadline.weight(.regular))
        .frame(minHeight: 28)
        .accessibilityElement(children: .combine)
        .opacity(seconds == nil ? 0.5 : 1)
    }

    private func halves(_ periods: [PeriodReport]) -> some View {
        let first = periods[0], second = periods[1]
        return Card {
            TrailingRow {
                Text("1st vs 2nd half").font(.headline)
            } trailing: {
                SeriesLegend(a: "1st", b: "2nd")
            }
            let firstHalf = String(localized: "1st half"), secondHalf = String(localized: "2nd half")
            PairedBars(title: "Distance", a: first.movement.meters, b: second.movement.meters) { "\(Fmt.km($0)) km" }
                .spoken(firstHalf, secondHalf) { Spoken.km($0) }
            PairedBars(title: "Sprints", a: Double(first.movement.sprints.count), b: Double(second.movement.sprints.count)) { "\(Int($0))" }
                .spoken(firstHalf, secondHalf) { "\(Int($0))" }
            PairedBars(title: "Accelerations", a: Double(first.movement.accelerations.count),
                       b: Double(second.movement.accelerations.count)) { "\(Int($0))" }
                .spoken(firstHalf, secondHalf) { "\(Int($0))" }
            if let a = first.heartRate?.average, let b = second.heartRate?.average {
                PairedBars(title: "Avg heart rate", a: a, b: b) { "\(Int($0.rounded())) bpm" }
                    .spoken(firstHalf, secondHalf) { Spoken.bpm($0) }
            }
        }
    }

    /// Thirds, quarters or extra time (the watch allows up to 4 periods): one named bar per period.
    private func periodBars(_ periods: [PeriodReport], isMatch: Bool) -> some View {
        let names = periods.map { PeriodName.title($0.index, of: periods.count, isMatch: isMatch) }
        let averages = periods.compactMap { $0.heartRate?.average }
        return Card {
            Text("By period").font(.headline)
            PeriodBars(title: "Distance", names: names, values: periods.map(\.movement.meters),
                       format: { "\(Fmt.km($0)) km" }, say: { Spoken.km($0) })
            PeriodBars(title: "Sprints", names: names, values: periods.map { Double($0.movement.sprints.count) },
                       format: { "\(Int($0))" }, say: { "\(Int($0))" })
            PeriodBars(title: "Accelerations", names: names, values: periods.map { Double($0.movement.accelerations.count) },
                       format: { "\(Int($0))" }, say: { "\(Int($0))" })
            if averages.count == periods.count {
                PeriodBars(title: "Avg heart rate", names: names, values: averages,
                           format: { "\(Int($0.rounded())) bpm" }, say: { Spoken.bpm($0) })
            }
        }
    }

    private func marks(_ record: SessionRecord) -> some View {
        Card {
            CardHeader(title: "Marked moments", trailing: "\(record.marks.count)")
            ForEach(Array(record.marks.enumerated()), id: \.offset) { _, mark in
                HStack {
                    Text("\(record.minute(at: mark.time))′").monospacedDigit().foregroundStyle(Theme.secondary)
                        .fixedSize().frame(minWidth: 40, alignment: .leading)
                        .accessibilityLabel(Text("Minute \(record.minute(at: mark.time))"))
                    Text(mark.kind.title)
                    Spacer()
                }
                .font(.subheadline)
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func kickText(_ record: SessionRecord) -> String {
        if let windows = record.motionWindows, !windows.isEmpty {
            let labelled = windows.filter { !$0.labels(from: record.marks).isEmpty }.count
            return String(localized: "\(windows.count) possible kicks recorded, \(labelled) labelled by your marks. They help build kick detection.")
        }
        if record.capabilities?.highRateMotion == true {
            return String(localized: "Turn on Collect kick data in Settings to help build kick detection.")
        }
        return String(localized: "Kick detection needs the high-rate motion sensor in Apple Watch Series 8, Ultra or newer.")
    }

    private func kicks(_ record: SessionRecord) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "soccerball").font(.title2).foregroundStyle(Theme.secondary)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Shots and passes").font(.headline)
                    Text("Estimate").font(.caption2.bold()).padding(.horizontal, 6).padding(.vertical, 2)
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(Theme.divider))
                        .foregroundStyle(Theme.secondary)
                }
                if let kicks = record.playedStrongKicks {
                    Text(verbatim: KickStrings.current.estimate(kicks.count)).font(.subheadline.weight(.semibold))
                    Text(verbatim: KickStrings.current.estimateNote)
                        .font(.footnote)
                        .foregroundStyle(Theme.secondary)
                }
                // With the detector listening and no window kept there is nothing left to say, least of all "turn it on".
                if record.playedStrongKicks == nil || record.motionWindows?.isEmpty == false {
                    Text(kickText(record))
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondary)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(RoundedRectangle(cornerRadius: Corner.card).strokeBorder(Theme.divider, style: StrokeStyle(lineWidth: 1, dash: [4, 4])))
    }
}

struct HeartRatePoint: Identifiable {
    let id = UUID()
    let minute: Double
    let bpm: Double
    let period: Int
}

/// A line with a "Why?" that opens the reasons under it: the heart-rate coverage and the muted minutes above 90 %.
struct HeartRateWhyRow: View {
    let label: String?
    let whyTitle: String
    let why: [String]
    @State private var showsWhy = false

    var body: some View {
        DisclosureGroup(isExpanded: $showsWhy) {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(why, id: \.self) { text in
                    Text(verbatim: text)
                        .font(.footnote)
                        .foregroundStyle(Theme.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.top, 6)
        } label: {
            HStack(spacing: 8) {
                if let label {
                    Text(verbatim: label).font(.subheadline.weight(.semibold)).multilineTextAlignment(.leading)
                    Spacer(minLength: 8)
                }
                Text(verbatim: whyTitle).font(.footnote).foregroundStyle(Theme.accent)
            }
        }
        .tint(Theme.secondary)
    }
}

/// The GPS quality of the recording next to its numbers, with a "Why?" line that tells why a position error matters.
struct GPSQualityRow: View {
    let quality: GPSQuality
    let percent: Int
    @State private var showsWhy = false

    var body: some View {
        let strings = GPSQualityStrings.current
        Card {
            DisclosureGroup(isExpanded: $showsWhy) {
                Text(verbatim: strings.why)
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 6)
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: quality == .good ? "location.fill" : "exclamationmark.triangle")
                        .foregroundStyle(Theme.secondary)
                        .accessibilityHidden(true)
                    Text(verbatim: "\(strings.label(quality)) · \(percent) %").font(.subheadline.weight(.semibold))
                    Spacer(minLength: 8)
                    Text(verbatim: strings.whyTitle).font(.footnote).foregroundStyle(Theme.accent)
                }
            }
            .tint(Theme.secondary)
        }
    }
}
