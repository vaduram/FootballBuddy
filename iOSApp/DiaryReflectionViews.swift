import AppCore
import SwiftUI

// The match diary's counters and two reflection questions (package D7a; docs/research/algorithms/FITNESS.md "Match diary: counters
// and reflection"). Which counters show, what is prefilled and what the totals are is decided in AppCore (`DiaryCounter`,
// `DiaryCounters`, `DiaryTotals`); these views only read it.

extension AppModel {
    /// The grey line "Last time you wrote: ..." for the match-day card's goal step; `nil` when there is none.
    func matchDayLastTime(now: Date) -> String? {
        MatchDayCard.lastTimeLine(now: now, summaries: summaries, settings: settings.matchDay, calendar: .current)
    }
}

/// The counters of the position chosen in this diary, as steppers that start empty: "--" is not counted, 0 is a counted zero.
struct DiaryCountersBlock: View {
    @Binding var diary: MatchDiary
    /// The goals conceded the sheet starts from (`DiaryCounters.concededPrefill`); the player can change it.
    let concededPrefill: Int?

    var body: some View {
        let s = DiaryReflectionStrings.current
        VStack(alignment: .leading, spacing: 10) {
            ForEach(diary.shownCounters, id: \.self) { counter in
                row(counter, s)
            }
            Text(verbatim: s.countersNote).font(.footnote).foregroundStyle(Theme.secondary)
        }
    }

    private func shown(_ counter: DiaryCounter) -> Int? {
        counter.value(in: diary) ?? (counter == .goalsConceded ? concededPrefill : nil)
    }

    private func change(_ counter: DiaryCounter, to value: Int?) {
        var next = diary
        counter.set(value, in: &next)
        diary = next
    }

    /// From "--" the first tap down counts a zero; from 0 it goes back to "--".
    private func lowered(_ value: Int?) -> Int? {
        guard let value else { return 0 }
        return value > 0 ? value - 1 : nil
    }

    private func row(_ counter: DiaryCounter, _ s: DiaryReflectionStrings) -> some View {
        let value = shown(counter)
        let name = s.counter(counter)
        return TrailingRow {
            Text(verbatim: name).font(.subheadline.weight(.semibold))
        } trailing: {
            Stepper(onIncrement: {
                change(counter, to: (value ?? 0) + 1)
            }, onDecrement: {
                change(counter, to: lowered(value))
            }, label: {
                Text(verbatim: value.map { "\($0)" } ?? "--").monospacedDigit()
            })
            .fixedSize()
            .accessibilityLabel(Text(verbatim: name))
            .accessibilityValue(Text(verbatim: value.map { "\($0)" } ?? s.notCounted))
        }
    }
}

/// "Look back": two optional questions, collapsed until the player opens it.
struct DiaryReflectionCard: View {
    @Binding var diary: MatchDiary
    @Binding var isOpen: Bool

    var body: some View {
        let s = DiaryReflectionStrings.current
        Card {
            DisclosureGroup(isExpanded: $isOpen) {
                VStack(alignment: .leading, spacing: 16) {
                    Text(verbatim: s.reflectionHint).font(.footnote).foregroundStyle(Theme.secondary)
                    DiaryQuestionView(question: s.wentWellQuestion, answer: answer(\.wentWell))
                    DiaryQuestionView(question: s.nextTimeQuestion, answer: answer(\.nextTime))
                    Text(verbatim: s.privacyNote).font(.footnote).foregroundStyle(Theme.secondary)
                }
                .padding(.top, 10)
            } label: {
                Text(verbatim: s.reflectionTitle).font(.headline)
            }
            .tint(Theme.accent)
        }
    }

    private func answer(_ path: WritableKeyPath<MatchDiary, DiaryAnswer?>) -> Binding<DiaryAnswer> {
        Binding(get: { diary[keyPath: path] ?? DiaryAnswer() }, set: { diary[keyPath: path] = $0 })
    }
}

/// One question: the tags as tappable chips and the optional short text. Dictation is the keyboard's own.
struct DiaryQuestionView: View {
    let question: String
    @Binding var answer: DiaryAnswer

    var body: some View {
        let s = DiaryReflectionStrings.current
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: question).font(.subheadline.weight(.semibold))
            Text(verbatim: s.tagsHint).font(.footnote).foregroundStyle(Theme.secondary)
            FlowChips(items: DiaryTag.allCases) { tag in
                chip(tag, s)
            }
            TextField(s.textPlaceholder, text: Binding(
                get: { answer.text ?? "" },
                set: { answer.text = String($0.prefix(DiaryAnswer.textLimit)) }
            ), axis: .vertical)
                .lineLimit(1...3)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(Theme.raised, in: RoundedRectangle(cornerRadius: Corner.button))
            Text(verbatim: "\((answer.text ?? "").count)/\(DiaryAnswer.textLimit)")
                .font(.footnote)
                .monospacedDigit()
                .foregroundStyle(Theme.secondary)
                .accessibilityHidden(true)
        }
    }

    private func chip(_ tag: DiaryTag, _ s: DiaryReflectionStrings) -> some View {
        let on = answer.contains(tag)
        return Button {
            answer.toggle(tag)
        } label: {
            Text(verbatim: s.tag(tag))
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 14)
                .frame(minHeight: 44)
                .background(on ? Theme.accentFill : Theme.raised, in: Capsule())
                .foregroundStyle(on ? Theme.onAccent : Theme.text)
        }
        .buttonStyle(.press)
        .disabled(!on && !answer.canAddTag)
        .accessibilityLabel(Text(verbatim: s.tag(tag)))
        .accessibilityValue(Text(verbatim: on ? s.chipOn : s.chipOff))
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// What the summary's diary card adds: the counters that have a value, then the two answers (tags, then the text).
struct DiaryCardExtras: View {
    let diary: MatchDiary

    var body: some View {
        let s = DiaryReflectionStrings.current
        let counters = diary.countersWithValue
        let answers = diary.visibleAnswers
        if !counters.isEmpty || !answers.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                if !counters.isEmpty {
                    HStack(alignment: .top, spacing: 12) {
                        ForEach(Array(counters.enumerated()), id: \.offset) { _, item in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: s.counter(item.counter)).font(.footnote).foregroundStyle(Theme.secondary)
                                Text(verbatim: "\(item.value)").font(.title3.bold()).monospacedDigit()
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
                ForEach(Array(answers.enumerated()), id: \.offset) { _, item in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: s.label(isWentWell: item.isWentWell)).font(.footnote).foregroundStyle(Theme.secondary)
                        let words = item.answer.knownTags.map { s.tag($0) }.joined(separator: " · ")
                        if !words.isEmpty {
                            Text(verbatim: words).font(.subheadline.weight(.semibold))
                        }
                        if let text = item.answer.text {
                            Text(verbatim: text).font(.subheadline)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }
}

/// A counter's season total: the number, and the matches it comes from. No per-90 value, no trend, no comparison.
struct DiaryCounterTile: View {
    let total: DiaryCounterTotal

    var body: some View {
        let s = DiaryReflectionStrings.current
        let name = s.counter(total.counter)
        let matches = MatchRecordStrings.current.matchesCount(total.matches)
        VStack(alignment: .leading, spacing: 4) {
            Text(verbatim: name).font(.footnote).foregroundStyle(Theme.secondary)
            Text(verbatim: "\(total.total)").scaledFont(size: 32, weight: .bold).monospacedDigit().lineLimit(1)
            Text(verbatim: matches).font(.footnote).foregroundStyle(Theme.secondary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.row, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: s.seasonTotal(name, total.total, matches)))
    }
}
