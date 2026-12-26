import AppCore
import SwiftUI

extension View {
    /// The "Undo" bar at the bottom of a screen that deletes: inside the safe area, so above the tab bar.
    func undoBar() -> some View {
        modifier(UndoBarModifier())
    }
}

private struct UndoBarModifier: ViewModifier {
    @Environment(AppModel.self) private var model

    func body(content: Content) -> some View {
        content.safeAreaInset(edge: .bottom, spacing: 0) {
            if let removal = model.pendingDelete.pending?.item {
                HStack(spacing: 12) {
                    Text(verbatim: removal.message)
                        .font(.subheadline.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 8)
                    Button {
                        model.undoDelete()
                    } label: {
                        Text(verbatim: UndoStrings.current.undo)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Theme.accent)
                            .frame(minWidth: 44, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.press)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 4)
                .background(Theme.raised, in: RoundedRectangle(cornerRadius: Corner.row))
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
            }
        }
    }
}
