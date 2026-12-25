import SwiftUI

/// One question of the morning check-in: five faces from the worst to the best, none chosen before the player taps.
struct CheckInFaces: View {
    let title: String
    let low: String
    let high: String
    @Binding var value: Int?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline)
            HStack(spacing: 6) {
                ForEach(1...5, id: \.self) { face($0) }
            }
            HStack {
                Text(low)
                Spacer()
                Text(high)
            }
            .font(.caption)
            .foregroundStyle(Theme.secondary)
        }
    }

    private func face(_ step: Int) -> some View {
        let chosen = value == step
        let shape = RoundedRectangle(cornerRadius: Corner.chip, style: .continuous)
        return Button {
            withAnimation(reduceMotion ? nil : .spring(duration: 0.3, bounce: 0.4)) { value = step }
        } label: {
            MoodFace(step: step)
                .frame(width: 34, height: 34)
                .scaleEffect(chosen ? 1.18 : 1)
                .opacity(value == nil || chosen ? 1 : 0.55)
                .frame(maxWidth: .infinity, minHeight: 56)
                .background(chosen ? Theme.raised : Theme.surface, in: shape)
                .overlay { shape.strokeBorder(Theme.text, lineWidth: chosen ? 2 : 0) }
        }
        .buttonStyle(.press)
        .accessibilityLabel("\(title) \(step)")
        .accessibilityAddTraits(chosen ? .isSelected : [])
    }
}

/// A face from sad (1) to happy (5). The mouth says it as well as the colour.
struct MoodFace: View {
    let step: Int

    private static let fills = ([0xE4572E, 0xF5823A, 0xF2C230, 0xA9C94A, 0x6FA82E] as [UInt32]).map { Color(hex: $0) }

    var body: some View {
        Canvas { context, size in
            let side = min(size.width, size.height)
            let ink = GraphicsContext.Shading.color(Theme.onAccent)
            context.fill(Path(ellipseIn: CGRect(x: 0, y: 0, width: side, height: side)), with: .color(Self.fills[step - 1]))
            let eye = side * 0.12
            for x in [0.33, 0.67] {
                context.fill(Path(ellipseIn: CGRect(x: side * x - eye / 2, y: side * 0.39 - eye / 2, width: eye, height: eye)), with: ink)
            }
            let bend = CGFloat(step - 3) * 0.11
            var mouth = Path()
            mouth.move(to: CGPoint(x: side * 0.29, y: side * (0.67 - bend / 2)))
            mouth.addQuadCurve(to: CGPoint(x: side * 0.71, y: side * (0.67 - bend / 2)),
                               control: CGPoint(x: side * 0.5, y: side * (0.67 + bend * 1.3)))
            context.stroke(mouth, with: ink, style: StrokeStyle(lineWidth: side * 0.07, lineCap: .round))
        }
        .accessibilityHidden(true)
    }
}
