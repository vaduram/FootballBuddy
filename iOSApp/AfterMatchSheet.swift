import AppCore
import SwiftUI

/// The few taps right after a match in three short steps: the result, what the player did, how it felt. "More" opens the
/// whole diary with what was entered so far. Nothing is saved before the last step.
struct AfterMatchSheet: View {
    let id: UUID
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var draft: SessionDetails?
    @State private var step = Step.result
    @State private var showsAll = false
    /// A rating the watch already asked for is not asked again.
    @State private var asksEffort = true

    private enum Step: Int, CaseIterable {
        case result, deeds, feeling
    }

    var body: some View {
        if showsAll {
            MatchDiarySheet(id: id, start: draft)
        } else {
            NavigationStack {
                ScrollView {
                    if let details = Binding($draft) {
                        VStack(alignment: .leading, spacing: 20) {
                            progress
                            switch step {
                            case .result: result(details)
                            case .deeds: deeds(diary(details))
                            case .feeling: feeling(details)
                            }
                        }
                        .padding(20)
                    } else {
                        ContentUnavailableView("Session not found", systemImage: "exclamationmark.triangle")
                    }
                }
                .background(Theme.background)
                .safeAreaInset(edge: .bottom, spacing: 0) { bottom }
                .navigationTitle("Match diary")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Later") { dismiss() }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("More") { showsAll = true }
                    }
                }
            }
            .onAppear {
                guard draft == nil else { return }
                draft = model.diaryDraft(id)
                asksEffort = draft?.effort == nil
            }
        }
    }

    private func diary(_ details: Binding<SessionDetails>) -> Binding<MatchDiary> {
        Binding(get: { details.wrappedValue.diary ?? MatchDiary() }, set: { details.wrappedValue.diary = $0 })
    }

    private var progress: some View {
        HStack(spacing: 6) {
            ForEach(Step.allCases, id: \.self) { part in
                Button {
                    go(to: part)
                } label: {
                    Capsule().fill(part.rawValue <= step.rawValue ? Theme.accent : Theme.divider)
                        .frame(height: 5)
                        .frame(minHeight: 24)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(verbatim: "\(part.rawValue + 1) / \(Step.allCases.count)"))
                .accessibilityAddTraits(part == step ? .isSelected : [])
            }
        }
    }

    private func go(to part: Step) {
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.25)) { step = part }
    }

    @ViewBuilder private var bottom: some View {
        if draft != nil {
            Group {
                if let next = Step(rawValue: step.rawValue + 1) {
                    Button {
                        go(to: next)
                    } label: {
                        Text("Continue")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .background(Theme.accentFill, in: RoundedRectangle(cornerRadius: Corner.button, style: .continuous))
                            .foregroundStyle(Theme.onAccent)
                    }
                    .buttonStyle(.press)
                } else {
                    SaveButton(title: String(localized: "Save"),
                               save: { if let draft { model.saveDiary(id, entry: draft) } }, finish: { dismiss() })
                }
            }
            .accessibilityIdentifier("saveBar")
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(.bar)
        }
    }

    // MARK: Steps

    private func result(_ details: Binding<SessionDetails>) -> some View {
        Card {
            TextField("Team name", text: Binding(
                get: { details.wrappedValue.opponent ?? "" },
                set: { details.wrappedValue.opponent = $0.isEmpty ? nil : $0 }
            ))
            .font(.title3.bold())
            if details.wrappedValue.hasScoreInput {
                HStack(alignment: .center) {
                    goals("Your team", "Your team's goals", details.wrappedValue.goalsFor ?? 0) { details.wrappedValue.setGoalsFor($0) }
                    Text(verbatim: ":").scaledFont(size: 44, weight: .bold).foregroundStyle(Theme.secondary).accessibilityHidden(true)
                    goals("Opponent", "Opponent's goals", details.wrappedValue.goalsAgainst ?? 0) { details.wrappedValue.setGoalsAgainst($0) }
                }
            } else {
                Button("Add score") { details.wrappedValue.startScore() }
                    .buttonStyle(.action(.secondary))
            }
        }
    }

    private func goals(_ title: LocalizedStringKey, _ spoken: LocalizedStringKey, _ value: Int, set: @escaping (Int) -> Void) -> some View {
        VStack(spacing: 10) {
            Text(title).font(.footnote).foregroundStyle(Theme.secondary)
            RoundStep(symbol: "plus", label: spoken, filled: true) { set(min(value + 1, 30)) }
            Text(verbatim: "\(value)")
                .scaledFont(size: 60, weight: .bold)
                .monospacedDigit()
                .contentTransition(.numericText())
                .animation(reduceMotion ? nil : .snappy(duration: 0.2), value: value)
                .accessibilityLabel(Text(spoken))
                .accessibilityValue(Text(verbatim: "\(value)"))
            RoundStep(symbol: "minus", label: spoken, filled: false) { set(max(value - 1, 0)) }
        }
        .frame(maxWidth: .infinity)
    }

    private func deeds(_ diary: Binding<MatchDiary>) -> some View {
        Card {
            deed("Goals", symbol: "soccerball", diary.goals)
            Divider().overlay(Theme.divider)
            deed("Assists", symbol: "arrow.turn.up.right", diary.assists)
            Divider().overlay(Theme.divider)
            TrailingRow {
                Text("Minutes played").font(.subheadline.weight(.semibold))
            } trailing: {
                let minutes = Binding(get: { diary.wrappedValue.minutesPlayed ?? 0 }, set: { diary.wrappedValue.minutesPlayed = $0 })
                Stepper("\(minutes.wrappedValue) min", value: minutes, in: 0...130).fixedSize()
            }
        }
    }

    private func deed(_ title: LocalizedStringKey, symbol: String, _ value: Binding<Int>) -> some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.headline)
                HStack(spacing: 4) {
                    // More than five would not fit beside the buttons; the number says it then.
                    ForEach(0..<min(value.wrappedValue, 5), id: \.self) { _ in
                        Image(systemName: symbol).font(.title3).foregroundStyle(Theme.accent).transition(.scale.combined(with: .opacity))
                    }
                }
                .frame(minHeight: 26)
                .accessibilityHidden(true)
            }
            Spacer(minLength: 0)
            RoundStep(symbol: "minus", label: title, filled: false) { value.wrappedValue = max(value.wrappedValue - 1, 0) }
            Text(verbatim: "\(value.wrappedValue)")
                .font(.title.bold())
                .monospacedDigit()
                .frame(minWidth: 32)
                .accessibilityLabel(Text(title))
                .accessibilityValue(Text(verbatim: "\(value.wrappedValue)"))
            RoundStep(symbol: "plus", label: title, filled: true) { value.wrappedValue = min(value.wrappedValue + 1, 20) }
        }
        .animation(reduceMotion ? nil : .spring(duration: 0.3, bounce: 0.4), value: value.wrappedValue)
    }

    @ViewBuilder
    private func feeling(_ details: Binding<SessionDetails>) -> some View {
        if asksEffort {
            Card {
                AskedScale(title: "How hard was it?", value: details.effort, word: { DetailsView.effortLabel($0) })
                    .accessibilityIdentifier("aftermatch.effort")
                HStack {
                    Text("Very easy")
                    Spacer()
                    Text("Maximal")
                }
                .font(.caption)
                .foregroundStyle(Theme.secondary)
            }
        }
        if !model.settings.playForFun {
            Card {
                AskedScale(title: "Your rating", value: diary(details).rating)
                    .accessibilityIdentifier("aftermatch.rating")
                Text(verbatim: MatchRecordStrings.current.ratingAnchors).font(.footnote).foregroundStyle(Theme.secondary)
            }
        }
        EnjoymentCard(diary: diary(details))
    }
}

/// 1 to 10 as rising bars, empty until the player answers.
private struct AskedScale: View {
    let title: LocalizedStringKey
    @Binding var value: Int?
    var word: ((Int) -> String)?

    private var shown: String {
        guard let value else { return String(localized: "Not set") }
        return word.map { "\(value) · \($0(value))" } ?? "\(value) / 10"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            TrailingRow {
                Text(title).font(.headline)
            } trailing: {
                Text(verbatim: shown).font(.subheadline).foregroundStyle(Theme.secondary).monospacedDigit()
            }
            RisingBars(value: value, range: 1...10) { value = $0 }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text(verbatim: shown))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: value = min((value ?? 0) + 1, 10)
            case .decrement: value = max((value ?? 2) - 1, 1)
            @unknown default: break
            }
        }
    }
}

private struct RoundStep: View {
    let symbol: String
    let label: LocalizedStringKey
    let filled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.title3.bold())
                .frame(width: 48, height: 48)
                .foregroundStyle(filled ? Theme.onAccent : Theme.text)
                .background(filled ? Theme.accentFill : Theme.raised, in: Circle())
        }
        .buttonStyle(.press)
        .accessibilityLabel(Text(label) + Text(verbatim: symbol == "plus" ? " +1" : " −1"))
    }
}
