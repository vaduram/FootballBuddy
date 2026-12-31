import SwiftUI

/// The ⓘ of a card: the sentences the card itself has no room for.
struct InfoTextButton: View {
    let title: String
    let lines: [String]
    /// Below the lines, with its links: the source of a looked-up value.
    var source: AttributedString?
    @State private var showing = false

    var body: some View {
        Button {
            showing = true
        } label: {
            Image(systemName: "info.circle")
                .font(.body)
                .foregroundStyle(Theme.secondary)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.press)
        .accessibilityLabel(Text("About \(title)"))
        .sheet(isPresented: $showing) {
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(lines, id: \.self) { line in
                            Text(verbatim: line).fixedSize(horizontal: false, vertical: true)
                        }
                        if let source {
                            Text(source).font(.footnote).foregroundStyle(Theme.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                    .readableWidth()
                }
                .background(Theme.background)
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { showing = false }
                    }
                }
            }
            .presentationDetents([.medium, .large])
        }
    }
}

/// The one sentence a card keeps in view, with the ⓘ that holds the rest.
struct InfoLine: View {
    let text: String
    let title: String
    let lines: [String]

    init(_ text: String, title: String, _ lines: [String]) {
        self.text = text
        self.title = title
        self.lines = lines
    }

    var body: some View {
        HStack {
            Text(verbatim: text)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            InfoTextButton(title: title, lines: lines)
                .padding(.vertical, -6)
        }
    }
}

/// A card's title when all its sentences sit behind the ⓘ.
struct InfoTitle: View {
    let title: String
    let lines: [String]

    init(_ title: String, _ lines: [String]) {
        self.title = title
        self.lines = lines
    }

    var body: some View {
        HStack {
            Text(verbatim: title).font(.headline).accessibilityAddTraits(.isHeader)
            Spacer()
            InfoTextButton(title: title, lines: lines)
                .padding(.vertical, -10)
        }
    }
}
