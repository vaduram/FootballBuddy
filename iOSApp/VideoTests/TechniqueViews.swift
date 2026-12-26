import AppCore
import SwiftUI

/// Technique (beta) on the sprint review and results: at most three hints from the video, or why
/// there are none, the numbers it measured without judging them, and the plain limits. A hint or a
/// measure opens its frame: the clip itself on the review screen, the stored stick figure once the
/// clip is deleted.
struct SprintTechniqueCard: View {
    let test: SprintTest
    let technique: SprintTechnique
    /// Names the run when it is not the latest test on the screen.
    var showsRun = false
    /// The clip on the review screen; `nil` once it was deleted.
    var clip: SprintClip?
    /// A whole run whose first steps were measured, shown here when it is another run.
    var start: SprintTest?
    @State private var open: TechniqueSheetItem?

    var body: some View {
        let t = L10n.technique
        Card {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(verbatim: t.title).font(.headline).accessibilityAddTraits(.isHeader)
                TagChip(text: t.beta, color: Theme.accent)
                Spacer(minLength: 8)
                if showsRun {
                    Text(verbatim: runName(test) + " · " + Fmt.day(test.date))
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
                Button { open = .hint(hint) } label: { TechniqueHintRow(hint: hint) }
                    .buttonStyle(.press)
            }
            let measures = technique.measures ?? []
            let otherStart = otherStartLean
            if !measures.isEmpty || otherStart != nil {
                Text(verbatim: t.measuresTitle).font(.subheadline.weight(.semibold)).padding(.top, 4)
                ForEach(measures) { measure in
                    Button { open = .measure(measure, clipped: true) } label: { TechniqueMeasureRow(measure: measure) }
                        .buttonStyle(.press)
                }
                if let other = otherStart {
                    Button { open = .measure(other.lean, clipped: false) } label: {
                        TechniqueMeasureRow(measure: other.lean, run: runName(other.run) + " · " + Fmt.day(other.run.date))
                    }
                    .buttonStyle(.press)
                }
            }
            if let measured = t.measured(technique) {
                HStack {
                    Text(verbatim: measured).font(.footnote.monospacedDigit())
                        .frame(maxWidth: .infinity, alignment: .leading)
                    InfoTextButton(title: t.measuresTitle, lines: [t.measuredNote])
                }
            }
            Text(verbatim: t.limits).font(.caption).foregroundStyle(Theme.secondary)
        }
        .sheet(item: $open) { item in
            switch item {
            case .hint(let hint): TechniqueHintSheet(hint: hint, clip: clip)
            case .measure(let measure, let clipped): TechniqueMeasureSheet(measure: measure, clip: clipped ? clip : nil)
            }
        }
    }

    private var otherStartLean: (run: SprintTest, lean: TechniqueMeasure)? {
        guard technique.measure(.startLean) == nil, let start, start.id != test.id,
              let lean = start.technique?.measure(.startLean) else { return nil }
        return (start, lean)
    }

    private func runName(_ test: SprintTest) -> String {
        switch test.setup {
        case .wholeRun: L10n.video.setupWholeRun
        case .finishZone: L10n.video.setupFinishZone
        }
    }
}

enum TechniqueSheetItem: Identifiable {
    case hint(TechniqueHint)
    /// `clipped`: the measure comes from the clip on screen, so its frames can be shown.
    case measure(TechniqueMeasure, clipped: Bool)

    var id: String {
        switch self {
        case .hint(let hint): "hint-" + hint.check.rawValue
        case .measure(let measure, _): "measure-" + measure.kind.rawValue
        }
    }
}

struct TechniqueHintRow: View {
    let hint: TechniqueHint

    var body: some View {
        let t = L10n.technique
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "figure.run").foregroundStyle(Theme.accent).frame(width: 22).accessibilityHidden(true)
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
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Corner.button, style: .continuous))
        .contentShape(Rectangle())
    }
}

/// A number the camera measured, with its confidence and "not judged".
struct TechniqueMeasureRow: View {
    let measure: TechniqueMeasure
    /// Names another run the measure comes from.
    var run: String?

    var body: some View {
        let t = L10n.technique
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: TechniqueMeasureRow.symbol(measure.kind)).foregroundStyle(Theme.secondary).frame(width: 22)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: t.title(measure.kind)).font(.subheadline.weight(.semibold))
                Text(verbatim: t.value(measure)).font(.footnote.monospacedDigit())
                if let run {
                    Text(verbatim: run).font(.caption).foregroundStyle(Theme.secondary).lineLimit(1)
                }
                HStack(spacing: 6) {
                    TagChip(text: t.notJudged, color: Theme.secondary)
                    TagChip(text: t.confidence(measure.confidence), color: measure.confidence == .high ? Theme.accent : Theme.secondary)
                }
            }
            Spacer(minLength: 4)
            Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(Theme.secondary)
                .accessibilityHidden(true)
        }
        .padding(10)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Corner.button, style: .continuous))
        .contentShape(Rectangle())
    }

    static func symbol(_ kind: TechniqueMeasureKind) -> String {
        switch kind {
        case .touchdown: "shoeprints.fill"
        case .contact: "stopwatch"
        case .startLean: "figure.run"
        }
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

/// The frames around a moment of the clip on the review screen.
struct TechniqueClipFrames: View {
    let clip: SprintClip
    let time: Double
    @State private var frame = 0

    private static let span = 0.25

    var body: some View {
        FrameScrubber(url: clip.url, fps: clip.info.fps, firstTime: firstTime, frameCount: frameCount, frame: $frame)
            .onAppear { frame = Int(((time - firstTime) * clip.info.fps).rounded()) }
    }

    private var firstTime: Double { max(0, time - Self.span) }
    private var frameCount: Int { max(2, Int((2 * Self.span * clip.info.fps).rounded())) }
}

/// One hint: what was seen with its frame, why it matters for speed, what to try, how sure.
struct TechniqueHintSheet: View {
    let hint: TechniqueHint
    let clip: SprintClip?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let t = L10n.technique
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(spacing: 8) {
                        TagChip(text: t.beta, color: Theme.accent)
                        TagChip(text: t.confidence(hint.confidence), color: hint.confidence == .high ? Theme.accent : Theme.secondary)
                    }
                    TechniqueSection(title: t.seenTitle) {
                        Text(verbatim: t.seen(hint))
                        Text(verbatim: t.example(hint)).font(.footnote).foregroundStyle(Theme.secondary)
                        if let clip {
                            TechniqueClipFrames(clip: clip, time: hint.frameTime)
                            Text(verbatim: t.frameNote).font(.footnote).foregroundStyle(Theme.secondary)
                        } else if let figure = hint.figure {
                            TechniqueFigureCard(figure: figure, guide: .knee)
                            Text(verbatim: t.figureNote).font(.footnote).foregroundStyle(Theme.secondary)
                        }
                    }
                    TechniqueSection(title: t.whyTitle) { Text(verbatim: t.why(hint.check)) }
                    TechniqueSection(title: t.tryTitle) { Text(verbatim: t.cue(hint.check)) }
                    TechniqueSection(title: t.confidenceTitle) {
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
        }
    }
}

/// One measure: the numbers with the body at that moment, how the camera measures it, what
/// studies say and why the app does not judge it, how sure.
struct TechniqueMeasureSheet: View {
    let measure: TechniqueMeasure
    let clip: SprintClip?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let t = L10n.technique
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(spacing: 8) {
                        TagChip(text: t.beta, color: Theme.accent)
                        TagChip(text: t.notJudged, color: Theme.secondary)
                        TagChip(text: t.confidence(measure.confidence), color: measure.confidence == .high ? Theme.accent : Theme.secondary)
                    }
                    TechniqueSection(title: t.seenTitle) {
                        Text(verbatim: t.value(measure)).monospacedDigit()
                        if measure.kind != .startLean {
                            Text(verbatim: t.stepsMeasured(measure.count)).font(.footnote).foregroundStyle(Theme.secondary)
                        }
                        Text(verbatim: t.example(measure)).font(.footnote).foregroundStyle(Theme.secondary)
                        if let clip {
                            TechniqueClipFrames(clip: clip, time: measure.frameTime)
                            Text(verbatim: t.frameNote).font(.footnote).foregroundStyle(Theme.secondary)
                        } else if !measure.figures.isEmpty {
                            figures
                            Text(verbatim: t.figureNote).font(.footnote).foregroundStyle(Theme.secondary)
                        }
                    }
                    TechniqueSection(title: t.howTitle) { Text(verbatim: t.how(measure.kind)) }
                    TechniqueSection(title: t.studiesTitle) { Text(verbatim: t.studies(measure.kind)) }
                    TechniqueSection(title: t.confidenceTitle) {
                        Text(verbatim: t.confidence(measure.confidence)).font(.subheadline.weight(.semibold))
                        Text(verbatim: t.measureConfidenceNote).font(.footnote).foregroundStyle(Theme.secondary)
                    }
                    Text(verbatim: t.limits).font(.footnote).foregroundStyle(Theme.secondary)
                }
                .padding(20)
            }
            .background(Theme.background)
            .navigationTitle(t.title(measure.kind))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(t.done) { dismiss() }
                }
            }
        }
    }

    @ViewBuilder private var figures: some View {
        let t = L10n.technique
        switch measure.kind {
        case .touchdown:
            TechniqueFigureCard(figure: measure.figures[0], guide: .knee)
        case .startLean:
            TechniqueFigureCard(figure: measure.figures[0], guide: .hip)
        case .contact:
            let labels = [t.touchdownLabel, t.toeOffLabel]
            HStack(spacing: 10) {
                ForEach(measure.figures.indices.prefix(labels.count), id: \.self) { i in
                    VStack(spacing: 6) {
                        TechniqueFigureCard(figure: measure.figures[i], guide: .none, height: 200)
                        Text(verbatim: labels[i]).font(.caption.weight(.semibold)).foregroundStyle(Theme.secondary)
                    }
                }
            }
        }
    }
}

struct TechniqueSection<Content: View>: View {
    let title: String
    let content: Content

    init(title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: title).font(.headline).accessibilityAddTraits(.isHeader)
            content
        }
    }
}

struct TechniqueFigureCard: View {
    let figure: TechniqueFigure
    let guide: TechniqueFigureView.Guide
    var height: CGFloat = 240

    var body: some View {
        TechniqueFigureView(figure: figure, guide: guide)
            .frame(height: height)
            .frame(maxWidth: .infinity)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: Corner.button, style: .continuous))
    }
}

/// The stored body at one moment, running to the right: the measured segment in the accent colour
/// and a dashed vertical for the angle, so "ankle in front of the knee" or a forward trunk is
/// visible without the video.
struct TechniqueFigureView: View {
    enum Guide {
        /// Down from the knee (the first highlighted joint) to the ground: the shin angle.
        case knee
        /// Up from the hip centre to neck height: the trunk lean.
        case hip
        case none
    }

    let figure: TechniqueFigure
    var guide: Guide = .knee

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
            if let line = guideLine(ground: ground) {
                var plumb = Path()
                plumb.move(to: at(line.from))
                plumb.addLine(to: at(line.to))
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

    private func guideLine(ground: Double) -> (from: ImagePoint, to: ImagePoint)? {
        switch guide {
        case .knee:
            guard let name = figure.highlight.first, let knee = figure.points[name] else { return nil }
            return (knee, ImagePoint(x: knee.x, y: ground))
        case .hip:
            guard let hip = figure.point(.root), let neck = figure.point(.neck) else { return nil }
            return (hip, ImagePoint(x: hip.x, y: hip.y + max(0.3, neck.y - hip.y) + 0.1))
        case .none:
            return nil
        }
    }
}
