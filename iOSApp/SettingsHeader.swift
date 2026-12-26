import SwiftUI

/// A section header with the ⓘ that holds the section's explanations.
struct SettingsHeader: View {
    private let title: String?
    private let about: String
    private let lines: [String]

    init(_ title: String, _ lines: [String]) {
        self.title = title
        about = title
        self.lines = lines
    }

    /// Only the ⓘ, for a section without a header of its own.
    init(about: String, _ lines: [String]) {
        title = nil
        self.about = about
        self.lines = lines
    }

    var body: some View {
        HStack {
            if let title { Text(verbatim: title) }
            Spacer()
            // The sheet would otherwise take the small grey capitals of a header.
            InfoTextButton(title: about, lines: lines)
                .textCase(nil)
                .font(.body)
                .foregroundStyle(Theme.text)
        }
    }
}
