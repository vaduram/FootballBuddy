import AppCore
import SwiftUI

// Our own exercise drawings (AppCore ExerciseAnimation), played with TimelineView on the body with muscles (Figure/); the
// stick figure on Canvas stands in until the body is loaded and where there is no Metal. Reduce Motion gets still pictures with arrows instead; VoiceOver reads what the movement is.

/// Maps body-height units onto the canvas, scaled once for the whole loop so the figure never jumps.
private struct FigureFrame {
    let scale: Double
    let dx: Double
    let dy: Double

    init(bounds: (min: FigurePoint, max: FigurePoint), size: CGSize) {
        let minX = bounds.min.x - 0.05, maxX = bounds.max.x + 0.05
        let minY = min(bounds.min.y, 0) - 0.02, maxY = bounds.max.y + 0.04
        let width = Double(size.width), height = Double(size.height)
        scale = max(1, min(width / (maxX - minX), height / (maxY - minY)))
        dx = (width - (maxX - minX) * scale) / 2 - minX * scale
        dy = (height - (maxY - minY) * scale) / 2 + maxY * scale
    }

    func callAsFunction(_ p: FigurePoint) -> CGPoint { CGPoint(x: dx + p.x * scale, y: dy - p.y * scale) }
}

private enum FigurePainter {
    struct Style {
        var near: Color
        var far: Color
        var trunk: Color
    }

    static func draw(_ context: inout GraphicsContext, size: CGSize, animation: ExerciseAnimation, pose: FigurePose,
                     equipment: [PlacedEquipment], ghost: FigurePose?, trail: [FigurePoint]) {
        let place = FigureFrame(bounds: animation.bounds, size: size)
        let width = CGFloat(min(7, max(2, place.scale * 0.022)))

        var floor = Path()
        floor.move(to: CGPoint(x: 0, y: place(.zero).y))
        floor.addLine(to: CGPoint(x: size.width, y: place(.zero).y))
        context.stroke(floor, with: .color(Theme.divider), lineWidth: max(1.5, width * 0.4))

        for item in equipment {
            switch item.kind {
            case .mat, .box, .bench: block(&context, place, item)
            case .barbell: plate(&context, place, item)
            case .band, .dumbbell, .weight, .ball, .cable: break
            }
        }
        if let ghost {
            let faint = Theme.secondary.opacity(0.35)
            figure(&context, place, animation, ghost, width: width * 0.7, style: Style(near: faint, far: faint, trunk: faint))
        }
        figure(&context, place, animation, pose, width: width,
               style: Style(near: Theme.accent, far: Theme.secondary.opacity(0.8), trunk: Theme.accent))
        for item in equipment {
            switch item.kind {
            case .dumbbell: dumbbell(&context, place, item, width: width)
            case .band: band(&context, place, item, width: width)
            case .cable: band(&context, place, item, width: width, color: Theme.secondary)
            case .weight, .ball: disc(&context, place, item)
            case .barbell:
                let c = place(item.center), r = CGFloat(0.018 * place.scale)
                context.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)), with: .color(Theme.text.opacity(0.8)))
            default: break
            }
        }
        if trail.count > 1 { arrow(&context, place, trail, width: width) }
    }

    private static func figure(_ context: inout GraphicsContext, _ place: FigureFrame, _ animation: ExerciseAnimation,
                               _ pose: FigurePose, width: CGFloat, style: Style) {
        func line(_ a: BodyJoint, _ b: BodyJoint, _ color: Color, _ w: CGFloat) {
            var path = Path()
            path.move(to: place(pose[a]))
            path.addLine(to: place(pose[b]))
            context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: w, lineCap: .round, lineJoin: .round))
        }
        func limbs(_ side: BodySide, _ color: Color) {
            line(.shoulder(side), .elbow(side), color, width)
            line(.elbow(side), .wrist(side), color, width)
            line(.hip(side), .knee(side), color, width)
            line(.knee(side), .ankle(side), color, width)
            // A filled foot reads as an arrowhead once the foot turns, so heel and toe are two short strokes.
            line(.ankle(side), .toe(side), color, width * 0.9)
            line(.ankle(side), .heel(side), color, width * 0.7)
            let hand = place(pose[.wrist(side)]), r = width * 0.75
            context.fill(Path(ellipseIn: CGRect(x: hand.x - r, y: hand.y - r, width: 2 * r, height: 2 * r)), with: .color(color))
        }
        func head() {
            let center = place(pose[.head]), neck = place(pose[.neck])
            let r = CGFloat(FigureSkeleton.headRadius * place.scale)
            let dx = center.x - neck.x, dy = center.y - neck.y
            let length = max(0.001, (dx * dx + dy * dy).squareRoot())
            var path = Path()
            path.move(to: neck)
            path.addLine(to: CGPoint(x: center.x - dx / length * r, y: center.y - dy / length * r))
            context.stroke(path, with: .color(style.trunk), style: StrokeStyle(lineWidth: width, lineCap: .round))
            context.stroke(Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: 2 * r, height: 2 * r)),
                           with: .color(style.trunk), lineWidth: width * 0.8)
        }
        switch animation.view {
        case .side:
            limbs(animation.nearSide.other, style.far)
            line(.pelvis, .neck, style.trunk, width * 1.2)
            head()
            limbs(animation.nearSide, style.near)
        case .front:
            var torso = Path()
            torso.addLines([place(pose[.leftShoulder]), place(pose[.rightShoulder]), place(pose[.rightHip]), place(pose[.leftHip])])
            torso.closeSubpath()
            context.fill(torso, with: .color(style.trunk.opacity(0.18)))
            context.stroke(torso, with: .color(style.trunk), style: StrokeStyle(lineWidth: width, lineJoin: .round))
            head()
            limbs(.left, style.near)
            limbs(.right, style.near)
        }
    }

    private static func block(_ context: inout GraphicsContext, _ place: FigureFrame, _ item: PlacedEquipment) {
        let corner = place(item.center - item.size * 0.5), opposite = place(item.center + item.size * 0.5)
        let rect = CGRect(x: corner.x, y: opposite.y, width: opposite.x - corner.x, height: max(3, corner.y - opposite.y))
        switch item.kind {
        case .bench:
            let pad = CGFloat(0.035 * place.scale), post = CGFloat(0.03 * place.scale)
            let top = CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: pad)
            let stem = CGRect(x: rect.midX - post / 2, y: rect.minY + pad, width: post, height: rect.height - pad)
            let base = CGRect(x: rect.midX - rect.width * 0.4, y: rect.maxY - post * 0.6, width: rect.width * 0.8, height: post * 0.6)
            for part in [stem, base] { context.fill(Path(part), with: .color(Theme.raised.opacity(0.9))) }
            context.fill(Path(roundedRect: top, cornerRadius: pad / 3), with: .color(Theme.raised))
            context.stroke(Path(roundedRect: top, cornerRadius: pad / 3), with: .color(Theme.divider), lineWidth: 1)
        default:
            context.fill(Path(roundedRect: rect, cornerRadius: min(4, rect.height / 2)), with: .color(Theme.raised))
            context.stroke(Path(roundedRect: rect, cornerRadius: min(4, rect.height / 2)), with: .color(Theme.divider), lineWidth: 1)
        }
    }

    private static func band(_ context: inout GraphicsContext, _ place: FigureFrame, _ item: PlacedEquipment, width: CGFloat,
                             color: Color = Theme.heart) {
        guard let start = item.start else { return }
        var path = Path()
        path.move(to: place(start))
        path.addLine(to: place(item.center))
        context.stroke(path, with: .color(color.opacity(0.85)), style: StrokeStyle(lineWidth: width * 0.6, lineCap: .round))
        let a = place(start), size = CGFloat(0.04 * place.scale)
        context.fill(Path(roundedRect: CGRect(x: a.x - size / 2, y: a.y - size / 2, width: size, height: size / 2), cornerRadius: 2),
                     with: .color(color.opacity(0.85)))
    }

    /// A kettlebell, a medicine ball or an ab wheel: a filled disc.
    private static func disc(_ context: inout GraphicsContext, _ place: FigureFrame, _ item: PlacedEquipment) {
        let c = place(item.center), r = CGFloat(item.size.x * place.scale)
        context.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)), with: .color(Theme.text.opacity(0.75)))
    }

    private static func plate(_ context: inout GraphicsContext, _ place: FigureFrame, _ item: PlacedEquipment) {
        let c = place(item.center), r = CGFloat(item.size.x * place.scale)
        let disc = Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
        context.fill(disc, with: .color(Theme.secondary.opacity(0.16)))
        context.stroke(disc, with: .color(Theme.secondary.opacity(0.6)), lineWidth: 1.5)
    }

    private static func dumbbell(_ context: inout GraphicsContext, _ place: FigureFrame, _ item: PlacedEquipment, width: CGFloat) {
        let across = FigurePoint.polar(item.direction + .pi / 2, item.size.x / 2)
        let a = place(item.center - across), b = place(item.center + across)
        var handle = Path()
        handle.move(to: a)
        handle.addLine(to: b)
        let color = Theme.secondary
        context.stroke(handle, with: .color(color), style: StrokeStyle(lineWidth: width * 0.6, lineCap: .round))
        let r = CGFloat(0.03 * place.scale)
        for end in [a, b] {
            context.fill(Path(ellipseIn: CGRect(x: end.x - r, y: end.y - r, width: 2 * r, height: 2 * r)), with: .color(color))
        }
    }

    /// Follows the joint through the phase; a short path gets a minimum length so the direction shows.
    private static func arrow(_ context: inout GraphicsContext, _ place: FigureFrame, _ trail: [FigurePoint], width: CGFloat) {
        var points = trail.map { place($0) }
        guard let first = points.first, let last = points.last else { return }
        let dx = last.x - first.x, dy = last.y - first.y
        let length = (dx * dx + dy * dy).squareRoot()
        let minimum: CGFloat = 22
        if length < minimum {
            let ux = length > 0.5 ? dx / length : 1, uy = length > 0.5 ? dy / length : 0
            points = [first, CGPoint(x: first.x + ux * minimum, y: first.y + uy * minimum)]
        }
        var path = Path()
        path.addLines(points)
        let color = Theme.heart
        context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: max(2, width * 0.55), lineCap: .round, lineJoin: .round))
        guard points.count > 1 else { return }
        let tip = points[points.count - 1], before = points[points.count - 2]
        let angle = atan2(tip.y - before.y, tip.x - before.x)
        let head: CGFloat = max(7, width * 1.6)
        var arrowHead = Path()
        arrowHead.move(to: CGPoint(x: tip.x - head * cos(angle - 0.45), y: tip.y - head * sin(angle - 0.45)))
        arrowHead.addLine(to: tip)
        arrowHead.addLine(to: CGPoint(x: tip.x - head * cos(angle + 0.45), y: tip.y - head * sin(angle + 0.45)))
        context.stroke(arrowHead, with: .color(color), style: StrokeStyle(lineWidth: max(2, width * 0.55), lineCap: .round, lineJoin: .round))
    }
}

/// One drawn frame: the pose, its equipment, and for a still picture the end pose as a ghost with an arrow.
struct ExerciseFigureCanvas: View {
    let animation: ExerciseAnimation
    let pose: FigurePose
    let equipment: [PlacedEquipment]
    var ghost: FigurePose?
    var trail: [FigurePoint] = []

    var body: some View {
        Canvas { context, size in
            FigurePainter.draw(&context, size: size, animation: animation, pose: pose, equipment: equipment, ghost: ghost, trail: trail)
        }
    }
}

/// The key pose, for lists.
struct ExerciseThumbnail: View {
    let animation: ExerciseAnimation

    var body: some View {
        BodyPicture(scene: FigureScene(animation, at: animation.keyPoseTime)) {
            let pose = animation.keyframes[animation.keyPose]
            ExerciseFigureCanvas(animation: animation, pose: pose, equipment: animation.placedEquipment(for: pose))
        }
    }
}

/// Phase name and cue under the drawing; two lines are reserved so the controls never jump. At accessibility text
/// sizes it keeps room for the longest of `cues` instead, so no cue is cut off.
struct ExercisePhaseCaption: View {
    let phase: AnimationPhase
    var cues: [ExerciseCue] = []
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let s = L10n.exerciseAnimation
        let cue = Text(verbatim: phase.cue.map(s.cue) ?? " ").font(.subheadline)
        VStack(alignment: .leading, spacing: 3) {
            Text(verbatim: s.phase(phase.kind))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.accent)
            if typeSize.isAccessibilitySize {
                ZStack(alignment: .topLeading) {
                    ForEach(Array(cues.enumerated()), id: \.offset) { _, other in
                        Text(verbatim: s.cue(other)).font(.subheadline).hidden().accessibilityHidden(true)
                    }
                    cue
                }
            } else {
                cue.lineLimit(2, reservesSpace: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// Plays a drawing: pause, scrub, slow motion and, for one-sided exercises, the other side.
struct ExerciseAnimationPlayer: View {
    let animation: ExerciseAnimation
    /// Where the loop starts, in seconds; a demo run starts paused there so screenshots repeat.
    var startTime: Double = 0
    var startsPaused = false
    /// Reduce Motion's still pictures even with the setting off (demo screen `exercisestill`).
    var forceStill = false
    var height: CGFloat = 260
    var showsControls = true
    /// Seconds between pictures; every one the screen can show when missing.
    var interval: Double?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var mirrored = false
    @State private var playing = true
    @State private var speed = 1.0
    @State private var anchorTime = 0.0
    @State private var anchorDate = Date()
    @State private var started = false

    private var shown: ExerciseAnimation { mirrored ? animation.mirrored() : animation }

    var body: some View {
        let s = L10n.exerciseAnimation
        VStack(alignment: .leading, spacing: 12) {
            if reduceMotion || forceStill {
                ExerciseStillFrames(animation: shown)
                Label { Text(verbatim: s.stillNote) } icon: { Image(systemName: "figure.walk.motion") }
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
            } else {
                TimelineView(.animation(minimumInterval: interval, paused: !playing)) { context in
                    let frame = shown.frame(at: time(at: context.date))
                    VStack(alignment: .leading, spacing: 10) {
                        LiveBody(scene: FigureScene(shown, at: frame.time), turns: showsControls) {
                            ExerciseFigureCanvas(animation: shown, pose: frame.pose, equipment: frame.equipment)
                        }
                            .frame(height: height)
                            .frame(maxWidth: .infinity)
                            .accessibilityElement()
                            .accessibilityLabel(Text(verbatim: animation.id.title() + ", " + s.view(animation.view)))
                            .accessibilityValue(Text(verbatim: animation.id.movementDescription()))
                            .accessibilityAction(named: Text(verbatim: playing ? s.pause : s.play)) { togglePlaying() }
                        ExercisePhaseCaption(phase: frame.phase, cues: shown.phases.compactMap(\.cue))
                        if showsControls {
                            Slider(value: Binding(get: { frame.time }, set: { scrub(to: $0) }), in: 0...shown.duration) {
                                Text(verbatim: s.scrub)
                            }
                            .tint(Theme.accent)
                            .accessibilityValue(Text(verbatim: s.phase(frame.phase.kind)))
                        }
                    }
                }
            }
            if showsControls {
                WorkingMuscles(id: animation.id)
                controls
            }
        }
        .onAppear {
            guard !started else { return }
            started = true
            anchorTime = startTime
            anchorDate = Date()
            playing = !startsPaused
        }
    }

    /// At accessibility text sizes the other-side button gets its own line.
    @ViewBuilder private var controls: some View {
        if typeSize.isAccessibilitySize && animation.perSide && !(reduceMotion || forceStill) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) { playback }
                otherSide
            }
        } else {
            HStack(spacing: 10) {
                if !(reduceMotion || forceStill) {
                    playback
                }
                if animation.perSide {
                    otherSide
                }
            }
        }
    }

    @ViewBuilder private var playback: some View {
        let s = L10n.exerciseAnimation
        Button(action: togglePlaying) {
            Image(systemName: playing ? "pause.fill" : "play.fill")
                .frame(width: 28, height: 28)
        }
        .buttonStyle(.bordered)
        .tint(Theme.accent)
        .accessibilityLabel(Text(verbatim: playing ? s.pause : s.play))
        Picker(selection: Binding(get: { speed }, set: setSpeed)) {
            Text(verbatim: "1×").accessibilityLabel(Text("Normal speed")).tag(1.0)
            Text(verbatim: "½×").accessibilityLabel(Text("Half speed")).tag(0.5)
            Text(verbatim: "¼×").accessibilityLabel(Text("Quarter speed")).tag(0.25)
        } label: {
            Text(verbatim: s.speed)
        }
        .pickerStyle(.segmented)
        .accessibilityLabel(Text(verbatim: s.speed))
    }

    private var otherSide: some View {
        Button {
            mirrored.toggle()
        } label: {
            Label { Text(verbatim: L10n.exerciseAnimation.otherSide) } icon: { Image(systemName: "arrow.left.arrow.right") }
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
        }
        .buttonStyle(.bordered)
        .tint(Theme.accent)
    }

    private func time(at date: Date) -> Double {
        playing ? anchorTime + date.timeIntervalSince(anchorDate) * speed : anchorTime
    }

    private func togglePlaying() {
        let now = Date()
        anchorTime = time(at: now)
        anchorDate = now
        playing.toggle()
    }

    private func scrub(to seconds: Double) {
        playing = false
        anchorTime = seconds
        anchorDate = Date()
    }

    private func setSpeed(_ value: Double) {
        let now = Date()
        anchorTime = time(at: now)
        anchorDate = now
        speed = value
    }
}

/// Reduce Motion: each movement as a still picture, its end pose faint and an arrow along the way.
struct ExerciseStillFrames: View {
    let animation: ExerciseAnimation
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let s = L10n.exerciseAnimation
        let stills = animation.stills()
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10, alignment: .top), count: typeSize.isAccessibilitySize ? 1 : 2),
                  alignment: .leading, spacing: 12) {
            ForEach(Array(stills.enumerated()), id: \.offset) { index, still in
                VStack(alignment: .leading, spacing: 4) {
                    BodyPicture(scene: FigureScene(animation, at: still.start, ghost: still.end), focus: still.focus) {
                        ExerciseFigureCanvas(animation: animation, pose: still.from, equipment: still.equipment, ghost: still.to,
                                             trail: still.trail)
                    }
                        .frame(height: 130)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: Corner.button, style: .continuous))
                    Text(verbatim: "\(index + 1). " + s.phase(still.phase.kind))
                        .font(.subheadline.weight(.semibold))
                    if let cue = still.phase.cue {
                        Text(verbatim: s.cue(cue))
                            .font(.caption)
                            .foregroundStyle(Theme.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(verbatim: animation.id.title() + ". " + animation.id.movementDescription()))
    }
}

/// Player, the phases with their cues, and the sources: the detail page and the sheet from a workout.
struct ExerciseAnimationContent: View {
    let id: ExerciseAnimationID
    var startTime: Double = 0
    var startsPaused = false
    var forceStill = false

    var body: some View {
        let s = L10n.exerciseAnimation
        let animation = id.animation
        VStack(alignment: .leading, spacing: 14) {
            Card {
                Text(verbatim: ([s.view(animation.view)] + (animation.perSide ? [s.eachSide] : []) + [s.timing(animation)])
                    .joined(separator: " · "))
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
                ExerciseAnimationPlayer(animation: animation, startTime: startTime, startsPaused: startsPaused, forceStill: forceStill)
            }
            Card {
                Text(verbatim: s.howTo).font(.headline).accessibilityAddTraits(.isHeader)
                ForEach(Array(animation.steps.enumerated()), id: \.offset) { _, step in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: s.phase(step.kind)).font(.subheadline.weight(.semibold))
                        Text(verbatim: s.cue(step.cue)).font(.subheadline).foregroundStyle(Theme.secondary)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            Card {
                InfoTitle(s.sourcesTitle, [animation.sources, s.drawingNote])
            }
        }
    }
}

struct ExerciseAnimationDetailView: View {
    @Environment(AppModel.self) private var model
    let id: ExerciseAnimationID

    var body: some View {
        let demoStill = model.demoScreen == "exercisestill"
        ScrollView {
            ExerciseAnimationContent(id: id, startTime: model.demo ? id.animation.keyPoseTime * 0.8 : 0, startsPaused: model.demo,
                                     forceStill: demoStill)
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
        }
        .background(Theme.background)
        .navigationTitle(id.title())
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// From a workout's step: the same page in a sheet.
struct ExerciseAnimationSheet: View {
    let id: ExerciseAnimationID
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                ExerciseAnimationContent(id: id)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
            }
            .background(Theme.background)
            .navigationTitle(id.title())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.exerciseAnimation.done) { dismiss() }
                }
            }
        }
    }
}

/// Every drawn exercise; the back squat plays on top. In a demo run it stands still mid-movement.
struct ExerciseTechniqueListView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let s = L10n.exerciseAnimation
        let featured = ExerciseAnimationID.backSquat.animation
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                NavigationLink(value: Route.exerciseAnimation(featured.id)) {
                    Card {
                        HStack(alignment: .firstTextBaseline) {
                            Text(verbatim: featured.id.title()).font(.headline)
                            Spacer()
                            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary)
                                .accessibilityHidden(true)
                        }
                        ExerciseAnimationPlayer(animation: featured, startTime: 1.0, startsPaused: model.demo, height: 150,
                                                showsControls: false)
                    }
                }
                .buttonStyle(.press)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: typeSize.isAccessibilitySize ? 1 : 2),
                          spacing: 10) {
                    ForEach(ExerciseAnimationID.allCases) { id in
                        NavigationLink(value: Route.exerciseAnimation(id)) {
                            ExerciseTile(animation: id.animation)
                        }
                        .buttonStyle(.press)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background(Theme.background)
        .navigationTitle(s.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) { InfoTextButton(title: s.title, lines: [s.listNote]) }
        }
    }
}

private struct ExerciseTile: View {
    let animation: ExerciseAnimation
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let s = L10n.exerciseAnimation
        VStack(alignment: .leading, spacing: 4) {
            ExerciseThumbnail(animation: animation)
                .frame(height: 80)
                .frame(maxWidth: .infinity)
            Text(verbatim: animation.id.title())
                .font(.footnote.weight(.semibold))
                .lineLimit(typeSize.isAccessibilitySize ? 4 : 2, reservesSpace: !typeSize.isAccessibilitySize)
            Text(verbatim: animation.perSide ? s.eachSide : s.view(animation.view))
                .font(.caption2)
                .foregroundStyle(Theme.secondary)
                .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.row, style: .continuous))
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityHint(Text(verbatim: animation.id.movementDescription()))
    }
}
