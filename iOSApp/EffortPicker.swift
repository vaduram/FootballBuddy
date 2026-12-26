import AppCore
import SwiftUI

/// The effort 0–10 as rising bars: a tap or one sideways swipe picks the number, with its word above.
struct EffortPicker: View {
    @Binding var effort: Int

    private static let range = 0...10

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            LabeledContent {
                Text(verbatim: value)
                    .font(.headline)
                    .monospacedDigit()
                    .foregroundStyle(Theme.text)
            } label: {
                Text(verbatim: L10n.workouts.effortLabel)
            }
            RisingBars(value: effort, range: Self.range) { effort = $0 }
            HStack {
                Text("Very easy")
                Spacer()
                Text("Maximal")
            }
            .font(.caption)
            .foregroundStyle(Theme.secondary)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .ignore)
        .accessibilityIdentifier("effort.scale")
        .accessibilityLabel(Text(verbatim: L10n.workouts.effortLabel))
        .accessibilityValue(Text(verbatim: value))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: effort = min(effort + 1, Self.range.upperBound)
            case .decrement: effort = max(effort - 1, Self.range.lowerBound)
            @unknown default: break
            }
        }
    }

    /// 0 has no word on the scale.
    private var value: String {
        effort == 0 ? "0" : "\(effort) · \(DetailsView.effortLabel(effort))"
    }
}

/// A scale as rising bars: a tap or one sideways swipe picks the number. All grey while nothing is picked.
struct RisingBars: View {
    let value: Int?
    let range: ClosedRange<Int>
    let pick: (Int) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Whether the drag under way goes sideways; one that starts up or down belongs to the sheet and changes nothing.
    @State private var sideways: Bool?

    private static let height: CGFloat = 56

    var body: some View {
        GeometryReader { geometry in
            HStack(alignment: .bottom, spacing: 4) {
                ForEach(range, id: \.self) { step in
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(value.map { step <= $0 } == true ? Theme.accentFill : Theme.divider)
                        .frame(height: 12 + (Self.height - 12) * CGFloat(step) / CGFloat(range.upperBound))
                }
            }
            .frame(maxHeight: .infinity, alignment: .bottom)
            .contentShape(Rectangle())
            .gesture(SpatialTapGesture().onEnded { pick(at: $0.location.x, width: geometry.size.width) })
            .simultaneousGesture(
                DragGesture(minimumDistance: 8)
                    .onChanged { drag in
                        if sideways == nil { sideways = abs(drag.translation.width) > abs(drag.translation.height) }
                        if sideways == true { pick(at: drag.location.x, width: geometry.size.width) }
                    }
                    .onEnded { _ in sideways = nil }
            )
        }
        .frame(height: Self.height)
        .animation(reduceMotion ? nil : .snappy(duration: 0.15), value: value)
        .sensoryFeedback(.selection, trigger: value)
    }

    private func pick(at x: CGFloat, width: CGFloat) {
        guard width > 0 else { return }
        let step = range.lowerBound + Int((x / width * CGFloat(range.count)).rounded(.down))
        pick(min(max(step, range.lowerBound), range.upperBound))
    }
}
