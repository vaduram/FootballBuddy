import AppCore
import SwiftUI

// The after-training card (#300): fluids, carbohydrate and protein by the time to the next session.
// Text and numbers come from AppCore (RecoveryNutrition, NutritionStrings).

/// The whole card: on the session summary and at the top of the "Why?" screen.
struct AfterTrainingCard: View {
    let text: RecoveryCardText
    /// Shows the "Why these amounts?" link to this session's screen.
    var whyID: UUID?
    /// Without a body mass there are only plate shares: a link to where it is set.
    var asksForMass = false
    @Environment(AppModel.self) private var model

    var body: some View {
        let open = model.allows(.meals)
        let text = open ? self.text : self.text.withoutAmounts
        Card {
            VStack(alignment: .leading, spacing: 2) {
                Label {
                    Text(verbatim: text.title)
                } icon: {
                    Image(systemName: "fork.knife")
                }
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
                if let headline = text.headline {
                    Text(verbatim: headline)
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondary)
                }
            }
            if !text.plates.isEmpty { MealPlates(rows: Array(text.plates.prefix(3))) }
            ForEach(text.rows) { row in
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: row.label)
                        .font(.subheadline.weight(.semibold))
                    ForEach(row.lines, id: \.self) { line in
                        Text(verbatim: line)
                            .font(.subheadline)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if !open { PlusLockedRow(feature: .meals) }
            if asksForMass && open { AddMassLink() }
            if let note = text.note {
                Label {
                    Text(verbatim: note)
                } icon: {
                    Image(systemName: "scalemass")
                }
                .font(.footnote)
            }
            Text(verbatim: text.footer)
                .font(.footnote)
                .foregroundStyle(Theme.secondary)
            if let whyID {
                NavigationLink(value: Route.afterTraining(whyID)) {
                    Text(verbatim: L10n.nutrition.whyLink)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                }
                .font(.subheadline.weight(.semibold))
            }
        }
    }
}

private struct AddMassLink: View {
    var body: some View {
        NavigationLink(value: Route.settings(.body)) {
            Label {
                Text(verbatim: RefuelStrings.current.addMass)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: "scalemass")
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        }
        .font(.subheadline.weight(.semibold))
    }
}

/// On a run's screen, for runs of the last two days.
struct RunRecoveryCard: View {
    @Environment(AppModel.self) private var model
    let run: GuidedRunRecord

    var body: some View {
        if RecoveryNutrition.showsOnSummary(end: run.start.addingTimeInterval(run.seconds), now: Date()),
           let advice = model.recoveryAdvice(for: run.id) {
            AfterTrainingCard(text: L10n.nutrition.card(advice), whyID: run.id, asksForMass: advice.asksForMass)
        }
    }
}

/// In a session summary: the card for sessions of the last two days, else the weigh-in card alone.
struct SessionRecoveryCard: View {
    @Environment(AppModel.self) private var model
    let record: SessionRecord

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if RecoveryNutrition.showsOnSummary(end: record.bodySessionWindow.end, now: Date()),
               let advice = model.recoveryAdvice(for: record.id) {
                AfterTrainingCard(text: L10n.nutrition.card(advice), whyID: record.id, asksForMass: advice.asksForMass)
            } else {
                SessionFluidCard(record: record)
            }
            if record.kind == .match { SafetyCardLink(card: .recovery) }
        }
    }
}

/// On Today after a session or run: the meals that put it back; the rest one tap away.
struct TodayAfterTrainingCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let id = model.todayRecoveryID, let advice = model.recoveryAdvice(for: id) {
            let s = L10n.nutrition
            let open = model.allows(.meals)
            let text = open ? s.card(advice) : s.card(advice).withoutAmounts
            Card {
                HStack(alignment: .firstTextBaseline) {
                    Label {
                        Text(verbatim: text.title)
                    } icon: {
                        Image(systemName: "fork.knife")
                    }
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button {
                        model.dismissTodayRecovery(id)
                    } label: {
                        Image(systemName: "xmark")
                            .frame(width: 44, height: 44)
                    }
                    .foregroundStyle(Theme.secondary)
                    .padding(.vertical, -12)
                    .accessibilityLabel(Text(verbatim: s.hide))
                }
                if let headline = text.headline {
                    Text(verbatim: headline)
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondary)
                }
                if text.plates.isEmpty {
                    ForEach(text.summaryLines, id: \.self) { line in
                        Text(verbatim: line)
                            .font(.subheadline)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } else {
                    MealPlates(rows: Array(text.plates.prefix(3)))
                }
                if !open { PlusLockedRow(feature: .meals) }
                if advice.asksForMass && open { AddMassLink() }
                NavigationLink(value: Route.afterTraining(id)) {
                    Text(verbatim: s.showAll)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                }
                .font(.subheadline.weight(.semibold))
            }
        }
    }
}

/// The full card, then why: the rules with their per-kilogram numbers, what the grams look like,
/// special cases, the medical note and the sources.
struct AfterTrainingView: View {
    @Environment(AppModel.self) private var model
    let id: UUID

    var body: some View {
        let s = L10n.nutrition
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let advice = model.recoveryAdvice(for: id) {
                    AfterTrainingCard(text: s.card(advice), asksForMass: advice.asksForMass)
                    ForEach(s.why(advice)) { section in
                        Card {
                            Text(verbatim: section.title).font(.headline).accessibilityAddTraits(.isHeader)
                            ForEach(section.lines, id: \.self) { line in
                                Text(verbatim: line)
                                    .font(section.title == s.sourcesTitle ? Font.footnote : Font.subheadline)
                                    .foregroundStyle(section.title == s.sourcesTitle ? Theme.secondary : Theme.text)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                } else {
                    ContentUnavailableView("Session not found", systemImage: "exclamationmark.triangle")
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 32)
        }
        .background(Theme.background)
        .navigationTitle(Text(verbatim: s.whyTitle))
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Settings: the card, the optional approximate body mass (5 kg steps) and the alcohol sentence.
struct NutritionSettingsSection: View {
    @Environment(AppModel.self) private var model

    private var massSteps: [Int] {
        Array(stride(from: RecoveryNutrition.manualMassRange.lowerBound, through: RecoveryNutrition.manualMassRange.upperBound,
                     by: RecoveryNutrition.massStepKg))
    }

    private func explanations(_ nutrition: NutritionSettings, minor: Bool) -> [String] {
        let s = L10n.nutrition
        guard nutrition.enabled else { return [s.settingsFooter] }
        guard !minor else { return [s.settingsFooter, s.minorSettingsNote] }
        var lines = [s.settingsFooter, s.massFooter]
        if nutrition.approximateMassKg != nil, let date = nutrition.approximateMassSetAt {
            lines.append(s.massSetOn(date.formatted(date: .abbreviated, time: .omitted)))
        }
        return lines + [s.vegetarianFooter]
    }

    var body: some View {
        let s = L10n.nutrition
        let nutrition = model.settings.nutrition
        let minor = model.isBodyMinor
        Section {
            Toggle(isOn: Binding(get: { model.settings.nutrition.enabled }, set: { model.setNutritionCard($0) })) {
                Text(verbatim: s.settingsToggle)
            }
            if nutrition.enabled && !minor {
                Picker(selection: Binding(
                    get: { model.settings.nutrition.approximateMassKg ?? 0 },
                    set: { model.setApproximateMass($0 == 0 ? nil : $0) }
                )) {
                    Text(verbatim: s.massNotSet).tag(0)
                    ForEach(massSteps, id: \.self) { kg in
                        Text(verbatim: s.massValue(kg)).tag(kg)
                    }
                } label: {
                    Text(verbatim: s.massTitle)
                }
                if nutrition.approximateMassKg != nil {
                    Toggle(isOn: Binding(get: { model.settings.nutrition.massInBackups },
                                         set: { model.setNutritionMassInBackups($0) })) {
                        Text(verbatim: s.massBackupToggle)
                    }
                }
                Toggle(isOn: Binding(get: { model.settings.nutrition.vegetarianExamples },
                                     set: { model.setVegetarianExamples($0) })) {
                    Text(verbatim: s.vegetarianToggle)
                }
                .id("vegetarian")
                // The alcohol sentence needs a known adult birth year (RecoveryContext.knownAdult).
                if model.settings.birthYear != nil {
                    Toggle(isOn: Binding(get: { model.settings.nutrition.alcoholNote }, set: { model.setAlcoholNote($0) })) {
                        Text(verbatim: s.alcoholToggle)
                    }
                }
            }
        } header: {
            SettingsHeader(s.settingsTitle, explanations(nutrition, minor: minor))
        } footer: {
            Text(verbatim: MeStrings.current.nutritionPrivacy)
        }
    }
}
