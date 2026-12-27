import AppCore
import SwiftUI

/// The match whose diary is open; RootView shows it as a sheet.
struct DiaryEntryTarget: Identifiable, Hashable {
    let id: UUID
    /// The three short steps (`AfterMatchSheet`) instead of the whole diary.
    var quick = false
}

/// The few taps after a match: result, format and type, minutes, position, goals, assists, the counters of the position, own rating,
/// how much the player enjoyed it, a note and, folded away, two reflection questions (package D7a). Opponent, result and minutes
/// start from the fixture list and the recording.
struct MatchDiarySheet: View {
    let id: UUID
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var draft: SessionDetails?
    /// What the sheet opened with: once something differs, a swipe down does not throw it away.
    @State private var opened: SessionDetails?
    /// The score the fixture list filled in when the sheet opened; the note under the score shows only while it stands.
    @State private var fixtureScore: [Int]?
    /// The reflection questions are folded away until the player opens them (the demo screens open them).
    @State private var reflectionOpen = false

    /// `start`: what the short steps already hold; without it the diary starts from the saved session.
    init(id: UUID, start: SessionDetails? = nil) {
        self.id = id
        _draft = State(initialValue: start)
    }

    var body: some View {
        NavigationStack {
            Group {
                if let summary = model.summary(id), let saved = model.session(id)?.record.details {
                    ScrollViewReader { proxy in
                        form(summary: summary, saved: saved)
                            .task { await showDemoPart(proxy) }
                    }
                } else {
                    ContentUnavailableView("Session not found", systemImage: "exclamationmark.triangle")
                }
            }
            .background(Theme.background)
            .navigationTitle("Match diary")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Later") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if let draft {
                            model.saveDiary(id, entry: draft)
                            model.doneNotice = DoneNotice(text: FeedbackStrings.current.saved)
                        }
                        dismiss()
                    }
                    .bold()
                }
            }
            .interactiveDismissDisabled(opened != nil && draft != opened)
            .onAppear {
                if opened == nil { opened = model.diaryDraft(id) }
                if draft == nil {
                    draft = model.diaryDraft(id)
                    if let saved = model.session(id)?.record.details, saved.goalsFor == nil, saved.goalsAgainst == nil,
                       let filled = draft?.enteredScore {
                        fixtureScore = [filled.goalsFor, filled.goalsAgainst]
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func form(summary: SessionSummary, saved: SessionDetails) -> some View {
        let details = Binding(get: { draft ?? saved }, set: { draft = $0 })
        let diary = Binding(get: { details.wrappedValue.diary ?? MatchDiary() }, set: { details.wrappedValue.diary = $0 })
        let recordedMinutes = Int((summary.activeSeconds / 60).rounded())
        let rating = diary.wrappedValue.rating
        let playForFun = model.settings.playForFun
        let strings = MatchRecordStrings.current
        let concededPrefill = DiaryCounters.concededPrefill(
            details.wrappedValue, recordedMinutes: recordedMinutes,
            wholeMatchMinutes: DiaryCounters.wholeMatchMinutes(format: diary.wrappedValue.effectiveFormat, settings: model.settings))
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(Fmt.day(summary.startDate)).font(.footnote).foregroundStyle(Theme.secondary)

                Card {
                    TextField("Team name", text: Binding(
                        get: { details.wrappedValue.opponent ?? "" },
                        set: { details.wrappedValue.opponent = $0.isEmpty ? nil : $0 }
                    ))
                    .font(.title3.bold())
                    Picker("Home or away", selection: diary.isHome) {
                        Text("Home").tag(Bool?.some(true))
                        Text("Away").tag(Bool?.some(false))
                    }
                    .pickerStyle(.segmented)
                    TrailingRow {
                        Text("Result").font(.subheadline.weight(.semibold))
                    } trailing: {
                        ScoreSteppers(details: details)
                    }
                    if let fixtureScore, let now = details.wrappedValue.enteredScore, fixtureScore == [now.goalsFor, now.goalsAgainst] {
                        Text("Opponent and result from the fixture list.").font(.footnote).foregroundStyle(Theme.secondary)
                    }
                }

                Card {
                    MatchSetupFields(diary: diary)
                }

                Card {
                    TrailingRow {
                        Text("Minutes played").font(.subheadline.weight(.semibold))
                    } trailing: {
                        Stepper("\(diary.wrappedValue.minutesPlayed ?? recordedMinutes) min", value: Binding(
                            get: { diary.wrappedValue.minutesPlayed ?? recordedMinutes },
                            set: { diary.wrappedValue.minutesPlayed = $0 }
                        ), in: 0...130).fixedSize()
                    }
                    Text("Recorded: \(recordedMinutes) min of play. Change it if you came on later or went off early.")
                        .font(.footnote)
                        .foregroundStyle(Theme.secondary)
                    Picker("Position", selection: diary.position) {
                        ForEach(PlayingPosition.allCases, id: \.self) { position in
                            Text(position.title).tag(PlayingPosition?.some(position))
                        }
                    }
                    .pickerStyle(.segmented)
                    Divider().overlay(Theme.divider)
                    TrailingRow {
                        Text("Goals").font(.subheadline.weight(.semibold))
                    } trailing: {
                        Stepper("\(diary.wrappedValue.goals)", value: diary.goals, in: 0...20).fixedSize()
                    }
                    TrailingRow {
                        Text("Assists").font(.subheadline.weight(.semibold))
                    } trailing: {
                        Stepper("\(diary.wrappedValue.assists)", value: diary.assists, in: 0...20).fixedSize()
                    }
                    Divider().overlay(Theme.divider)
                    DiaryCountersBlock(diary: diary, concededPrefill: concededPrefill)
                }
                .id("diaryCounters")

                if playForFun {
                    Text(verbatim: strings.funOnNote).font(.footnote).foregroundStyle(Theme.secondary)
                } else {
                    Card {
                        TrailingRow {
                            Text("Your rating").font(.headline)
                            InfoTextButton(title: String(localized: "Your rating"), lines: [strings.ratingAnchors, strings.ratingLater])
                                .padding(.vertical, -10)
                        } trailing: {
                            Text(rating.map { "\($0) / 10" } ?? String(localized: "Not set"))
                                .font(.subheadline).foregroundStyle(Theme.secondary)
                        }
                        Text("How you played, not how the team did.").font(.footnote).foregroundStyle(Theme.secondary)
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: typeSize.isAccessibilitySize ? 5 : 10),
                                  spacing: 4) {
                            ForEach(1...10, id: \.self) { value in
                                Button {
                                    diary.wrappedValue.rating = value
                                } label: {
                                    Text("\(value)")
                                        .font(.subheadline.bold())
                                        .frame(maxWidth: .infinity, minHeight: 40)
                                        .background(value == rating ? Theme.accentFill : Theme.raised, in: RoundedRectangle(cornerRadius: Corner.chip))
                                        .foregroundStyle(value == rating ? Theme.onAccent : Theme.text)
                                }
                                .buttonStyle(.press)
                                .accessibilityLabel("Rating \(value) of 10")
                                .accessibilityAddTraits(value == rating ? .isSelected : [])
                            }
                        }
                    }
                }

                EnjoymentCard(diary: diary)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Note").font(.subheadline.weight(.semibold))
                    TextField("How did it go?", text: details.notes, axis: .vertical)
                        .lineLimit(2...5)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.button))
                }

                DiaryReflectionCard(diary: diary, isOpen: $reflectionOpen)
                    .id("diaryReflection")
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
    }

    /// The demo screens put the part they show in view without a tap: `matchdiarycounters` the counters, `matchdiarykeeper` the
    /// goalkeeper's counters, `matchdiaryreflect` the reflection, opened.
    @MainActor
    private func showDemoPart(_ proxy: ScrollViewProxy) async {
        guard let screen = model.demoScreen, ["matchdiarycounters", "matchdiarykeeper", "matchdiaryreflect"].contains(screen) else { return }
        if screen == "matchdiaryreflect" { reflectionOpen = true }
        try? await Task.sleep(for: .milliseconds(500))
        proxy.scrollTo(screen == "matchdiaryreflect" ? "diaryReflection" : "diaryCounters", anchor: .top)
    }
}

/// The diary section of a match summary: what the player entered, or a prompt to enter it.
struct MatchDiaryCard: View {
    let id: UUID
    let details: SessionDetails
    @Environment(AppModel.self) private var model

    var body: some View {
        Button {
            model.diaryEntry = DiaryEntryTarget(id: id, quick: details.diary == nil)
        } label: {
            Card {
                if let diary = details.diary {
                    CardHeader(title: "Match diary", trailing: "Edit")
                    filled(diary)
                } else {
                    CardHeader(title: "Match diary")
                    AdaptiveStack(spacing: 12) {
                        prompt
                            .font(.subheadline)
                            .foregroundStyle(Theme.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text("Add")
                            .font(.subheadline.bold())
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Theme.accentFill, in: RoundedRectangle(cornerRadius: Corner.button, style: .continuous))
                            .foregroundStyle(Theme.onAccent)
                    }
                }
            }
        }
        .buttonStyle(.press)
    }

    private var prompt: Text {
        model.settings.playForFun
            ? Text(verbatim: MatchRecordStrings.current.diaryPromptNoRating)
            : Text("Add minutes, goals, assists and your own rating. Opponent and result come from the fixture list when it has them.")
    }

    private func filled(_ diary: MatchDiary) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                if let goalsFor = details.goalsFor, let goalsAgainst = details.goalsAgainst {
                    Text(verbatim: Format.score(goalsFor, goalsAgainst)).scaledFont(size: 30, weight: .bold).monospacedDigit()
                        .accessibilityLabel(Text("\(goalsFor) scored, \(goalsAgainst) conceded"))
                }
                VStack(alignment: .leading, spacing: 2) {
                    if let opponent = details.opponent {
                        Text(SeasonStrings.current.versus(opponent)).font(.headline)
                    }
                    if let isHome = diary.isHome {
                        Text(isHome ? "Home" : "Away").font(.footnote).foregroundStyle(Theme.secondary)
                    }
                }
            }
            HStack(spacing: 0) {
                value("Minutes", diary.minutesPlayed.map { "\($0)" } ?? "--")
                value("Goals", "\(diary.goals)")
                value("Assists", "\(diary.assists)")
                if !model.settings.playForFun {
                    value("Rating", diary.rating.map { "\($0)" } ?? "--")
                }
            }
            let strings = MatchRecordStrings.current
            DiaryCardExtras(diary: diary)
            let line = [diary.position?.title, strings.format(diary.effectiveFormat), strings.type(diary.effectiveType),
                        diary.enjoyment.map { "\(strings.joyLabel) \($0) / 5" }].compactMap { $0 }.joined(separator: " · ")
            Text(verbatim: line).font(.footnote).foregroundStyle(Theme.secondary)
        }
    }

    private func value(_ label: LocalizedStringKey, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.footnote).foregroundStyle(Theme.secondary)
            Text(value).font(.title3.bold()).monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
