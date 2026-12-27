import AppCore
import SwiftUI

// What an exercise looks like wherever it is done, in the gym, at home and in mobility: the drawing on top, the dose
// in large numbers, everything longer behind the ⓘ and the drawing.

/// The movement, drawn; a tap opens its page with the steps and the muscles. `moving` for one exercise on a screen,
/// a still picture where many follow each other.
struct ExerciseDrawing: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let id: ExerciseAnimationID
    var moving = false
    var height: CGFloat = 170
    @State private var open = false

    var body: some View {
        let animation = id.animation
        Button {
            open = true
        } label: {
            Group {
                if moving && !reduceMotion {
                    ExerciseAnimationPlayer(animation: animation, startTime: model.demo ? animation.keyPoseTime * 0.8 : 0,
                                            startsPaused: model.demo, height: height, showsControls: false, interval: 1 / 30)
                } else {
                    ExerciseThumbnail(animation: animation).frame(height: height)
                }
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.press)
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(Text(verbatim: L10n.gym.techniqueQuestion))
        .accessibilityAction { open = true }
        .sheet(isPresented: $open) { ExerciseAnimationSheet(id: id) }
    }
}

/// Swap, in the corner of an exercise's card.
struct SwapCornerButton: View {
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "arrow.triangle.2.circlepath")
                .font(.body.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.press)
        .accessibilityLabel(Text(verbatim: label))
    }
}

/// One dot per set, full once it is done.
struct SetDots: View {
    let done: Int
    let planned: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<max(planned, done), id: \.self) { index in
                Circle().fill(index < done ? Theme.accent : Theme.raised).frame(width: 11, height: 11)
            }
        }
        .accessibilityHidden(true)
    }
}
