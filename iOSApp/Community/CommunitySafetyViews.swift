import AppCore
import SwiftUI

/// Reporting and blocking another player, on every screen about one.
private struct PlayerActions: ViewModifier {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var reporting = false
    let player: UUID?

    private var strings: CommunityStrings { L10n.community }

    func body(content: Content) -> some View {
        content
            .toolbar {
                if player != nil {
                    ToolbarItem(placement: .topBarTrailing) {
                        Menu {
                            Button(strings.report, systemImage: "flag") { reporting = true }
                            Button(strings.block, systemImage: "hand.raised", role: .destructive) { block() }
                        } label: {
                            Label("More", systemImage: "ellipsis.circle")
                        }
                    }
                }
            }
            .confirmationDialog(strings.report, isPresented: $reporting, titleVisibility: .visible) {
                Button(strings.reportName) { report(.name) }
                Button(strings.reportNumbers) { report(.numbers) }
                Button(strings.reportOther) { report(.other) }
            } message: {
                Text(verbatim: strings.reportNote)
            }
    }

    private func report(_ reason: PlayerReport.Reason) {
        guard let player else { return }
        Task {
            if await model.community.report(player, reason: reason) { model.doneNotice = DoneNotice(text: strings.reportSent) }
        }
    }

    private func block() {
        guard let player else { return }
        dismiss()
        Task { await model.community.block(player) }
    }
}

extension View {
    /// `nil` for the player's own page.
    func playerActions(_ player: UUID?) -> some View { modifier(PlayerActions(player: player)) }
}
