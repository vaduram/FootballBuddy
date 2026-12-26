import SwiftUI

/// A screen with nothing to show yet, without permission or after a failure: a drawn pitch, one sentence, one button.
struct PitchEmptyState: View {
    let sentence: String
    var button: String?
    var action: () -> Void = {}

    var body: some View {
        VStack(spacing: 20) {
            EmptyPitchLines()
                .stroke(Theme.accent.opacity(0.55), style: StrokeStyle(lineWidth: 2, dash: [6, 5]))
                .aspectRatio(2.75, contentMode: .fit)
                .accessibilityHidden(true)
            Text(verbatim: sentence)
                .font(.title3.bold())
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            if let button {
                Button(action: action) {
                    Text(verbatim: button)
                        .font(.headline)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 12)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(Theme.accentFill, in: RoundedRectangle(cornerRadius: Corner.button))
                        .foregroundStyle(Theme.onAccent)
                }
                .buttonStyle(.press)
            }
        }
        .frame(maxWidth: 420)
    }
}

private struct EmptyPitchLines: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path(roundedRect: rect, cornerRadius: 6)
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        let radius = rect.height * 0.2
        path.addEllipse(in: CGRect(x: rect.midX - radius, y: rect.midY - radius, width: radius * 2, height: radius * 2))
        let area = CGSize(width: rect.width * 0.11, height: rect.height * 0.5)
        path.addRect(CGRect(x: rect.minX, y: rect.midY - area.height / 2, width: area.width, height: area.height))
        path.addRect(CGRect(x: rect.maxX - area.width, y: rect.midY - area.height / 2, width: area.width, height: area.height))
        return path
    }
}
