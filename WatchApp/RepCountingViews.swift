import AppCore
import SwiftUI

/// The live count of a strength set in place of the prescribed reps, with the beta tag.
struct RepLiveCount: View {
    @Environment(GuidedWorkoutController.self) private var guided
    let dose: String?

    var body: some View {
        let reps = guided.reps
        let s = L10n.reps
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(verbatim: "\(reps.count)")
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Theme.accent)
                .contentTransition(.numericText())
                .animation(.snappy, value: reps.count)
            VStack(alignment: .leading, spacing: 1) {
                if let target = reps.target {
                    Text(verbatim: s.ofTarget(target)).font(.caption2.weight(.semibold))
                }
                RepBetaTag()
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
        .accessibilityElement(children: .combine)
        // The count changes while the wrist moves, not under VoiceOver's focus: say each new rep.
        .onChange(of: reps.count) { _, count in
            guard count > 0 else { return }
            let spoken = reps.target.map { "\(count) \(s.ofTarget($0))" } ?? "\(count)"
            AccessibilityNotification.Announcement(spoken).post()
        }
        if let dose {
            Text(verbatim: reps.bothSides ? "\(dose) · \(s.bothSides)" : dose)
                .font(.caption2)
                .foregroundStyle(Theme.secondary)
                .lineLimit(2)
        }
    }
}

struct RepBetaTag: View {
    var body: some View {
        Text(verbatim: L10n.reps.beta)
            .font(.system(size: 10, weight: .semibold))
            .padding(.horizontal, 5)
            .padding(.vertical, 1)
            .foregroundStyle(Theme.accent)
            .overlay(Capsule().stroke(Theme.accent, lineWidth: 1))
    }
}

/// After Done on a counted set: the number, corrected with the crown, then Save. The rest runs meanwhile.
struct RepConfirmView: View {
    @Environment(GuidedWorkoutController.self) private var guided
    @State private var crown = 0.0
    @FocusState private var crownFocused: Bool

    var body: some View {
        let reps = guided.reps
        let s = L10n.reps
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(verbatim: s.confirmTitle).font(.headline).foregroundStyle(Theme.accent)
                Spacer(minLength: 4)
                RepBetaTag()
            }
            if let pending = reps.pending {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(verbatim: "\(reps.value)")
                        .font(.system(size: 44, weight: .bold, design: .rounded))
                        .monospacedDigit()
                    if let target = pending.target {
                        Text(verbatim: s.ofTarget(target)).font(.caption2).foregroundStyle(Theme.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: s.confirmTitle))
                .accessibilityValue(Text(verbatim: "\(reps.value)"))
                .accessibilityAdjustableAction { direction in
                    switch direction {
                    case .increment: crown = Double(min(200, reps.value + 1))
                    case .decrement: crown = Double(max(0, reps.value - 1))
                    @unknown default: break
                    }
                }
                Text(verbatim: reps.value == pending.counted ? s.confirmHint : s.counted(pending.counted))
                    .font(.caption2)
                    .foregroundStyle(Theme.secondary)
                    .lineLimit(2)
            }
            Button {
                guided.reps.confirm()
            } label: {
                Text(verbatim: s.save).frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.accent)
            .foregroundStyle(Theme.onAccent)
            .doubleTapPrimaryAction()
            .padding(.top, 2)
            if let block = guided.run.current, block.kind == .rest, let left = guided.run.remaining(at: guided.now) {
                Text(verbatim: "\(guided.strings.rest) \(Format.duration(left))")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Theme.pause)
                    .monospacedDigit()
                    .accessibilityLabel(Text(verbatim: "\(guided.strings.rest) \(Spoken.duration(left))"))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .focusable()
        .focused($crownFocused)
        .digitalCrownRotation($crown, from: 0, through: 200, by: 1, sensitivity: .low,
                              isContinuous: false, isHapticFeedbackEnabled: true)
        .onChange(of: crown) { guided.reps.value = max(0, Int(crown.rounded())) }
        .onAppear {
            crown = Double(guided.reps.value)
            crownFocused = true
        }
    }
}
