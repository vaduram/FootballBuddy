import AppCore
import Charts
import SwiftUI

/// The readiness number of the chosen period on the Recovery screen, with dashed lines where the colour changes.
struct ReadinessScoreTrendCard: View {
    let days: Int
    @Environment(AppModel.self) private var model

    private var strings: ScoreStrings { L10n.score }

    var body: some View {
        let trend = model.readinessScoreTrend(days: days)
        let lines = ReadinessScoring.colourLines
        Card {
            TrailingRow(alignment: .center, spacing: 8) {
                Text(strings.name).font(.headline).accessibilityAddTraits(.isHeader)
                MetricInfoButton(explanation: MetricGuide.readinessScore)
                    .padding(.vertical, -12)
                    .padding(.leading, -8)
            } trailing: {
                if let latest = trend.points.last {
                    // A day without a number (ill, too few signs) leaves the last point older than today: it carries its day.
                    let today = Calendar.current.isDateInToday(latest.day)
                    Text(today ? strings.outOf100(latest.value)
                         : "\(latest.day.formatted(.dateTime.weekday(.abbreviated))) \(strings.outOf100(latest.value))")
                        .font(.headline)
                        .monospacedDigit()
                        .accessibilityLabel(today ? Text("\(latest.value) out of 100")
                                            : Text(verbatim: "\(latest.day.formatted(.dateTime.weekday(.wide))), ") + Text("\(latest.value) out of 100"))
                }
            }
            Text(strings.trendNote)
                .font(.subheadline)
                .foregroundStyle(Theme.secondary)
            if trend.points.isEmpty {
                Text(trend.caption)
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondary)
                    .frame(maxWidth: .infinity, minHeight: 72)
            } else {
                // Each day says its number and colour; the caption under the chart sums them up.
                ReadinessScoreChart(trend: trend, days: days)
                    .frame(height: 150)
                legend(trend)
                Text(trend.caption)
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
                if lines.count == 2 {
                    Text(strings.trendLines(lines[0], lines[1]))
                        .font(.footnote)
                        .foregroundStyle(Theme.secondary)
                }
            }
        }
    }

    private func legend(_ trend: ReadinessScoreTrend) -> some View {
        FittingStack(spacing: 14, stackedSpacing: 4) {
            item(Text(strings.legendNumber)) {
                Capsule().fill(Theme.accent).frame(width: 14, height: 3)
            }
            // The shape says the level, so the colour is never the only sign of it.
            ForEach([ReadinessLevel.green, .orange, .red], id: \.self) { level in
                if trend.points.contains(where: { $0.level == level }) {
                    item(Text(ReadinessBadge.title(level, ill: false))) {
                        LevelMark(level: level, provisional: false)
                    }
                }
            }
            if trend.points.contains(where: \.provisional) {
                item(Text(strings.legendProvisional)) {
                    Circle().stroke(Theme.secondary, lineWidth: 1.5).frame(width: 7, height: 7)
                }
            }
            if trend.markers.contains(where: { $0.marker != .ill }) {
                item(Text("Match")) {
                    Rectangle().fill(Theme.secondary.opacity(0.25)).frame(width: 5, height: 10)
                }
            }
            if trend.markers.contains(where: { $0.marker == .ill }) {
                item(Text("Ill")) {
                    Rectangle().fill(Theme.heart.opacity(0.35)).frame(width: 5, height: 10)
                }
            }
        }
        .font(.caption2)
        .foregroundStyle(Theme.secondary)
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .accessibilityHidden(true)
    }

    private func item<Swatch: View>(_ label: Text, @ViewBuilder swatch: () -> Swatch) -> some View {
        HStack(spacing: 4) {
            swatch()
            label
        }
    }
}

/// The number day by day on the fixed 0–100 scale; the line breaks over days without a number.
struct ReadinessScoreChart: View {
    let trend: ReadinessScoreTrend
    let days: Int
    @Environment(\.dynamicTypeSize) private var typeSize

    private struct Segmented {
        var point: ReadinessScorePoint
        var segment: Int
    }

    /// Consecutive days share a segment, so the line does not bridge an ill day.
    private var segments: [Segmented] {
        var segment = 0
        var previous: Date?
        return trend.points.map { point in
            if let previous, let days = Calendar.current.dateComponents([.day], from: previous, to: point.day).day, days > 1 {
                segment += 1
            }
            previous = point.day
            return Segmented(point: point, segment: segment)
        }
    }

    var body: some View {
        let label = L10n.score.legendNumber
        let axisValues: [Int] = [0] + ReadinessScoring.colourLines.sorted() + [100]
        Chart {
            ForEach(trend.markers, id: \.day) { marked in
                RuleMark(x: .value("Day", marked.day, unit: .day))
                    .foregroundStyle(marked.marker == .ill ? Theme.heart.opacity(0.35) : Theme.secondary.opacity(0.25))
                    .lineStyle(StrokeStyle(lineWidth: 6))
                    .accessibilityHidden(true)
            }
            ForEach(ReadinessScoring.colourLines, id: \.self) { line in
                RuleMark(y: .value("Colour line", line))
                    .foregroundStyle(Theme.secondary)
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                    .accessibilityHidden(true)
            }
            ForEach(segments, id: \.point.day) { item in
                LineMark(x: .value("Day", item.point.day, unit: .day), y: .value(label, item.point.value),
                         series: .value("Segment", item.segment))
                    .foregroundStyle(Theme.accent)
                    .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                    .accessibilityHidden(true)
            }
            ForEach(trend.points, id: \.day) { point in
                PointMark(x: .value("Day", point.day, unit: .day), y: .value(label, point.value))
                    .symbol {
                        LevelMark(level: point.level, provisional: point.provisional)
                    }
                    .accessibilityLabel(Text(verbatim: Fmt.day(point.day)))
                    .accessibilityValue(Text(verbatim: spoken(point)))
            }
        }
        .chartYScale(domain: 0...100)
        .chartXAxis {
            // Every second week in digits at accessibility sizes: weekly dates ran into each other.
            let week = days <= RecoveryTrends.weekDays
            AxisMarks(values: .stride(by: .day, count: (week ? 1 : 7) * (typeSize.isAccessibilitySize ? 2 : 1))) { _ in
                AxisGridLine().foregroundStyle(Theme.divider)
                AxisValueLabel(format: week ? .dateTime.weekday(.abbreviated)
                               : typeSize.isAccessibilitySize ? .dateTime.day().month(.defaultDigits) : .dateTime.day().month(.abbreviated))
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: axisValues) { _ in
                AxisGridLine().foregroundStyle(Theme.divider)
                AxisValueLabel()
            }
        }
    }

    /// "64 out of 100, Go easier, No check-in, Match": the colour of the dot in words.
    private func spoken(_ point: ReadinessScorePoint) -> String {
        var parts = [String(localized: "\(point.value) out of 100"), ReadinessBadge.title(point.level, ill: false)]
        if point.provisional { parts.append(L10n.score.legendProvisional) }
        if point.marker == .ill {
            parts.append(String(localized: "Ill"))
        } else if point.marker != nil {
            parts.append(String(localized: "Match"))
        }
        return parts.joined(separator: ", ")
    }
}

/// A day of the score chart: a circle for a ready day, a square for a go-easier day and a triangle for an easy day, filled in the
/// light's colour. The orange and red fills are close, so the shape is what tells them apart.
private struct LevelMark: View {
    let level: ReadinessLevel
    let provisional: Bool

    var body: some View {
        mark.frame(width: 9, height: 9)
    }

    @ViewBuilder private var mark: some View {
        let fill = provisional ? Theme.surface : level.fill
        switch level {
        case .green, .unknown:
            Circle().fill(fill).overlay(Circle().stroke(level.fill, lineWidth: 1.5))
        case .orange:
            RoundedRectangle(cornerRadius: 1.5).fill(fill)
                .overlay(RoundedRectangle(cornerRadius: 1.5).stroke(level.fill, lineWidth: 1.5))
        case .red:
            LevelTriangle().fill(fill).overlay(LevelTriangle().stroke(level.fill, lineWidth: 1.5))
        }
    }
}

private struct LevelTriangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
