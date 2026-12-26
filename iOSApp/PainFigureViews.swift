import AppCore
import SwiftUI

/// The body from the front and from behind over the list of regions: a tap on a spot picks the same region as its button.
struct PainFigurePicker: View {
    let selected: BodyRegion?
    let onSelect: (BodyRegion) -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 24) {
            ForEach(PainFigure.Side.allCases, id: \.self) { side in
                VStack(spacing: 6) {
                    PainFigureView(side: side, selected: selected, onSelect: onSelect)
                    Text(side == .front ? L10n.pain.figureFront : L10n.pain.figureBack)
                        .font(.caption)
                        .foregroundStyle(Theme.secondary)
                        .accessibilityHidden(true)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
        .sensoryFeedback(.selection, trigger: selected)
    }
}

private struct PainFigureView: View {
    let side: PainFigure.Side
    let selected: BodyRegion?
    let onSelect: (BodyRegion) -> Void

    private static let size = CGSize(width: PainFigure.width, height: PainFigure.height)

    var body: some View {
        GeometryReader { geo in
            let scale = geo.size.width / Self.size.width
            Canvas { context, _ in
                var scaled = context
                scaled.scaleBy(x: scale, y: scale)
                draw(in: scaled)
            }
            .contentShape(Rectangle())
            .onTapGesture { place in
                if let region = PainFigure.region(x: place.x / scale, y: place.y / scale, side: side) { onSelect(region) }
            }
        }
        .aspectRatio(Self.size, contentMode: .fit)
        .frame(maxWidth: Self.size.width)
        // The list under the figure is the way for VoiceOver.
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isImage)
        .accessibilityLabel(Text(verbatim: side == .front ? L10n.pain.figureFront : L10n.pain.figureBack))
        .accessibilityValue(Text(verbatim: shown?.title() ?? ""))
        .accessibilityIdentifier("painFigure.\(side.rawValue)")
    }

    private var shown: BodyRegion? {
        selected.flatMap { PainFigure.side(of: $0) == side ? $0 : nil }
    }

    private func draw(in context: GraphicsContext) {
        let skin = GraphicsContext.Shading.color(Theme.secondary.opacity(0.35))
        // One layer, so the overlapping limbs do not show darker joints.
        context.drawLayer { layer in
            let solid = GraphicsContext.Shading.color(.black)
            for path in Self.solids { layer.fill(path, with: solid) }
            for limb in Self.limbs {
                layer.stroke(limb.path, with: solid, style: StrokeStyle(lineWidth: limb.width, lineCap: .round, lineJoin: .round))
            }
            layer.blendMode = .sourceIn
            layer.fill(Path(CGRect(origin: .zero, size: Self.size)), with: skin)
        }
        for spot in PainFigure.spots(side) {
            let rect = CGRect(x: spot.x - spot.radiusX, y: spot.y - spot.radiusY, width: 2 * spot.radiusX, height: 2 * spot.radiusY)
            let ellipse = Path(ellipseIn: rect)
            if spot.region == selected {
                context.fill(ellipse, with: .color(Theme.accentFill))
                context.stroke(ellipse, with: .color(Theme.onAccent), lineWidth: 1.5)
            } else {
                context.stroke(ellipse, with: .color(Theme.text.opacity(0.7)), style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
            }
        }
    }

    private static let solids: [Path] = {
        var torso = Path()
        torso.move(to: CGPoint(x: 42, y: 50))
        torso.addQuadCurve(to: CGPoint(x: 98, y: 50), control: CGPoint(x: 70, y: 40))
        torso.addLine(to: CGPoint(x: 92, y: 102))
        torso.addQuadCurve(to: CGPoint(x: 97, y: 142), control: CGPoint(x: 94, y: 124))
        torso.addLine(to: CGPoint(x: 43, y: 142))
        torso.addQuadCurve(to: CGPoint(x: 48, y: 102), control: CGPoint(x: 46, y: 124))
        torso.closeSubpath()
        return [Path(ellipseIn: CGRect(x: 53, y: 7, width: 34, height: 34)), Path(CGRect(x: 62, y: 36, width: 16, height: 12)), torso]
    }()

    private static let limbs: [(path: Path, width: CGFloat)] = {
        func line(_ points: [(CGFloat, CGFloat)]) -> [Path] {
            [false, true].map { mirrored in
                Path { path in
                    path.addLines(points.map { CGPoint(x: mirrored ? size.width - $0.0 : $0.0, y: $0.1) })
                }
            }
        }
        return line([(44, 58), (30, 100), (26, 142)]).map { ($0, 15) }
            + line([(56, 142), (54, 210), (52, 284)]).map { ($0, 23) }
            + line([(52, 296), (44, 296)]).map { ($0, 13) }
    }()
}
