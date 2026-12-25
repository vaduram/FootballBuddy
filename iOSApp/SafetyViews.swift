import AppCore
import SwiftUI

// Health and safety (docs/research/SAFETY_CARDS.md): the library cards, the illness level and the test session after an
// illness, and the AED question of a pitch. General information from public sources: nothing here diagnoses, treats or reads the
// pain log, and no card is offered because of an entry there. Texts come from AppCore's SafetyStrings.

/// The library: every card, opened by the player.
struct SafetyLibraryView: View {
    var body: some View {
        let t = L10n.safety
        List {
            Section {
                ForEach(SafetyCards.all, id: \.self) { id in
                    NavigationLink(value: Route.safetyCard(id)) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: SafetyCards.card(id, .current).title)
                            Text(verbatim: SafetyCards.card(id, .current).summary)
                                .font(.footnote).foregroundStyle(Theme.secondary)
                        }
                    }
                }
            } footer: {
                Text(verbatim: t.libraryIntro + " " + t.footer)
            }
        }
        .scrollContentBackground(.hidden)
        .readableWidth()
        .background(Theme.background)
        .navigationTitle(t.libraryTitle)
    }
}

struct SafetyCardView: View {
    let id: SafetyCardID
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL

    var body: some View {
        let t = L10n.safety
        let card = SafetyCards.card(id, .current)
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(verbatim: card.summary).font(.subheadline).foregroundStyle(Theme.secondary)
                if !card.emergencyNumbers.isEmpty { callButtons(card, t) }
                ForEach(card.sections.indices, id: \.self) { index in
                    let section = card.sections[index]
                    VStack(alignment: .leading, spacing: 6) {
                        Text(verbatim: section.heading).font(.headline).accessibilityAddTraits(.isHeader)
                        ForEach(section.lines, id: \.self) { line in
                            Text(verbatim: line).font(.body)
                        }
                    }
                }
                if id == .collapse, let url = SafetyCards.aedLink(.current) {
                    Link(destination: url) {
                        Label(t.aedLinkTitle, systemImage: "link").font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    }
                }
                if id == .ankleSprain {
                    NavigationLink(value: Route.workout(.ankleBalance)) {
                        Label(t.ankleRoutine, systemImage: "figure.balance")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    }
                }
                DisclosureGroup {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(card.why, id: \.self) { line in
                            Text(verbatim: line).font(.footnote).foregroundStyle(Theme.secondary)
                        }
                    }
                    .padding(.top, 6)
                } label: {
                    Text(verbatim: t.whyTitle).font(.headline)
                }
                Text(verbatim: card.footer).font(.footnote).foregroundStyle(Theme.secondary)
            }
            .padding(20)
        }
        .background(Theme.background)
        .navigationTitle(card.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func callButtons(_ card: SafetyCard, _ t: SafetyStrings) -> some View {
        VStack(spacing: 10) {
            ForEach(card.emergencyNumbers, id: \.self) { number in
                Button {
                    if let url = URL(string: "tel:\(number)") { openURL(url) }
                } label: {
                    Label(t.callButton(number), systemImage: "phone.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(Theme.heartFill, in: RoundedRectangle(cornerRadius: Corner.button))
                        .foregroundStyle(Theme.onAccent)
                }
                .buttonStyle(.press)
            }
        }
    }
}

/// A row that opens one card or the whole library.
struct SafetyCardLink: View {
    var card: SafetyCardID?

    var body: some View {
        NavigationLink(value: card.map(Route.safetyCard) ?? Route.safetyCards) {
            Label {
                Text(verbatim: card.map { SafetyCards.title($0, .current) } ?? L10n.safety.libraryTitle)
                    .font(.subheadline.weight(.semibold))
            } icon: {
                Image(systemName: card == .collapse ? "cross.case" : "book")
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        }
    }
}

// MARK: Illness

/// The two levels under "I feel ill" in the check-in. Nothing is picked for the player: an ill day saved without a level
/// stays a rest day without one.
struct IllnessLevelPicker: View {
    @Binding var level: IllnessLevel?

    var body: some View {
        let t = L10n.safety
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: t.levelQuestion).font(.subheadline.weight(.semibold))
            ForEach([IllnessLevel.cold, .wholeBody], id: \.self) { option in
                Button {
                    level = option
                } label: {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: level == option ? "largecircle.fill.circle" : "circle")
                            .foregroundStyle(Theme.accent)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: option == .cold ? t.levelCold : t.levelWholeBody).font(.subheadline.weight(.semibold))
                            Text(verbatim: option == .cold ? t.levelColdDetail : t.levelWholeBodyDetail)
                                .font(.caption).foregroundStyle(Theme.secondary)
                        }
                        Spacer(minLength: 0)
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.press)
                .accessibilityAddTraits(level == option ? .isSelected : [])
            }
        }
    }
}

/// The offer of a test session after an illness, and its two checks. Shown only after an illness the player marked.
struct IllnessReturnCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let stage = model.illnessStage
        if stage != .none, !stage.rests {
            let t = L10n.safety
            Card {
                switch stage {
                case .offered:
                    heading(t.offerTitle)
                    Text(verbatim: t.offerText(after: model.settings.illnessReturn?.level)).font(.subheadline)
                    answer(t.offerStart, filled: true) { model.answerIllness { $0.testSessionDone(at: Date()) } }
                    answer(t.offerDecline, filled: false) { model.answerIllness { $0.declining() } }
                case .shortCheckDue:
                    heading(t.shortCheckTitle)
                    Text(verbatim: t.shortCheckBody).font(.subheadline)
                    checks(t) { $0.answeringShortCheck($1, now: Date()) }
                case .waitingForDayCheck:
                    heading(t.dayCheckTitle)
                    Text(verbatim: t.dayWaiting).font(.subheadline)
                case .dayCheckDue:
                    heading(t.dayCheckTitle)
                    Text(verbatim: t.dayCheckBody).font(.subheadline)
                    checks(t) { $0.answeringDayCheck($1, now: Date()) }
                default:
                    EmptyView()
                }
                Text(verbatim: t.illnessWhy).font(.caption).foregroundStyle(Theme.secondary)
                Text(verbatim: t.footer).font(.caption).foregroundStyle(Theme.secondary)
            }
        }
    }

    private func heading(_ text: String) -> some View {
        Text(verbatim: text).font(.headline).accessibilityAddTraits(.isHeader)
    }

    private func answer(_ title: String, filled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(verbatim: title)
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(filled ? Theme.accentFill : Theme.raised, in: RoundedRectangle(cornerRadius: Corner.chip))
                .foregroundStyle(filled ? Theme.onAccent : Theme.text)
        }
        .buttonStyle(.press)
    }

    @ViewBuilder
    private func checks(_ t: SafetyStrings, _ record: @escaping (IllnessReturn, IllnessCheck) -> IllnessReturn) -> some View {
        answer(t.checkClear, filled: true) { model.answerIllness { record($0, .clear) } }
        answer(t.checkSymptoms, filled: false) { model.answerIllness { record($0, .symptoms) } }
        if model.settings.illnessReturn?.stoppedOn != nil {
            Text(verbatim: t.symptomsAnswer).font(.footnote).foregroundStyle(Theme.secondary)
        }
    }
}

/// The answer to a check that named symptoms: stop for today.
struct IllnessStoppedNote: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if model.illnessStage == .stoppedToday {
            let t = L10n.safety
            Card {
                Text(verbatim: t.symptomsAnswer).font(.subheadline)
                Text(verbatim: t.footer).font(.caption).foregroundStyle(Theme.secondary)
            }
        }
    }
}

// MARK: AED

/// "Do you know where the nearest AED is at this pitch?", the player's own note and a reminder. The answer and the note stay on
/// the device with the pitch. No AED map: the Czech rescue service's own page is only linked, and only in Czech.
struct AEDSection: View {
    @Binding var answer: AEDAnswer?
    @Binding var note: String
    var onChange: () -> Void = {}
    @FocusState private var noteFocused: Bool

    var body: some View {
        let t = L10n.safety
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: t.aedHeading).font(.subheadline.weight(.semibold)).accessibilityAddTraits(.isHeader)
            Text(verbatim: t.aedQuestion).font(.subheadline)
            FittingStack(spacing: 10, stackedSpacing: 10) {
                choice(t.aedKnown, .known)
                choice(t.aedNotKnown, .notKnown)
            }
            TextField(t.aedNotePlaceholder, text: $note, axis: .vertical)
                .lineLimit(1...3)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .frame(minHeight: 44)
                .background(Theme.raised, in: RoundedRectangle(cornerRadius: Corner.chip))
                .focused($noteFocused)
                .onChange(of: noteFocused) { _, focused in
                    if !focused { onChange() }
                }
            Text(verbatim: t.aedReminder + " " + t.aedOnDevice).font(.footnote).foregroundStyle(Theme.secondary)
                .fixedSize(horizontal: false, vertical: true)
            if let url = SafetyCards.aedLink(.current) {
                Link(destination: url) {
                    Label(t.aedLinkTitle, systemImage: "link").font(.footnote.weight(.semibold))
                        .frame(minHeight: 44, alignment: .leading)
                }
            }
        }
    }

    private func choice(_ title: String, _ value: AEDAnswer) -> some View {
        Button {
            answer = answer == value ? nil : value
            onChange()
        } label: {
            Text(verbatim: title)
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(answer == value ? Theme.accentFill : Theme.raised, in: RoundedRectangle(cornerRadius: Corner.chip))
                .foregroundStyle(answer == value ? Theme.onAccent : Theme.text)
        }
        .buttonStyle(.press)
        .accessibilityAddTraits(answer == value ? .isSelected : [])
    }
}

/// The AED section of a saved pitch in the pitch list; saves straight to the pitch.
struct SavedPitchAED: View {
    let pitchID: UUID
    @Environment(AppModel.self) private var model
    @State private var answer: AEDAnswer?
    @State private var note = ""
    @State private var loaded = false

    var body: some View {
        AEDSection(answer: $answer, note: $note, onChange: save)
            .onAppear {
                guard !loaded, let pitch = model.settings.pitch(pitchID) else { return }
                loaded = true
                answer = pitch.aedAnswer
                note = pitch.aedNote ?? ""
            }
            .onDisappear(perform: save)
    }

    private func save() {
        guard loaded else { return }
        model.setPitchAED(pitchID, answer: answer, note: note)
    }
}
