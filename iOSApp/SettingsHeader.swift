import SwiftUI

/// A section header with the ⓘ that holds the section's explanations.
struct SettingsHeader: View {
    private let title: String
    private let lines: [String]

    init(_ title: String, _ lines: [String]) {
        self.title = title
        self.lines = lines
    }

    var body: some View {
        HStack {
            Text(verbatim: title)
            Spacer()
            // The sheet would otherwise take the small grey capitals of a header.
            InfoTextButton(title: title, lines: lines)
                .textCase(nil)
                .font(.body)
                .foregroundStyle(Theme.text)
        }
    }
}

/// A switch with the ⓘ next to its name.
struct SettingsInfoToggle: View {
    private let title: String
    private let lines: [String]
    @Binding private var isOn: Bool

    init(_ title: String, _ lines: [String], isOn: Binding<Bool>) {
        self.title = title
        self.lines = lines
        _isOn = isOn
    }

    var body: some View {
        HStack(spacing: 0) {
            // The switch carries the same name for VoiceOver.
            Text(verbatim: title).accessibilityHidden(true)
            InfoTextButton(title: title, lines: lines)
                .padding(.vertical, -10)
            Spacer(minLength: 8)
            Toggle(title, isOn: $isOn).labelsHidden()
        }
    }
}
