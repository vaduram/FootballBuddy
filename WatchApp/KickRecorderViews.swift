import AppCore
import SwiftUI

struct KickRecorderRootView: View {
    @Environment(KickRecorderController.self) private var kicks

    var body: some View {
        switch kicks.screen {
        case .closed, .pick: KickPickView()
        case .countdown, .recording: KickLiveView()
        case .count: KickCountView()
        case .saved: KickSavedView()
        case .failed: KickMessageView(text: KickStrings.current.failed, symbol: "exclamationmark.triangle.fill", tint: Theme.pause)
        }
    }
}

private struct KickPickView: View {
    @Environment(KickRecorderController.self) private var kicks

    var body: some View {
        let s = KickStrings.current
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                Button { kicks.close() } label: {
                    Label { Text(verbatim: s.title) } icon: { Image(systemName: "chevron.left") }
                        .font(.headline).foregroundStyle(Theme.accent)
                }
                .buttonStyle(.plain)
                ForEach(KickDrill.allCases) { drill in
                    Button { kicks.record(drill) } label: {
                        HStack {
                            Text(verbatim: s.title(drill)).font(.headline)
                            Spacer(minLength: 4)
                            Text(verbatim: s.minutes).font(.caption2).foregroundStyle(Theme.secondary)
                        }
                        .padding(.horizontal, 12)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(.plain)
                }
                Text(verbatim: s.hint).font(.caption2).foregroundStyle(Theme.secondary)
            }
        }
    }
}

private struct KickLiveView: View {
    @Environment(KickRecorderController.self) private var kicks

    var body: some View {
        let s = KickStrings.current
        VStack(spacing: 8) {
            Text(verbatim: s.title(kicks.drill)).font(.headline).foregroundStyle(Theme.accent).multilineTextAlignment(.center)
            if kicks.screen == .countdown {
                Text(verbatim: s.getReady).font(.footnote).foregroundStyle(Theme.secondary)
                Text(verbatim: "\(kicks.countdown)").font(.system(size: 60, weight: .bold, design: .rounded)).monospacedDigit()
            } else {
                Text(timerInterval: Date()...max(Date(), kicks.ends), countsDown: true)
                    .font(.system(size: 48, weight: .bold, design: .rounded)).monospacedDigit()
                    .multilineTextAlignment(.center)
                Button(role: .destructive) { kicks.stop() } label: { Text(verbatim: s.stop) }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct KickCountView: View {
    @Environment(KickRecorderController.self) private var kicks
    @State private var crown = 0.0
    @FocusState private var focused: Bool

    var body: some View {
        let s = KickStrings.current
        VStack(spacing: 6) {
            if kicks.drill == .noKicks {
                Text(verbatim: s.title(kicks.drill)).font(.headline)
            } else {
                Text(verbatim: s.howMany).font(.headline)
                Text(verbatim: "\(kicks.kicks)")
                    .font(.system(size: 52, weight: .bold, design: .rounded)).monospacedDigit().foregroundStyle(Theme.accent)
                    .frame(maxWidth: .infinity)
                    .focusable()
                    .focused($focused)
                    .digitalCrownRotation($crown, from: 0, through: 200, by: 1, sensitivity: .medium,
                                          isContinuous: false, isHapticFeedbackEnabled: true)
                    .onChange(of: crown) { kicks.kicks = max(0, Int(crown.rounded())) }
                    .accessibilityIdentifier("kick.count")
            }
            Button { kicks.save() } label: { Text(verbatim: s.save) }.tint(Theme.accent)
            Button { kicks.discard() } label: { Text(verbatim: s.discard).font(.footnote).foregroundStyle(Theme.secondary) }
                .buttonStyle(.plain)
        }
        .onAppear {
            crown = Double(kicks.kicks)
            focused = true
        }
    }
}

/// The detector's count comes only after the player's own is saved, so it cannot steer it.
private struct KickSavedView: View {
    @Environment(KickRecorderController.self) private var kicks

    var body: some View {
        let s = KickStrings.current
        var lines: [String] = []
        if let found = kicks.found {
            lines.append(s.found(found))
            if let counted = kicks.counted { lines.append(s.yourCount(counted)) }
        }
        return KickMessageView(text: s.saved, symbol: "checkmark.circle.fill", tint: Theme.accent, lines: lines)
    }
}

private struct KickMessageView: View {
    @Environment(KickRecorderController.self) private var kicks
    let text: String
    let symbol: String
    let tint: Color
    var lines: [String] = []

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                Image(systemName: symbol).font(.largeTitle).foregroundStyle(tint).accessibilityHidden(true)
                ForEach(lines, id: \.self) { Text(verbatim: $0).font(.headline).multilineTextAlignment(.center) }
                Text(verbatim: text).font(.footnote).multilineTextAlignment(.center)
                Button("OK") { kicks.again() }
            }
        }
    }
}
