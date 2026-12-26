import AppCore
import SwiftUI

/// Format and type of a match, in the diary sheet.
struct MatchSetupFields: View {
    @Binding var diary: MatchDiary

    var body: some View {
        let s = MatchRecordStrings.current
        VStack(alignment: .leading, spacing: 10) {
            TrailingRow {
                Text(verbatim: s.formatHeading).font(.subheadline.weight(.semibold))
            } trailing: {
                Picker(selection: Binding(get: { diary.effectiveFormat }, set: { diary.format = $0 })) {
                    ForEach(MatchFormat.allCases, id: \.self) { Text(verbatim: s.format($0)).tag($0) }
                } label: {
                    Text(verbatim: s.formatHeading)
                }
                .pickerStyle(.menu)
            }
            Picker(selection: Binding(get: { diary.effectiveType }, set: { diary.type = $0 })) {
                ForEach(MatchType.allCases, id: \.self) { Text(verbatim: s.type($0)).tag($0) }
            } label: {
                Text(verbatim: s.typeHeading)
            }
            .pickerStyle(.segmented)
            Text(verbatim: s.setupNote).font(.footnote).foregroundStyle(Theme.secondary)
        }
    }
}

/// "How much did you enjoy it?" 1 to 5, optional; a second tap on the chosen value clears it. It changes no number.
struct EnjoymentCard: View {
    @Binding var diary: MatchDiary

    var body: some View {
        let s = MatchRecordStrings.current
        Card {
            HStack {
                Text(verbatim: s.joyQuestion).font(.headline)
                Spacer(minLength: 0)
                InfoTextButton(title: s.joyQuestion, lines: [s.joyWhy])
            }
            Text(verbatim: s.joyScale).font(.footnote).foregroundStyle(Theme.secondary)
            HStack(spacing: 6) {
                ForEach(1...5, id: \.self) { value in
                    let chosen = diary.enjoyment == value
                    Button {
                        diary.enjoyment = chosen ? nil : value
                    } label: {
                        Text(verbatim: "\(value)")
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(chosen ? Theme.accentFill : Theme.raised, in: RoundedRectangle(cornerRadius: Corner.chip))
                            .foregroundStyle(chosen ? Theme.onAccent : Theme.text)
                    }
                    .buttonStyle(.press)
                    .accessibilityLabel(Text(verbatim: "\(s.joyLabel) \(value) / 5"))
                    .accessibilityAddTraits(chosen ? .isSelected : [])
                }
            }
        }
    }
}

/// What replaces a comparison with a published reference: the context line, the reason a match has none, or with
/// women's values the one sentence that no reference exists (`LiteratureBenchmarks.matchNote`).
struct BenchmarkNoteCard: View {
    let note: LiteratureBenchmarks.Note

    var body: some View {
        switch note {
        case .context(let line):
            LiteratureContextCard(line: line)
        case .formatNote(let line), .noReference(let line):
            FormatReferenceNoteCard(line: line)
        }
    }
}

/// The reason a match has no comparison with a published reference.
struct FormatReferenceNoteCard: View {
    let line: String

    var body: some View {
        Card {
            Label { Text(verbatim: L10n.fitness.benchmarkTitle) } icon: { Image(systemName: "books.vertical") }
                .font(.headline)
            Text(verbatim: line).font(.subheadline)
        }
    }
}

/// The average rating after a win, a draw and a loss; a mirror, not a verdict.
struct RatingByResultCard: View {
    let mirror: RatingByResult

    var body: some View {
        let s = MatchRecordStrings.current
        Card {
            Text(verbatim: s.mirrorTitle).font(.headline).accessibilityAddTraits(.isHeader)
            ForEach(mirror.groups, id: \.result) { group in
                TrailingRow {
                    Text(verbatim: title(group.result, s)).font(.subheadline)
                } trailing: {
                    Text(verbatim: "\(Fmt.number(group.average, digits: 1)) / 10 · \(s.matchesCount(group.matches))")
                        .font(.subheadline.bold()).monospacedDigit()
                }
            }
            Text(verbatim: s.mirrorNote).font(.footnote).foregroundStyle(Theme.secondary)
        }
    }

    private func title(_ result: RatingByResult.Result, _ s: MatchRecordStrings) -> String {
        switch result {
        case .win: s.mirrorWin
        case .draw: s.mirrorDraw
        case .loss: s.mirrorLoss
        }
    }
}
