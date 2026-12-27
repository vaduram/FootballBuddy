import AppCore
import MetalKit
import SwiftUI

/// Loads the body once, away from the main thread.
@MainActor @Observable
final class FigureStore {
    static let shared = FigureStore()

    private(set) var renderer: FigureRenderer?
    /// Set when the body cannot be drawn on this device: the stick figure stays.
    private(set) var failed = false
    @ObservationIgnored private var loading = false

    func load() async {
        guard !loading else { return }
        loading = true
        let result = await Task.detached(priority: .userInitiated) { () -> Result<FigureRenderer, Error> in
            Result {
                guard let motions = Bundle.main.url(forResource: "figure-motions", withExtension: "bin"),
                      let body = Bundle.main.url(forResource: "figure-body", withExtension: "bin") else { throw CocoaError(.fileNoSuchFile) }
                return try FigureRenderer(motions: motions, body: body)
            }
        }.value
        switch result {
        case let .success(renderer): self.renderer = renderer
        case let .failure(error):
            failed = true
            print("Figure: \(error)")
        }
    }
}

/// The body moving with `scene.time`; dragged sideways it turns.
struct LiveBody<Fallback: View>: View {
    let scene: FigureScene
    var turns = true
    @ViewBuilder let fallback: Fallback
    @State private var store = FigureStore.shared

    var body: some View {
        ZStack {
            if let renderer = store.renderer {
                BodyMetalView(renderer: renderer, scene: renderer.coloured(scene), turns: turns)
            } else if store.failed {
                fallback
            } else {
                ProgressView()
            }
        }
        .task { await store.load() }
    }
}

/// A still picture of the body. With `focus` an arrow shows the way of that joint to the ghost's moment.
struct BodyPicture<Fallback: View>: View {
    let scene: FigureScene
    var focus: BodyJoint?
    @ViewBuilder let fallback: Fallback
    @State private var store = FigureStore.shared
    @State private var picture: UIImage?
    @Environment(\.displayScale) private var scale

    var body: some View {
        GeometryReader { space in
            ZStack {
                if store.failed {
                    fallback
                } else if let picture {
                    Image(uiImage: picture).resizable()
                    if let focus { arrow(focus, in: space.size) }
                }
            }
            .frame(width: space.size.width, height: space.size.height)
            .task(id: Wanted(scene: scene, size: space.size, ready: store.renderer != nil)) {
                await store.load()
                guard let renderer = store.renderer else { return }
                picture = renderer.picture(renderer.coloured(scene), size: space.size, scale: scale)
            }
        }
    }

    private struct Wanted: Equatable {
        var scene: FigureScene
        var size: CGSize
        var ready: Bool
    }

    @ViewBuilder private func arrow(_ joint: BodyJoint, in size: CGSize) -> some View {
        if let renderer = store.renderer, let motion = renderer.motion(scene.exercise), let end = scene.ghostTime, size.height > 0 {
            let camera = renderer.camera(scene, motion: motion, aspect: Float(size.width / size.height))
            // A mirrored drawing names the joint after the other side.
            let points = renderer.motions.path(motion, of: scene.mirrored ? joint.mirrored : joint, from: scene.time, to: end).map { p in
                let at = camera.place(SIMD3(scene.mirrored ? -p.x : p.x, p.y, p.z))
                return CGPoint(x: CGFloat(at.x) * size.width, y: CGFloat(at.y) * size.height)
            }
            ArrowPath(points: points).stroke(Theme.heart, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
        }
    }
}

extension FigureScene {
    /// A drawing at a moment of its loop.
    init(_ animation: ExerciseAnimation, at time: Double, ghost: Double? = nil) {
        self.init(exercise: animation.id.rawValue, time: time, ghostTime: ghost, mirrored: animation.isMirrored)
    }
}

extension FigureRenderer {
    /// With the exercise's own muscles when the scene names none.
    func coloured(_ scene: FigureScene) -> FigureScene {
        guard scene.main.isEmpty, scene.second.isEmpty, let motion = motion(scene.exercise) else { return scene }
        var coloured = scene
        coloured.main = Set(motion.main)
        coloured.second = Set(motion.second)
        return coloured
    }
}

private struct ArrowPath: Shape {
    let points: [CGPoint]

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard let tip = points.last, points.count > 1 else { return path }
        path.addLines(points)
        // The direction from a few points apart from the tip: next to each other they may be the same.
        let before = points.last { hypot($0.x - tip.x, $0.y - tip.y) > 4 } ?? points[0]
        let angle = atan2(tip.y - before.y, tip.x - before.x), head: CGFloat = 9
        path.move(to: CGPoint(x: tip.x - head * cos(angle - 0.5), y: tip.y - head * sin(angle - 0.5)))
        path.addLine(to: tip)
        path.addLine(to: CGPoint(x: tip.x - head * cos(angle + 0.5), y: tip.y - head * sin(angle + 0.5)))
        return path
    }
}

/// What the two colours on the body mean, by the names of the muscles.
struct WorkingMuscles: View {
    let id: ExerciseAnimationID
    @State private var store = FigureStore.shared

    var body: some View {
        if let motion = store.renderer?.motion(id.rawValue) {
            let s = FigureMuscleStrings.current
            VStack(alignment: .leading, spacing: 3) {
                row(s.list(motion.main), s.working, FigureRenderer.workingHex)
                let helping = s.list(motion.second, without: motion.main)
                if !helping.isEmpty { row(helping, s.helping, FigureRenderer.helpingHex) }
            }
        }
    }

    private func row(_ names: String, _ meaning: String, _ hex: UInt32) -> some View {
        Label {
            Text(verbatim: names).font(.footnote)
        } icon: {
            Circle()
                .fill(Color(red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255))
                .frame(width: 10, height: 10)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(meaning): \(names)"))
    }
}

private struct BodyMetalView: UIViewRepresentable {
    let renderer: FigureRenderer
    let scene: FigureScene
    let turns: Bool

    func makeUIView(context: Context) -> FigureMetalView { FigureMetalView(renderer: renderer) }

    func updateUIView(_ view: FigureMetalView, context: Context) {
        view.isUserInteractionEnabled = turns
        view.show(scene)
    }
}

final class FigureMetalView: MTKView, UIGestureRecognizerDelegate {
    private let renderer: FigureRenderer
    private var scene: FigureScene?
    private var turn: Float = 0

    init(renderer: FigureRenderer) {
        self.renderer = renderer
        super.init(frame: .zero, device: renderer.device)
        // Drawn only when the moment or the angle changes.
        isPaused = true
        enableSetNeedsDisplay = true
        colorPixelFormat = FigureRenderer.colourFormat
        depthStencilPixelFormat = FigureRenderer.depthFormat
        sampleCount = FigureRenderer.samples
        clearColor = MTLClearColorMake(0, 0, 0, 0)
        isOpaque = false
        backgroundColor = .clear
        contentMode = .redraw
        let pan = UIPanGestureRecognizer(target: self, action: #selector(panned))
        pan.delegate = self
        addGestureRecognizer(pan)
    }

    @available(*, unavailable)
    required init(coder: NSCoder) { fatalError("not in a storyboard") }

    func show(_ scene: FigureScene) {
        guard scene != self.scene else { return }
        if scene.exercise != self.scene?.exercise { turn = 0 }
        self.scene = scene
        setNeedsDisplay()
    }

    override func draw(_ rect: CGRect) {
        guard var scene, drawableSize.width > 0, drawableSize.height > 0,
              let pass = currentRenderPassDescriptor, let drawable = currentDrawable else { return }
        scene.turn += turn
        renderer.present(scene, pass: pass, drawable: drawable, aspect: Float(drawableSize.width / drawableSize.height))
    }

    @objc private func panned(_ pan: UIPanGestureRecognizer) {
        turn -= Float(pan.translation(in: self).x) * 0.011
        pan.setTranslation(.zero, in: self)
        setNeedsDisplay()
    }

    /// Up and down belongs to the page.
    override func gestureRecognizerShouldBegin(_ gesture: UIGestureRecognizer) -> Bool {
        guard let pan = gesture as? UIPanGestureRecognizer else { return super.gestureRecognizerShouldBegin(gesture) }
        let speed = pan.velocity(in: self)
        return abs(speed.x) > abs(speed.y)
    }
}
