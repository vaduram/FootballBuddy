import SwiftUI

/// What stays on top of the app while something is wrong with its storage.
struct StorageNotices: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if model.storageUnavailable || model.saveFailed {
            VStack(alignment: .leading, spacing: 8) {
                if model.storageUnavailable {
                    notice(Text("Your data could not be opened. It is still on this iPhone; do not delete the app."))
                }
                if model.saveFailed {
                    notice(Text("Not saved. Free up space on the iPhone."))
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.background)
        }
    }

    private func notice(_ text: Text) -> some View {
        Label {
            text.fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
        }
        .font(.subheadline.weight(.semibold))
    }
}
