import AppCore
import SwiftUI

/// Texts come from AppCore (`GymStrings`, `GuidedStrings`, `RepStrings`), so the watch words the session as the phone does.
struct GymWatchRootView: View {
    @Environment(GymWatchController.self) private var gym

    var body: some View {
        switch gym.screen {
        case .closed, .waiting: GymWaitingView()
        case .step: GymStepView()
        case .rest: GymRestView()
        case .done: GymDoneView()
        case .effort: GymEffortView()
        case .finished: GymFinishedView()
        }
    }
}

/// The tile on the start screen: the phone's running session, or today's set to start on the watch alone.
struct GymWatchTile: View {
    @Environment(GymWatchController.self) private var gym

    var body: some View {
        if let offer = gym.offer {
            let g = gym.strings
            Button {
                gym.openOffer()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "figure.strengthtraining.traditional").foregroundStyle(Theme.activity(.gym))
                    VStack(alignment: .leading, spacing: 1) {
                        Text(verbatim: g.title).font(.footnote.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
                        Text(verbatim: offer.state.plan.request.part.title()).font(.caption2).foregroundStyle(Theme.secondary).lineLimit(1)
                        if let advice = gym.offerAdvice {
                            Text(verbatim: advice.reason).font(.caption2).foregroundStyle(Theme.warningFill).lineLimit(2)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(8)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
        }
    }
}

struct GymWaitingView: View {
    @Environment(GymWatchController.self) private var gym

    var body: some View {
        VStack(spacing: 8) {
            ProgressView()
            Text(verbatim: L10n.guided.waitingForPlan).font(.footnote).multilineTextAlignment(.center)
            Button(L10n.guided.end) { gym.close() }
        }
    }
}

/// The session's place and the End button, on every step.
private struct GymWatchHeader: View {
    @Environment(GymWatchController.self) private var gym

    var body: some View {
        if let plan = gym.plan {
            let g = gym.strings
            HStack(spacing: 4) {
                Text(verbatim: g.exerciseOf(plan.state.current + 1, plan.state.logs.count))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Theme.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: 2)
                if let bpm = gym.heartRate {
                    Label { Text(verbatim: "\(Int(bpm.rounded()))").monospacedDigit() } icon: { Image(systemName: "heart.fill") }
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Theme.heart)
                        .accessibilityLabel(Text(verbatim: "\(Int(bpm.rounded())) bpm"))
                }
            }
        }
    }
}

private struct GymEndButton: View {
    @Environment(GymWatchController.self) private var gym
    @State private var asking = false

    var body: some View {
        let s = L10n.guided
        Button { asking = true } label: {
            Text(verbatim: s.end).font(.footnote).foregroundStyle(Theme.secondary).frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
        .confirmationDialog(Text(verbatim: s.endQuestion), isPresented: $asking, titleVisibility: .visible) {
            if gym.setsLogged > 0 {
                Button(s.endAndSave) { gym.askEffort() }
            }
            Button(s.discard, role: .destructive) { gym.discard() }
            Button("Cancel", role: .cancel) {}
        }
    }
}

/// One set: ready (weight with the crown), working (live count or the target), rating (reps with the crown, then how it felt).
struct GymStepView: View {
    @Environment(GymWatchController.self) private var gym

    var body: some View {
        if let item = gym.item {
            let g = gym.strings
            ScrollView {
                VStack(alignment: .leading, spacing: 5) {
                    GymWatchHeader()
                    Text(verbatim: L10n.guided.shortExercise(item.exercise))
                        .font(.headline)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                        .accessibilityAddTraits(.isHeader)
                    Text(verbatim: g.setOf(item.sets.count + 1, item.prescription.sets))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                    switch gym.phase {
                    case .ready: GymReadyView(item: item)
                    case .working: GymWorkingView(item: item)
                    case .rating: GymRatingView(item: item)
                    }
                    if gym.phase != .rating { GymEndButton().padding(.top, 4) }
                }
            }
        }
    }
}

/// "× 4", "30 s" or "20 m": what the set asks for.
private func targetText(_ item: GymExerciseLog, suggestion: GymSuggestion?) -> String? {
    let p = item.prescription
    if let reps = suggestion?.reps ?? p.reps { return "× \(reps)" + (p.perSide ? " · " + L10n.workouts.perSide : "") }
    if let seconds = suggestion?.seconds ?? p.seconds { return "\(seconds) s" }
    if let meters = p.meters { return "\(meters) m" + (p.perSide ? " · " + L10n.workouts.perSide : "") }
    return nil
}

private struct GymReadyView: View {
    @Environment(GymWatchController.self) private var gym
    let item: GymExerciseLog

    var body: some View {
        let g = gym.strings
        VStack(alignment: .leading, spacing: 5) {
            if let text = targetText(item, suggestion: gym.suggestion) {
                Text(verbatim: text).font(.title3.weight(.semibold)).monospacedDigit()
            }
            if item.prescription.usesLoad, let steps = gym.steps, gym.load != nil {
                GymWeightCrown(steps: steps)
                if gym.bigJump {
                    Label(g.bigJump, systemImage: "exclamationmark.triangle")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Theme.warningFill)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            if gym.canCount {
                RepBetaTag()
            }
            Button {
                gym.startSet()
            } label: {
                Text(verbatim: L10n.guided.start).frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.accent)
            .foregroundStyle(Theme.onAccent)
            .doubleTapPrimaryAction()
        }
    }
}

/// The weight; the crown moves it by half a kilogram, VoiceOver by the tool's usual step.
private struct GymWeightCrown: View {
    @Environment(GymWatchController.self) private var gym
    let steps: GymLoadSteps
    @State private var crown = 0.0
    @FocusState private var focused: Bool

    var body: some View {
        let g = gym.strings
        let load = gym.load ?? 0
        HStack(alignment: .firstTextBaseline, spacing: 3) {
            Text(verbatim: GymStrings.weight(load))
                .font(.system(size: 38, weight: .bold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .contentTransition(.numericText())
            Text(verbatim: "kg").font(.caption).foregroundStyle(Theme.secondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: g.workingWeight))
        .accessibilityValue(Text(verbatim: g.kg(GymStrings.weight(load))))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: set(GymLoadEngine.heavier(load, steps))
            case .decrement: set(GymLoadEngine.lighter(load, steps))
            @unknown default: break
            }
        }
        .focusable()
        .focused($focused)
        .digitalCrownRotation($crown, from: GymLoadEngine.crownStep, through: 500, by: GymLoadEngine.crownStep, sensitivity: .medium,
                              isContinuous: false, isHapticFeedbackEnabled: true)
        .onChange(of: crown) {
            // A weight set from outside the crown, such as 12.3 kg typed on the phone, stays as it is.
            guard abs(crown - (gym.load ?? 0)) > 0.01 else { return }
            let step = GymLoadEngine.crownStep
            gym.load = max(step, (crown / step).rounded() * step)
        }
        .onAppear {
            crown = load
            focused = true
        }
    }

    private func set(_ load: Double) {
        gym.load = load
        crown = load
    }
}

private struct GymWorkingView: View {
    @Environment(GymWatchController.self) private var gym
    let item: GymExerciseLog

    var body: some View {
        let counter = gym.counter
        let s = L10n.reps
        VStack(alignment: .leading, spacing: 5) {
            if counter.isCounting {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(verbatim: "\(counter.count)")
                        .font(.system(size: 44, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(Theme.accent)
                        .contentTransition(.numericText())
                        .animation(.snappy, value: counter.count)
                    VStack(alignment: .leading, spacing: 1) {
                        if let target = counter.target {
                            Text(verbatim: s.ofTarget(target)).font(.caption2.weight(.semibold))
                        }
                        RepBetaTag()
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                }
                .accessibilityElement(children: .combine)
                .onChange(of: counter.count) { _, count in
                    guard count > 0 else { return }
                    let spoken = counter.target.map { "\(count) \(s.ofTarget($0))" } ?? "\(count)"
                    AccessibilityNotification.Announcement(spoken).post()
                }
                if counter.bothSides {
                    Text(verbatim: s.bothSides).font(.caption2).foregroundStyle(Theme.secondary)
                }
            } else {
                if let text = targetText(item, suggestion: gym.suggestion) {
                    Text(verbatim: text).font(.system(size: 36, weight: .bold, design: .rounded)).monospacedDigit()
                }
                if counter.turnedOff {
                    Text(verbatim: s.countingOff).font(.caption2).foregroundStyle(Theme.secondary)
                }
            }
            if item.prescription.usesLoad, let load = gym.load {
                Text(verbatim: gym.strings.kg(GymStrings.weight(load))).font(.footnote).foregroundStyle(Theme.secondary)
            }
            Button {
                gym.finishSet()
            } label: {
                Text(verbatim: L10n.guided.done).frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.accent)
            .foregroundStyle(Theme.onAccent)
            .doubleTapPrimaryAction()
        }
    }
}

/// After the set: the reps (the counted number or the crown's), then Lehké / Akorát / Těžké.
private struct GymRatingView: View {
    @Environment(GymWatchController.self) private var gym
    let item: GymExerciseLog
    @State private var crown = 0.0
    @FocusState private var focused: Bool

    var body: some View {
        let g = gym.strings
        let counter = gym.counter
        let counted = counter.pending != nil
        VStack(alignment: .leading, spacing: 5) {
            if counted, let pending = counter.pending {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    amount("\(counter.value)")
                    if let target = pending.target { Text(verbatim: L10n.reps.ofTarget(target)).font(.caption2).foregroundStyle(Theme.secondary) }
                    Spacer(minLength: 2)
                    RepBetaTag()
                }
                Text(verbatim: counter.value == pending.counted ? L10n.reps.confirmHint : L10n.reps.counted(pending.counted))
                    .font(.caption2)
                    .foregroundStyle(Theme.secondary)
                    .lineLimit(2)
            } else if gym.isTimed {
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    amount("\(gym.seconds)")
                    Text(verbatim: "s").font(.caption).foregroundStyle(Theme.secondary)
                }
            } else if item.prescription.reps != nil {
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    amount("\(gym.reps)")
                    Text(verbatim: g.reps).font(.caption2).foregroundStyle(Theme.secondary)
                }
            }
            Text(verbatim: g.howWasIt).font(.caption.weight(.semibold)).foregroundStyle(Theme.secondary)
            ForEach(SetRating.allCases) { rating in
                Button {
                    gym.rate(rating)
                } label: {
                    Text(verbatim: rating.title()).frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(rating == .right ? Theme.accent : rating == .hard ? Theme.heart : Theme.secondary)
            }
        }
        .focusable()
        .focused($focused)
        .digitalCrownRotation($crown, from: from, through: through, by: step, sensitivity: .low, isContinuous: false,
                              isHapticFeedbackEnabled: true)
        .onChange(of: crown) { apply() }
        .onAppear {
            crown = current
            focused = true
        }
    }

    private func amount(_ text: String) -> some View {
        Text(verbatim: text)
            .font(.system(size: 40, weight: .bold, design: .rounded))
            .monospacedDigit()
            .contentTransition(.numericText())
            .accessibilityIdentifier("gym.reps")
    }

    private var counted: Bool { gym.counter.pending != nil }
    private var current: Double { Double(counted ? gym.counter.value : gym.isTimed ? gym.seconds : gym.reps) }
    private var from: Double { gym.isTimed && !counted ? Double(GymWatchRules.secondsRange.lowerBound) : 0 }
    private var through: Double { gym.isTimed && !counted ? Double(GymWatchRules.secondsRange.upperBound) : 200 }
    private var step: Double { gym.isTimed && !counted ? Double(GymWatchRules.secondsStep(item.prescription)) : 1 }

    private func apply() {
        let value = Int(crown.rounded())
        if counted {
            gym.counter.value = max(0, value)
        } else if gym.isTimed {
            gym.seconds = value
        } else {
            gym.reps = min(GymWatchRules.repsRange.upperBound, max(GymWatchRules.repsRange.lowerBound, value))
        }
    }
}

/// After a set: the time left, then the next exercise with its dose.
struct GymRestView: View {
    @Environment(GymWatchController.self) private var gym

    var body: some View {
        if let rest = gym.rest, let plan = gym.plan, plan.state.logs.indices.contains(plan.state.current) {
            let g = gym.strings
            let next = plan.state.logs[plan.state.current]
            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    GymWatchHeader()
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        let left = max(0, Int(rest.ends.timeIntervalSince(context.date).rounded()))
                        let share = rest.seconds > 0 ? Double(left) / Double(rest.seconds) : 0
                        ZStack {
                            Circle().stroke(Theme.raised, lineWidth: 8)
                            Circle()
                                .trim(from: 0, to: share)
                                .stroke(left > 0 ? Theme.seriesA : Theme.accent, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                            Text(verbatim: String(format: "%d:%02d", left / 60, left % 60))
                                .font(.system(size: 32, weight: .bold, design: .rounded))
                                .monospacedDigit()
                        }
                        .frame(width: 104, height: 104)
                        .frame(maxWidth: .infinity)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(Text(verbatim: g.rest(left)))
                    }
                    Text(verbatim: g.nextUp).font(.caption2.weight(.semibold)).foregroundStyle(Theme.secondary)
                    Text(verbatim: L10n.guided.shortExercise(next.exercise)).font(.footnote.weight(.semibold)).lineLimit(2)
                    Text(verbatim: g.setOf(next.sets.count + 1, next.prescription.sets)
                         + (targetText(next, suggestion: plan.suggestion(plan.state.current)).map { " · " + $0 } ?? ""))
                        .font(.caption2)
                        .foregroundStyle(Theme.accent)
                        .lineLimit(2)
                    if let load = plan.suggestion(plan.state.current)?.load, next.prescription.usesLoad {
                        Text(verbatim: g.kg(GymStrings.weight(load))).font(.caption2).foregroundStyle(Theme.secondary)
                    }
                    Button {
                        gym.continueFromRest()
                    } label: {
                        Text(verbatim: g.continueSet).frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.accent)
                    .foregroundStyle(Theme.onAccent)
                    .doubleTapPrimaryAction()
                    Button(g.undoSet) { gym.undo() }
                        .font(.caption2)
                    GymEndButton()
                }
            }
        }
    }
}

/// Every set logged.
struct GymDoneView: View {
    @Environment(GymWatchController.self) private var gym

    var body: some View {
        let g = gym.strings
        let total = gym.plan?.state.logs.reduce(0) { $0 + $1.prescription.sets } ?? 0
        ScrollView {
            VStack(spacing: 6) {
                Image(systemName: "checkmark.seal.fill").font(.system(size: 30)).foregroundStyle(Theme.accent).accessibilityHidden(true)
                Text(verbatim: g.exerciseDone).font(.headline)
                Text(verbatim: L10n.plans().doneOf(gym.setsLogged, total)).font(.caption).foregroundStyle(Theme.secondary)
                Button {
                    gym.askEffort()
                } label: {
                    Text(verbatim: g.finish).frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.accent)
                .foregroundStyle(Theme.onAccent)
                .doubleTapPrimaryAction()
                Button(g.undoSet) { gym.undo() }
                    .font(.caption2)
            }
        }
    }
}

struct GymEffortView: View {
    @Environment(GymWatchController.self) private var gym

    var body: some View {
        @Bindable var gym = gym
        EffortPicker(effort: $gym.effort, estimate: gym.effortEstimate, onSkip: { gym.saveEffort(nil) }, onSave: { gym.saveEffort($0) })
    }
}

struct GymFinishedView: View {
    @Environment(GymWatchController.self) private var gym

    var body: some View {
        let s = L10n.guided
        ScrollView {
            VStack(spacing: 6) {
                Image(systemName: "checkmark.circle.fill").font(.system(size: 30)).foregroundStyle(Theme.accent).accessibilityHidden(true)
                Text(verbatim: s.saved).font(.headline)
                Text(verbatim: "\(gym.setsLogged) × · \(gym.minutes) min").font(.caption).foregroundStyle(Theme.secondary).monospacedDigit()
                Button {
                    gym.close()
                } label: {
                    Text(verbatim: s.done).frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.accent)
                .foregroundStyle(Theme.onAccent)
            }
        }
    }
}
