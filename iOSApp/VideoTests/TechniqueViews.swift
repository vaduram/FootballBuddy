import AppCore
import SwiftUI

/// Technique (beta) on the sprint review and results: at most three hints from the video, or why
/// there are none, plus the plain limits. A hint opens its frame: the clip itself on the review
/// screen, the stored stick figure once the clip is deleted.
struct SprintTechniqueCard: View {
    let test: SprintTest
    let technique: SprintTechnique
    /// Names the run when it is not the latest test on the screen.
    var showsRun = false
    /// The clip on the review screen; `nil` once it was deleted.
    var clip: SprintClip?
    @State private var open: TechniqueHint?

    var body: some View {
        let t = L10n.technique
        Card {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(verbatim: t.title).font(.headline)
                TagChip(text: t.beta, color: Theme.accent)
                Spacer(minLength: 8)
                if showsRun {
                    Text(verbatim: runName + " · " + Fmt.day(test.date))
                        .font(.footnote)
                        .foregroundStyle(Theme.secondary)
                        .lineLimit(1)
                }
            }
            if technique.measured {
                Text(verbatim: t.zoneSteps(Fmt.number(technique.zoneFrom, digits: 0), Fmt.number(technique.zoneTo, digits: 0), technique.steps))
                    .font(.caption)
                    .foregroundStyle(Theme.secondary)
            }
            if let notice = t.notice(technique, recordedFPS: test.fps) {
                Label { Text(verbatim: notice) } icon: { Image(systemName: "info.circle") }
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondary)
            } else if technique.hints.isEmpty {
                Label { Text(verbatim: t.noHint) } icon: { Image(systemName: "checkmark.circle") }
                    .font(.subheadline)
            }
            ForEach(technique.hints) { hint in
                Button { open = hint } label: { TechniqueHintRow(hint: hint) }
                    .buttonStyle(.plain)
            }
            if let measured = t.measured(technique) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: measured).font(.footnote.monospacedDigit())
                    Text(verbatim: t.measuredNote).font(.caption).foregroundStyle(Theme.secondary)
                }
            }
            Text(verbatim: t.limits).font(.caption).foregroundStyle(Theme.secondary)
        }
        .sheet(item: $open) { hint in
            TechniqueHintSheet(hint: hint, clip: clip)
        }
    }

    private var runName: String {
        switch test.setup {
        case .wholeRun: L10n.video.setupWholeRun
        case .finishZone: L10n.video.setupFinishZone
        }
    }
}

struct TechniqueHintRow: View {
    let hint: TechniqueHint

    var body: some View {
        let t = L10n.technique
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "figure.run").foregroundStyle(Theme.accent).frame(width: 22)
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(verbatim: t.title(hint.check)).font(.subheadline.weight(.semibold))
                    Spacer(minLength: 4)
                    TagChip(text: t.confidence(hint.confidence), color: hint.confidence == .high ? Theme.accent : Theme.secondary)
                }
                Text(verbatim: t.summary(hint)).font(.footnote).foregroundStyle(Theme.secondary)
                Label { Text(verbatim: t.seeFrame) } icon: { Image(systemName: "photo") }
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.accent)
            }
            Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(Theme.secondary).accessibilityHidden(true)
        }
        .padding(10)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .contentShape(Rectangle())
    }
}

struct TagChip: View {
    let text: String
    let color: Color

    var body: some View {
        Text(verbatim: text)
            .font(.caption2.bold())
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(color))
            .foregroundStyle(color)
    }
}

/// One hint: what was seen with its frame, why it matters for speed, what to try, how sure.
struct TechniqueHintSheet: View {
    let hint: TechniqueHint
    let clip: SprintClip?
    @Environment(\.dismiss) private var dismiss
    @State private var frame = 0

    private static let span = 0.25

    var body: some View {
        let t = L10n.technique
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(spacing: 8) {
                        TagChip(text: t.beta, color: Theme.accent)
                        TagChip(text: t.confidence(hint.confidence), color: hint.confidence == .high ? Theme.accent : Theme.secondary)
                    }
                    section(t.seenTitle) {
                        Text(verbatim: t.seen(hint))
                        Text(verbatim: t.example(hint)).font(.footnote).foregroundStyle(Theme.secondary)
                        if let clip {
                            FrameScrubber(url: clip.url, fps: clip.info.fps, firstTime: firstTime, frameCount: frameCount(clip),
                                          frame: $frame)
                            Text(verbatim: t.frameNote).font(.footnote).foregroundStyle(Theme.secondary)
                        } else if let figure = hint.figure {
                            TechniqueFigureView(figure: figure)
                                .frame(height: 240)
                                .frame(maxWidth: .infinity)
                                .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            Text(verbatim: t.figureNote).font(.footnote).foregroundStyle(Theme.secondary)
                        }
                    }
                    section(t.whyTitle) { Text(verbatim: t.why(hint.check)) }
                    section(t.tryTitle) { Text(verbatim: t.cue(hint.check)) }
                    section(t.confidenceTitle) {
                        Text(verbatim: t.confidence(hint.confidence)).font(.subheadline.weight(.semibold))
                        Text(verbatim: t.confidenceNote).font(.footnote).foregroundStyle(Theme.secondary)
                    }
                    Text(verbatim: t.limits).font(.footnote).foregroundStyle(Theme.secondary)
                }
                .padding(20)
            }
            .background(Theme.background)
            .navigationTitle(t.title(hint.check))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(t.done) { dismiss() }
                }
            }
            .onAppear {
                if let clip { frame = Int(((hint.frameTime - firstTime) * clip.info.fps).rounded()) }
            }
        }
    }

    private var firstTime: Double { max(0, hint.frameTime - Self.span) }

    private func frameCount(_ clip: SprintClip) -> Int {
        max(2, Int((2 * Self.span * clip.info.fps).rounded()))
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: title).font(.headline)
            content()
        }
    }
}

/// The stored body at touchdown, running to the right: the measured shin in the accent colour and
/// a dashed vertical through the knee, so "ankle in front of the knee" is visible without the video.
struct TechniqueFigureView: View {
    let figure: TechniqueFigure

    var body: some View {
        Canvas { context, size in
            let points = Array(figure.points.values)
            guard !points.isEmpty else { return }
            let ground = (points.map(\.y).min() ?? -0.9) - 0.1
            let head = figure.point(.neck).map { ImagePoint(x: $0.x + 0.02, y: $0.y + 0.17) }
            let headRadius = 0.1
            let xs = points.map(\.x) + (head.map { [$0.x - headRadius, $0.x + headRadius] } ?? [])
            let ys = points.map(\.y) + [ground] + (head.map { [$0.y + headRadius] } ?? [])
            let minX = (xs.min() ?? 0) - 0.3, maxX = (xs.max() ?? 0) + 0.3
            let minY = (ys.min() ?? 0) - 0.05, maxY = (ys.max() ?? 0) + 0.05
            let width = Double(size.width), height = Double(size.height)
            let scale = min(width / max(0.1, maxX - minX), height / max(0.1, maxY - minY))
            let dx = (width - (maxX - minX) * scale) / 2, dy = (height - (maxY - minY) * scale) / 2
            func at(_ p: ImagePoint) -> CGPoint {
                CGPoint(x: dx + (p.x - minX) * scale, y: dy + (maxY - p.y) * scale)
            }
            var floor = Path()
            floor.move(to: at(ImagePoint(x: minX, y: ground)))
            floor.addLine(to: at(ImagePoint(x: maxX, y: ground)))
            context.stroke(floor, with: .color(Theme.divider), lineWidth: 2)

            let bones: [(PoseJoint, PoseJoint)] = [(.neck, .root), (.root, .leftKnee), (.leftKnee, .leftAnkle),
                                                   (.root, .rightKnee), (.rightKnee, .rightAnkle)]
            let highlighted = Set(figure.highlight)
            for (a, b) in bones {
                guard let p = figure.point(a), let q = figure.point(b) else { continue }
                var bone = Path()
                bone.move(to: at(p))
                bone.addLine(to: at(q))
                let lit = highlighted.contains(a.rawValue) && highlighted.contains(b.rawValue)
                context.stroke(bone, with: .color(lit ? Theme.accent : Theme.secondary),
                               style: StrokeStyle(lineWidth: lit ? 6 : 4, lineCap: .round))
            }
            if let head {
                let center = at(head), r = CGFloat(headRadius * scale)
                context.stroke(Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: 2 * r, height: 2 * r)),
                               with: .color(Theme.secondary), lineWidth: 3)
            }
            if let kneeName = figure.highlight.first, let knee = figure.points[kneeName] {
                var plumb = Path()
                plumb.move(to: at(knee))
                plumb.addLine(to: at(ImagePoint(x: knee.x, y: ground)))
                context.stroke(plumb, with: .color(Theme.accent.opacity(0.7)), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
            }
            for name in figure.highlight {
                guard let p = figure.points[name] else { continue }
                let c = at(p)
                context.fill(Path(ellipseIn: CGRect(x: c.x - 5, y: c.y - 5, width: 10, height: 10)), with: .color(Theme.accent))
            }
        }
        .accessibilityLabel(Text(verbatim: L10n.technique.figureNote))
    }
}
