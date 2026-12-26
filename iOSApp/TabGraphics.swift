import AppCore
import Charts
import SwiftUI

/// A small line of real values, oldest first; the last one gets a dot.
struct Sparkline: View {
    let values: [Double]
    var tint: Color = Theme.accent

    var body: some View {
        let low = values.min() ?? 0
        let span = max((values.max() ?? 1) - low, 0.0001)
        GeometryReader { geo in
            let inset: CGFloat = 4
            let w = geo.size.width - inset * 2, h = geo.size.height - inset * 2
            let point = { (i: Int) -> CGPoint in
                CGPoint(x: inset + w * CGFloat(i) / CGFloat(max(values.count - 1, 1)),
                        y: inset + h * (1 - CGFloat((values[i] - low) / span)))
            }
            ZStack {
                Path { path in
                    for i in values.indices { i == 0 ? path.move(to: point(i)) : path.addLine(to: point(i)) }
                }
                .stroke(tint, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                if !values.isEmpty {
                    Circle().fill(tint).frame(width: 7, height: 7).position(point(values.count - 1))
                }
            }
        }
        .accessibilityHidden(true)
    }
}

extension ActivityKind {
    var tint: Color { Theme.activity(activityColor) }
}

/// The last eight weeks of load in the Sessions chart's colours (training green, matches blue) against the usual week
/// as a dashed line.
struct EightWeekLoad: View {
    let weeks: [WeekTotal]
    let usual: Double?

    var body: some View {
        let calendar = Trends.weekCalendar()
        let training = String(localized: "Training"), match = String(localized: "Match")
        VStack(spacing: 6) {
        Chart {
            ForEach(weeks, id: \.start) { week in
                BarMark(x: .value("Week", week.start, unit: .weekOfYear, calendar: calendar), y: .value("Load", week.training))
                    .foregroundStyle(by: .value("Kind", training))
                BarMark(x: .value("Week", week.start, unit: .weekOfYear, calendar: calendar), y: .value("Load", week.match))
                    .foregroundStyle(by: .value("Kind", match))
            }
            if let usual {
                RuleMark(y: .value("Usual", usual))
                    .foregroundStyle(Theme.text)
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
            }
        }
        .chartForegroundStyleScale([training: Theme.activity(.training), match: Theme.activity(.match)])
        .chartLegend(position: .top, alignment: .leading)
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .environment(\.calendar, calendar)
        .frame(height: 104)
        .accessibilityLabel(Text("Weekly load"))
        .accessibilityValue(Text(verbatim: weeks.map { String(Int($0.total.rounded())) }.joined(separator: ", ")))
        HStack {
            Text("8 weeks")
            Spacer()
            if usual != nil {
                HStack(spacing: 5) {
                    Path { $0.move(to: CGPoint(x: 0, y: 0)); $0.addLine(to: CGPoint(x: 14, y: 0)) }
                        .stroke(Theme.text, style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
                        .frame(width: 14, height: 2)
                    Text("Usual")
                }
            }
        }
        .font(.caption)
        .foregroundStyle(Theme.secondary)
        .accessibilityHidden(true)
        }
    }
}

/// The first records as tiles; opens the full list.
struct RecordsTilesLink: View {
    let records: [PersonalRecord]

    private static func mark(_ id: String) -> (symbol: String, tint: Color) {
        switch id {
        case "topSpeed": ("bolt.fill", Theme.accent)
        case "distance": ("point.topleft.down.to.point.bottomright.curvepath", Theme.seriesA)
        case "sprints", "longestSprint": ("hare.fill", Theme.heart)
        case "highSpeed": ("flame.fill", Theme.heart)
        case "weeklyLoad": ("chart.bar.fill", Theme.seriesB)
        default: ("trophy.fill", Theme.accent)
        }
    }

    var body: some View {
        NavigationLink(value: Route.records) {
            Card {
                HStack {
                    Text("Personal records").font(.headline)
                    Spacer()
                    Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(Theme.secondary).accessibilityHidden(true)
                }
                AdaptiveStack(horizontalAlignment: .leading, verticalAlignment: .top, spacing: 8) {
                    ForEach(records.prefix(3)) { record in
                        let mark = Self.mark(record.id)
                        let tint = mark.tint
                        VStack(spacing: 6) {
                            Image(systemName: mark.symbol)
                                .font(.footnote.weight(.semibold)).foregroundStyle(tint)
                                .frame(width: 32, height: 32).background(tint.opacity(0.2), in: Circle())
                                .accessibilityHidden(true)
                            Text(verbatim: "\(Fmt.number(record.value, digits: record.digits)) \(Fmt.unit(record.unit))")
                                .font(.subheadline.bold()).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
                            Text(verbatim: record.title).font(.caption2).foregroundStyle(Theme.secondary)
                                .multilineTextAlignment(.center).lineLimit(2)
                        }
                        .padding(.vertical, 10).padding(.horizontal, 4)
                        .frame(maxWidth: .infinity)
                        .background(Theme.background, in: RoundedRectangle(cornerRadius: Corner.button, style: .continuous))
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
        .buttonStyle(.press)
    }
}
