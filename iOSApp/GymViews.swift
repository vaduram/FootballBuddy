import AppCore
import Charts
import SwiftUI

// The gym section (docs/research/GYM.md §6.2): pick a body part, variant and compound/isolation, get a set with
// suggested weights, swap what you don't like, log each set with its weight and rating, finish, and see the
// history per exercise. Texts come from AppCore's GymStrings; the rules are GymRules / WorkoutRules.

extension GymPart {
    var symbol: String {
        switch self {
        case .legs: "figure.strengthtraining.traditional"
        case .core: "figure.core.training"
        case .chest: "figure.arms.open"
        case .back: "figure.rower"
        case .shoulders: "figure.boxing"
        case .arms: "figure.strengthtraining.functional"
        case .fullBody: "figure.mixed.cardio"
        }
    }
}

/// Where the exercise animation goes (`GymExerciseInfo.animationID`); until the drawn figures arrive it shows the
/// part's symbol.
struct GymExerciseFigure: View {
    let exercise: Exercise

    var body: some View {
        let info = GymCatalog.info(exercise)
        Image(systemName: info?.primaryPart.symbol ?? "dumbbell")
            .font(.title3)
            .foregroundStyle(Theme.accent)
            .frame(width: 36, height: 36)
            .background(Theme.raised, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .accessibilityHidden(true)
            .id(info?.animationID)
    }
}

/// On "Add a training": the way into the gym builder and the diary.
struct GymEntrySection: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let g = L10n.gym
        Section {
            NavigationLink(value: Route.gym) {
                Label(g.buildSet, systemImage: "dumbbell.fill")
            }
            NavigationLink(value: Route.gymHistory) {
                AdaptiveStack {
                    Label(g.historyTitle, systemImage: "chart.line.uptrend.xyaxis")
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if !model.gymLog.sessions.isEmpty {
                        Text(verbatim: g.sessionsCount(model.gymLog.sessions.count))
                            .font(.footnote)
                            .foregroundStyle(Theme.secondary)
                    }
                }
            }
        } header: {
            Text(verbatim: g.title)
        } footer: {
            Text(verbatim: g.intro)
        }
    }
}

// MARK: Builder

struct GymBuilderView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let g = L10n.gym
        let request = model.gymRequest
        let plan = model.gymPlan
        let verdict = model.gymVerdict
        ScrollViewReader { proxy in
            List {
                partSection(request)
                timeSection(request)
                choiceSection(request)
                Section {
                    GymVerdictLines(verdict: verdict, nextDay: verdict.availability.isAllowed ? nil : model.gymNextDay,
                                    minutes: GymRules.estimatedMinutes(plan), contacts: GymGenerator.jumpContacts(plan))
                } header: {
                    Text(verbatim: L10n.workouts.todaySection)
                }
                .id("gymToday")
                exercisesSection(plan)
                startSection(plan, verdict: verdict)
            }
            .task {
                // Demo screen `gympartsset`: the set and its notes in view.
                guard model.demoScreen == "gympartsset" else { return }
                try? await Task.sleep(for: .milliseconds(600))
                proxy.scrollTo("gymToday", anchor: .top)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle(g.title)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: Binding(get: { model.gymSwapping }, set: { model.gymSwapping = $0 })) { exercise in
            GymSwapSheet(exercise: exercise)
        }
    }

    private func choose(_ change: (inout GymSetRequest) -> Void) {
        var next = model.gymRequest
        change(&next)
        model.setGymRequest(next)
    }

    private func partSection(_ request: GymSetRequest) -> some View {
        Section {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 220 : 100), spacing: 8)], spacing: 8) {
                ForEach(GymPart.allCases) { part in
                    GymPartChip(part: part, selected: request.parts.contains(part)) {
                        choose { $0.toggle(part) }
                    }
                }
            }
            .padding(.vertical, 4)
        } header: {
            Text(verbatim: L10n.gym.partTitle)
        } footer: {
            Text(verbatim: L10n.gym.partsHint)
        }
    }

    /// "How much time do you have?": no limit, or 20 to 90 minutes; the set fits the time.
    private func timeSection(_ request: GymSetRequest) -> some View {
        let g = L10n.gym
        let choices: [Int?] = [nil] + GymSetRequest.minuteChoices.map(Optional.some)
        return Section {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 160 : 76), spacing: 8)], spacing: 8) {
                ForEach(choices, id: \.self) { minutes in
                    GymTimeChip(title: minutes.map(g.minutesChoice) ?? g.noTimeLimit, selected: request.minutes == minutes) {
                        choose { $0.minutes = minutes }
                    }
                }
            }
            .padding(.vertical, 4)
        } header: {
            Text(verbatim: g.timeTitle)
        }
    }

    private func choiceSection(_ request: GymSetRequest) -> some View {
        let g = L10n.gym
        return Section {
            Picker(g.variantTitle, selection: Binding(get: { request.variant }, set: { variant in choose { $0.variant = variant } })) {
                ForEach(GymGenerator.variants(for: request.parts, place: request.place)) { variant in
                    Text(verbatim: variant.title()).tag(variant)
                }
            }
            .pickerStyle(.segmented)
            Text(verbatim: g.variantDetail(request.variant)).font(.footnote).foregroundStyle(Theme.secondary)
            if request.usesMechanics {
                Picker(g.mechanicsTitle, selection: Binding(get: { request.mechanics }, set: { value in choose { $0.mechanics = value } })) {
                    ForEach(GymMechanicsChoice.allCases) { choice in
                        Text(verbatim: g.mechanics(choice)).tag(choice)
                    }
                }
                .pickerStyle(.segmented)
            }
            Picker(selection: Binding(get: { request.place }, set: { place in choose { $0.place = place } })) {
                ForEach(GymPlace.allCases) { place in
                    Text(verbatim: place.title()).tag(place)
                }
            } label: {
                Text(verbatim: g.placeTitle)
            }
            if request.place != .gym {
                Text(verbatim: g.homeNote).font(.footnote).foregroundStyle(Theme.secondary)
            }
        } header: {
            Text(verbatim: g.variantTitle)
        }
    }

    private func exercisesSection(_ plan: GymSetPlan) -> some View {
        let g = L10n.gym
        let today = Date()
        return Section {
            if plan.isEmpty {
                Text(verbatim: g.nothingFits).font(.subheadline).foregroundStyle(Theme.secondary)
            }
            ForEach(plan.exercises) { item in
                GymPlannedRow(item: item, suggestion: model.gymLog.suggestion(item, today: today)) {
                    model.gymSwapping = item.exercise
                }
                .swipeActions {
                    Button(role: .destructive) {
                        model.removeGymExercise(item.exercise)
                    } label: {
                        Label(g.remove, systemImage: "minus.circle")
                    }
                }
            }
        } header: {
            Text(verbatim: g.exercisesTitle)
        } footer: {
            let lines = [GymFormat.cover(plan), GymFormat.alsoWorks(plan),
                         plan.exercises.contains(where: { $0.info?.tool == .dumbbell }) ? g.perHand : nil].compactMap { $0 }
            if !lines.isEmpty {
                Text(verbatim: lines.joined(separator: "\n"))
            }
        }
    }

    private func startSection(_ plan: GymSetPlan, verdict: GymVerdict) -> some View {
        let g = L10n.gym
        return Section {
            NavigationLink(value: Route.gymSession) {
                Text(verbatim: g.start)
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .disabled(plan.isEmpty || verdict.blocksStart)
            Label { Text(verbatim: g.safety) } icon: { Image(systemName: "exclamationmark.shield") }
                .font(.footnote)
                .foregroundStyle(Theme.secondary)
        }
    }
}

/// A time chip in the builder.
struct GymTimeChip: View {
    let title: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(verbatim: title)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(selected ? Theme.onAccent : Theme.text)
                .background(selected ? Theme.accentFill : Theme.raised, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// A body-part chip in the builder.
struct GymPartChip: View {
    let part: GymPart
    let selected: Bool
    let action: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    /// One chip per row at accessibility text sizes, the symbol beside the name so the name keeps its full width.
    var body: some View {
        Button(action: action) {
            Group {
                if typeSize.isAccessibilitySize {
                    HStack(spacing: 10) { label }
                } else {
                    VStack(spacing: 4) { label }
                }
            }
            .frame(maxWidth: .infinity, minHeight: 58)
            .foregroundStyle(selected ? Theme.onAccent : Theme.text)
            .background(selected ? Theme.accentFill : Theme.raised, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    @ViewBuilder
    private var label: some View {
        Image(systemName: part.symbol).font(.title3).accessibilityHidden(true)
        Text(verbatim: part.title()).font(.footnote.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8)
    }
}

/// The set's class, what it means around matches, today's verdict and its length.
struct GymVerdictLines: View {
    let verdict: GymVerdict
    let nextDay: Date?
    let minutes: Int
    let contacts: Int

    var body: some View {
        let g = L10n.gym
        let text = GymFormat.setClass(verdict.setClass)
        VStack(alignment: .leading, spacing: 6) {
            AdaptiveStack(verticalAlignment: .firstTextBaseline) {
                Text(verbatim: text.title).font(.headline).frame(maxWidth: .infinity, alignment: .leading)
                Text(verbatim: g.minutes(minutes)).font(.footnote).foregroundStyle(Theme.secondary).monospacedDigit()
            }
            Text(verbatim: text.window).font(.footnote).foregroundStyle(Theme.secondary)
            if contacts > 0 {
                Text(verbatim: g.contacts(contacts)).font(.footnote).foregroundStyle(Theme.secondary)
            }
            if let block = verdict.availability.block {
                if let exercise = verdict.limitedBy {
                    Text(verbatim: g.limitedBy(exercise.title(), WorkoutFormat.block(block))).font(.footnote).foregroundStyle(Theme.heart)
                } else {
                    Text(verbatim: WorkoutFormat.block(block)).font(.footnote).foregroundStyle(Theme.heart)
                }
                if !block.dependsOnSoreness {
                    Text(verbatim: WorkoutFormat.next(nextDay, today: Date(), calendar: .current))
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.secondary)
                }
            } else {
                Label(L10n.workouts.fitsToday, systemImage: "checkmark.circle.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                if let timing = verdict.availability.permit?.timing {
                    Text(verbatim: timingText(timing)).font(.footnote)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func timingText(_ timing: WorkoutTiming) -> String {
        let w = L10n.workouts
        switch timing {
        case .afterTeam: return w.timingAfterTeam
        case .afterTeamOrApart: return w.timingAfterTeamOrApart
        case .afterTeamWithoutSprints: return w.timingAfterTeamWithoutSprints
        }
    }
}

/// One exercise of the set: figure, name, sets × reps × suggested weight, how to do it, and Swap.
struct GymPlannedRow: View {
    let item: GymPlannedExercise
    let suggestion: GymSuggestion?
    let onSwap: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            GymExerciseFigure(exercise: item.exercise)
            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: item.exercise.title()).font(.subheadline.weight(.semibold))
                Text(verbatim: GymFormat.dose(item, suggestion: suggestion))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                    .monospacedDigit()
                Text(verbatim: GymFormat.how(item.prescription)).font(.caption).foregroundStyle(Theme.secondary)
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 4)
            Button(action: onSwap) {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.body.weight(.semibold))
                    .frame(width: 36, height: 36)
            }
            .buttonStyle(.borderless)
            .tint(Theme.accent)
            .accessibilityLabel(Text(verbatim: L10n.gym.swap))
        }
        .padding(.vertical, 2)
    }
}

// MARK: Swap

struct GymSwapSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let exercise: Exercise

    var body: some View {
        let g = L10n.gym
        let options = GymGenerator.swaps(for: exercise, in: model.gymPlan, disliked: model.gymLog.dislikedSet,
                                         timesDone: model.gymLog.timesDone)
        NavigationStack {
            List {
                if options.samePattern.isEmpty && options.samePart.isEmpty {
                    Text(verbatim: g.noSwap).foregroundStyle(Theme.secondary)
                }
                optionSection(g.samePattern, options.samePattern)
                optionSection(g.samePart, options.samePart)
                if !options.disliked.isEmpty {
                    Section {
                        ForEach(options.disliked) { option in
                            HStack {
                                GymSwapRow(exercise: option).opacity(0.5)
                                Spacer()
                                Button(g.offerAgain) { model.undislikeGymExercise(option) }
                                    .font(.footnote.weight(.semibold))
                                    .buttonStyle(.borderless)
                            }
                        }
                    } header: {
                        Text(verbatim: g.dislikedTitle)
                    }
                }
                Section {
                    Button(role: .destructive) {
                        model.dislikeGymExercise(exercise)
                        dismiss()
                    } label: {
                        Label(g.notAgain, systemImage: "hand.thumbsdown")
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle(g.swapTitle(exercise.title()))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    @ViewBuilder
    private func optionSection(_ title: String, _ list: [Exercise]) -> some View {
        if !list.isEmpty {
            Section {
                ForEach(list) { option in
                    Button {
                        model.swapGymExercise(exercise, with: option)
                        dismiss()
                    } label: {
                        GymSwapRow(exercise: option)
                    }
                    .buttonStyle(.plain)
                }
            } header: {
                Text(verbatim: title)
            }
        }
    }
}

struct GymSwapRow: View {
    let exercise: Exercise

    var body: some View {
        let g = L10n.gym
        HStack(spacing: 12) {
            GymExerciseFigure(exercise: exercise)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: exercise.title()).font(.subheadline.weight(.semibold))
                if let info = GymCatalog.info(exercise) {
                    Text(verbatim: g.tool(info.tool) + " · " + g.difficulty(info.difficulty))
                        .font(.caption)
                        .foregroundStyle(Theme.secondary)
                }
            }
            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
    }
}

// MARK: During the set

/// The weight, reps or seconds the player is about to log; reset to the suggestion for every new set.
private struct GymSetDraft: Equatable {
    var key: String
    var load: Double?
    var reps: Int?
    var seconds: Int?

    init(key: String, load: Double? = nil, reps: Int? = nil, seconds: Int? = nil) {
        self.key = key
        self.load = load
        self.reps = reps
        self.seconds = seconds
    }
}

struct GymSessionView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var draft: GymSetDraft?
    @State private var restEnds: Date?
    @State private var finishing = false
    @State private var discarding = false
    @State private var finishedID: UUID?

    var body: some View {
        let g = L10n.gym
        Group {
            if let finishedID {
                GymSummaryContent(id: finishedID)
            } else if let running = model.gymSession {
                content(running)
            } else {
                Text(verbatim: g.noHistory).foregroundStyle(Theme.secondary)
            }
        }
        .background(Theme.background)
        .navigationTitle(finishedID == nil ? g.title : g.summaryTitle)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            // Start from the builder's set; a set started earlier and not begun yet follows the builder's changes.
            guard finishedID == nil else { return }
            if let running = model.gymSession, running.setsDone > 0 || running.plan == model.gymPlan { return }
            model.startGymSession()
        }
        .sheet(isPresented: $finishing) {
            if let running = model.gymSession {
                let target = GymRules.classify(running.performedPlan).targetEffort
                GymFinishSheet(minutes: running.minutesSoFar(now: Date()), effort: target.upperBound, target: target) { minutes, effort in
                    finishedID = model.finishGymSession(minutes: minutes, effort: effort)
                }
            }
        }
        .confirmationDialog(Text(verbatim: g.discardQuestion), isPresented: $discarding, titleVisibility: .visible) {
            Button(role: .destructive) {
                model.discardGymSession()
                dismiss()
            } label: {
                Text(verbatim: g.discardConfirm)
            }
        }
    }

    private func content(_ running: GymSessionState) -> some View {
        let index = running.current
        let item = running.logs[index]
        let suggestion = running.suggestion(index, log: model.gymLog)
        let key = "\(index)-\(item.sets.count)"
        let current = draft?.key == key ? draft ?? GymSetDraft(key: key)
            : GymSetDraft(key: key, load: suggestion?.load, reps: suggestion?.reps ?? item.prescription.reps,
                          seconds: suggestion?.seconds ?? item.prescription.seconds)
        return ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                header(running, index: index)
                entry(running, index: index, suggestion: suggestion, current: current)
                if !item.sets.isEmpty {
                    loggedSets(item, index: index)
                }
                exerciseList(running)
                finishButton(running)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
    }

    private func header(_ running: GymSessionState, index: Int) -> some View {
        let g = L10n.gym
        let item = running.logs[index]
        return Card {
            HStack(alignment: .top, spacing: 12) {
                GymExerciseFigure(exercise: item.exercise)
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: item.exercise.title()).font(.title3.bold()).accessibilityAddTraits(.isHeader)
                    Text(verbatim: running.isDone(index) ? g.exerciseDone : g.setOf(item.sets.count + 1, item.prescription.sets))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                }
            }
            Text(verbatim: GymFormat.how(item.prescription)).font(.footnote).foregroundStyle(Theme.secondary)
            if let restEnds, restEnds > Date() {
                GymRestTimer(ends: restEnds)
            }
        }
    }

    private func entry(_ running: GymSessionState, index: Int, suggestion: GymSuggestion?, current: GymSetDraft) -> some View {
        let g = L10n.gym
        let item = running.logs[index]
        return Card {
            if item.prescription.usesLoad, let load = current.load, let info = GymCatalog.info(item.exercise) {
                weight(load, steps: GymLoadEngine.steps(info), current: current)
                if let suggestion, let line = GymFormat.reason(suggestion), current.load == suggestion.load {
                    Text(verbatim: line).font(.footnote).foregroundStyle(Theme.secondary)
                }
                if GymLoadEngine.isBigJump(load, best: running.bestLoad(index, log: model.gymLog)) {
                    Label(g.bigJump, systemImage: "exclamationmark.triangle")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.warningFill)
                }
            }
            amount(item.prescription, current: current)
            Text(verbatim: g.howWasIt).font(.headline).accessibilityAddTraits(.isHeader)
            AdaptiveStack(spacing: 8) {
                ForEach(SetRating.allCases) { rating in
                    ratingButton(rating, item: item, index: index, suggestion: suggestion, current: current)
                }
            }
        }
    }

    private func weight(_ load: Double, steps: GymLoadSteps, current: GymSetDraft) -> some View {
        let g = L10n.gym
        let spoken = Spoken.kg(load)
        return VStack(alignment: .leading, spacing: 6) {
            Text(verbatim: g.suggested).font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary)
            HStack {
                // G19: two named buttons, so Voice Control can say "Tap Lighter" and VoiceOver hears the new weight.
                stepButton("minus", label: g.lighter, value: spoken, enabled: load - steps.increment >= steps.minimum) {
                    update(current) { $0.load = max(steps.minimum, load - steps.increment) }
                }
                Spacer()
                Text(verbatim: g.kg(GymStrings.weight(load)))
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .contentTransition(.numericText())
                    .accessibilityLabel(Text(verbatim: g.workingWeight))
                    .accessibilityValue(Text(verbatim: spoken))
                Spacer()
                stepButton("plus", label: g.heavier, value: spoken, enabled: true) {
                    update(current) { $0.load = load + steps.increment }
                }
            }
        }
    }

    @ViewBuilder
    private func amount(_ prescription: GymPrescription, current: GymSetDraft) -> some View {
        let g = L10n.gym
        if let seconds = current.seconds, prescription.reps == nil {
            counter(g.seconds, value: Binding(get: { seconds }, set: { value in update(current) { $0.seconds = value } }),
                    in: 1...180, step: prescription.role == .maxPush ? 1 : 5)
        } else if let reps = current.reps {
            counter(g.reps, value: Binding(get: { reps }, set: { value in update(current) { $0.reps = value } }), in: 0...50)
        }
    }

    /// At accessibility text sizes the name and number go above the stepper, which would squeeze them apart.
    @ViewBuilder
    private func counter(_ title: String, value: Binding<Int>, in range: ClosedRange<Int>, step: Int = 1) -> some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 6) {
                LabeledContent(title, value: "\(value.wrappedValue)")
                    .accessibilityHidden(true)
                Stepper(value: value, in: range, step: step) { Text(verbatim: title) }
                    .labelsHidden()
                    .accessibilityValue(Text(verbatim: "\(value.wrappedValue)"))
            }
        } else {
            Stepper(value: value, in: range, step: step) {
                LabeledContent(title, value: "\(value.wrappedValue)")
            }
        }
    }

    private func ratingButton(_ rating: SetRating, item: GymExerciseLog, index: Int, suggestion: GymSuggestion?,
                              current: GymSetDraft) -> some View {
        let p = item.prescription
        let timed = p.reps == nil && current.seconds != nil
        let target = p.reps == nil ? (suggestion?.seconds ?? p.seconds) : (suggestion?.reps ?? p.reps)
        let tint: Color = rating == .right ? Theme.accent : rating == .hard ? Theme.heart : Theme.secondary
        return Button {
            let logged = GymSetLog(load: p.usesLoad ? current.load : nil, reps: timed ? nil : current.reps,
                                   seconds: timed ? current.seconds : nil, rating: rating, suggested: suggestion?.load, target: target)
            model.logGymSet(logged, at: index)
            restEnds = Date().addingTimeInterval(TimeInterval(p.restSeconds))
        } label: {
            VStack(spacing: 2) {
                Text(verbatim: rating.title()).font(.headline)
                Text(verbatim: L10n.gym.ratingHint(rating))
                    .font(.caption2)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, minHeight: 56)
        }
        .buttonStyle(.bordered)
        .tint(tint)
    }

    private func loggedSets(_ item: GymExerciseLog, index: Int) -> some View {
        Card {
            Text(verbatim: L10n.gym.lastSets).font(.headline).accessibilityAddTraits(.isHeader)
            ForEach(Array(item.sets.enumerated()), id: \.offset) { number, set in
                HStack {
                    Text(verbatim: "\(number + 1).").foregroundStyle(Theme.secondary).monospacedDigit()
                    Text(verbatim: GymFormat.set(set)).monospacedDigit()
                }
                .font(.subheadline)
                .accessibilityElement(children: .combine)
            }
            Button(L10n.gym.undoSet) { model.undoGymSet(at: index) }
                .font(.footnote.weight(.semibold))
        }
    }

    private func exerciseList(_ running: GymSessionState) -> some View {
        Card {
            Text(verbatim: L10n.gym.exercisesTitle).font(.headline).accessibilityAddTraits(.isHeader)
            ForEach(Array(running.logs.enumerated()), id: \.offset) { number, log in
                GymSessionExerciseRow(log: log, done: running.isDone(number), current: number == running.current) {
                    model.selectGymExercise(number)
                }
            }
        }
    }

    private func finishButton(_ running: GymSessionState) -> some View {
        VStack(spacing: 8) {
            Button {
                finishing = true
            } label: {
                Text(verbatim: L10n.gym.finish)
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.borderedProminent)
            .tint(running.allDone ? Theme.accentFill : Theme.raised)
            .foregroundStyle(running.allDone ? Theme.onAccent : Theme.text)
            .disabled(running.setsDone == 0)
            Button(role: .destructive) {
                discarding = true
            } label: {
                Text(verbatim: L10n.gym.discard)
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.borderless)
        }
    }

    private func update(_ current: GymSetDraft, _ change: (inout GymSetDraft) -> Void) {
        var next = current
        change(&next)
        draft = next
    }

    private func stepButton(_ symbol: String, label: String, value: String, enabled: Bool,
                            action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.title2.weight(.bold))
                .frame(width: 52, height: 52)
        }
        .buttonStyle(.bordered)
        .tint(Theme.accent)
        .disabled(!enabled)
        .accessibilityLabel(Text(verbatim: label))
        .accessibilityValue(Text(verbatim: value))
    }
}

/// The rest countdown after a logged set.
struct GymRestTimer: View {
    let ends: Date

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let left = max(0, Int(ends.timeIntervalSince(context.date).rounded()))
            Label(L10n.gym.rest(left), systemImage: "timer")
                .font(.headline.monospacedDigit())
                .foregroundStyle(left > 0 ? Theme.text : Theme.accent)
        }
    }
}

/// An exercise in the session's list: done, on screen, or still to come.
struct GymSessionExerciseRow: View {
    let log: GymExerciseLog
    let done: Bool
    let current: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: done ? "checkmark.circle.fill" : current ? "circle.inset.filled" : "circle")
                    .foregroundStyle(done || current ? Theme.accent : Theme.secondary)
                    .accessibilityHidden(true)
                Text(verbatim: log.exercise.title()).font(.subheadline).frame(maxWidth: .infinity, alignment: .leading)
                Text(verbatim: "\(log.sets.count)/\(log.prescription.sets)")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
                    .monospacedDigit()
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        // The ring and its colour show done and current; VoiceOver hears the sets and the selected one.
        .accessibilityLabel(Text(verbatim: log.exercise.title()))
        .accessibilityValue(Text(verbatim: L10n.plans().doneOf(log.sets.count, log.prescription.sets)))
        .accessibilityAddTraits(current ? .isSelected : [])
    }
}

/// Minutes and effort for the load, as for every extra.
struct GymFinishSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State var minutes: Int
    @State var effort: Int
    let target: ClosedRange<Int>
    let onSave: (Int, Int) -> Void

    var body: some View {
        let s = L10n.workouts
        NavigationStack {
            Form {
                Section {
                    Stepper(value: $minutes, in: GymSessionState.minutesRange, step: 5) {
                        LabeledContent(s.minutesLabel, value: s.duration("\(minutes)"))
                    }
                    Stepper(value: $effort, in: 0...10) {
                        LabeledContent(s.effortLabel, value: "\(effort)")
                    }
                } footer: {
                    Text(verbatim: s.targetEffort(WorkoutFormat.range(target)))
                }
            }
            .navigationTitle(s.howDidItGo)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(s.save) {
                        onSave(minutes, effort)
                        dismiss()
                    }
                    .bold()
                }
            }
        }
        .presentationDetents([.medium])
    }
}

// MARK: Summary and history

struct GymSummaryView: View {
    let id: UUID

    var body: some View {
        GymSummaryContent(id: id)
            .background(Theme.background)
            .navigationTitle(L10n.gym.summaryTitle)
            .navigationBarTitleDisplayMode(.inline)
    }
}

/// A finished session: every exercise with its sets, the estimate and what comes next time.
struct GymSummaryContent: View {
    @Environment(AppModel.self) private var model
    let id: UUID

    var body: some View {
        let g = L10n.gym
        let session = model.gymLog.sessions.first { $0.id == id }
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let session {
                    Card {
                        Text(verbatim: session.request.partsTitle() + " · " + session.request.variant.title()).font(.title3.bold())
                        Text(verbatim: session.date.formatted(date: .abbreviated, time: .shortened)
                             + (session.minutes.map { " · " + L10n.workouts.duration("\($0)") } ?? "")
                             + (session.effort.map { " · " + L10n.workouts.effortLabel + " \($0)" } ?? ""))
                            .font(.subheadline)
                            .foregroundStyle(Theme.secondary)
                    }
                    ForEach(session.exercises) { item in
                        let point = model.gymLog.history(item.exercise).first { $0.date == session.date }
                        let planned = GymPlannedExercise(exercise: item.exercise, slot: 0, variant: session.request.variant,
                                                         prescription: item.prescription)
                        let next = model.gymLog.suggestion(planned, today: Date().addingTimeInterval(60))
                        Card {
                            HStack(spacing: 12) {
                                GymExerciseFigure(exercise: item.exercise)
                                Text(verbatim: item.exercise.title()).font(.headline).accessibilityAddTraits(.isHeader)
                            }
                            ForEach(Array(item.sets.enumerated()), id: \.offset) { number, set in
                                Text(verbatim: "\(number + 1). " + GymFormat.set(set)).font(.subheadline).monospacedDigit()
                            }
                            if let point, let estimate = GymFormat.estimate(point) {
                                Text(verbatim: estimate).font(.footnote).foregroundStyle(Theme.secondary)
                            }
                            if let next, let line = GymFormat.nextTime(next) {
                                Text(verbatim: line).font(.footnote.weight(.semibold)).foregroundStyle(Theme.accent)
                            }
                        }
                    }
                    NavigationLink(value: Route.gymHistory) {
                        Label(g.historyTitle, systemImage: "chart.line.uptrend.xyaxis").font(.subheadline.weight(.semibold))
                    }
                    Text(verbatim: L10n.safety.gymIceNote).font(.footnote).foregroundStyle(Theme.secondary)
                    SafetyCardLink(card: .recovery)
                } else {
                    Text(verbatim: g.noHistory).foregroundStyle(Theme.secondary)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
    }
}

struct GymHistoryView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let g = L10n.gym
        let log = model.gymLog
        List {
            if log.sessions.isEmpty {
                Text(verbatim: g.noHistory).foregroundStyle(Theme.secondary)
            }
            if !log.exercisesDone.isEmpty {
                Section {
                    ForEach(log.exercisesDone) { exercise in
                        NavigationLink(value: Route.gymExercise(exercise)) {
                            HStack(spacing: 12) {
                                GymExerciseFigure(exercise: exercise)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(verbatim: exercise.title()).font(.subheadline.weight(.semibold))
                                    if let last = log.history(exercise).last {
                                        Text(verbatim: GymFormat.best(last))
                                            .font(.caption)
                                            .foregroundStyle(Theme.secondary)
                                    }
                                }
                            }
                        }
                    }
                } header: {
                    Text(verbatim: L10n.gym.exercisesTitle)
                }
            }
            if !log.sessions.isEmpty {
                Section {
                    ForEach(log.sessions.reversed()) { session in
                        NavigationLink(value: Route.gymSummary(session.id)) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: session.request.partsTitle() + " · " + session.request.variant.title())
                                    .font(.subheadline.weight(.semibold))
                                Text(verbatim: session.date.formatted(date: .abbreviated, time: .omitted))
                                    .font(.caption)
                                    .foregroundStyle(Theme.secondary)
                            }
                        }
                    }
                } header: {
                    Text(verbatim: g.sessionsCount(log.sessions.count))
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle(g.historyTitle)
    }
}

/// One exercise over time: working weight and the estimated maximum as a band, last sets, next time.
struct GymExerciseHistoryView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize
    let exercise: Exercise

    var body: some View {
        let g = L10n.gym
        let points = model.gymLog.history(exercise)
        let withLoad = points.filter { $0.topLoad != nil }
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Card {
                    HStack(spacing: 12) {
                        GymExerciseFigure(exercise: exercise)
                        Text(verbatim: exercise.title()).font(.title3.bold()).accessibilityAddTraits(.isHeader)
                    }
                    if withLoad.count >= 1 {
                        let chart = Chart {
                            ForEach(withLoad) { point in
                                if let range = point.estimateRange {
                                    AreaMark(x: .value(g.historyTitle, point.date), yStart: .value(g.estimateTrend, range.lowerBound),
                                             yEnd: .value(g.estimateTrend, range.upperBound))
                                        .foregroundStyle(Theme.accent.opacity(0.18))
                                        .accessibilityHidden(true)
                                }
                                LineMark(x: .value(g.historyTitle, point.date), y: .value(g.workingWeight, point.topLoad ?? 0))
                                    .foregroundStyle(Theme.accent)
                                    .accessibilityHidden(true)
                                PointMark(x: .value(g.historyTitle, point.date), y: .value(g.workingWeight, point.topLoad ?? 0))
                                    .foregroundStyle(Theme.accent)
                                    .accessibilityLabel(Text(verbatim: Fmt.day(point.date)))
                                    .accessibilityValue(Text(verbatim: spokenPoint(point)))
                            }
                        }
                        .chartYScale(domain: .automatic(includesZero: false))
                        .frame(height: 180)
                        // At accessibility sizes only the first and last date, short and kept inside the chart: the
                        // automatic dates were cut off.
                        if typeSize.isAccessibilitySize {
                            let ends = [withLoad.first?.date, withLoad.last?.date].compactMap { $0 }
                            chart.chartXAxis {
                                AxisMarks(values: ends) { value in
                                    AxisGridLine()
                                    AxisValueLabel(format: .dateTime.day().month(.defaultDigits),
                                                   anchor: value.index == 0 ? .topLeading : .topTrailing)
                                }
                            }
                        } else {
                            chart
                        }
                        FittingStack(spacing: 16, stackedSpacing: 6) {
                            Label(g.workingWeight, systemImage: "circle.fill").foregroundStyle(Theme.accent)
                            Label(g.estimateTrend, systemImage: "square.fill").foregroundStyle(Theme.accent.opacity(0.4))
                        }
                        .font(.caption)
                        // Each point names its weight and estimate itself.
                        .accessibilityHidden(true)
                    }
                    if let last = points.last, let estimate = GymFormat.estimate(last) {
                        Text(verbatim: estimate).font(.footnote).foregroundStyle(Theme.secondary)
                    }
                }
                if points.isEmpty {
                    Text(verbatim: g.noHistory).foregroundStyle(Theme.secondary)
                }
                ForEach(points.reversed()) { point in
                    Card {
                        Text(verbatim: point.date.formatted(date: .abbreviated, time: .omitted)).font(.headline)
                        ForEach(Array(point.sets.enumerated()), id: \.offset) { number, set in
                            Text(verbatim: "\(number + 1). " + GymFormat.set(set)).font(.subheadline).monospacedDigit()
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background(Theme.background)
        .navigationTitle(g.historyTitle)
        .navigationBarTitleDisplayMode(.inline)
    }

    /// "72.5 kilograms, Estimated max (range) 80 kilograms to 88 kilograms" for VoiceOver.
    private func spokenPoint(_ point: GymExercisePoint) -> String {
        var parts = [point.topLoad.map(Spoken.kg) ?? ""]
        if let range = point.estimateRange {
            let low = Spoken.kg(range.lowerBound.rounded()), high = Spoken.kg(range.upperBound.rounded())
            parts.append(L10n.gym.estimateTrend + " " + String(localized: "\(low) to \(high)"))
        }
        return parts.filter { !$0.isEmpty }.joined(separator: ", ")
    }
}

extension Spoken {
    /// A weight as the gym screens round it (`GymStrings.weight`): "72.5 kilograms", "40 kilograms".
    static func kg(_ kilograms: Double) -> String {
        let rounded = (kilograms * 10).rounded() / 10
        return measurement(rounded, UnitMass.kilograms, digits: rounded == rounded.rounded() ? 0 : 1)
    }
}
