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
    /// On a match day the sleep card stays whole until the kickoff, also after the morning.
    var beforeMatch = false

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
            if beforeMatch { SleepGlanceCard() }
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

/// A card with its own tint and a hairline border, as the sleep (navy) and recovery (warm) cards of the design.
struct TintedCard<Content: View>: View {
    let fill: Color
    let border: Color
    var spacing: CGFloat = 10
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: spacing) {
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(fill, in: RoundedRectangle(cornerRadius: Corner.card, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Corner.card, style: .continuous).stroke(border, lineWidth: 1))
    }
}

/// The moon in a circle and the label, heading the navy cards.
struct SleepCardLabel: View {
    let text: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "moon.fill")
                .font(.caption)
                .foregroundStyle(Theme.sleepREM)
                .frame(width: 28, height: 28)
                .background(Theme.sleepTintBorder, in: Circle())
                .accessibilityHidden(true)
            GlanceLabel(text: text)
        }
    }
}

/// Last night: the hours against the usual, the last seven nights as a line, and the night's stages over time.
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
            TintedCard(fill: Theme.sleepTint, border: Theme.sleepTintBorder) {
                TrailingRow {
                    SleepCardLabel(text: String(localized: "Sleep"))
                } trailing: {
                    if let today, let series { SleepDeltaChip(point: today) }
                }
                if let today, let series {
                    SleepHeadline(point: today, series: series)
                } else {
                    Text(verbatim: "–").scaledFont(size: 34, weight: .bold, design: .rounded, relativeTo: .largeTitle)
                        .accessibilityHidden(true)
                }
                if let hypnogram = model.sleepHypnogram, let stages {
                    SleepHypnogramView(hypnogram: hypnogram, stages: stages)
                    SleepStageLegend()
                } else if let stages {
                    SleepStageBar(stages: stages)
                    SleepStageLegend()
                }
            }
        }
        .buttonStyle(.press)
    }
}

/// How far last night is from the middle of the player's usual range, as the design's chip: more or less sleep, or
/// "Usual" while it is inside the range. The middle is the centre of the same range the card has always shown.
private struct SleepDeltaChip: View {
    let point: RecoveryPoint

    var body: some View {
        if let delta = SleepDelta(point: point) {
            let color = delta.more ? Theme.accentOnTint : Theme.heartOnTint
            Label {
                if delta.more {
                    Text("\(duration(delta.minutes)) more")
                } else {
                    Text("\(duration(delta.minutes)) less")
                }
            } icon: {
                Image(systemName: delta.more ? "arrow.up" : "arrow.down").font(.caption2.weight(.bold))
            }
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 9)
            .padding(.vertical, 3)
            .foregroundStyle(color)
            .background(color.opacity(0.16), in: Capsule())
        } else if point.status == .normal {
            Text("Usual")
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 9)
                .padding(.vertical, 3)
                .foregroundStyle(Theme.text)
                .background(Theme.sleepTintBorder, in: Capsule())
        } else {
            SignStatusChip(status: point.status)
        }
    }

    private func duration(_ minutes: Int) -> String {
        minutes < 60 ? L10n.sleepStages.minutes(minutes) : L10n.strings(.current).hours(minutes)
    }
}

/// Last night against the middle of the usual range; `nil` inside the range, without a range, or when the gap rounds to nothing.
private struct SleepDelta {
    var minutes: Int
    var more: Bool

    init?(point: RecoveryPoint) {
        guard let usual = point.usual else { return nil }
        let minutes = Int((abs(point.value - (usual.lowerBound + usual.upperBound) / 2) * 60).rounded())
        guard minutes > 0, point.value > usual.upperBound || point.value < usual.lowerBound else { return nil }
        self.minutes = minutes
        more = point.value > usual.upperBound
    }
}

/// The hours in large type, the usual under it and the last seven nights as a line on the right.
private struct SleepHeadline: View {
    let point: RecoveryPoint
    let series: RecoverySeries

    var body: some View {
        let quote = series.quote(point)
        HStack(alignment: .bottom, spacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: L10n.strings(.current).hours(Int((quote.value * 60).rounded())))
                    .scaledFont(size: 34, weight: .bold, design: .rounded, relativeTo: .largeTitle)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                if let usual = point.usual {
                    Text("Usually \(L10n.strings(.current).hours(Int((((usual.lowerBound + usual.upperBound) / 2) * 60).rounded())))")
                        .font(.caption)
                        .foregroundStyle(Theme.secondary)
                }
            }
            .layoutPriority(1)
            if series.points.count > 1 {
                Spacer(minLength: 0)
                SleepNightsLine(points: Array(series.points.suffix(7)), usual: point.usual)
                    .frame(minWidth: 60, maxWidth: 126)
                    .frame(height: 52)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(Text(usualText(quote)))
    }

    private func usualText(_ quote: RecoveryQuote) -> String {
        guard let usual = quote.usual else { return "" }
        return String(localized: "Your usual: \(Fmt.number(usual.lowerBound, digits: quote.digits))–\(Fmt.number(usual.upperBound, digits: quote.digits) + " h")")
    }
}

/// The four stage colours with their names, under the stage picture.
private struct SleepStageLegend: View {
    var body: some View {
        HStack(spacing: 14) {
            ForEach(SleepStage.allCases) { stage in
                HStack(spacing: 5) {
                    Circle().fill(SleepStageStyle.color(stage)).frame(width: 8, height: 8)
                    Text(verbatim: L10n.sleepStages.name(stage)).font(.caption).foregroundStyle(Theme.secondary)
                }
            }
        }
        .accessibilityHidden(true)
    }
}

/// The last nights as a line with a dot each, the usual as a dashed line and the latest night as a larger volt dot.
private struct SleepNightsLine: View {
    let points: [RecoveryPoint]
    let usual: ClosedRange<Double>?

    var body: some View {
        let values = points.map(\.value)
        let centre = usual.map { ($0.lowerBound + $0.upperBound) / 2 }
        let low = min(values.min() ?? 0, centre ?? .infinity), high = max(values.max() ?? 1, centre ?? 0)
        let span = max(high - low, 0.5)
        Canvas { context, size in
            let inset: CGFloat = 6
            func x(_ index: Int) -> CGFloat {
                inset + (size.width - 2 * inset) * CGFloat(index) / CGFloat(max(points.count - 1, 1))
            }
            func y(_ value: Double) -> CGFloat {
                inset + (size.height - 2 * inset) * CGFloat(1 - (value - low) / span)
            }
            if let centre {
                var guide = Path()
                guide.move(to: CGPoint(x: 0, y: y(centre)))
                guide.addLine(to: CGPoint(x: size.width, y: y(centre)))
                context.stroke(guide, with: .color(Theme.sleepGuide), style: StrokeStyle(lineWidth: 1.5, dash: [3, 4]))
            }
            var line = Path()
            for (index, value) in values.enumerated() {
                let point = CGPoint(x: x(index), y: y(value))
                index == 0 ? line.move(to: point) : line.addLine(to: point)
            }
            context.stroke(line, with: .color(Theme.sleepCore), style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
            for (index, value) in values.enumerated() where index < values.count - 1 {
                let dot = CGRect(x: x(index) - 2.5, y: y(value) - 2.5, width: 5, height: 5)
                context.fill(Path(ellipseIn: dot), with: .color(Theme.sleepCore))
            }
            if let last = values.last {
                let centre = CGPoint(x: x(values.count - 1), y: y(last))
                let ring = CGRect(x: centre.x - 6, y: centre.y - 6, width: 12, height: 12)
                context.fill(Path(ellipseIn: ring), with: .color(Theme.sleepTint))
                context.fill(Path(ellipseIn: ring.insetBy(dx: 2, dy: 2)), with: .color(Theme.accentFill))
            }
        }
        .accessibilityHidden(true)
    }
}

/// The night's stages over time as blocks on four levels (awake on top, deep at the bottom), joined by thin lines,
/// with the first and last time under it.
private struct SleepHypnogramView: View {
    let hypnogram: SleepHypnogram
    let stages: SleepStageBreakdown

    private static let levels: [SleepStage: Int] = [.awake: 0, .rem: 1, .core: 2, .deep: 3]

    var body: some View {
        VStack(spacing: 4) {
            Canvas { context, size in
                let gap: CGFloat = 2
                let row = (size.height - 3 * gap) / 4
                let total = max(hypnogram.seconds, 1)
                func x(_ date: Date) -> CGFloat { size.width * CGFloat(date.timeIntervalSince(hypnogram.start) / total) }
                func centre(_ stage: SleepStage) -> CGFloat { CGFloat(Self.levels[stage] ?? 0) * (row + gap) + row / 2 }
                for (before, after) in zip(hypnogram.segments, hypnogram.segments.dropFirst()) {
                    var link = Path()
                    link.move(to: CGPoint(x: x(after.start), y: centre(before.stage)))
                    link.addLine(to: CGPoint(x: x(after.start), y: centre(after.stage)))
                    context.stroke(link, with: .color(Theme.sleepLink), lineWidth: 1.5)
                }
                for segment in hypnogram.segments {
                    let top = CGFloat(Self.levels[segment.stage] ?? 0) * (row + gap)
                    let width = max(2, x(segment.end) - x(segment.start) - 1)
                    let block = CGRect(x: x(segment.start) + 0.5, y: top, width: width, height: row)
                    context.fill(Path(roundedRect: block, cornerRadius: 3), with: .color(SleepStageStyle.color(segment.stage)))
                }
            }
            .frame(height: 50)
            HStack {
                Text(hypnogram.start, format: .dateTime.hour().minute())
                Spacer()
                Text(hypnogram.end, format: .dateTime.hour().minute())
            }
            .font(.caption2)
            .foregroundStyle(Theme.secondary)
            .monospacedDigit()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(SleepStage.allCases.map { "\(L10n.sleepStages.name($0)) \(L10n.sleepStages.minutes(stages.minutes($0)))" }
            .joined(separator: ", "))
    }
}

/// The readiness number as a ring with its word as a pill under it; opens the full readiness card.
struct ReadinessGlanceCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let readiness = model.readiness
        let report = model.readinessScoreReport(for: readiness)
        let level = report.score?.level ?? readiness.level
        NavigationLink(value: Route.readiness) {
            Card {
                VStack(alignment: .center, spacing: 10) {
                    GlanceLabel(text: L10n.score.name)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if let score = report.score {
                        ScoreRing(score: score, size: 92, lineWidth: 9)
                        Text(verbatim: ReadinessBadge.title(level, ill: readiness.ill))
                            .font(.footnote.weight(.bold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 3)
                            .foregroundStyle(level == .unknown ? Theme.text : Theme.onAccent)
                            .background(level.fill, in: Capsule())
                    } else {
                        ReadinessBadge(level: readiness.level, ill: readiness.ill)
                        if let reason = report.lines.first {
                            Text(verbatim: reason)
                                .font(.caption)
                                .foregroundStyle(Theme.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
                .frame(maxHeight: .infinity, alignment: .top)
            }
            .zoomSource(.readiness, cornerRadius: Corner.card)
        }
        .buttonStyle(.press)
        .accessibilityElement(children: .combine)
        .accessibilityValue(Text(verbatim: report.lines.first ?? ""))
    }
}

/// Resting heart rate and HRV together: off when either is off the usual, usual when both have a verdict and are not.
enum RecoveryVerdict {
    case off, usual, learning

    init(_ readiness: Readiness) {
        let signs = readiness.components.filter { $0.id == "restingHR" || $0.id == "hrv" }
        if signs.contains(where: { $0.status == .deviation && !$0.affected }) {
            self = .off
        } else if !signs.isEmpty, signs.allSatisfy(\.hasVerdict) {
            self = .usual
        } else {
            self = .learning
        }
    }
}

/// Resting heart rate and HRV, each as its value on a track with the usual band; opens Recovery.
struct RecoveryGlanceCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let verdict = RecoveryVerdict(model.readiness)
        NavigationLink(value: Route.recovery) {
            TintedCard(fill: Theme.recoveryTint, border: Theme.recoveryTintBorder, spacing: 10) {
                GlanceLabel(text: String(localized: "Recovery"))
                Label {
                    Text(title(verdict)).font(.headline).foregroundStyle(Theme.text)
                } icon: {
                    Image(systemName: "heart").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.heartOnTint)
                }
                ForEach(["restingHR", "hrv"], id: \.self) { id in
                    if let series = model.recoverySeries(id) {
                        BandGauge(series: series)
                    }
                }
                HStack(spacing: 5) {
                    Capsule().fill(Theme.recoveryBand).frame(width: 14, height: 6).accessibilityHidden(true)
                    Text("Your usual range").font(.caption).foregroundStyle(Theme.secondary)
                }
                Spacer(minLength: 0)
            }
            .zoomSource(.recovery, cornerRadius: Corner.card)
        }
        .buttonStyle(.press)
    }

    private func title(_ verdict: RecoveryVerdict) -> LocalizedStringKey {
        switch verdict {
        case .off: "Off your usual"
        case .usual: "Within your range"
        case .learning: "Still learning"
        }
    }
}

/// A sign's latest value on a short track: the usual range as a band, the value as a dot.
struct BandGauge: View {
    let series: RecoverySeries

    var body: some View {
        let point = series.points.last
        let quote = point.map { series.quote($0) }
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: series.title).font(.caption).foregroundStyle(Theme.secondary)
                Spacer(minLength: 4)
                if let quote {
                    Text(verbatim: "\(Fmt.number(quote.value, digits: quote.digits)) \(Fmt.unit(series.unit))")
                        .font(.footnote.weight(.bold))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .layoutPriority(1)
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
                Capsule().fill(Theme.recoveryTrack).frame(height: 10)
                Capsule().fill(Theme.recoveryBand)
                    .frame(width: max(4, w * (share(usual.upperBound) - share(usual.lowerBound))), height: 10)
                    .offset(x: w * share(usual.lowerBound))
                Circle()
                    .fill(deviation ? Theme.text : Theme.heartFill)
                    .overlay(Circle().stroke(Theme.recoveryTint, lineWidth: 2))
                    .frame(width: 14, height: 14)
                    .offset(x: w * share(value) - 7)
            }
            .frame(height: 14)
        }
        .frame(height: 14)
        .accessibilityHidden(true)
    }

    private func accessibility(_ quote: RecoveryQuote?) -> String {
        guard let quote, let usual = quote.usual else { return "" }
        return String(localized: "Your usual: \(Fmt.number(usual.lowerBound, digits: quote.digits))–\(Fmt.number(usual.upperBound, digits: quote.digits))")
    }
}

/// After the morning: the night, the number and the recovery in one card that opens the full readiness card, each with a
/// small picture of its own.
struct MorningRecapCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let readiness = model.readiness
        let report = model.readinessScoreReport(for: readiness)
        let level = report.score?.level ?? readiness.level
        let sleepSeries = model.recoverySeries("sleep")
        let sleep = sleepSeries?.points.last.flatMap { Calendar.current.isDateInToday($0.day) ? $0 : nil }
        NavigationLink(value: Route.readiness) {
            Card {
                TrailingRow {
                    GlanceLabel(text: String(localized: "This morning"))
                } trailing: {
                    Text("Details").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.accent)
                }
                HStack(alignment: .top, spacing: 8) {
                    recapTile(value: sleep.map { L10n.strings(.current).hours(Int(($0.value * 60).rounded())) } ?? "–",
                              caption: String(localized: "Sleep")) {
                        ZStack {
                            if let stages = model.sleepStageReport.lastNight { StageDonut(stages: stages) }
                            Image(systemName: "moon.fill").font(.caption2).foregroundStyle(Theme.sleepREM)
                        }
                        .frame(width: 44)
                    }
                    recapTile(value: ReadinessBadge.title(level, ill: readiness.ill), caption: L10n.score.name) {
                        ZStack {
                            Circle().stroke(Theme.divider, lineWidth: 5)
                            if let score = report.score {
                                Circle().trim(from: 0, to: CGFloat(score.value) / 100)
                                    .stroke(level.fill, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                                    .rotationEffect(.degrees(-90))
                                Text(String(score.value)).font(.footnote.weight(.bold)).monospacedDigit()
                            }
                        }
                        .padding(3)
                        .frame(width: 44)
                    }
                    recapTile(value: recoveryWord(readiness), caption: String(localized: "Recovery")) {
                        MiniBand(series: model.recoverySeries("restingHR"))
                    }
                }
            }
            .zoomSource(.readiness, cornerRadius: Corner.card)
        }
        .buttonStyle(.press)
    }

    private func recoveryWord(_ readiness: Readiness) -> String {
        switch RecoveryVerdict(readiness) {
        case .off: String(localized: "Off your usual")
        case .usual: String(localized: "Within your range")
        case .learning: String(localized: "Still learning")
        }
    }

    private func recapTile<Picture: View>(value: String, caption: String, @ViewBuilder picture: () -> Picture) -> some View {
        VStack(spacing: 6) {
            picture()
                .frame(height: 44)
                .accessibilityHidden(true)
            VStack(spacing: 1) {
                Text(verbatim: value).font(.subheadline.weight(.bold)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
                Text(verbatim: caption).font(.caption2).foregroundStyle(Theme.secondary).lineLimit(2)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.horizontal, 6)
        .padding(.top, 12)
        .padding(.bottom, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Corner.button, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// The night's four stages as a ring, deep first from the top, as in the design's recap tile.
private struct StageDonut: View {
    let stages: SleepStageBreakdown

    var body: some View {
        let order: [SleepStage] = [.deep, .core, .rem, .awake]
        let total = max(order.map { stages.seconds($0) }.reduce(0, +), 1)
        ZStack {
            ForEach(Array(order.enumerated()), id: \.offset) { index, stage in
                let before = order.prefix(index).map { stages.seconds($0) }.reduce(0, +)
                Circle()
                    .trim(from: CGFloat(before / total), to: CGFloat((before + stages.seconds(stage)) / total))
                    .stroke(SleepStageStyle.color(stage), lineWidth: 6)
                    .rotationEffect(.degrees(-90))
            }
        }
        .padding(3)
    }
}

/// A sign's usual band on a short track with the dot where the value is, in the recovery card's colours.
private struct MiniBand: View {
    let series: RecoverySeries?

    var body: some View {
        let quote = series.flatMap { series in series.points.last.map { series.quote($0) } }
        GeometryReader { geometry in
            let w = geometry.size.width
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.recoveryTrack).frame(height: 10)
                if let usual = quote?.usual, let value = quote?.value {
                    let width = max(usual.upperBound - usual.lowerBound, 1)
                    let low = usual.lowerBound - width, high = usual.upperBound + width
                    let share = { (x: Double) -> CGFloat in CGFloat((min(max(x, low), high) - low) / (high - low)) }
                    Capsule().fill(Theme.recoveryBand)
                        .frame(width: max(4, w * (share(usual.upperBound) - share(usual.lowerBound))), height: 10)
                        .offset(x: w * share(usual.lowerBound))
                    Circle().fill(Theme.heartFill)
                        .overlay(Circle().stroke(Theme.card, lineWidth: 2))
                        .frame(width: 14, height: 14)
                        .offset(x: w * share(value) - 7)
                }
            }
            .frame(height: 14)
            .frame(maxHeight: .infinity)
        }
        .frame(width: 64)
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
