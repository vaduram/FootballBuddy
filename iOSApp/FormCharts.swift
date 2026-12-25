import AppCore
import Charts
import SwiftUI

// The charts of the Form tab. A finger on one shows the numbers under it and dims the rest. Each keeps its own
// selection, so a drag redraws the chart and not the whole tab.

/// Training and match load per week.
struct WeeklyLoadChart: View {
    let weeks: [WeekTotal]
    /// Demo screen `trendsweek`: the week chosen without a touch.
    var demoWeek: Date?
    @Environment(\.calendar) private var calendar
    @State private var selection: Date?

    private var selected: WeekTotal? {
        guard let selection else { return nil }
        return weeks.last { $0.start <= selection } ?? weeks.first
    }

    var body: some View {
        // The chart prints these values in its legend as they are.
        let training = String(localized: "Training"), match = String(localized: "Match")
        let weekCalendar = Trends.chartCalendar(device: calendar)
        let selected = selected
        Chart {
            ForEach(weeks, id: \.start) { week in
                let opacity = selected == nil || selected?.start == week.start ? 1 : 0.35
                BarMark(x: .value("Week", week.start, unit: .weekOfYear, calendar: weekCalendar), y: .value("Load", week.training))
                    .foregroundStyle(by: .value("Kind", training))
                    .opacity(opacity)
                    .accessibilityLabel(Text(verbatim: Self.name(week)))
                    .accessibilityValue(Text("Training \(Int(week.training.rounded()))"))
                BarMark(x: .value("Week", week.start, unit: .weekOfYear, calendar: weekCalendar), y: .value("Load", week.match))
                    .foregroundStyle(by: .value("Kind", match))
                    .opacity(opacity)
                    .accessibilityLabel(Text(verbatim: Self.name(week)))
                    .accessibilityValue(Text("Match \(Int(week.match.rounded()))"))
            }
            if let selected {
                RuleMark(x: .value("Selected", selected.start, unit: .weekOfYear, calendar: weekCalendar))
                    .foregroundStyle(.clear)
                    .annotation(position: .top, spacing: 4, overflowResolution: .init(x: .fit(to: .chart), y: .disabled)) {
                        ChartBubble(title: Self.name(selected), value: "\(Int((selected.training + selected.match).rounded()))") {
                            if selected.match > 0 {
                                HStack(spacing: 8) {
                                    Text("Training \(Int(selected.training.rounded()))")
                                    Text("Match \(Int(selected.match.rounded()))")
                                }
                            }
                        }
                    }
                    .accessibilityHidden(true)
            }
        }
        .chartForegroundStyleScale([training: Theme.seriesA, match: Theme.seriesB])
        .chartLegend(position: .top, alignment: .leading)
        .chartXSelection(value: $selection)
        .environment(\.calendar, weekCalendar)
        .frame(height: 160)
        .sensoryFeedback(.selection, trigger: selected?.start)
        .onAppear { if let demoWeek { selection = demoWeek } }
    }

    private static func name(_ week: WeekTotal) -> String {
        String(localized: "Week of \(week.start.formatted(.dateTime.day().month(.wide)))")
    }
}

/// The top speed of the last sessions, oldest first, with the record as a line.
struct TopSpeedChart: View {
    let sessions: [SessionSummary]
    let best: Double?
    @State private var selection: Double?

    var body: some View {
        let selected = sessions.index(at: selection)
        Chart {
            ForEach(Array(sessions.enumerated()), id: \.offset) { index, summary in
                LineMark(x: .value("Session", index), y: .value("km/h", summary.robustTopSpeed * 3.6))
                    .foregroundStyle(Theme.speedZones[3])
                    .accessibilityHidden(true)
                PointMark(x: .value("Session", index), y: .value("km/h", summary.robustTopSpeed * 3.6))
                    .foregroundStyle(Theme.speedZones[3])
                    .symbolSize(index == selected ? 110 : 36)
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
            if let selected {
                SessionRule(index: selected, summary: sessions[selected],
                            value: "\(Fmt.number(sessions[selected].robustTopSpeed * 3.6, digits: 1)) km/h")
            }
        }
        .chartXAxis(.hidden)
        .chartYScale(domain: .automatic(includesZero: false))
        .chartXSelection(value: $selection)
        .frame(height: 150)
        .sensoryFeedback(.selection, trigger: selected)
    }
}

/// The distance of the last matches, oldest first.
struct MatchDistanceChart: View {
    let matches: [SessionSummary]
    @State private var selection: Double?

    var body: some View {
        let selected = matches.index(at: selection)
        Chart {
            ForEach(Array(matches.enumerated()), id: \.offset) { index, summary in
                BarMark(x: .value("Match", index), y: .value("km", summary.meters / 1000))
                    .foregroundStyle(index == matches.count - 1 ? Theme.speedZones[4] : Theme.speedZones[1])
                    .opacity(selected == nil || selected == index ? 1 : 0.35)
                    .cornerRadius(3)
                    .accessibilityLabel(Text(verbatim: "\(Fmt.day(summary.startDate)), \(summary.name)"))
                    .accessibilityValue(Text(verbatim: Spoken.km(summary.meters)))
            }
            if let selected {
                SessionRule(index: selected, summary: matches[selected],
                            value: "\(Fmt.number(matches[selected].meters / 1000, digits: 2)) km")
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
        .chartXSelection(value: $selection)
        .frame(height: 140)
        .sensoryFeedback(.selection, trigger: selected)
    }
}

private extension Array {
    /// The element nearest to a place on a chart whose x is the element's index.
    func index(at place: Double?) -> Int? {
        guard let place, !isEmpty else { return nil }
        return Swift.min(Swift.max(Int(place.rounded()), 0), count - 1)
    }
}

/// The chosen session's bubble above the chart.
private struct SessionRule: ChartContent {
    let index: Int
    let summary: SessionSummary
    let value: String

    var body: some ChartContent {
        RuleMark(x: .value("Selected", index))
            .foregroundStyle(.clear)
            .annotation(position: .top, spacing: 4, overflowResolution: .init(x: .fit(to: .chart), y: .disabled)) {
                ChartBubble(title: Fmt.day(summary.startDate), value: value) { Text(verbatim: summary.name).lineLimit(1) }
            }
            .accessibilityHidden(true)
    }
}

private struct ChartBubble<Detail: View>: View {
    let title: String
    let value: String
    @ViewBuilder let detail: Detail

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: title).font(.caption).foregroundStyle(Theme.secondary)
            Text(verbatim: value).font(.headline)
            detail.font(.caption).foregroundStyle(Theme.secondary)
        }
        .monospacedDigit()
        .frame(maxWidth: 220, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Theme.raised, in: RoundedRectangle(cornerRadius: Corner.chip, style: .continuous))
        // Above the chart there is room for a few lines only, as in `RecoveryDayBubble`.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }
}
