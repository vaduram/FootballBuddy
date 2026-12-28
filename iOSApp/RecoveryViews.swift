import AppCore
import Charts
import SwiftUI

/// The periods of the Recovery screens: the week first, four weeks at most.
enum RecoveryPeriod: Int, CaseIterable, Identifiable {
    case week, month

    var id: Int { rawValue }
    var days: Int { self == .week ? RecoveryTrends.weekDays : RecoveryTrends.windowDays }
}

struct RecoveryPeriodPicker: View {
    @Binding var period: RecoveryPeriod

    var body: some View {
        Picker("Time range", selection: $period) {
            Text("7 days").tag(RecoveryPeriod.week)
            Text("4 weeks").tag(RecoveryPeriod.month)
        }
        .pickerStyle(.segmented)
    }
}

/// Today first: last night with its stages and the signs against the usual range; then how they moved over the week.
struct RecoveryView: View {
    @Environment(AppModel.self) private var model
    @State private var period = RecoveryPeriod.week
    /// Opened from the match-day row: start at the blood oxygen card.
    var showsBloodOxygen = false

    var body: some View {
        ScrollViewReader { proxy in
            page
                // The card is below the first screenful.
                .task {
                    if showsBloodOxygen || model.demoScreen?.hasPrefix("bloodoxygen") == true {
                        proxy.scrollTo("bloodOxygen", anchor: .top)
                    }
                }
        }
    }

    private var page: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                heading("Today")
                AdaptiveColumns {
                    SleepGlanceCard()
                    SleepStagesTodayCard()
                } trailing: {
                    RecoverySignsTodayCard()
                }
                BloodOxygenCard()
                    .id("bloodOxygen")
                heading("Trend")
                    .padding(.top, 8)
                    .id("recoveryTrend")
                RecoveryPeriodPicker(period: $period)
                if model.allows(.readinessDetail) {
                    ReadinessScoreTrendCard(days: period.days)
                } else {
                    PlusLockedCard(feature: .readinessDetail)
                }
                let trends = period == .week ? model.recoveryWeek : model.recoveryTrends
                let half = (trends.count + 1) / 2
                AdaptiveColumns {
                    ForEach(trends.prefix(half)) { RecoveryChartCard(series: $0, period: period) }
                } trailing: {
                    ForEach(trends.dropFirst(half)) { RecoveryChartCard(series: $0, period: period) }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        // Demo screen `recoverytrends`: the charts are at the end of the page.
        .defaultScrollAnchor(model.demoScreen == "recoverytrends" ? .bottom : nil)
        .background(Theme.background)
        .navigationTitle("Recovery")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable { await model.refreshHealth() }
    }

    private func heading(_ title: LocalizedStringKey) -> some View {
        Text(title).font(.title2.bold()).accessibilityAddTraits(.isHeader)
    }
}

/// Last night's minutes per stage against the player's usual; a row opens what the stage does.
private struct SleepStagesTodayCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let report = model.sleepStageReport
        if report.status != .noNight {
            Card {
                Text("SLEEP STAGES").font(.caption.weight(.bold)).kerning(0.8).foregroundStyle(Theme.secondary)
                    .accessibilityAddTraits(.isHeader)
                if report.lastNight != nil {
                    VStack(spacing: 0) {
                        ForEach(report.rows) { row in
                            NavigationLink {
                                SleepStageCardView(guide: SleepStages.guide(row.stage), row: row)
                            } label: {
                                SleepStageRowView(row: row)
                            }
                            .buttonStyle(.press)
                            if row.id != report.rows.last?.id { Divider().overlay(Theme.divider) }
                        }
                    }
                }
                if let note = report.note {
                    Text(verbatim: note).font(.footnote).foregroundStyle(Theme.secondary).fixedSize(horizontal: false, vertical: true)
                }
                if report.showsAccuracyNote {
                    SleepStageCaption(report: report, rowsShown: report.lastNight != nil, more: [L10n.sleepStages.accuracyNote])
                }
            }
        }
    }
}

/// Resting heart rate, HRV and the check-in on their usual ranges; a row opens the sign day by day.
private struct RecoverySignsTodayCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        TintedCard(fill: Theme.recoveryTint, border: Theme.recoveryTintBorder, spacing: 14) {
            ForEach(["restingHR", "hrv", "wellness"], id: \.self) { id in
                if let series = model.recoverySeries(id) {
                    NavigationLink(value: Route.recoveryDetail(id)) {
                        VStack(alignment: .leading, spacing: 5) {
                            BandGauge(series: series)
                            // A sign without a value today says which day it shows.
                            if let day = series.points.last?.day, !Calendar.current.isDateInToday(day) {
                                Text(Fmt.day(day)).font(.caption).foregroundStyle(Theme.secondary)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.press)
                }
            }
            HStack(spacing: 5) {
                Capsule().fill(Theme.recoveryBand).frame(width: 14, height: 6).accessibilityHidden(true)
                Text("Your usual range").font(.caption).foregroundStyle(Theme.secondary)
            }
        }
    }
}

struct RecoveryChartCard: View {
    let series: RecoverySeries
    let period: RecoveryPeriod

    var body: some View {
        Card {
            RecoveryHeader(series: series, showsTitle: true)
            if series.points.isEmpty {
                Text(series.caption)
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondary)
                    .frame(maxWidth: .infinity, minHeight: 72)
            } else {
                // What follows from the chart, before the chart.
                Text(series.caption)
                    .font(.subheadline.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                // Tapping the chart opens the days; dragging over it stays with the scroll view.
                NavigationLink(value: Route.recoveryDetail(series.id)) {
                    RecoveryChart(series: series, days: period.days)
                        .frame(height: 150)
                        .contentShape(Rectangle())
                        .accessibilityHidden(true)
                }
                .buttonStyle(.press)
                .accessibilityLabel(period == .week ? Text("\(series.title), last 7 days") : Text("\(series.title), last four weeks"))
                .accessibilityValue(series.caption)
                .accessibilityHint("Opens the values day by day")
                RecoveryLegend(series: series)
                NavigationLink(value: Route.recoveryDetail(series.id)) {
                    HStack {
                        Text("Day by day")
                        Spacer()
                        Image(systemName: "chevron.right").font(.footnote.bold())
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.press)
                // The chart above is the same link with the chart's summary.
                .accessibilityHidden(true)
            }
        }
    }
}

/// Title with the info button, the latest value and the usual range of the latest day.
struct RecoveryHeader: View {
    let series: RecoverySeries
    var showsTitle: Bool

    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            if showsTitle {
                Text(series.title).font(.headline).accessibilityAddTraits(.isHeader)
            }
            if let info = MetricGuide.explanation(forComponent: series.id) {
                MetricInfoButton(explanation: info)
                    .padding(.vertical, -12)
                    .padding(.leading, showsTitle ? -8 : 0)
            }
            Spacer()
            if let latest = series.points.last {
                let quoted = series.quote(latest)
                Text(series.valueText(quoted))
                    .font(.headline)
                    .monospacedDigit()
                    .accessibilityLabel(Text(verbatim: series.spokenValue(quoted.value, digits: quoted.digits)))
            }
        }
        if let banded = series.points.last(where: { $0.usual != nil }), let usual = series.usualText(series.quote(banded)) {
            Text(verbatim: usual)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.secondary)
                .monospacedDigit()
                .accessibilityLabel(Text(verbatim: series.spokenUsual(series.quote(banded)) ?? usual))
        }
    }
}

/// One sign day by day: the value, the usual band, guide lines, match and ill days, off and expected days.
/// With a selection, a rule marks the chosen day; the screen shows its numbers above the chart.
struct RecoveryChart: View {
    let series: RecoverySeries
    /// The period shown, for the spacing of the date labels.
    let days: Int
    var valueLabels = 3
    var selection: Binding<Date?>?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if let selection {
            chart.chartXSelection(value: selection)
        } else {
            chart
        }
    }

    private var chart: some View {
        let off = series.points.filter { $0.status == .deviation }
        let expected = series.points.filter { $0.status == .expected }
        let marked = series.points.filter { $0.marker != nil }
        // A line through a single day draws nothing, so that day gets a dot.
        let lone = series.points.count == 1 ? series.points : []
        return Chart {
            ForEach(marked, id: \.day) { point in
                RuleMark(x: .value("Day", point.day, unit: .day))
                    .foregroundStyle(point.marker == .ill ? Theme.heart.opacity(0.35) : Theme.secondary.opacity(0.25))
                    .lineStyle(StrokeStyle(lineWidth: 6))
                    .accessibilityHidden(true)
            }
            ForEach(series.points, id: \.day) { point in
                if let usual = point.usual {
                    AreaMark(
                        x: .value("Day", point.day, unit: .day),
                        yStart: .value("Usual low", usual.lowerBound),
                        yEnd: .value("Usual high", usual.upperBound)
                    )
                    .foregroundStyle(Theme.usualBand)
                    .accessibilityHidden(true)
                }
            }
            ForEach(series.references, id: \.label) { reference in
                RuleMark(y: .value("Guide", reference.value))
                    .foregroundStyle(Theme.secondary)
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                    .annotation(position: .bottom, alignment: .leading) {
                        Text(reference.label).font(.caption2).foregroundStyle(Theme.secondary)
                    }
                    .accessibilityHidden(true)
            }
            if let alert = series.points.last?.alert {
                RuleMark(y: .value("Alert", alert))
                    .foregroundStyle(Theme.heartZones[3].opacity(0.6))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [2, 3]))
                    .accessibilityHidden(true)
            }
            ForEach(series.points, id: \.day) { point in
                if let measured = point.measured {
                    PointMark(x: .value("Day", point.day, unit: .day), y: .value("Measured", measured))
                        .symbolSize(14)
                        .foregroundStyle(Theme.secondary.opacity(0.7))
                        .accessibilityHidden(true)
                }
            }
            ForEach(series.points, id: \.day) { point in
                LineMark(x: .value("Day", point.day, unit: .day), y: .value(series.valueLabel, point.value))
                    .foregroundStyle(Theme.accent)
                    .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                    .interpolationMethod(.linear)
                    .accessibilityLabel(Text(verbatim: Fmt.day(point.day)))
                    .accessibilityValue(Text(verbatim: series.spokenDay(point)))
            }
            ForEach(lone, id: \.day) { point in
                PointMark(x: .value("Day", point.day, unit: .day), y: .value(series.valueLabel, point.value))
                    .symbolSize(40)
                    .foregroundStyle(Theme.accent)
                    .accessibilityHidden(true)
            }
            ForEach(off, id: \.day) { point in
                PointMark(x: .value("Day", point.day, unit: .day), y: .value(series.valueLabel, point.value))
                    .symbol(.triangle)
                    .symbolSize(70)
                    .foregroundStyle(Theme.heartZones[3])
                    .accessibilityHidden(true)
            }
            ForEach(expected, id: \.day) { point in
                PointMark(x: .value("Day", point.day, unit: .day), y: .value(series.valueLabel, point.value))
                    .symbol(.circle)
                    .symbolSize(50)
                    .foregroundStyle(Theme.secondary)
                    .accessibilityHidden(true)
            }
            if let point = selectedPoint {
                RuleMark(x: .value("Selected", point.day, unit: .day))
                    .foregroundStyle(Theme.text.opacity(0.5))
                    .lineStyle(StrokeStyle(lineWidth: 1))
                    .accessibilityHidden(true)
            }
        }
        .chartYScale(domain: domain)
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: dateStride)) { _ in
                AxisGridLine().foregroundStyle(Theme.divider)
                AxisValueLabel(format: days <= RecoveryTrends.weekDays ? .dateTime.weekday(.abbreviated) : .dateTime.day().month(.abbreviated))
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: valueLabels)) { _ in
                AxisGridLine().foregroundStyle(Theme.divider)
                AxisValueLabel()
            }
        }
    }

    /// Every day of a week, a week apart on four weeks; twice that at accessibility sizes,
    /// where the dates are too wide to sit closer.
    private var dateStride: Int {
        let stride = days <= RecoveryTrends.weekDays ? 1 : 7
        return typeSize.isAccessibilitySize ? stride * 2 : stride
    }

    private var selectedPoint: RecoveryPoint? {
        selection?.wrappedValue.flatMap(series.point(nearest:))
    }

    private var domain: ClosedRange<Double> {
        var values = series.points.map(\.value)
        values += series.points.compactMap(\.measured)
        values += series.points.compactMap(\.usual).flatMap { [$0.lowerBound, $0.upperBound] }
        values += series.references.map(\.value)
        if let alert = series.points.last?.alert { values.append(alert) }
        let low = values.min() ?? 0, high = values.max() ?? 1
        let pad = max((high - low) * 0.15, 1)
        return (low - pad)...(high + pad)
    }
}

extension RecoverySeries {
    /// The day under the finger: that day when it has a value, else the nearest one (marks sit at midday).
    func point(nearest date: Date) -> RecoveryPoint? {
        let day = Calendar.current.startOfDay(for: date)
        return points.first { $0.day == day } ?? points.min {
            abs($0.day.addingTimeInterval(12 * 3600).timeIntervalSince(date)) < abs($1.day.addingTimeInterval(12 * 3600).timeIntervalSince(date))
        }
    }
}

/// The chosen day above the chart: date, value and how the day was judged. Before a choice it says how to choose; it keeps
/// the same height, so the chart does not move under the finger.
struct RecoveryDayReadout: View {
    let series: RecoverySeries
    let point: RecoveryPoint?

    var body: some View {
        ZStack(alignment: .topLeading) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: " ").font(.headline)
                Text(verbatim: " ").font(.caption)
                if series.points.contains(where: { $0.measured != nil }) { Text(verbatim: " ").font(.caption) }
            }
            .hidden()
            if let point {
                RecoveryDayNote(series: series, point: point)
            } else {
                Text("Drag across the chart to see each day.")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityHidden(true)
    }
}

private struct RecoveryDayNote: View {
    let series: RecoverySeries
    let point: RecoveryPoint

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(series.valueText(series.quote(point))).font(.headline).monospacedDigit()
                Text(Fmt.day(point.day)).font(.caption).foregroundStyle(Theme.secondary)
            }
            if let measured = point.measured {
                Text("That day: \(series.valueText(measured))").font(.caption).foregroundStyle(Theme.secondary).monospacedDigit()
            }
            if let note = point.note {
                Text(note)
                    .font(.caption)
                    .foregroundStyle(point.status == .deviation ? Theme.heart : Theme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

struct RecoveryLegend: View {
    let series: RecoverySeries

    private var averaged: Bool { series.points.contains { $0.measured != nil } }

    /// Beside each other while they fit, else one under another so none is cut off at large text sizes.
    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 14) { legendItems }
                .lineLimit(1)
            VStack(alignment: .leading, spacing: 4) { legendItems }
        }
        .font(.caption2)
        .foregroundStyle(Theme.secondary)
        // The chart's own summary and the day list say what the marks mean.
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var legendItems: some View {
        Group {
            legendItem(Text(series.valueLabel)) {
                Capsule().fill(Theme.accent).frame(width: 14, height: 3)
            }
            legendItem(Text("Usual range")) {
                RoundedRectangle(cornerRadius: 2).fill(Theme.recoveryBand).frame(width: 12, height: 10)
            }
            if series.deviations > 0 {
                legendItem(Text("Off")) {
                    Image(systemName: "triangle.fill").font(.system(size: 9)).foregroundStyle(Theme.heartZones[3])
                }
            }
            if averaged {
                legendItem(Text("Daily")) {
                    Circle().fill(Theme.secondary).frame(width: 5, height: 5)
                }
            }
            if series.points.contains(where: { $0.marker == .match || $0.marker == .eveningMatch }) {
                legendItem(Text("Match")) {
                    Rectangle().fill(Theme.secondary.opacity(0.25)).frame(width: 5, height: 10)
                }
            }
            if series.points.contains(where: { $0.marker == .ill }) {
                legendItem(Text("Ill")) {
                    Rectangle().fill(Theme.heart.opacity(0.35)).frame(width: 5, height: 10)
                }
            }
        }
    }

    private func legendItem<Swatch: View>(_ label: Text, @ViewBuilder swatch: () -> Swatch) -> some View {
        HStack(spacing: 4) {
            swatch()
            label
        }
    }
}

/// One sign day by day: a bigger chart to drag over and every day's value, usual range and verdict.
struct RecoveryDetailView: View {
    let seriesID: String
    var initialSelection: Date?
    @Environment(AppModel.self) private var model
    @State private var fourWeeks: RecoverySeries?
    @State private var week: RecoverySeries?
    @State private var period = RecoveryPeriod.week
    @State private var selection: Date?
    @State private var started = false

    private var shown: RecoverySeries? { period == .week ? week : fourWeeks }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let series = shown {
                    RecoveryPeriodPicker(period: $period)
                    Card {
                        RecoveryHeader(series: series, showsTitle: false)
                        if series.points.isEmpty {
                            Text(series.caption).font(.subheadline).foregroundStyle(Theme.secondary)
                        } else {
                            Text(series.caption)
                                .font(.subheadline.weight(.semibold))
                                .fixedSize(horizontal: false, vertical: true)
                            RecoveryDayReadout(series: series, point: selection.flatMap(series.point(nearest:)))
                            RecoveryChart(series: series, days: period.days,
                                          valueLabels: 5, selection: $selection)
                                .frame(height: 240)
                            RecoveryLegend(series: series)
                        }
                    }
                    if !series.points.isEmpty {
                        Text("Day by day")
                            .font(.headline)
                            .accessibilityAddTraits(.isHeader)
                        LazyVStack(spacing: 8) {
                            ForEach(series.points.reversed(), id: \.day) { RecoveryDayRow(series: series, point: $0) }
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background(Theme.background)
        .navigationTitle(fourWeeks?.title ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.selection, trigger: selectedDay)
        .onAppear {
            // Kept, not recomputed: every drag over the chart redraws this view.
            guard !started else { return }
            started = true
            fourWeeks = model.recoveryTrends.first { $0.id == seriesID }
            week = model.recoveryWeek.first { $0.id == seriesID }
            if let initialSelection, !(week?.points.contains { Calendar.current.isDate($0.day, inSameDayAs: initialSelection) } ?? false) {
                period = .month
            }
            selection = initialSelection
        }
        .onChange(of: period) {
            // A day picked on the four weeks may lie outside the week.
            guard let day = selectedDay, let first = shown?.points.first?.day else { return }
            if day < Calendar.current.startOfDay(for: first) { selection = nil }
        }
    }

    private var selectedDay: Date? {
        selection.map { Calendar.current.startOfDay(for: $0) }
    }
}

struct RecoveryDayRow: View {
    let series: RecoverySeries
    let point: RecoveryPoint
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        AdaptiveStack(verticalAlignment: .top, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                statusSymbol.frame(width: 14)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(Fmt.day(point.day)).font(.subheadline.weight(.semibold))
                        if let marker = point.marker {
                            Text(marker == .ill ? LocalizedStringKey("Ill") : LocalizedStringKey("Match"))
                                .font(.caption2.weight(.semibold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 1)
                                .background(Theme.raised, in: Capsule())
                                .foregroundStyle(Theme.secondary)
                        }
                    }
                    if let note = point.note {
                        Text(note)
                            .font(.footnote)
                            .foregroundStyle(point.status == .deviation ? Theme.heart : Theme.secondary)
                    }
                    if let usual = series.usualText(quoted) {
                        Text(verbatim: usual)
                            .font(.caption)
                            .foregroundStyle(Theme.secondary)
                            .monospacedDigit()
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            VStack(alignment: typeSize.isAccessibilitySize ? .leading : .trailing, spacing: 2) {
                Text(series.valueText(quoted)).font(.subheadline.bold()).monospacedDigit()
                if let measured = point.measured {
                    Text("That day: \(series.valueText(measured))")
                        .font(.caption)
                        .foregroundStyle(Theme.secondary)
                        .monospacedDigit()
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.button, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: point.day.formatted(.dateTime.weekday(.wide).day().month(.wide))))
        .accessibilityValue(Text(verbatim: series.spokenDay(point)))
    }

    private var quoted: RecoveryQuote { series.quote(point) }

    @ViewBuilder
    private var statusSymbol: some View {
        switch point.status {
        case .deviation:
            Image(systemName: "triangle.fill").font(.system(size: 10)).foregroundStyle(Theme.heartZones[3])
        case .expected:
            Image(systemName: "circle.fill").font(.system(size: 8)).foregroundStyle(Theme.secondary)
        default:
            Color.clear.frame(height: 1)
        }
    }
}

extension RecoverySeries {
    func valueText(_ value: Double, digits: Int? = nil) -> String {
        let number = Fmt.number(value, digits: digits ?? self.digits)
        return unit.hasPrefix("/") ? number + unit : number + " " + Fmt.unit(unit)
    }

    func valueText(_ quote: RecoveryQuote) -> String {
        valueText(quote.value, digits: quote.digits)
    }

    /// "Your usual: 51 bpm–57 bpm" with the numbers of `quote`, so they agree with the value beside them.
    func usualText(_ quote: RecoveryQuote) -> String? {
        guard let usual = quote.usual else { return nil }
        return String(localized: "Your usual: \(valueText(usual.lowerBound, digits: quote.digits))–\(valueText(usual.upperBound, digits: quote.digits))")
    }

    /// The value with its unit written out, as VoiceOver says it.
    func spokenValue(_ value: Double, digits: Int? = nil) -> String {
        let digits = digits ?? self.digits
        switch unit {
        case "h": return Spoken.measurement(value, UnitDuration.hours, digits: digits)
        case "ms": return Spoken.measurement(value, UnitDuration.milliseconds, digits: digits)
        case "bpm": return digits == 0 ? Spoken.bpm(value) : valueText(value, digits: digits)
        case "/25": return String(localized: "\(Int(value.rounded())) of 25")
        default: return valueText(value, digits: digits)
        }
    }

    /// `usualText` with the units written out, as VoiceOver says it.
    func spokenUsual(_ quote: RecoveryQuote) -> String? {
        guard let usual = quote.usual else { return nil }
        let low = spokenValue(usual.lowerBound, digits: quote.digits), high = spokenValue(usual.upperBound, digits: quote.digits)
        return String(localized: "Your usual: \(low)–\(high)")
    }

    /// What VoiceOver says for a day: the value, that day's own measurement, the usual range and the verdict.
    func spokenDay(_ point: RecoveryPoint) -> String {
        let quoted = quote(point)
        var parts = [spokenValue(quoted.value, digits: quoted.digits)]
        if let measured = point.measured { parts.append(String(localized: "That day: \(spokenValue(measured))")) }
        if let usual = spokenUsual(quoted) { parts.append(usual) }
        if point.status == .deviation { parts.append(String(localized: "Off")) }
        if let note = point.note { parts.append(note) }
        if point.marker == .ill {
            parts.append(String(localized: "Ill"))
        } else if point.marker != nil {
            parts.append(String(localized: "Match"))
        }
        return parts.joined(separator: ", ")
    }
}
