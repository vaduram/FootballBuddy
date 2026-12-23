import AppCore
import SwiftUI

extension AppModel {
    /// Today's number with its sentences for `readiness`, the light already on screen; nothing else reads it.
    func readinessScoreReport(for readiness: Readiness) -> ReadinessScoreReport {
        ReadinessScoring.report(readiness, input: readinessInput, calendar: .current)
    }

    /// The number over the period of the Recovery charts.
    func readinessScoreTrend(days: Int) -> ReadinessScoreTrend {
        ReadinessScoring.trend(readinessInput, calendar: .current, days: days)
    }
}

extension ReadinessLevel {
    /// The fills of `ReadinessBadge`, so the number's ring matches the badge next to it.
    var fill: Color {
        switch self {
        case .green: Theme.accentFill
        case .orange: Theme.warningFill
        case .red: Theme.heartFill
        case .unknown: Theme.raised
        }
    }
}

/// The number on the Today readiness card: a ring in the light's colour, the sentences, and the points of each sign.
struct ReadinessScoreSection: View {
    let report: ReadinessScoreReport
    let readiness: Readiness

    private var strings: ScoreStrings { L10n.score }

    var body: some View {
        if let score = report.score {
            AdaptiveStack(spacing: 14) {
                ScoreRing(score: score)
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(Array(report.lines.enumerated()), id: \.offset) { index, line in
                        Text(line)
                            .font(index == 0 ? Font.subheadline.weight(.semibold) : Font.footnote)
                            .foregroundStyle(index == 0 ? Theme.text : Theme.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(strings.accessibility(score.value, ReadinessBadge.title(score.level, ill: false),
                                                      score.judged, score.signs))
            .accessibilityValue(report.lines.joined(separator: " "))
            ScoreBars(score: score, components: readiness.components)
        } else {
            ForEach(Array(report.lines.enumerated()), id: \.offset) { _, line in
                Text(line).font(.footnote).foregroundStyle(Theme.secondary)
            }
        }
    }
}

/// The number inside a ring that fills to it, in the light's colour; dotted while it is provisional.
struct ScoreRing: View {
    let score: ReadinessScore
    private let lineWidth: CGFloat
    @ScaledMetric private var size: CGFloat

    init(score: ReadinessScore, size: CGFloat = 76, lineWidth: CGFloat = 7) {
        self.score = score
        self.lineWidth = lineWidth
        _size = ScaledMetric(wrappedValue: size, relativeTo: .title)
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(Theme.divider, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: CGFloat(score.value) / 100)
                .stroke(score.level.fill,
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, dash: score.provisional ? [2, 6] : []))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 0) {
                Text(String(score.value))
                    .scaledFont(size: 29, weight: .bold, design: .rounded, relativeTo: .title)
                    .monospacedDigit()
                    .foregroundStyle(Theme.text)
                Text(verbatim: "/100")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Theme.secondary)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// One row per sign: a bar left or right of zero with its points, in the order of the card's sentences. Signs
/// without a result say so and add nothing.
struct ScoreBars: View {
    let score: ReadinessScore
    let components: [ReadinessComponent]
    @Environment(\.dynamicTypeSize) private var typeSize

    private var strings: ScoreStrings { L10n.score }

    private struct Row: Identifiable {
        var id: String
        var contribution: ScoreContribution?
    }

    private var rows: [Row] {
        score.contributions.map { Row(id: $0.id, contribution: $0) }
            + components.filter { !$0.hasVerdict }.map { Row(id: $0.id, contribution: nil) }
    }

    /// The bars share one scale, so a −35 is visibly longer than a +4.
    private var scale: Double {
        Double(max(score.contributions.map { abs($0.points) }.max() ?? 1, 5))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 0) {
                Text(strings.barsTitle(ReadinessScoring.usualDay))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.secondary)
                Spacer(minLength: 0)
                MetricInfoButton(explanation: MetricGuide.readinessScore)
                    .padding(.vertical, -12)
            }
            ForEach(rows) { row in
                AdaptiveStack(spacing: 8) {
                    Text(title(row.id))
                        .font(.footnote)
                        .foregroundStyle(Theme.text)
                        .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
                        .minimumScaleFactor(0.8)
                        .frame(width: typeSize.isAccessibilitySize ? nil : 110, alignment: .leading)
                    HStack(spacing: 8) {
                        points(row)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(title(row.id))
                .accessibilityValue(value(row.contribution))
            }
        }
    }

    @ViewBuilder
    private func points(_ row: Row) -> some View {
        if let c = row.contribution {
            bar(c)
            if c.off {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.caption2)
                    .foregroundStyle(Theme.heartZones[3])
            }
            Text(ReadinessScoring.signed(c.points))
                .font(.footnote.weight(.semibold))
                .monospacedDigit()
                .frame(minWidth: 36, alignment: .trailing)
        } else {
            Text(strings.notCounted)
                .font(.footnote)
                .foregroundStyle(Theme.secondary)
            Spacer(minLength: 0)
            Text(verbatim: "—").font(.footnote).foregroundStyle(Theme.secondary).frame(minWidth: 36, alignment: .trailing)
        }
    }

    private func bar(_ c: ScoreContribution) -> some View {
        GeometryReader { geometry in
            let half = geometry.size.width / 2
            let length = half * min(Double(abs(c.points)) / scale, 1)
            ZStack(alignment: .leading) {
                Rectangle().fill(Theme.divider).frame(width: 1).offset(x: half)
                RoundedRectangle(cornerRadius: 3)
                    .fill(c.off ? Theme.heartZones[3] : c.points >= 0 ? Theme.accent : Theme.secondary)
                    .frame(width: max(length, c.points == 0 ? 0 : 3), height: 10)
                    .offset(x: c.points >= 0 ? half : half - length)
            }
            .frame(maxHeight: .infinity)
        }
        .frame(height: 14)
    }

    private func title(_ id: String) -> String {
        let name = ReadinessScoring.signName(id)
        return name.prefix(1).uppercased() + name.dropFirst()
    }

    private func value(_ c: ScoreContribution?) -> String {
        guard let c else { return strings.notCounted }
        var parts = [ReadinessScoring.signed(c.points)]
        if c.off { parts.append(strings.offTag) }
        if c.expected { parts.append(strings.afterMatchTag) }
        return parts.joined(separator: ", ")
    }
}
