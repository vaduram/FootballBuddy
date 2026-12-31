import AppCore
import SwiftUI

// The pain log (docs/PAIN_LOG.md). Every text comes from AppCore's PainStrings, where tests check the
// banned words in all six languages. Nothing here links to or opens an exercise.

/// Today: what is logged, what it changes and the way in.
struct PainTodayCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let s = L10n.pain
        let current = model.painAssessments
        let stale = model.stalePainEntries
        // S8: a mild area on a day it cannot make lighter says so (runs the planner only when a mild row is shown).
        let kept = current.contains { $0.rule == .mild } ? model.painKeptDay : nil
        Card {
            HStack {
                Text(s.logTitle).font(.headline)
                Spacer()
                Button {
                    model.painSheet = .entry(nil)
                } label: {
                    Text(s.logPain)
                        .font(.subheadline.weight(.bold))
                        .padding(.horizontal, 14)
                        .frame(minHeight: 40)
                        .background(Theme.raised, in: Capsule())
                        .foregroundStyle(Theme.text)
                }
                .buttonStyle(.press)
            }
            if current.isEmpty && stale.isEmpty {
                Text(s.cardNothing).font(.footnote).foregroundStyle(Theme.secondary)
            }
            ForEach(current, id: \.entry.id) { assessment in
                Button {
                    model.painSheet = .result(assessment.entry.id)
                } label: {
                    PainStatusRow(assessment: assessment, keptDay: kept)
                }
                .buttonStyle(.press)
            }
            ForEach(stale) { entry in
                Button {
                    model.painSheet = .entry(entry.region)
                } label: {
                    Label(s.cardStale(entry.region.title()), systemImage: "clock.arrow.circlepath")
                        .font(.footnote.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 36, alignment: .leading)
                }
            }
            ForEach(model.painMorningChecksDue, id: \.self) { region in
                PainMorningQuestion(region: region)
            }
            Text(s.footer).font(.caption).foregroundStyle(Theme.secondary)
        }
    }
}

/// The morning check-in: "did it settle?" after training with pain, and "Anything hurting?".
struct PainCheckInSection: View {
    @Environment(AppModel.self) private var model
    let open: (PainSheet) -> Void

    var body: some View {
        let s = L10n.pain
        let kept = model.painAssessments.contains { $0.rule == .mild } ? model.painKeptDay : nil
        VStack(alignment: .leading, spacing: 12) {
            ForEach(model.painMorningChecksDue, id: \.self) { region in
                PainMorningQuestion(region: region)
            }
            Button {
                open(.entry(nil))
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "square.and.pencil").foregroundStyle(Theme.accent).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(s.anythingHurting).font(.headline)
                        Text(s.anythingHurtingDetail).font(.caption).foregroundStyle(Theme.secondary)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary).accessibilityHidden(true)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.press)
            ForEach(model.painAssessments, id: \.entry.id) { assessment in
                Button {
                    open(.result(assessment.entry.id))
                } label: {
                    PainStatusRow(assessment: assessment, keptDay: kept)
                }
                .buttonStyle(.press)
            }
        }
    }
}

struct PainStatusRow: View {
    let assessment: PainAssessment
    /// S8: the day a mild area cannot make lighter (`AppModel.painKeptDay`).
    let keptDay: PainKeptDay?

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: PainStyle.icon(assessment.rule))
                .foregroundStyle(PainStyle.color(assessment.rule))
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 2) {
                Text(assessment.level > 0 ? L10n.pain.cardRow(assessment.region.title(), assessment.level) : assessment.region.title())
                    .font(.subheadline.weight(.semibold))
                Text(PainLog.status(assessment.rule, keptDay: keptDay)).font(.footnote).foregroundStyle(Theme.secondary)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary).accessibilityHidden(true)
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
    }
}

enum PainStyle {
    static func icon(_ rule: PainRule) -> String {
        switch rule {
        case .emergency: "cross.case.fill"
        case .referral, .headKnock: "stethoscope"
        case .suddenRecent, .restArea: "pause.circle.fill"
        case .mild: "arrow.down.circle.fill"
        case .painFree: "checkmark.circle"
        }
    }

    static func color(_ rule: PainRule) -> Color {
        switch rule {
        case .emergency: Theme.heart
        case .referral, .headKnock: Theme.heartZones[3]
        case .suddenRecent, .restArea: Theme.heartZones[2]
        case .mild, .painFree: Theme.secondary
        }
    }
}

/// The next-morning check after training with pain: did it settle?
struct PainMorningQuestion: View {
    @Environment(AppModel.self) private var model
    let region: BodyRegion

    var body: some View {
        let s = L10n.pain
        VStack(alignment: .leading, spacing: 8) {
            Text(s.morningQuestion(region.title())).font(.subheadline.weight(.semibold))
            HStack(spacing: 8) {
                answer(s.morningSettled, settled: true)
                answer(s.morningWorse, settled: false)
            }
        }
    }

    private func answer(_ title: String, settled: Bool) -> some View {
        Button {
            model.answerPainMorningCheck(region, settled: settled)
        } label: {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(Theme.raised, in: RoundedRectangle(cornerRadius: Corner.chip))
                .foregroundStyle(Theme.text)
        }
        .buttonStyle(.press)
    }
}

/// Consent first (once), then the form, then the result.
struct PainFlowSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var step: PainSheet

    init(start: PainSheet) {
        _step = State(initialValue: start)
    }

    var body: some View {
        NavigationStack {
            Group {
                if !model.painConsented {
                    PainConsentView(onDecline: { dismiss() })
                } else {
                    switch step {
                    case .entry(let region):
                        PainEntryForm(start: region) { saved in step = .result(saved.id) }
                    case .result(let id):
                        PainResultView(entryID: id) { region in step = .entry(region) }
                    }
                }
            }
        }
    }
}

struct PainConsentView: View {
    @Environment(AppModel.self) private var model
    /// S7: the restore screen's own first line; `nil` shows the first-entry intro.
    var intro: String?
    /// `nil`: "I agree" turns the pain log on (`AppModel.agreeToPainLog`); the restore screen restores instead.
    var onAgree: (() -> Void)?
    let onDecline: () -> Void

    var body: some View {
        let s = L10n.pain
        let points: [(icon: String, text: String)] = [
            ("doc.text", s.consentWhat), ("arrow.down.circle", s.consentWhy), ("iphone", s.consentWhere),
            ("externaldrive", s.consentBackup), ("trash", s.consentDelete), ("info.circle", s.consentNotMedical),
        ]
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Image(systemName: "lock.shield")
                    .font(.system(size: 40))
                    .foregroundStyle(Theme.accent)
                    .accessibilityHidden(true)
                Text(intro ?? s.consentIntro).font(.body)
                // Not on the restore step, which has no pain log to open them from.
                if onAgree == nil {
                    VStack(spacing: 4) {
                        ForEach(PainWarning.questions, id: \.self) { PainWarningRow(question: $0, onRecorded: nil) }
                    }
                }
                ForEach(points.indices, id: \.self) { index in
                    Label {
                        Text(points[index].text).font(.subheadline)
                    } icon: {
                        Image(systemName: points[index].icon).foregroundStyle(Theme.accent)
                    }
                }
                Button {
                    if let onAgree { onAgree() } else { model.agreeToPainLog() }
                } label: {
                    Text(s.consentAgree)
                }
                .buttonStyle(.action(.primary, wide: true))
                Button(s.consentDecline, action: onDecline)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .padding(20)
            .readableWidth()
        }
        .background(Theme.background)
        .navigationTitle(s.logTitle)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// A knock to the head or chest pain, one tap from the pain log and before its consent.
struct PainWarningRow: View {
    let question: PainQuestion
    /// `nil` without consent: the text is only read.
    let onRecorded: ((PainEntry) -> Void)?

    var body: some View {
        NavigationLink {
            PainWarningView(question: question, onRecorded: onRecorded)
        } label: {
            Label(PainWarning.title(question), systemImage: question == .headKnock ? "stethoscope" : "cross.case.fill")
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
        }
    }
}

struct PainWarningView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let question: PainQuestion
    let onRecorded: ((PainEntry) -> Void)?

    var body: some View {
        let s = L10n.pain
        let warning = PainWarning(question)
        List {
            Section {
                Text(warning.title).font(.title2.bold())
                ForEach(warning.lines, id: \.self) { Text($0) }
            }
            Section {
                ForEach(warning.emergencyNumbers, id: \.self) { number in
                    if let call = URL(string: "tel:\(number)") {
                        Link(destination: call) {
                            Label(s.callNumber(number), systemImage: "phone.fill")
                        }
                    }
                }
            }
            if let onRecorded {
                Section {
                    Button(s.recordWarning) {
                        let entry = model.painLog.warningEntry(question, now: Date(), calendar: .current)
                        let saved = model.savePainEntry(entry)
                        dismiss()
                        onRecorded(saved)
                    }
                }
            }
            Section {
                Text(s.footer).font(.footnote).foregroundStyle(Theme.secondary)
            }
        }
        .scrollContentBackground(.hidden)
        .readableWidth()
        .background(Theme.background)
        .navigationTitle(s.logTitle)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Area, level, how and when it started, an optional note and, for a new episode or a higher level,
/// the safety questions (PAIN.md 1.2).
struct PainEntryForm: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    let start: BodyRegion?
    let onSaved: (PainEntry) -> Void

    @State private var region: BodyRegion?
    @State private var level = 2
    @State private var onset: PainOnset = .gradual
    @State private var since = Calendar.current.startOfDay(for: Date())
    @State private var note = ""
    @State private var answers: [PainQuestion: Bool] = [:]

    private func asksQuestions(at level: Int) -> Bool {
        guard let region else { return false }
        return model.painLog.needsQuestions(region: region, level: level, now: Date(), calendar: .current)
    }

    private var questions: [PainQuestion] {
        region.map { PainQuestion.questions(for: $0) } ?? []
    }

    private var canSave: Bool {
        region != nil && (!asksQuestions(at: level) || questions.allSatisfy { answers[$0] != nil })
    }

    private var hasOngoingPain: Bool {
        guard let region, let latest = model.painLog.latest(region) else { return false }
        return latest.level > 0
    }

    var body: some View {
        let s = L10n.pain
        Form {
            Section {
                ForEach(PainWarning.questions, id: \.self) { PainWarningRow(question: $0, onRecorded: onSaved) }
            }

            Section {
                PainFigurePicker(selected: region, onSelect: select)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 220 : 140), spacing: 8)], spacing: 8) {
                    ForEach(BodyRegion.allCases, id: \.self) { item in
                        Button {
                            select(item)
                        } label: {
                            Text(item.title())
                                .font(.subheadline.weight(.semibold))
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .padding(.horizontal, 6)
                                .background(region == item ? Theme.accentFill : Theme.raised, in: RoundedRectangle(cornerRadius: Corner.chip))
                                .foregroundStyle(region == item ? Theme.onAccent : Theme.text)
                        }
                        .buttonStyle(.press)
                        .accessibilityAddTraits(region == item ? .isSelected : [])
                    }
                }
                .padding(.vertical, 4)
            } header: {
                Text(s.whereQuestion)
            }

            if let region {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(s.level(level)).scaledFont(size: 34, weight: .bold).monospacedDigit()
                            .accessibilityHidden(true)
                        Slider(value: Binding(get: { Double(level) }, set: { level = Int($0.rounded()) }), in: 0...10, step: 1)
                            .tint(level > PainGuard.stopAbove ? Theme.heart : Theme.accent)
                            .accessibilityLabel(s.levelQuestion)
                            .accessibilityValue(s.level(level))
                        HStack {
                            Text(s.levelNone)
                            Spacer()
                            Text(s.levelWorst)
                        }
                        .font(.caption)
                        .foregroundStyle(Theme.secondary)
                    }
                    if hasOngoingPain {
                        Button(s.gone) { save(level: 0) }
                    }
                } header: {
                    Text(s.levelQuestion)
                }

                Section {
                    Picker(s.onsetQuestion, selection: $onset) {
                        Text(s.onsetSudden).tag(PainOnset.sudden)
                        Text(s.onsetGradual).tag(PainOnset.gradual)
                    }
                    .pickerStyle(.segmented)
                    Text(s.onsetHint).font(.footnote).foregroundStyle(Theme.secondary)
                    DatePicker(s.sinceQuestion, selection: $since, in: ...Date(), displayedComponents: .date)
                } header: {
                    Text(s.onsetQuestion)
                }

                Section {
                    TextField(s.notePlaceholder, text: $note, axis: .vertical)
                        .lineLimit(1...4)
                        .onChange(of: note) { _, new in
                            if new.count > PainEntry.noteLimit { note = String(new.prefix(PainEntry.noteLimit)) }
                        }
                } header: {
                    Text(s.noteTitle)
                }

                if asksQuestions(at: level) {
                    Section {
                        ForEach(questions, id: \.self) { question in
                            PainQuestionRow(text: question.text(for: region), answer: Binding(
                                get: { answers[question] }, set: { answers[question] = $0 }
                            ))
                        }
                        if !canSave {
                            Text(s.answerAll).font(.footnote).foregroundStyle(Theme.secondary)
                        }
                    } header: {
                        Text(s.questionsTitle)
                    } footer: {
                        Text(s.questionsIntro)
                    }
                }
            }

            Section {
                Text(s.footer).font(.footnote).foregroundStyle(Theme.secondary)
            }
        }
        // Return adds a line to the note, so without this the keyboard stays over the questions under it.
        .scrollDismissesKeyboard(.immediately)
        .scrollContentBackground(.hidden)
        .readableWidth()
        .background(Theme.background)
        .navigationTitle(s.logTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                ReasonButton(Text("Save").bold(), reason: canSave ? nil : region == nil
                             ? FeedbackStrings.current.needsRegion : FeedbackStrings.current.needsAnswers) { save(level: level) }
            }
        }
        .onAppear {
            if region == nil, let start { select(start) }
        }
    }

    private func select(_ item: BodyRegion) {
        region = item
        let draft = model.painLog.draft(region: item, now: Date(), calendar: .current)
        level = draft.level
        onset = draft.onset
        since = draft.since
        answers = [:]
    }

    private func save(level: Int) {
        guard let region else { return }
        let asked = asksQuestions(at: level)
        let yes = asked ? Set(answers.filter { $0.value }.map { $0.key }) : []
        let entry = PainEntry(region: region, level: level, onset: onset, since: since, recordedAt: Date(), note: note,
                              flags: yes, asked: asked)
        onSaved(model.savePainEntry(entry))
    }
}

struct PainQuestionRow: View {
    let text: String
    @Binding var answer: Bool?

    var body: some View {
        let s = L10n.pain
        VStack(alignment: .leading, spacing: 8) {
            Text(text).font(.subheadline)
            HStack(spacing: 8) {
                choice(s.yes, value: true)
                choice(s.no, value: false)
            }
        }
        .padding(.vertical, 4)
    }

    private func choice(_ title: String, value: Bool) -> some View {
        let selected = answer == value
        return Button {
            answer = value
        } label: {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 40)
                .background(selected ? (value ? Theme.warningFill : Theme.accentFill) : Theme.raised,
                            in: RoundedRectangle(cornerRadius: Corner.chip))
                .foregroundStyle(selected ? Theme.onAccent : Theme.text)
        }
        .buttonStyle(.press)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// What the entry means for today: a referral, the emergency screen, or the load-management message.
struct PainResultView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let entryID: UUID
    let onUpdate: (BodyRegion) -> Void

    var body: some View {
        if let entry = model.painLog.entries.first(where: { $0.id == entryID }) {
            let result = model.painLog.result(for: entry, now: Date(), calendar: .current, keptDay: model.painKeptDay)
            if result.rule == .emergency {
                emergency(result, entry: entry)
            } else {
                standard(result, entry: entry)
            }
        } else {
            Text(L10n.pain.cardNothing)
                .toolbar { doneButton }
        }
    }

    private var doneButton: some ToolbarContent {
        ToolbarItem(placement: .confirmationAction) {
            Button("Done") { dismiss() }.bold()
        }
    }

    private func emergency(_ result: PainResult, entry: PainEntry) -> some View {
        let s = L10n.pain
        return ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Image(systemName: "cross.case.fill").font(.system(size: 44)).accessibilityHidden(true)
                Text(result.title).font(.largeTitle.bold())
                ForEach(result.lines, id: \.self) { line in
                    Text(line).font(.title3)
                }
                ForEach(result.emergencyNumbers, id: \.self) { number in
                    if let call = URL(string: "tel:\(number)") {
                        Link(destination: call) {
                            Label(s.callNumber(number), systemImage: "phone.fill")
                                .font(.title3.bold())
                                .frame(maxWidth: .infinity, minHeight: 56)
                                .background(Color.white, in: RoundedRectangle(cornerRadius: Corner.row))
                                .foregroundStyle(PainResultView.emergencyRed)
                        }
                    }
                }
                clearance(result, entry: entry)
                Text(s.footer).font(.footnote)
            }
            .padding(24)
            .readableWidth()
        }
        .foregroundStyle(.white)
        .background(PainResultView.emergencyRed.ignoresSafeArea())
        .toolbar { doneButton }
        .toolbarColorScheme(.dark, for: .navigationBar)
    }

    static let emergencyRed = Color(red: 0.72, green: 0.09, blue: 0.09)

    private func standard(_ result: PainResult, entry: PainEntry) -> some View {
        let s = L10n.pain
        return List {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Label(result.title, systemImage: PainStyle.icon(result.rule))
                        .font(.title2.bold())
                        .foregroundStyle(PainStyle.color(result.rule))
                    // A head knock recorded without a body area has no level.
                    if entry.level > 0 {
                        Text(s.cardRow(entry.region.title(), entry.level)).font(.subheadline).foregroundStyle(Theme.secondary)
                    }
                }
                .padding(.vertical, 4)
                ForEach(result.lines, id: \.self) { line in
                    Text(line)
                }
            }
            clearance(result, entry: entry)
            if let note = entry.note {
                Section {
                    Text(note)
                } header: {
                    Text(s.noteTitle)
                }
            }
            Section {
                Button(s.update) { onUpdate(entry.region) }
                Text(s.footer).font(.footnote).foregroundStyle(Theme.secondary)
            }
        }
        .scrollContentBackground(.hidden)
        .readableWidth()
        .background(Theme.background)
        .navigationTitle(s.logTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { doneButton }
    }

    @ViewBuilder
    private func clearance(_ result: PainResult, entry: PainEntry) -> some View {
        if result.offersClearance {
            let s = L10n.pain
            Section {
                Button(s.clearButton) { model.clearPainEntry(entry.id) }
            } footer: {
                Text(s.clearNote)
            }
        }
    }
}

/// Settings → Pain log: consent, export, delete.
struct PainSettingsSection: View {
    @Environment(AppModel.self) private var model
    @State private var confirmDelete = false
    @State private var confirmWithdraw = false
    @State private var exportURL: URL?

    var body: some View {
        let s = L10n.pain
        Section {
            if let consent = model.settings.painLogConsent {
                LabeledContent(s.settingsOn(consent.formatted(date: .abbreviated, time: .omitted)),
                               value: s.settingsEntries(model.painLog.entries.count))
                Button(s.logPain) { model.painSheet = .entry(nil) }
                if let exportURL {
                    ShareLink(item: exportURL) { Text(s.settingsExport) }
                } else {
                    Button(s.settingsExport) { exportURL = model.painLogCSVFile() }
                        .disabled(model.painLog.isEmpty)
                }
                Button(s.settingsDelete, role: .destructive) { confirmDelete = true }
                    .disabled(model.painLog.isEmpty)
                    .confirmationDialog(s.settingsDelete, isPresented: $confirmDelete, titleVisibility: .visible) {
                        Button(s.settingsDelete, role: .destructive) {
                            model.deletePainLog()
                            exportURL = nil
                        }
                    } message: {
                        Text(s.settingsDeleteConfirm)
                    }
                Button(s.settingsWithdraw, role: .destructive) { confirmWithdraw = true }
                    .confirmationDialog(s.settingsWithdraw, isPresented: $confirmWithdraw, titleVisibility: .visible) {
                        Button(s.settingsWithdraw, role: .destructive) {
                            model.withdrawPainLogConsent()
                            exportURL = nil
                        }
                    } message: {
                        Text(s.settingsDeleteConfirm)
                    }
            } else {
                LabeledContent(s.logTitle, value: s.settingsOff)
                Button(s.settingsStart) { model.painSheet = .entry(nil) }
            }
        } header: {
            SettingsHeader(s.logTitle, [s.settingsFooter])
        } footer: {
            Text(verbatim: MeStrings.current.painPrivacy)
        }
        // A CSV made earlier would share the log as it was then.
        .onChange(of: model.painLog) { exportURL = nil }
    }
}

/// FIFA 11+ and any other guided routine while pain is logged: stop above 3/10 (PainGuard).
struct PainRoutineGuard: View {
    let onStop: () -> Void

    var body: some View {
        let s = L10n.pain
        Section {
            Label(s.routineGuard, systemImage: "exclamationmark.triangle")
                .font(.subheadline)
            Button(s.routineStop, role: .destructive, action: onStop)
        }
    }
}
