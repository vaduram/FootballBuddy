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

/// Why the number is what it is: the ring, a bar for each sign that took points, and one line for the rest. The
/// sentences and each sign's own values are one tap away.
struct ReadinessWhySection: View {
    let report: ReadinessScoreReport
    let readiness: Readiness
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize
    /// "headline", "rest" or a sign's id.
    @State private var open: Set<String> = []

    private var strings: ScoreStrings { L10n.score }

    var body: some View {
        let breakdown = ReadinessBreakdown(score: report.score, components: readiness.components)
        headline(breakdown)
        if self.open.contains("headline") {
            sentences
        }
        let open = model.allows(.readinessDetail)
        ForEach(open ? breakdown.took : Array(breakdown.took.prefix(1))) { contribution in
            tookRow(contribution, scale: scale(breakdown))
            if self.open.contains(contribution.id) {
                sign(contribution.id)
            }
        }
        if !open {
            PlusLockedRow(feature: .readinessDetail)
        } else if !breakdown.usual.isEmpty || !breakdown.notJudged.isEmpty {
            rest(breakdown)
            if self.open.contains("rest") {
                ForEach(breakdown.usual + breakdown.notJudged, id: \.self) { sign($0) }
            }
        }
    }

    private func headline(_ breakdown: ReadinessBreakdown) -> some View {
        Button {
            toggle("headline")
        } label: {
            AdaptiveStack(spacing: 16) {
                if let score = report.score {
                    ScoreRing(score: score, size: 100, lineWidth: 9)
                }
                VStack(alignment: .leading, spacing: 4) {
                    // Without a number the report's one sentence says why, and for an ill day to rest.
                    Text(verbatim: report.score == nil ? report.lines.first ?? "" : breakdown.headline())
                        .font(.subheadline.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)
                    if report.score?.provisional == true {
                        Text(verbatim: ReadinessBreakdownStrings.strings(.current).provisional)
                            .font(.footnote)
                            .foregroundStyle(Theme.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                chevron("headline")
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.press)
        .foregroundStyle(Theme.text)
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(report.score.map {
            strings.accessibility($0.value, ReadinessBadge.title($0.level, ill: false), $0.judged, $0.signs)
        } ?? report.lines.first ?? "")
        .accessibilityValue(report.score == nil ? "" : report.lines.joined(separator: " "))
        .accessibilityIdentifier("readiness.headline")
    }

    @ViewBuilder
    private var sentences: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(Array((report.lines + readiness.notes).enumerated()), id: \.offset) { _, line in
                Text(verbatim: line)
            }
            Text("Each sign is compared with your own usual values. Two or more off means take it easy.")
            if report.score != nil {
                HStack {
                    Text(verbatim: strings.barsTitle(ReadinessScoring.usualDay))
                    Spacer(minLength: 0)
                    MetricInfoButton(explanation: MetricGuide.readinessScore)
                        .padding(.vertical, -12)
                }
            }
        }
        .font(.footnote)
        .foregroundStyle(Theme.secondary)
        .fixedSize(horizontal: false, vertical: true)
    }

    /// The bars share one scale, so a −35 is visibly longer than a −2.
    private func scale(_ breakdown: ReadinessBreakdown) -> Double {
        Double(max(breakdown.took.map { abs($0.points) }.max() ?? 1, 5))
    }

    private func tookRow(_ c: ScoreContribution, scale: Double) -> some View {
        Button {
            toggle(c.id)
        } label: {
            AdaptiveStack(spacing: 8) {
                Text(verbatim: title(c.id))
                    .font(.footnote)
                    .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
                    .minimumScaleFactor(0.8)
                    .frame(width: typeSize.isAccessibilitySize ? nil : 110, alignment: .leading)
                HStack(spacing: 8) {
                    if report.score != nil {
                        GeometryReader { geometry in
                            RoundedRectangle(cornerRadius: 4)
                                .fill(c.off ? Theme.heartZones[3] : Theme.secondary)
                                .frame(width: max(4, geometry.size.width * min(Double(abs(c.points)) / scale, 1)), height: 12)
                                .frame(maxHeight: .infinity)
                        }
                        .frame(height: 14)
                    } else {
                        Spacer(minLength: 0)
                    }
                    if c.off {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.caption2)
                            .foregroundStyle(Theme.heartZones[3])
                    }
                    if report.score != nil {
                        Text(verbatim: ReadinessScoring.signed(c.points))
                            .font(.footnote.weight(.semibold))
                            .monospacedDigit()
                            .frame(minWidth: 36, alignment: .trailing)
                    }
                    chevron(c.id)
                }
            }
            .frame(minHeight: 32)
            .contentShape(Rectangle())
        }
        .buttonStyle(.press)
        .foregroundStyle(Theme.text)
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(title(c.id))
        .accessibilityValue(value(c))
        .accessibilityIdentifier("readiness.sign.\(c.id)")
    }

    private func rest(_ breakdown: ReadinessBreakdown) -> some View {
        let lines = breakdown.foldedLines()
        return Button {
            toggle("rest")
        } label: {
            HStack(spacing: 10) {
                Image(systemName: breakdown.usual.isEmpty ? "hourglass" : "checkmark.circle.fill")
                    .foregroundStyle(breakdown.usual.isEmpty ? Theme.secondary : Theme.accent)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(lines, id: \.self) { line in
                        Text(verbatim: line).fixedSize(horizontal: false, vertical: true)
                    }
                }
                .font(.footnote)
                .frame(maxWidth: .infinity, alignment: .leading)
                chevron("rest")
            }
            .frame(minHeight: 32)
            .contentShape(Rectangle())
        }
        .buttonStyle(.press)
        .foregroundStyle(Theme.text)
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(lines.joined(separator: ". "))
        .accessibilityIdentifier("readiness.rest")
    }

    /// The sign's own sentence, with its points when it has some.
    @ViewBuilder
    private func sign(_ id: String) -> some View {
        if let component = readiness.components.first(where: { $0.id == id }) {
            HStack(alignment: .top, spacing: 10) {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: icon(component))
                        .foregroundStyle(color(component))
                        .frame(width: 20)
                        .accessibilityLabel(statusLabel(component))
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(component.title).font(.subheadline.weight(.semibold))
                            if let c = report.score?.contributions.first(where: { $0.id == id }) {
                                Text(verbatim: ReadinessScoring.signed(c.points))
                                    .font(.footnote)
                                    .monospacedDigit()
                                    .foregroundStyle(Theme.secondary)
                            }
                        }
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
    }

    private func chevron(_ id: String) -> some View {
        Image(systemName: open.contains(id) ? "chevron.up" : "chevron.down")
            .font(.caption2.weight(.semibold))
            .foregroundStyle(Theme.secondary)
            .accessibilityHidden(true)
    }

    private func toggle(_ id: String) {
        if open.remove(id) == nil { open.insert(id) }
    }

    private func title(_ id: String) -> String {
        let name = ReadinessScoring.signName(id)
        return name.prefix(1).uppercased() + name.dropFirst()
    }

    private func value(_ c: ScoreContribution) -> String {
        guard report.score != nil else { return strings.offTag }
        var parts = [ReadinessScoring.signed(c.points)]
        if c.off { parts.append(strings.offTag) }
        if c.expected { parts.append(strings.afterMatchTag) }
        return parts.joined(separator: ", ")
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
