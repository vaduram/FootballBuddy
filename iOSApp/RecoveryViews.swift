import AppCore
import Charts
import SwiftUI

struct RecoveryView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("The last four weeks of the signs behind Today's readiness, each against your own usual range.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondary)
                ReadinessScoreTrendCard()
                let trends = model.recoveryTrends
                let half = (trends.count + 1) / 2
                AdaptiveColumns {
                    ForEach(trends.prefix(half)) { RecoveryChartCard(series: $0) }
                } trailing: {
                    ForEach(trends.dropFirst(half)) { RecoveryChartCard(series: $0) }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background(Theme.background)
        .navigationTitle("Recovery")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable { await model.refreshHealth() }
    }
}

struct RecoveryChartCard: View {
    let series: RecoverySeries

    private var digits: Int { series.id == "sleep" ? 1 : 0 }
    private var averaged: Bool { series.points.contains { $0.measured != nil } }

    var body: some View {
        Card {
            HStack(alignment: .center, spacing: 8) {
                Text(series.title).font(.headline)
                if let info = MetricGuide.explanation(forComponent: series.id) {
                    MetricInfoButton(explanation: info)
                        .padding(.vertical, -12)
                        .padding(.leading, -8)
                }
                Spacer()
                if let latest = series.points.last {
                    Text(valueText(latest.value))
                        .font(.headline)
                        .monospacedDigit()
                }
            }
            if let usual = series.points.last(where: { $0.usual != nil })?.usual {
                Text("Your usual: \(valueText(usual.lowerBound))–\(valueText(usual.upperBound))")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.secondary)
                    .monospacedDigit()
            }
            if series.points.isEmpty {
                Text(series.caption)
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondary)
                    .frame(maxWidth: .infinity, minHeight: 72)
            } else {
                chart
                    .frame(height: 150)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(series.title), last four weeks")
                    .accessibilityValue(series.caption)
                legend
                Text(series.caption)
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
            }
        }
    }

    private var chart: some View {
        let off = series.points.filter { $0.status == .deviation }
        let expected = series.points.filter { $0.status == .expected }
        let marked = series.points.filter { $0.marker != nil }
        return Chart {
            ForEach(marked, id: \.day) { point in
                RuleMark(x: .value("Day", point.day, unit: .day))
                    .foregroundStyle(point.marker == .ill ? Theme.heart.opacity(0.35) : Theme.secondary.opacity(0.25))
                    .lineStyle(StrokeStyle(lineWidth: 6))
            }
            ForEach(series.points, id: \.day) { point in
                if let usual = point.usual {
                    AreaMark(
                        x: .value("Day", point.day, unit: .day),
                        yStart: .value("Usual low", usual.lowerBound),
                        yEnd: .value("Usual high", usual.upperBound)
                    )
                    .foregroundStyle(Theme.text.opacity(0.10))
                }
            }
            ForEach(series.references, id: \.label) { reference in
                RuleMark(y: .value("Guide", reference.value))
                    .foregroundStyle(Theme.secondary)
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                    .annotation(position: .bottom, alignment: .leading) {
                        Text(reference.label).font(.caption2).foregroundStyle(Theme.secondary)
                    }
            }
            if let alert = series.points.last?.alert {
                RuleMark(y: .value("Alert", alert))
                    .foregroundStyle(Theme.heartZones[3].opacity(0.6))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [2, 3]))
            }
            ForEach(series.points, id: \.day) { point in
                if let measured = point.measured {
                    PointMark(x: .value("Day", point.day, unit: .day), y: .value("Measured", measured))
                        .symbolSize(14)
                        .foregroundStyle(Theme.secondary.opacity(0.7))
                }
            }
            ForEach(series.points, id: \.day) { point in
                LineMark(x: .value("Day", point.day, unit: .day), y: .value(series.valueLabel, point.value))
                    .foregroundStyle(Theme.accent)
                    .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                    .interpolationMethod(.linear)
            }
            ForEach(off, id: \.day) { point in
                PointMark(x: .value("Day", point.day, unit: .day), y: .value(series.valueLabel, point.value))
                    .symbol(.triangle)
                    .symbolSize(70)
                    .foregroundStyle(Theme.heartZones[3])
            }
            ForEach(expected, id: \.day) { point in
                PointMark(x: .value("Day", point.day, unit: .day), y: .value(series.valueLabel, point.value))
                    .symbol(.circle)
                    .symbolSize(50)
                    .foregroundStyle(Theme.secondary)
            }
        }
        .chartYScale(domain: domain)
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: 7)) { _ in
                AxisGridLine().foregroundStyle(Theme.divider)
                AxisValueLabel(format: .dateTime.day().month(.abbreviated))
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { _ in
                AxisGridLine().foregroundStyle(Theme.divider)
                AxisValueLabel()
            }
        }
    }

    /// Beside each other while they fit, else one under another so none is cut off at large text sizes.
    private var legend: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 14) { legendItems }
            VStack(alignment: .leading, spacing: 4) { legendItems }
        }
        .font(.caption2)
        .foregroundStyle(Theme.secondary)
        // The chart's own summary says what the marks mean.
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var legendItems: some View {
        Group {
            legendItem(Text(series.valueLabel)) {
                Capsule().fill(Theme.accent).frame(width: 14, height: 3)
            }
            legendItem(Text("Usual range")) {
                RoundedRectangle(cornerRadius: 2).fill(Theme.text.opacity(0.18)).frame(width: 12, height: 10)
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
        .lineLimit(1)
    }

    private func legendItem<Swatch: View>(_ label: Text, @ViewBuilder swatch: () -> Swatch) -> some View {
        HStack(spacing: 4) {
            swatch()
            label
        }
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

    private func valueText(_ value: Double) -> String {
        let number = Fmt.number(value, digits: digits)
        return series.unit.hasPrefix("/") ? number + series.unit : number + " " + series.unit
    }
}
