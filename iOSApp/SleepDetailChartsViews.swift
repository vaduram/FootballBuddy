import AppCore
import SwiftUI

/// The last 14 nights on the Sleep sheet: time asleep with the stages stacked and what the watch measured during sleep, each
/// against the player's own usual band. Charts only, no verdicts (SLEEP_CHARTS.md).
struct SleepDetailChartsSection: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let charts = model.sleepDetailCharts
        if !charts.isEmpty {
            Divider().overlay(Theme.divider)
            VStack(alignment: .leading, spacing: 14) {
                Text("LAST 14 NIGHTS").font(.caption.weight(.bold)).kerning(0.8).foregroundStyle(Theme.secondary)
                if charts.stacks.count > 1 {
                    SleepStackCard(charts: charts)
                }
                ForEach(charts.series) { series in
                    SleepSeriesCard(series: series)
                }
                Text("Measured by your watch or another device, not a medical measurement. The shaded band is your usual range from your own nights.")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .id("sleepCharts")
        }
    }
}

struct ChartCard<Content: View>: View {
    let title: LocalizedStringKey
    var subtitle: LocalizedStringKey?
    let value: String?
    let usual: String?
    /// How to read the chart, behind an ⓘ next to the title.
    var about: [String] = []
    var aboutTitle = ""
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            TrailingRow {
                Text(title).font(.subheadline.weight(.semibold))
                if !about.isEmpty {
                    InfoTextButton(title: aboutTitle, lines: about)
                        .padding(.vertical, -10)
                }
            } trailing: {
                if let value {
                    Text(verbatim: value).font(.headline).monospacedDigit()
                }
            }
            if let subtitle {
                Text(subtitle).font(.caption).foregroundStyle(Theme.secondary)
            }
            content
            if let usual {
                Text(verbatim: usual).font(.caption).foregroundStyle(Theme.secondary)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.row, style: .continuous))
        // Combined, the card would swallow its ⓘ.
        .accessibilityElement(children: about.isEmpty ? .combine : .contain)
    }
}

struct DateCaptions: View {
    let first: Date?
    let last: Date?

    var body: some View {
        HStack {
            if let first { Text(first, format: Format.dayMonthStyle()) }
            Spacer()
            if let last { Text(last, format: Format.dayMonthStyle()) }
        }
        .font(.caption2)
        .foregroundStyle(Theme.secondary)
        .accessibilityHidden(true)
    }
}

private struct UsualBand: View {
    let band: ClosedRange<Double>
    let bottom: Double
    let range: Double
    let height: CGFloat

    var body: some View {
        let y = { (value: Double) -> CGFloat in height * CGFloat((value - bottom) / range) }
        Rectangle()
            .fill(Theme.accent.opacity(0.16))
            .overlay(alignment: .top) { Rectangle().fill(Theme.accent.opacity(0.6)).frame(height: 1) }
            .overlay(alignment: .bottom) { Rectangle().fill(Theme.accent.opacity(0.6)).frame(height: 1) }
            .frame(height: max(1, y(band.upperBound) - y(band.lowerBound)))
            .offset(y: -y(band.lowerBound))
    }
}

/// Time asleep per night, the stages stacked bottom to top: deep, core, REM, awake.
private struct SleepStackCard: View {
    let charts: SleepDetailCharts

    var body: some View {
        let t = L10n.strings(.current)
        let last = charts.stacks.last
        ChartCard(title: "Time asleep", value: last.map { t.hours(Int(($0.asleepSeconds / 60).rounded())) },
                  usual: charts.usualHours.map { String(localized: "Your usual: \(Fmt.number($0.lowerBound, digits: 1))–\(Fmt.number($0.upperBound, digits: 1) + " h")") }) {
            SleepStackChart(stacks: charts.stacks, band: charts.usualHours)
            DateCaptions(first: charts.stacks.first?.day, last: last?.day)
            HStack(spacing: 12) {
                ForEach(SleepStage.allCases) { stage in
                    HStack(spacing: 4) {
                        Circle().fill(SleepStageStyle.color(stage)).frame(width: 8, height: 8)
                        Text(verbatim: L10n.sleepStages.name(stage)).font(.caption2).foregroundStyle(Theme.secondary)
                    }
                }
            }
            .accessibilityHidden(true)
        }
    }
}

private struct SleepStackChart: View {
    let stacks: [SleepNightStack]
    let band: ClosedRange<Double>?

    var body: some View {
        let hours = stacks.map { stackHours($0) }
        let top = max(hours.max() ?? 1, band?.upperBound ?? 0) + 0.5
        let bottom = 0.0
        GeometryReader { geometry in
            let height = geometry.size.height
            let scale = height / CGFloat(top - bottom)
            ZStack(alignment: .bottomLeading) {
                HStack(alignment: .bottom, spacing: 4) {
                    ForEach(Array(stacks.enumerated()), id: \.offset) { index, stack in
                        VStack(spacing: 0) {
                            if let stages = stack.stages {
                                segment(.awake, stages, scale)
                                segment(.rem, stages, scale)
                                segment(.core, stages, scale)
                                segment(.deep, stages, scale)
                            } else {
                                Theme.sleepCore.opacity(0.5).frame(height: CGFloat(stack.asleepSeconds / 3600) * scale)
                            }
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 3))
                        .opacity(index == stacks.count - 1 ? 1 : 0.75)
                    }
                }
                if let band {
                    UsualBand(band: band, bottom: bottom, range: top - bottom, height: height)
                }
            }
            .frame(width: geometry.size.width, height: height, alignment: .bottomLeading)
        }
        .frame(height: 96)
        .accessibilityHidden(true)
    }

    private func stackHours(_ stack: SleepNightStack) -> Double {
        guard let stages = stack.stages else { return stack.asleepSeconds / 3600 }
        return SleepStage.allCases.map { stages.seconds($0) }.reduce(0, +) / 3600
    }

    @ViewBuilder
    private func segment(_ stage: SleepStage, _ stages: SleepStageBreakdown, _ scale: CGFloat) -> some View {
        let seconds = stages.seconds(stage)
        if seconds > 0 {
            SleepStageStyle.color(stage).frame(height: CGFloat(seconds / 3600) * scale)
        }
    }
}

/// One measured series: a dot per night, joined where the nights are next to each other, over the usual band.
private struct SleepSeriesCard: View {
    let series: SleepSeries

    var body: some View {
        let latest = series.latest?.value
        ChartCard(title: title, subtitle: subtitle, value: latest.map(format),
                  usual: series.usual.map { String(localized: "Your usual: \(formatNumber($0.lowerBound))–\(formatNumber($0.upperBound) + unitSuffix)") },
                  about: about, aboutTitle: aboutTitle) {
            SleepSeriesChart(values: series.values, usual: series.usual, color: color)
            DateCaptions(first: series.values.first?.day, last: series.values.last?.day)
        }
    }

    private var aboutTitle: String {
        series.kind == .heartRateVariability ? String(localized: "HRV during sleep") : String(localized: "Heart rate during sleep")
    }

    private var about: [String] {
        switch series.kind {
        case .heartRateVariability:
            [String(localized: "Your watch measures HRV at random moments, so one night is noisy and reads lower than a chest strap. Look at the trend, not one night.")]
        case .nightHeartRate:
            [String(localized: "The middle value while you slept. A late match, alcohol, heat or an illness can raise it for a night.")]
        default:
            []
        }
    }

    private var title: LocalizedStringKey {
        switch series.kind {
        case .heartRateVariability: "HRV during sleep"
        case .respiratoryRate: "Breathing during sleep"
        case .wristTemperature: "Wrist temperature"
        case .oxygenSaturation: "Blood oxygen"
        case .restingHeartRate: "Resting heart rate"
        case .nightHeartRate: "Heart rate during sleep"
        }
    }

    private var subtitle: LocalizedStringKey? {
        series.kind == .wristTemperature ? "Difference from your usual" : nil
    }

    private var color: Color {
        switch series.kind {
        case .heartRateVariability: Theme.sleepREM
        case .respiratoryRate: Theme.sleepCore
        case .wristTemperature: Theme.heartZones[2]
        case .oxygenSaturation: Theme.sleepDeep
        case .restingHeartRate, .nightHeartRate: Theme.heart
        }
    }

    private var unitSuffix: String {
        switch series.kind {
        case .heartRateVariability: " ms"
        case .respiratoryRate: " " + String(localized: "breaths/min")
        case .wristTemperature: " °C"
        case .oxygenSaturation: " %"
        case .restingHeartRate, .nightHeartRate: " " + String(localized: "bpm")
        }
    }

    private func formatNumber(_ value: Double) -> String {
        switch series.kind {
        case .heartRateVariability, .restingHeartRate, .nightHeartRate, .oxygenSaturation: Fmt.number(value, digits: series.kind == .oxygenSaturation ? 1 : 0)
        case .respiratoryRate: Fmt.number(value, digits: 1)
        case .wristTemperature: value.formatted(.number.precision(.fractionLength(1)).grouping(.never).sign(strategy: .always()))
        }
    }

    private func format(_ value: Double) -> String { formatNumber(value) + unitSuffix }
}

struct SleepSeriesChart: View {
    let values: [NightValue]
    let usual: ClosedRange<Double>?
    let color: Color

    var body: some View {
        let known = values.compactMap(\.value)
        let low = min(known.min() ?? 0, usual?.lowerBound ?? .infinity)
        let high = max(known.max() ?? 1, usual?.upperBound ?? -.infinity)
        let pad = max((high - low) * 0.15, 0.001)
        let bottom = low - pad
        let range = (high + pad) - bottom
        GeometryReader { geometry in
            let width = geometry.size.width
            let height = geometry.size.height
            let step = width / CGFloat(max(values.count, 1))
            let point = { (index: Int, value: Double) -> CGPoint in
                CGPoint(x: step * (CGFloat(index) + 0.5), y: height - height * CGFloat((value - bottom) / range))
            }
            ZStack(alignment: .bottomLeading) {
                if let band = usual {
                    UsualBand(band: band, bottom: bottom, range: range, height: height)
                }
                Path { path in
                    var previous: Int?
                    for (index, night) in values.enumerated() {
                        guard let value = night.value else { previous = nil; continue }
                        if previous != nil { path.addLine(to: point(index, value)) } else { path.move(to: point(index, value)) }
                        previous = index
                    }
                }
                .stroke(color.opacity(0.6), style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
                ForEach(Array(values.enumerated()), id: \.offset) { index, night in
                    if let value = night.value {
                        let isLast = night.day == values.last { $0.value != nil }?.day
                        Circle()
                            .fill(color)
                            .frame(width: isLast ? 10 : 6, height: isLast ? 10 : 6)
                            .position(point(index, value))
                    }
                }
            }
            .frame(width: width, height: height, alignment: .bottomLeading)
        }
        .frame(height: 72)
        .accessibilityHidden(true)
    }
}
