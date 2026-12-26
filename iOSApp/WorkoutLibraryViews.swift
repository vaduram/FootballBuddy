import AppCore
import SwiftUI

// "Add a training": activity → goal → today's workouts → detail with the personal numbers → Done.
// Every text comes from AppCore's WorkoutStrings; the rules are WorkoutRules.

extension WorkoutActivity {
    var symbol: String {
        switch self {
        case .running: "figure.run"
        case .gym: "dumbbell"
        case .core: "figure.core.training"
        case .swimming: "figure.pool.swim"
        case .cycling: "figure.outdoor.cycle"
        case .mobility: "figure.yoga"
        }
    }
}

/// On Today: the way into "Add a training", with what today allows.
struct AddTrainingCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let s = L10n.workouts
        let planner = model.workoutPlanner
        NavigationLink(value: Route.addTraining) {
            Card {
                HStack {
                    Label(s.addTraining, systemImage: "plus.circle.fill").font(.headline)
                    Spacer()
                    Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary).accessibilityHidden(true)
                }
                Text(verbatim: WorkoutFormat.headline(planner, calendar: .current))
                    .font(.subheadline.weight(.semibold))
                if let summary = WorkoutFormat.summary(planner) {
                    Text(verbatim: summary).font(.footnote).foregroundStyle(Theme.secondary)
                }
            }
        }
        .buttonStyle(.press)
    }
}

struct AddTrainingView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let s = L10n.workouts
        let planner = model.workoutPlanner
        let today = planner.context(0)
        let anchors = model.workoutAnchors
        List {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text(verbatim: WorkoutFormat.headline(planner, calendar: .current)).font(.headline)
                    if let summary = WorkoutFormat.summary(planner) {
                        Text(verbatim: summary)
                            .font(.subheadline)
                            .foregroundStyle(today.painStop ? Theme.heart : Theme.secondary)
                    }
                }
                .padding(.vertical, 4)
            } header: {
                HStack {
                    Text(verbatim: s.todaySection)
                    Spacer()
                    if let code = today.matchDayCode { Text(verbatim: code).monospacedDigit() }
                }
            }
            Section {
                ForEach(WorkoutActivity.allCases) { activity in
                    NavigationLink(value: Route.trainingGoals(activity)) {
                        AdaptiveStack {
                            Label { Text(verbatim: activity.title()) } icon: {
                                Image(systemName: activity.symbol).foregroundStyle(Theme.activity(activity.activityColor))
                            }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            ActivityStatusText(status: planner.status(activity))
                        }
                    }
                }
            } header: {
                Text(verbatim: s.whatToDo)
            }
            GymEntrySection()
            MobilitySection()
            HomeStrengthListSection()
            Section {
                ForEach(WorkoutCatalog.bodyAreas, id: \.self) { id in
                    let availability = planner.availability(id)
                    NavigationLink(value: Route.workout(id)) {
                        WorkoutRow(workout: id.workout, availability: availability, minutes: planner.plannedMinutes(id, anchors: anchors),
                                   nextDay: availability.isAllowed ? nil : planner.nextDay(id))
                    }
                }
            } header: {
                Text(verbatim: s.bodyAreasTitle)
            } footer: {
                Text(verbatim: s.bodyAreasIntro)
            }
            Section {
                NavigationLink(value: Route.exerciseTechnique) {
                    Label { Text(verbatim: L10n.exerciseAnimation.title) } icon: { Image(systemName: "figure.strengthtraining.traditional") }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle(s.addTraining)
    }
}

/// "What do you want to improve?" for one activity, with today's answer per goal.
struct TrainingGoalsView: View {
    @Environment(AppModel.self) private var model
    let activity: WorkoutActivity

    var body: some View {
        let s = L10n.workouts
        let planner = model.workoutPlanner
        List {
            Section {
                ForEach(activity.goals) { goal in
                    let status = planner.status(goal)
                    NavigationLink(value: Route.trainingOptions(goal)) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(verbatim: goal.title()).font(.headline)
                            Text(verbatim: goal.detail()).font(.subheadline).foregroundStyle(Theme.secondary)
                            if let block = status.block {
                                BlockLines(block: block, nextDay: status.nextDay)
                            } else {
                                Label(s.fitsToday, systemImage: "checkmark.circle.fill")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(Theme.accent)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            } header: {
                Text(verbatim: s.whatToImprove)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle(activity.title())
    }
}

/// The workouts of one goal: what fits today first, then the rest with the reason and the nearest day.
struct TrainingOptionsView: View {
    @Environment(AppModel.self) private var model
    let goal: WorkoutGoal

    var body: some View {
        let s = L10n.workouts
        let planner = model.workoutPlanner
        let status = planner.status(goal)
        let allowed = status.options.filter(\.availability.isAllowed)
        let blocked = status.options.filter { !$0.availability.isAllowed }
        let anchors = model.workoutAnchors
        List {
            Section {
                Text(verbatim: goal.detail()).font(.subheadline).foregroundStyle(Theme.secondary)
            }
            if goal == .topSpeed || goal == .acceleration {
                Section {
                    NavigationLink(value: Route.sprintTest) {
                        Label { Text(verbatim: L10n.video.measureSpeed) } icon: { Image(systemName: "video") }
                    }
                }
            }
            if !allowed.isEmpty {
                Section {
                    ForEach(allowed) { option in
                        NavigationLink(value: Route.workout(option.id, goal: goal)) {
                            WorkoutRow(workout: option.workout, availability: option.availability,
                                       minutes: planner.plannedMinutes(option.id, anchors: anchors), nextDay: nil)
                        }
                    }
                } header: {
                    Text(verbatim: s.fitsToday)
                }
            }
            if !blocked.isEmpty {
                Section {
                    ForEach(blocked) { option in
                        NavigationLink(value: Route.workout(option.id, goal: goal)) {
                            WorkoutRow(workout: option.workout, availability: option.availability,
                                       minutes: planner.plannedMinutes(option.id, anchors: anchors), nextDay: option.nextDay)
                        }
                    }
                } header: {
                    Text(verbatim: s.notToday)
                }
            }
            if !status.alternatives.isEmpty {
                Section {
                    ForEach(status.alternatives, id: \.self) { id in
                        NavigationLink(value: Route.workout(id)) {
                            WorkoutRow(workout: id.workout, availability: planner.availability(id),
                                       minutes: planner.plannedMinutes(id, anchors: anchors), nextDay: nil)
                        }
                    }
                } header: {
                    Text(verbatim: s.insteadToday)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle(goal.title())
    }
}

/// A workout in a list: name, length at today's level (`WorkoutPlanner.plannedMinutes`), what it improves and
/// whether it fits today.
struct WorkoutRow: View {
    let workout: Workout
    let availability: WorkoutAvailability
    let minutes: ClosedRange<Int>
    let nextDay: Date?

    var body: some View {
        let s = L10n.workouts
        VStack(alignment: .leading, spacing: 4) {
            TrailingRow(alignment: .firstTextBaseline) {
                Text(verbatim: workout.title).font(.headline)
            } trailing: {
                Text(verbatim: s.duration(WorkoutFormat.range(minutes)))
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
                    .monospacedDigit()
            }
            Text(verbatim: s.workout(workout.id).purpose).font(.subheadline)
            if let block = availability.block {
                BlockLines(block: block, nextDay: nextDay)
            } else {
                Text(verbatim: availability.permit?.variant == .speedLite ? s.speedLite
                     : availability.permit?.variant == .flyingLite ? s.flyingLite : s.workoutClass(workout.workoutClass))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.accent)
            }
        }
        .padding(.vertical, 4)
    }
}

/// Why not today and, unless a sore area is the reason, the nearest day it fits.
struct BlockLines: View {
    let block: WorkoutBlock
    let nextDay: Date?

    var body: some View {
        Text(verbatim: WorkoutFormat.block(block)).font(.footnote).foregroundStyle(Theme.heart)
        if !block.dependsOnSoreness {
            Text(verbatim: WorkoutFormat.next(nextDay, today: Date(), calendar: .current))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.secondary)
        }
    }
}

struct ActivityStatusText: View {
    let status: ActivityStatus

    var body: some View {
        let s = L10n.workouts
        Group {
            switch status {
            case .open: Text(verbatim: s.activityOpen).foregroundStyle(Theme.accent)
            case .easyOnly: Text(verbatim: s.activityEasyOnly).foregroundStyle(Theme.secondary)
            case .closed: Text(verbatim: s.activityClosed).foregroundStyle(Theme.heart)
            }
        }
        .font(.footnote.weight(.semibold))
    }
}

/// One workout: today's verdict, warm-up, main set with personal numbers, cool-down, feel, why, safety, Done.
struct WorkoutDetailView: View {
    @Environment(AppModel.self) private var model
    let id: WorkoutID
    /// The goal it was picked under, so the page says what the goal's list said.
    var goal: WorkoutGoal?
    @State private var logging = false
    @State private var logged = false
    /// It was already done today when Done was tapped: a second one is logged.
    @State private var again = false
    /// "Start on watch" is waiting for the watch app to open.
    @State private var openingOnWatch = false
    @State private var launch: GuidedLaunchOutcome?
    @State private var technique: ExerciseAnimationID?
    @State private var combining = false

    var body: some View {
        let s = L10n.workouts
        let planner = model.workoutPlanner
        let workout = id.workout
        let availability = planner.availability(id, goal: goal)
        let detail = WorkoutFormat.detail(workout, permit: availability.permit, progress: planner.progress(workout),
                                          anchors: model.workoutAnchors, weeklyCap: planner.weeklyCap(id, goal: goal))
        let onWatch = model.sentToWatchToday(id)
        let startable = availability.block?.allowsAnyway ?? true
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Card {
                    Text(verbatim: detail.purpose).font(.title3.bold())
                    Text(verbatim: [detail.minutes, detail.classLabel, detail.frequency].compactMap { $0 }.joined(separator: " · "))
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondary)
                    if !detail.equipment.isEmpty {
                        Text(verbatim: s.youNeed.labelled(detail.equipment.joined(separator: ", ")))
                            .font(.footnote)
                            .foregroundStyle(Theme.secondary)
                    }
                }
                Card {
                    Text(verbatim: s.todaySection).font(.headline)
                    if let block = availability.block {
                        BlockLines(block: block, nextDay: planner.nextDay(id, goal: goal))
                        if block.allowsAnyway {
                            Text(verbatim: s.anywayNote).font(.footnote)
                        }
                    } else {
                        Label(s.fitsToday, systemImage: "checkmark.circle.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.accent)
                    }
                    ForEach(detail.today, id: \.self) { line in
                        Text(verbatim: line).font(.footnote)
                    }
                }
                if !detail.anchorNotes.isEmpty {
                    Card {
                        ForEach(detail.anchorNotes, id: \.self) { note in
                            Text(verbatim: note).font(.footnote).foregroundStyle(Theme.secondary)
                        }
                        if detail.suggestsFitnessTest {
                            NavigationLink(value: Route.fitnessTests) {
                                Label(s.fitnessTestLink, systemImage: "stopwatch").font(.subheadline.weight(.semibold))
                            }
                        }
                    }
                }
                if !detail.warmUp.isEmpty {
                    WorkoutStepsCard(title: s.warmUp, lines: detail.warmUp, technique: $technique)
                }
                WorkoutStepsCard(title: s.mainSet, trailing: detail.level, lines: detail.main,
                                 notes: detail.mainNotes + [detail.levelNote].compactMap { $0 }, technique: $technique)
                if !detail.coolDown.isEmpty {
                    WorkoutStepsCard(title: s.coolDown, lines: detail.coolDown, notes: [detail.coolDownNote], technique: $technique)
                }
                Card {
                    Text(verbatim: s.howItShouldFeel).font(.headline)
                    Text(verbatim: detail.feel).font(.subheadline)
                }
                Card {
                    Text(verbatim: s.whyItWorks).font(.headline)
                    Text(verbatim: detail.why).font(.subheadline)
                    ForEach(detail.whyNotes, id: \.self) { note in
                        Text(verbatim: note).font(.footnote).foregroundStyle(Theme.secondary)
                    }
                    Text(verbatim: detail.source).font(.caption).foregroundStyle(Theme.secondary)
                    Text(verbatim: detail.evidence).font(.caption).foregroundStyle(Theme.secondary)
                }
                Card {
                    Label(s.safety, systemImage: "exclamationmark.shield").font(.headline)
                    Text(verbatim: detail.safety).font(.footnote)
                }
                if startable && !logged && GuidedPlan.supports(workout) {
                    StartOnWatchButton(sentToday: onWatch, tried: model.triedOnWatchToday(id), anyway: !availability.isAllowed,
                                       opening: openingOnWatch, outcome: launch) {
                        openingOnWatch = true
                        Task {
                            launch = await model.sendToWatch(id, goal: goal)
                            openingOnWatch = false
                        }
                    }
                    if availability.isAllowed && workout.activity == .running {
                        Button {
                            combining = true
                        } label: {
                            Label(L10n.guided.addPart, systemImage: "plus.rectangle.on.rectangle")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.action(.secondary))
                    }
                }
                if logged {
                    Label(s.logged, systemImage: "checkmark.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                } else if startable && onWatch {
                    // The watch logs it. A discard on the watch never reaches the phone, so Done stays, second and explained.
                    Text(verbatim: L10n.guided.doneAfterWatch)
                        .font(.footnote)
                        .foregroundStyle(Theme.secondary)
                    Button {
                        again = planner.isDoneToday(id)
                        logging = true
                    } label: {
                        Text(verbatim: s.done)
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.action(.secondary))
                } else if startable {
                    Button {
                        again = planner.isDoneToday(id)
                        logging = true
                    } label: {
                        Text(verbatim: s.done)
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    // The watch logs a workout it can guide, so Done is then the second choice.
                    .buttonStyle(.action(GuidedPlan.supports(workout) ? .secondary : .primary))
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        // Demo screens `workoutretry` and `workoutanyway`: the button that starts it again is at the end of the page.
        .defaultScrollAnchor(["workoutretry", "workoutanyway"].contains(model.demoScreen ?? "") ? .bottom : nil)
        .background(Theme.background)
        .navigationTitle(detail.title)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $technique) { ExerciseAnimationSheet(id: $0) }
        .sheet(isPresented: $combining) { CombineRunsView(parts: model.showsCombineDemo ? [id, .maxSpeed] : [id]) }
        .onAppear {
            if model.showsCombineDemo { combining = true }
        }
        .sheet(isPresented: $logging) {
            let planned = planner.plannedMinutes(id, anchors: model.workoutAnchors)
            WorkoutLogSheet(workout: workout, minutes: (planned.lowerBound + planned.upperBound) / 2,
                            effort: workout.targetEffort.upperBound) { minutes, effort in
                model.logWorkout(id, minutes: minutes, effort: effort, again: again)
                logged = true
            }
        }
    }
}

/// Sends the workout to the watch and opens the app there, which guides it; the result comes back as a logged
/// extra. The status (sent, opened, or why the watch did not open) stays above the button, which always starts it again:
/// the watch may have crashed, or the player left the workout.
struct StartOnWatchButton: View {
    /// Sent earlier today, before the page was opened again.
    let sentToday: Bool
    /// Broken off or left unrated on the watch today.
    var tried = false
    /// Advised against today; the player may start it all the same.
    var anyway = false
    /// Off where the screen has another main button.
    var prominent = true
    let opening: Bool
    let outcome: GuidedLaunchOutcome?
    let action: () -> Void

    var body: some View {
        let g = L10n.guided
        if opening {
            HStack(spacing: 8) {
                ProgressView()
                Text(verbatim: g.openingOnWatch)
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Theme.secondary)
        } else {
            let sent = outcome == .opened || (outcome == nil && sentToday)
            if sent {
                Label(outcome == .opened ? g.openedOnWatch : g.sentToWatch, systemImage: "applewatch.radiowaves.left.and.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.accent)
            } else if let outcome {
                Label(outcome.message(), systemImage: "applewatch.slash")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(outcome == .notReached ? Theme.warningFill : Theme.secondary)
            }
            Button(action: action) {
                Label(sent || tried || outcome != nil ? g.startAgainOnWatch : anyway ? L10n.workouts.startAnywayOnWatch : g.startOnWatch, systemImage: "applewatch")
            }
            // Once sent, or advised against, starting is no longer the main thing on the screen.
            .buttonStyle(.action(sent || anyway || !prominent ? .secondary : .primary, wide: true))
        }
    }
}

struct WorkoutStepsCard: View {
    let title: String
    var trailing: String?
    let lines: [WorkoutStepLine]
    var notes: [String] = []
    /// Set to open the drawing of a line's exercise.
    @Binding var technique: ExerciseAnimationID?

    var body: some View {
        Card {
            TrailingRow(alignment: .firstTextBaseline) {
                Text(verbatim: title).font(.headline)
            } trailing: {
                if let trailing {
                    Text(verbatim: trailing).font(.footnote).foregroundStyle(Theme.secondary)
                }
            }
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                VStack(alignment: .leading, spacing: 3) {
                    TrailingRow(alignment: .firstTextBaseline, spacing: 8, minSpacer: 8, stackedSpacing: 3) {
                        Text(verbatim: line.exercise).font(.subheadline.weight(.semibold))
                    } trailing: {
                        Text(verbatim: line.dose)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.accent)
                            .monospacedDigit()
                            .multilineTextAlignment(.trailing)
                    }
                    if !line.intensity.isEmpty {
                        Text(verbatim: line.intensity.joined(separator: " · ")).font(.footnote)
                    }
                    ForEach(line.rest, id: \.self) { rest in
                        Text(verbatim: rest).font(.footnote).foregroundStyle(Theme.secondary)
                    }
                    if let animation = line.animation {
                        Button {
                            technique = animation
                        } label: {
                            Label { Text(verbatim: L10n.exerciseAnimation.howTo) } icon: { Image(systemName: "figure.walk.motion") }
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(Theme.accent)
                        }
                        .buttonStyle(.press)
                        .padding(.top, 2)
                    }
                }
            }
            ForEach(notes, id: \.self) { note in
                Text(verbatim: note).font(.footnote).foregroundStyle(Theme.secondary)
            }
        }
    }
}

/// Minutes and effort for the load; preset to the plan.
struct WorkoutLogSheet: View {
    @Environment(\.dismiss) private var dismiss
    /// `nil` for a run from Apple Health, which has no target.
    let workout: Workout?
    @State var minutes: Int
    @State var effort: Int
    /// `effort` starts on the watch's estimate from the data, not on a rating.
    var estimated = false
    /// What was done, where the workout's name alone does not say it.
    var note: String?
    let onSave: (Int, Int) -> Void

    var body: some View {
        let s = L10n.workouts
        NavigationStack {
            Form {
                Section {
                    Stepper(value: $minutes, in: 5...180, step: 5) {
                        LabeledContent(s.minutesLabel, value: s.duration("\(minutes)"))
                    }
                    EffortPicker(effort: $effort)
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        if estimated { EstimateNote() }
                        if let note { Text(verbatim: note) }
                        if let workout { Text(verbatim: s.targetEffort(WorkoutFormat.range(workout.targetEffort))) }
                    }
                }
            }
            .navigationTitle(s.howDidItGo)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .saveBar(s.save, save: { onSave(minutes, effort) }, finish: { dismiss() })
        }
        .presentationDetents([.medium])
        .presentationBackground(Theme.background)
    }
}

/// The sheets' mark for an effort that starts on an estimate.
struct EstimateNote: View {
    var body: some View {
        Label("Estimate from your data", systemImage: "waveform.path.ecg")
    }
}

/// H10: the rating of a guided workout or gym session the watch logged without one: the library's Done sheet or the gym's
/// finish sheet, preset to the watch's minutes and estimate, or the target effort without one.
struct GuidedEffortSheet: View {
    @Environment(AppModel.self) private var model
    let target: GuidedEffortTarget

    var body: some View {
        if let id = target.entry.workout {
            // A part of a combined session: one rating and the minutes of the whole session.
            let session = target.entry.sessionEntries(in: model.activityLog)
            // An entry awaiting an effort always has minutes; 30 only satisfies the type.
            WorkoutLogSheet(workout: id.workout, minutes: max(1, session.reduce(0) { $0 + ($1.minutes ?? 0) }),
                            effort: target.entry.effort ?? id.workout.targetEffort.upperBound,
                            estimated: target.entry.effortEstimated == true,
                            note: target.entry.home.map { HomeStrength.title($0.areas) }) { minutes, effort in
                model.rateGuidedWorkout(target.entry, minutes: minutes, effort: effort)
            }
        } else if target.entry.healthRun != nil {
            WorkoutLogSheet(workout: nil, minutes: target.entry.minutes ?? 30, effort: target.entry.effort ?? EffortEstimate.fallback,
                            estimated: target.entry.effortEstimated == true) { minutes, effort in
                model.rateGuidedWorkout(target.entry, minutes: minutes, effort: effort)
            }
        } else if let gym = target.entry.gym {
            let range = gym.template.workout.targetEffort
            GymFinishSheet(minutes: target.entry.minutes ?? 30, effort: target.entry.effort ?? range.upperBound, target: range,
                           estimated: target.entry.effortEstimated == true) { minutes, effort in
                model.rateGuidedWorkout(target.entry, minutes: minutes, effort: effort)
            }
        }
    }
}
