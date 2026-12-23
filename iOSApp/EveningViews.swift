import AppCore
import SwiftUI

// The check-in's "Yesterday evening" row, the cycle tap and their two Settings switches (package D2).
// The texts and the rules are in AppCore (`EveningStrings`, `EveningContext`); docs/research/algorithms/READINESS.md 3.10.

/// The part of the morning check-in the two new switches add; shown only when at least one of them is on.
struct EveningContextSection: View {
    @Environment(AppModel.self) private var model
    @Binding var evening: EveningAnswers
    @Binding var cycle: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            if model.settings.eveningMarks {
                Divider().overlay(Theme.divider)
                EveningRow(answers: $evening)
            }
            if model.settings.cycleMark {
                Divider().overlay(Theme.divider)
                CycleMarkRow(marked: $cycle)
            }
        }
    }
}

/// Cold water and sauna with one tap each, and "None of these".
struct EveningRow: View {
    @Binding var answers: EveningAnswers
    private let strings = EveningStrings.current

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(strings.eveningTitle).font(.headline)
            HStack(spacing: 6) {
                EveningChip(title: strings.coldWater, selected: answers.isOn(.coldWater)) { answers.tap(.coldWater) }
                EveningChip(title: strings.sauna, selected: answers.isOn(.sauna)) { answers.tap(.sauna) }
                EveningChip(title: strings.noneOfThese, selected: answers.isNone) { answers.tapNone() }
            }
            Text(strings.coldWaterHint).font(.caption).foregroundStyle(Theme.secondary)
            Text(strings.eveningNote).font(.caption).foregroundStyle(Theme.secondary)
        }
    }
}

/// The one optional tap "My cycle affects me today"; tapped again it clears.
struct CycleMarkRow: View {
    @Binding var marked: Bool
    private let strings = EveningStrings.current

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            EveningChip(title: strings.cycleTap, selected: marked) { marked.toggle() }
            Text(strings.cycleNote).font(.caption).foregroundStyle(Theme.secondary)
        }
    }
}

struct EveningChip: View {
    let title: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(selected ? Theme.accentFill : Theme.surface, in: RoundedRectangle(cornerRadius: Corner.chip))
                .foregroundStyle(selected ? Theme.onAccent : Theme.text)
        }
        .buttonStyle(.press)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// The two switches under "Habit questions" in Settings; off by default.
struct EveningSettingsRows: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Toggle(EveningStrings.current.eveningSwitch, isOn: Binding(
            get: { model.settings.eveningMarks },
            set: { value in model.updateWithoutReindex { $0.eveningMarks = value } }
        ))
        Toggle(EveningStrings.current.cycleSwitch, isOn: Binding(
            get: { model.settings.cycleMark },
            set: { value in model.updateWithoutReindex { $0.cycleMark = value } }
        ))
    }
}

struct EveningSettingsFooter: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: EveningStrings.current.eveningSwitchFooter)
            Text(verbatim: EveningStrings.current.cycleSwitchFooter)
        }
    }
}

/// For the CI screenshots only: scrolls a check-in section into view after launch.
struct DemoScrollTo: ViewModifier {
    let id: String?

    func body(content: Content) -> some View {
        ScrollViewReader { proxy in
            content.task {
                guard let id else { return }
                try? await Task.sleep(for: .milliseconds(500))
                proxy.scrollTo(id, anchor: .center)
            }
        }
    }
}
