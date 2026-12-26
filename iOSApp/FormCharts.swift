import AppCore
import Charts
import SwiftUI

// The charts of the Form tab. A finger on one puts the numbers under it into the line above the chart and dims the rest.
// The line is always there, so nothing moves or gets covered. Each chart keeps its own selection, so a drag redraws the
// chart and not the whole tab.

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
        ChartReadout(title: selected.map(Self.name), value: selected.map { "\(Int(($0.training + $0.match).rounded()))" }) {
            if let selected, selected.match > 0 {
                Text("Training \(Int(selected.training.rounded()))")
                Text("Match \(Int(selected.match.rounded()))")
            }
        } resting: {
            Text("Effort × minutes, summed per week")
        }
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
        }
        .chartForegroundStyleScale([training: Theme.activity(.training), match: Theme.activity(.match)])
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
        SessionReadout(summary: selected.map { sessions[$0] } ?? sessions.last) { "\(Fmt.number($0.robustTopSpeed * 3.6, digits: 1)) km/h" }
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
        SessionReadout(summary: selected.map { matches[$0] } ?? matches.last) { "\(Fmt.number($0.meters / 1000, digits: 2)) km" }
        Chart {
            ForEach(Array(matches.enumerated()), id: \.offset) { index, summary in
                BarMark(x: .value("Match", index), y: .value("km", summary.meters / 1000))
                    .foregroundStyle(index == matches.count - 1 ? Theme.speedZones[4] : Theme.speedZones[1])
                    .opacity(selected == nil || selected == index ? 1 : 0.35)
                    .cornerRadius(3)
                    .accessibilityLabel(Text(verbatim: "\(Fmt.day(summary.startDate)), \(summary.name)"))
                    .accessibilityValue(Text(verbatim: Spoken.km(summary.meters)))
            }
        }
        .chartXAxis {
            AxisMarks(values: Array(matches.indices)) { value in
                AxisValueLabel {
                    if let index = value.as(Int.self), matches.indices.contains(index) {
                        Text(Format.dayMonth(matches[index].startDate))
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

/// The session under the finger, the latest one without a touch.
private struct SessionReadout: View {
    let summary: SessionSummary?
    let value: (SessionSummary) -> String

    var body: some View {
        if let summary {
            ChartReadout(title: Fmt.day(summary.startDate), value: value(summary)) {
                Text(verbatim: summary.name)
            } resting: {
                EmptyView()
            }
        }
    }
}

/// One line above a chart. The resting text keeps its place while a finger is down, so the chart does not jump.
struct ChartReadout<Detail: View, Resting: View>: View {
    let title: String?
    let value: String?
    @ViewBuilder let detail: Detail
    @ViewBuilder let resting: Resting

    var body: some View {
        ZStack(alignment: .leading) {
            resting.opacity(value == nil ? 1 : 0)
            if let title, let value {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(verbatim: title)
                    Text(verbatim: value).fontWeight(.bold).foregroundStyle(Theme.text)
                    detail
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .monospacedDigit()
            }
        }
        .font(.footnote)
        .foregroundStyle(Theme.secondary)
        // The marks of the chart say the same to VoiceOver.
        .accessibilityHidden(value != nil)
    }
}
