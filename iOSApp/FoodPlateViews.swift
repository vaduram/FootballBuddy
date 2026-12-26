import AppCore
import SwiftUI

/// The meals of the after-training card as plates next to each other: when, what is on the plate and how much of it.
/// The picture is an example of a portion, not a measure; the amounts are under it.
struct MealPlates: View {
    let rows: [RecoveryCardText.Row]

    var body: some View {
        AdaptiveStack(verticalAlignment: .top, spacing: 12) {
            ForEach(rows) { row in
                if let meal = row.meal {
                    VStack(alignment: .leading, spacing: 6) {
                        FoodPlate(portions: meal.portions)
                            .frame(maxWidth: 116)
                            .frame(maxWidth: .infinity)
                        Text(verbatim: row.label)
                            .font(.subheadline.weight(.semibold))
                        Text(verbatim: L10n.nutrition.amounts(meal))
                            .font(.footnote)
                            .foregroundStyle(Theme.secondary)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }
}

/// A plate from above with the meal's foods on it; bananas and eggs in their number, up to three.
struct FoodPlate: View {
    let portions: [Portion]

    var body: some View {
        Canvas { context, size in
            let side = min(size.width, size.height)
            context.translateBy(x: (size.width - side) / 2, y: (size.height - side) / 2)
            // The foods are drawn on a plate 100 wide.
            context.scaleBy(x: side / 100, y: side / 100)
            FoodDrawing.plate(in: context)
            for (portion, place) in zip(portions, Self.places(portions.count)) {
                var spot = context
                spot.translateBy(x: place.x, y: place.y)
                spot.scaleBy(x: place.scale, y: place.scale)
                FoodDrawing.draw(portion, in: spot)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }

    /// Where the foods lie: the middle, side by side, a triangle, or four quarters.
    private static func places(_ count: Int) -> [(x: CGFloat, y: CGFloat, scale: CGFloat)] {
        switch count {
        case 0: []
        case 1: [(50, 50, 1.25)]
        case 2: [(34, 46, 0.95), (67, 56, 0.85)]
        case 3: [(35, 38, 0.8), (67, 42, 0.75), (49, 69, 0.7)]
        default: [(36, 36, 0.65), (64, 36, 0.65), (36, 64, 0.65), (64, 64, 0.65)]
        }
    }
}

/// Every food around the origin, about 40 wide. The colours are the foods' own, the same in light and dark mode.
private enum FoodDrawing {
    static func plate(in context: GraphicsContext) {
        let whole = Path(ellipseIn: CGRect(x: 1, y: 1, width: 98, height: 98))
        context.fill(whole, with: .color(Color(hex: 0xF4F1EA)))
        context.stroke(whole, with: .color(Color(hex: 0xC9C4B8)), lineWidth: 1.5)
        context.stroke(Path(ellipseIn: CGRect(x: 12, y: 12, width: 76, height: 76)), with: .color(Color(hex: 0xDDD8CC)), lineWidth: 1.5)
    }

    static func draw(_ portion: Portion, in context: GraphicsContext) {
        switch portion.food {
        case .rice: rice(context)
        case .pasta: pasta(context)
        case .potatoes: potatoes(context)
        case .bread: bread(context)
        case .oats: bowl(context, fill: 0xD9B98A, dots: 0xB08A55)
        case .greekYogurt: bowl(context, fill: 0xFFFFFF, dots: 0xDCE3EA)
        case .banana: pieces(portion.amount, context, step: 11) { banana($0) }
        case .eggs: pieces(portion.amount, context, step: 15) { egg($0) }
        case .milk: milk(context)
        case .chicken: chicken(context)
        }
    }

    private static func circle(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: x - rx, y: y - ry, width: 2 * rx, height: 2 * ry))
    }

    /// `amount` pieces, at most three, one above the other.
    private static func pieces(_ amount: Int, _ context: GraphicsContext, step: CGFloat, draw: (GraphicsContext) -> Void) {
        let count = min(max(amount, 1), 3)
        for index in 0..<count {
            var piece = context
            piece.translateBy(x: count == 1 ? 0 : (index.isMultiple(of: 2) ? -5 : 6), y: (CGFloat(index) - CGFloat(count - 1) / 2) * step)
            draw(piece)
        }
    }

    private static func rice(_ context: GraphicsContext) {
        let mound = circle(0, 0, 20, 17)
        context.fill(mound, with: .color(Color(hex: 0xE9E2CF)))
        context.stroke(mound, with: .color(Color(hex: 0xB9AF95)), lineWidth: 1)
        for ring in 0..<4 {
            let radius = Double(ring) * 4.6
            for step in 0..<max(1, ring * 5) {
                let angle = Double(step) / Double(max(1, ring * 5)) * 2 * .pi + Double(ring)
                var grain = context
                grain.translateBy(x: cos(angle) * radius, y: sin(angle) * radius * 0.85)
                grain.rotate(by: .radians(angle * 2.3))
                let shape = circle(0, 0, 2.6, 1.2)
                grain.fill(shape, with: .color(.white))
                grain.stroke(shape, with: .color(Color(hex: 0xB9AF95)), lineWidth: 0.4)
            }
        }
    }

    private static func pasta(_ context: GraphicsContext) {
        context.fill(circle(0, 0, 21, 18), with: .color(Color(hex: 0xE3AE45)))
        for index in 0..<6 {
            let turn = Double(index) * 0.62
            let middle = CGPoint(x: cos(turn) * 4, y: sin(turn) * 3)
            var strand = Path()
            strand.addArc(center: middle, radius: 6 + CGFloat(index) * 2,
                          startAngle: .radians(turn), endAngle: .radians(turn + 4.4), clockwise: false)
            context.stroke(strand, with: .color(Color(hex: 0xB87A1C)), style: StrokeStyle(lineWidth: 3.2, lineCap: .round))
            context.stroke(strand, with: .color(Color(hex: 0xF7D37B)), style: StrokeStyle(lineWidth: 2, lineCap: .round))
        }
    }

    private static func potatoes(_ context: GraphicsContext) {
        for (x, y, turn) in [(-9.0, -7.0, 0.4), (9.0, -6.0, -0.5), (0.0, 8.0, 0.1)] {
            var potato = context
            potato.translateBy(x: x, y: y)
            potato.rotate(by: .radians(turn))
            potato.fill(circle(0, 0, 10.5, 8), with: .color(Color(hex: 0xE8C872)))
            potato.stroke(circle(0, 0, 10.5, 8), with: .color(Color(hex: 0xA98432)), lineWidth: 1)
            potato.fill(circle(-3, -2, 3.5, 2), with: .color(Color(hex: 0xF5E1A4)))
        }
    }

    private static func bread(_ context: GraphicsContext) {
        for shift in [-6.0, 6.0] {
            let slice = Path(roundedRect: CGRect(x: shift - 12, y: -13 + shift / 2, width: 24, height: 24), cornerRadius: 7)
            context.fill(slice, with: .color(Color(hex: 0xEBCB97)))
            context.stroke(slice, with: .color(Color(hex: 0x9A6227)), lineWidth: 2.5)
        }
    }

    private static func bowl(_ context: GraphicsContext, fill: UInt32, dots: UInt32) {
        context.fill(circle(0, 0, 21, 21), with: .color(Color(hex: 0x4F7FA8)))
        context.fill(circle(0, 0, 17, 17), with: .color(Color(hex: fill)))
        for index in 0..<11 {
            let angle = Double(index) * 2.4, radius = 3 + Double(index) * 1.05
            context.fill(circle(cos(angle) * radius, sin(angle) * radius, 1.7, 1.1), with: .color(Color(hex: dots)))
        }
    }

    private static func banana(_ context: GraphicsContext) {
        var fruit = Path()
        fruit.move(to: CGPoint(x: -17, y: -5))
        fruit.addQuadCurve(to: CGPoint(x: 17, y: -6), control: CGPoint(x: 0, y: 17))
        fruit.addQuadCurve(to: CGPoint(x: -17, y: -5), control: CGPoint(x: 0, y: 3))
        context.fill(fruit, with: .color(Color(hex: 0xF7D038)))
        context.stroke(fruit, with: .color(Color(hex: 0x8A6A0C)), style: StrokeStyle(lineWidth: 1.2, lineJoin: .round))
    }

    private static func egg(_ context: GraphicsContext) {
        context.fill(circle(0, 0, 13, 9.5), with: .color(.white))
        context.stroke(circle(0, 0, 13, 9.5), with: .color(Color(hex: 0xB9AF95)), lineWidth: 1)
        context.fill(circle(1, 0, 5, 4.6), with: .color(Color(hex: 0xF2A41F)))
    }

    /// A glass from above.
    private static func milk(_ context: GraphicsContext) {
        context.fill(circle(0, 0, 15, 15), with: .color(Color(hex: 0x9CC3DE)))
        context.fill(circle(0, 0, 12, 12), with: .color(.white))
        context.stroke(circle(0, 0, 15, 15), with: .color(Color(hex: 0x4F7FA8)), lineWidth: 1.2)
    }

    private static func chicken(_ context: GraphicsContext) {
        var piece = context
        piece.rotate(by: .radians(-0.35))
        let fillet = Path(roundedRect: CGRect(x: -18, y: -10, width: 36, height: 20), cornerRadius: 9)
        piece.fill(fillet, with: .color(Color(hex: 0xD99A55)))
        piece.stroke(fillet, with: .color(Color(hex: 0x8A5220)), lineWidth: 1.2)
        for x in [-9.0, 0, 9] {
            var mark = Path()
            mark.move(to: CGPoint(x: x - 3, y: -6))
            mark.addLine(to: CGPoint(x: x + 3, y: 6))
            piece.stroke(mark, with: .color(Color(hex: 0x8A5220)), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
        }
    }
}
