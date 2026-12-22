import AppCore
import SwiftUI

extension AppModel {
    /// One sign's four weeks (`RecoveryTrends`): "sleep", "restingHR", "hrv" or "wellness".
    func recoverySeries(_ id: String) -> RecoverySeries? {
        recoveryTrends.first { $0.id == id }
    }
}

/// Today's readiness slot. In the morning the night, the number and the recovery as pictures; later in the day one row
/// that opens them. The full readiness card is one tap away (`Route.readiness`).
struct MorningGlance: View {
    let part: DayPart

    var body: some View {
        if part == .morning {
            VStack(alignment: .leading, spacing: 14) {
                SleepGlanceCard()
                // Both cards as tall as the taller one.
                AdaptiveStack(verticalAlignment: .top, spacing: 14) {
                    ReadinessGlanceCard()
                    RecoveryGlanceCard()
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        } else {
            MorningRecapCard()
        }
    }
}

/// A small heading in capitals, as on the design's cards.
private struct GlanceLabel: View {
    let text: String

    var body: some View {
        Text(verbatim: text.uppercased())
            .font(.caption.weight(.bold))
            .kerning(0.8)
            .foregroundStyle(Theme.secondary)
            .accessibilityAddTraits(.isHeader)
    }
}

/// How a sign's day stands against the player's usual range, as a coloured chip.
struct SignStatusChip: View {
    let status: ComponentStatus

    var body: some View {
        Text(title)
            .font(.caption.weight(.bold))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .foregroundStyle(color)
            .background(color.opacity(0.16), in: Capsule())
    }

    private var title: LocalizedStringKey {
        switch status {
        case .normal: "Usual"
        case .expected: "Expected"
        case .deviation: "Off your usual"
        case .insufficientData: "Still learning"
        }
    }

    private var color: Color {
        switch status {
        case .normal: Theme.accent
        case .expected, .insufficientData: Theme.secondary
        case .deviation: Theme.heartZones[3]
        }
    }
}

/// Last night: the hours, the usual range, the stages as one bar and the last seven nights against the usual band.
struct SleepGlanceCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let series = model.recoverySeries("sleep")
        let today = series?.points.last.flatMap { Calendar.current.isDateInToday($0.day) ? $0 : nil }
        let stages = model.sleepStageReport.lastNight
        Button {
            model.scrollToSleepStages = stages != nil
            model.shownExplanation = MetricGuide.explanation(forComponent: "sleep")
        } label: {
            Card {
                TrailingRow {
                    GlanceLabel(text: String(localized: "Last night"))
                } trailing: {
                    if let today { SignStatusChip(status: today.status) }
                }
                if let today, let series {
                    let quote = series.quote(today)
                    Text(verbatim: L10n.strings(.current).hours(Int((quote.value * 60).rounded())))
                        .scaledFont(size: 34, weight: .bold, design: .rounded, relativeTo: .largeTitle)
                        .monospacedDigit()
                    if let usual = quote.usual {
                        Text("Your usual: \(Fmt.number(usual.lowerBound, digits: quote.digits))–\(Fmt.number(usual.upperBound, digits: quote.digits) + " h")")
                            .font(.footnote)
                            .foregroundStyle(Theme.secondary)
                    }
                } else {
                    Text(verbatim: "–").scaledFont(size: 34, weight: .bold, design: .rounded, relativeTo: .largeTitle)
                        .accessibilityHidden(true)
                }
                if let stages {
                    SleepStageBar(stages: stages)
                    SleepStageLegend()
                }
                if let series, series.points.count > 1 {
                    SleepNightsChart(points: Array(series.points.suffix(7)))
                }
            }
        }
        .buttonStyle(.plain)
    }
}

/// The four stage colours with their names, under the stage bar.
private struct SleepStageLegend: View {
    var body: some View {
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

/// The last nights as bars with the usual band laid over them; the latest bar in the sleep colour, the earlier ones muted.
/// The scale starts an hour and a half below the shortest night, so a short night stands out.
private struct SleepNightsChart: View {
    let points: [RecoveryPoint]

    var body: some View {
        let band = points.last?.usual
        let values = points.map(\.value)
        let bottom = max(0, min(values.min() ?? 0, band?.lowerBound ?? .infinity) - 1.5)
        let top = max(values.max() ?? 1, band?.upperBound ?? 0) + 0.5
        let range = max(top - bottom, 1)
        GeometryReader { geometry in
            let height = geometry.size.height
            let y = { (value: Double) -> CGFloat in height * CGFloat((value - bottom) / range) }
            ZStack(alignment: .bottomLeading) {
                HStack(alignment: .bottom, spacing: 6) {
                    ForEach(Array(points.enumerated()), id: \.offset) { index, point in
                        RoundedRectangle(cornerRadius: 3)
                            .fill(index == points.count - 1 ? Theme.sleepCore : Theme.sleepCore.opacity(0.4))
                            .frame(height: max(2, y(point.value)))
                    }
                }
                if let band {
                    Rectangle()
                        .fill(Theme.accent.opacity(0.16))
                        .overlay(alignment: .top) { Rectangle().fill(Theme.accent.opacity(0.6)).frame(height: 1) }
                        .overlay(alignment: .bottom) { Rectangle().fill(Theme.accent.opacity(0.6)).frame(height: 1) }
                        .frame(height: y(band.upperBound) - y(band.lowerBound))
                        .offset(y: -y(band.lowerBound))
                }
            }
            .frame(width: geometry.size.width, height: height, alignment: .bottomLeading)
        }
        .frame(height: 56)
        .accessibilityHidden(true)
    }
}

/// The readiness number as a ring with its word; opens the full readiness card.
struct ReadinessGlanceCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let readiness = model.readiness
        let report = model.readinessScoreReport(for: readiness)
        NavigationLink(value: Route.readiness) {
            Card {
                VStack(alignment: .leading, spacing: 12) {
                    GlanceLabel(text: L10n.score.name)
                    if let score = report.score {
                        ScoreRing(score: score)
                            .frame(maxWidth: .infinity)
                    } else {
                        ReadinessBadge(level: readiness.level, ill: readiness.ill)
                    }
                    Text(verbatim: ReadinessBadge.title(report.score?.level ?? readiness.level, ill: readiness.ill))
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .frame(maxHeight: .infinity, alignment: .top)
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityValue(Text(verbatim: report.lines.first ?? ""))
    }
}

/// Resting heart rate and HRV, each as its value on a track with the usual band; opens Recovery.
struct RecoveryGlanceCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        NavigationLink(value: Route.recovery) {
            Card {
                VStack(alignment: .leading, spacing: 12) {
                    GlanceLabel(text: String(localized: "Recovery"))
                    ForEach(["restingHR", "hrv"], id: \.self) { id in
                        if let series = model.recoverySeries(id) {
                            BandGauge(series: series)
                        }
                    }
                }
                .frame(maxHeight: .infinity, alignment: .top)
            }
        }
        .buttonStyle(.plain)
    }
}

/// A sign's latest value on a short track: the usual range as a band, the value as a dot.
private struct BandGauge: View {
    let series: RecoverySeries

    var body: some View {
        let point = series.points.last
        let quote = point.map { series.quote($0) }
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: series.title).font(.footnote).foregroundStyle(Theme.secondary)
                Spacer(minLength: 4)
                if let quote {
                    Text(verbatim: "\(Fmt.number(quote.value, digits: quote.digits)) \(series.unit)")
                        .font(.subheadline.weight(.bold))
                        .monospacedDigit()
                }
            }
            if let quote, let usual = quote.usual {
                track(value: quote.value, usual: usual, deviation: point?.status == .deviation)
            } else {
                SignStatusChip(status: .insufficientData)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(Text(accessibility(quote)))
    }

    private func track(value: Double, usual: ClosedRange<Double>, deviation: Bool) -> some View {
        // The track shows the band with as much room again on each side, so the dot can sit outside it.
        let width = max(usual.upperBound - usual.lowerBound, 1)
        let low = usual.lowerBound - width, high = usual.upperBound + width
        func share(_ x: Double) -> CGFloat { CGFloat((min(max(x, low), high) - low) / (high - low)) }
        return GeometryReader { geometry in
            let w = geometry.size.width
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.divider).frame(height: 6)
                Capsule().fill(Theme.accent.opacity(0.45))
                    .frame(width: max(4, w * (share(usual.upperBound) - share(usual.lowerBound))), height: 6)
                    .offset(x: w * share(usual.lowerBound))
                Circle()
                    .fill(deviation ? Theme.heartZones[3] : Theme.text)
                    .frame(width: 12, height: 12)
                    .offset(x: w * share(value) - 6)
            }
            .frame(height: 12)
        }
        .frame(height: 12)
        .accessibilityHidden(true)
    }

    private func accessibility(_ quote: RecoveryQuote?) -> String {
        guard let quote, let usual = quote.usual else { return "" }
        return String(localized: "Your usual: \(Fmt.number(usual.lowerBound, digits: quote.digits))–\(Fmt.number(usual.upperBound, digits: quote.digits))")
    }
}

/// After the morning: the night, the number and the recovery in one row that opens the full readiness card.
struct MorningRecapCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let readiness = model.readiness
        let report = model.readinessScoreReport(for: readiness)
        let sleep = model.recoverySeries("sleep")?.points.last.flatMap { Calendar.current.isDateInToday($0.day) ? $0 : nil }
        NavigationLink(value: Route.readiness) {
            Card {
                TrailingRow {
                    GlanceLabel(text: String(localized: "This morning"))
                } trailing: {
                    Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary)
                        .accessibilityHidden(true)
                }
                HStack(alignment: .top, spacing: 10) {
                    recapTile(symbol: "moon.zzz.fill", tint: Theme.sleepCore,
                              value: sleep.map { L10n.strings(.current).hours(Int(($0.value * 60).rounded())) } ?? "–",
                              caption: String(localized: "Last night"))
                    recapTile(symbol: "gauge.medium", tint: (report.score?.level ?? readiness.level).fill,
                              value: report.score.map { String($0.value) } ?? "–",
                              caption: ReadinessBadge.title(report.score?.level ?? readiness.level, ill: readiness.ill))
                    recapTile(symbol: "heart.fill", tint: Theme.heart,
                              value: recoveryWord(readiness),
                              caption: String(localized: "Recovery"))
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func recapTile(symbol: String, tint: Color, value: String, caption: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: symbol).foregroundStyle(tint).accessibilityHidden(true)
            Text(verbatim: value).font(.headline).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
            Text(verbatim: caption).font(.caption).foregroundStyle(Theme.secondary).lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    /// Resting heart rate and HRV together: off when either is off the usual, usual when both have a verdict and are not.
    private func recoveryWord(_ readiness: Readiness) -> String {
        let signs = readiness.components.filter { $0.id == "restingHR" || $0.id == "hrv" }
        if signs.contains(where: { $0.status == .deviation && !$0.affected }) { return String(localized: "Off your usual") }
        if !signs.isEmpty, signs.allSatisfy(\.hasVerdict) { return String(localized: "Usual") }
        return String(localized: "Still learning")
    }
}

/// The full readiness card, opened from the glance and from the recap row.
struct ReadinessDetailView: View {
    var body: some View {
        ScrollView {
            ReadinessCard()
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
                .readableWidth()
        }
        .background(Theme.background)
        .navigationTitle(L10n.score.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// The readiness card: the light, the number with its points, each sign with its sentence, and the HRV measurement.
struct ReadinessCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let readiness = model.readiness
        return Card {
            TrailingRow {
                Text(L10n.score.name).font(.headline).accessibilityAddTraits(.isHeader)
                MetricInfoButton(explanation: MetricGuide.readiness)
                    .padding(.vertical, -12)
            } trailing: {
                ReadinessBadge(level: readiness.level, ill: readiness.ill)
            }
            ReadinessScoreSection(report: model.readinessScoreReport(for: readiness), readiness: readiness)
            Divider().overlay(Theme.divider)
            ForEach(readiness.components) { component in
                HStack(alignment: .top, spacing: 10) {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: icon(component))
                            .foregroundStyle(color(component))
                            .frame(width: 20)
                            .accessibilityLabel(statusLabel(component))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(component.title).font(.subheadline.weight(.semibold))
                            Text(component.detail).font(.footnote).foregroundStyle(Theme.secondary)
                            if !component.affected, let hint = model.personalHint(component: component.id) {
                                Text(hint).font(.footnote.weight(.semibold)).foregroundStyle(Theme.heartZones[3])
                            }
                        }
                    }
                    .accessibilityElement(children: .combine)
                    Spacer(minLength: 0)
                    if let info = MetricGuide.explanation(forComponent: component.id) {
                        MetricInfoButton(explanation: info)
                            .padding(.vertical, -10)
                    }
                }
            }
            ForEach(Array(readiness.notes.enumerated()), id: \.offset) { index, note in
                Text(note)
                    .font(index == 0 && readiness.ill ? Font.footnote.weight(.semibold) : Font.footnote)
                    .foregroundStyle(index == 0 && readiness.ill ? Theme.text : Theme.secondary)
            }
            Text("Each sign is compared with your own usual values. Two or more off means take it easy.")
                .font(.caption)
                .foregroundStyle(Theme.secondary)
            Button {
                model.showHRV = true
            } label: {
                Label("Measure morning HRV with a chest strap", systemImage: "waveform.path.ecg")
                    .font(.subheadline.weight(.semibold))
            }
        }
    }

    private func icon(_ component: ReadinessComponent) -> String {
        component.affected ? "circle.dashed" : icon(component.status)
    }

    private func color(_ component: ReadinessComponent) -> Color {
        component.affected ? Theme.secondary : color(component.status)
    }

    private func statusLabel(_ component: ReadinessComponent) -> Text {
        component.affected ? Text(verbatim: EveningStrings.current.affectedTag) : Text(statusName(component.status))
    }

    private func icon(_ status: ComponentStatus) -> String {
        switch status {
        case .normal: "checkmark.circle.fill"
        case .expected: "checkmark.circle"
        case .deviation: "exclamationmark.triangle.fill"
        case .insufficientData: "hourglass"
        }
    }

    private func statusName(_ status: ComponentStatus) -> LocalizedStringKey {
        switch status {
        case .normal: "Usual"
        case .expected: "Expected"
        case .deviation: "Off your usual"
        case .insufficientData: "Still learning"
        }
    }

    private func color(_ status: ComponentStatus) -> Color {
        switch status {
        case .normal: Theme.accent
        case .expected: Theme.secondary
        case .deviation: Theme.heartZones[3]
        case .insufficientData: Theme.secondary
        }
    }
}
