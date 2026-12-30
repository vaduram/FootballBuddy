import AppCore
import SwiftUI

/// Texts come from AppCore (`GuidedStrings`, `GuidedFormat`, the library's `WorkoutStrings`), so the
/// watch words a workout the way the phone does.
struct GuidedRootView: View {
    @Environment(GuidedWorkoutController.self) private var guided

    var body: some View {
        @Bindable var guided = guided
        Group {
            switch guided.screen {
            case .closed, .list: GuidedListView()
            case .waiting: GuidedWaitingView()
            case .overview: GuidedOverviewView()
            // The count of the set just done comes first, over the rest or the effort question.
            case .running where guided.reps.pending != nil, .effort where guided.reps.pending != nil: RepConfirmView()
            case .running: GuidedLiveView()
            case .effort: GuidedEffortView()
            case .finished: GuidedSummaryView()
            case .runMenu: RunMenuView()
            case .runGoal: RunGoalView()
            case .catalogue: WatchAllWorkoutsView()
            }
        }
        .sheet(isPresented: $guided.pickingPart) { GuidedAddPartView() }
        .alert("Battery low", isPresented: $guided.batteryWarning) {
            Button("OK") {}
        } message: {
            Text("The session is saved automatically before the watch switches off.")
        }
    }
}

struct GuidedListView: View {
    @Environment(GuidedWorkoutController.self) private var guided

    var body: some View {
        let s = guided.strings
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                Text(verbatim: s.title)
                    .font(.headline)
                    .foregroundStyle(Theme.accent)
                if guided.planNeedsUpdate {
                    Text(verbatim: s.updateWatchApp)
                        .font(.caption2)
                        .foregroundStyle(Theme.warningFill)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if guided.plans.isEmpty {
                    Text(verbatim: s.emptyList).font(.caption2).foregroundStyle(Theme.secondary)
                }
                ForEach(guided.plans) { plan in
                    GuidedPlanTile(plan: plan, highlighted: plan.id == guided.freshPlan?.id) { guided.open(plan) }
                }
                Button("Cancel", role: .cancel) { guided.close() }
                    .padding(.top, 4)
            }
        }
    }
}

/// Opened by "Start on watch" before the plan arrived; the plan opens by itself when it lands. A plan this app cannot read shows "update" instead (H17).
struct GuidedWaitingView: View {
    @Environment(GuidedWorkoutController.self) private var guided

    var body: some View {
        let s = guided.strings
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text(verbatim: s.title)
                    .font(.headline)
                    .foregroundStyle(Theme.accent)
                if guided.planNeedsUpdate {
                    Label {
                        Text(verbatim: s.updateWatchApp)
                            .font(.footnote)
                            .fixedSize(horizontal: false, vertical: true)
                    } icon: {
                        Image(systemName: "arrow.triangle.2.circlepath")
                    }
                    .foregroundStyle(Theme.warningFill)
                } else {
                    HStack(spacing: 8) {
                        ProgressView()
                            .frame(width: 24)
                        Text(verbatim: s.waitingForPlan)
                            .font(.footnote)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Button {
                    guided.open()
                } label: {
                    Label { Text(verbatim: s.plansOnWatch) } icon: { Image(systemName: "list.bullet.clipboard") }
                        .frame(maxWidth: .infinity)
                }
                Button("Cancel", role: .cancel) { guided.close() }
            }
        }
    }
}

/// A plan in the list, and the newest one on the start screen.
struct GuidedPlanTile: View {
    let plan: GuidedPlan
    var highlighted = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: plan.activity.watchSymbol)
                    .font(.title3)
                    .foregroundStyle(Theme.activity(plan.activity.activityColor))
                    .frame(width: 28)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    if highlighted {
                        Text(verbatim: L10n.guided.newFromPhone).font(.caption2.weight(.semibold)).foregroundStyle(Theme.accent)
                    }
                    Text(verbatim: GuidedFormat.title(plan)).font(.headline).lineLimit(2)
                    Text(verbatim: GuidedFormat.subtitle(plan)).font(.caption2).foregroundStyle(Theme.secondary)
                    Text(plan.created, format: .relative(presentation: .named))
                        .font(.caption2)
                        .foregroundStyle(Theme.secondary)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
            .overlay {
                if highlighted { RoundedRectangle(cornerRadius: 20).stroke(Theme.accent, lineWidth: 2) }
            }
        }
        .buttonStyle(.plain)
    }
}

extension WorkoutActivity {
    var watchSymbol: String {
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

/// Warm-up, main set and cool-down with the personal numbers, then Start.
struct GuidedOverviewView: View {
    @Environment(GuidedWorkoutController.self) private var guided

    var body: some View {
        let s = guided.strings
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    if let plan = guided.plan {
                        Text(verbatim: GuidedFormat.title(plan)).font(.headline).foregroundStyle(Theme.accent)
                        Text(verbatim: GuidedFormat.subtitle(plan)).font(.caption2).foregroundStyle(Theme.secondary)
                        if let advice = guided.planAdvice {
                            Text(verbatim: advice.reason)
                                .font(.caption2)
                                .foregroundStyle(Theme.warningFill)
                                .fixedSize(horizontal: false, vertical: true)
                            if advice.showsNext {
                                Text(verbatim: WorkoutFormat.next(advice.next, today: Date(), calendar: .current))
                                    .font(.caption2)
                                    .foregroundStyle(Theme.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        if let note = GuidedFormat.oldTestNote(plan) {
                            Text(verbatim: note)
                                .font(.caption2)
                                .foregroundStyle(Theme.warningFill)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        if plan.own != nil {
                            // A run the player set up: no need to read it again before Start.
                            GuidedStartButton()
                        }
                        let lines = GuidedFormat.lines(plan)
                        ForEach(GuidedPart.allCases, id: \.self) { part in
                            let partLines = lines.filter { $0.part == part }
                            if !partLines.isEmpty {
                                Text(verbatim: header(part, plan: plan))
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(Theme.secondary)
                                    .padding(.top, 4)
                                ForEach(Array(partLines.enumerated()), id: \.element.id) { index, line in
                                    if part == .main, plan.isCombined, let segment = line.segment,
                                       index == 0 || partLines[index - 1].segment != segment {
                                        Text(verbatim: plan.workoutIDs[segment].title())
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(Theme.seriesB)
                                            .padding(.top, 4)
                                            .id(Self.partID(segment))
                                    }
                                    GuidedLineView(line: line)
                                }
                            }
                        }
                        VStack(alignment: .leading, spacing: 6) {
                            if plan.takesPaceTarget { GuidedPaceOptions(plan: plan) }
                            if plan.takesHeartRateRest { GuidedRestOptions(plan: plan) }
                        }
                        .id(Self.optionsID)
                        if !guided.addableParts.isEmpty {
                            GuidedAddPartButton()
                        }
                        if !guided.addedParts.isEmpty {
                            Button {
                                guided.removeAddedPart()
                            } label: {
                                Label(s.removePart, systemImage: "minus.circle").font(.caption2)
                            }
                        }
                        if plan.own == nil {
                            GuidedStartButton()
                        }
                    }
                    Button("Cancel", role: .cancel) { guided.back() }
                }
            }
            .onAppear {
                if guided.demoShowsOptions { proxy.scrollTo(Self.optionsID, anchor: .top) }
                if guided.demoShowsSecondPart { proxy.scrollTo(Self.partID(1), anchor: .top) }
            }
        }
    }

    private static let optionsID = "options"
    private static func partID(_ segment: Int) -> String { "part\(segment)" }

    private func header(_ part: GuidedPart, plan: GuidedPlan) -> String {
        if plan.mobility != nil { return L10n.mobility.exercisesTitle }
        let title = GuidedFormat.partTitle(part)
        guard part == .main, let rounds = plan.rounds, rounds > 1 else { return title }
        return "\(title) · \(rounds)×"
    }
}

private struct GuidedStartButton: View {
    @Environment(GuidedWorkoutController.self) private var guided

    var body: some View {
        // As on the iPhone: no start for a sore area or illness.
        if guided.planAdvice?.anyway != false {
            Button {
                guided.start()
            } label: {
                Text(verbatim: guided.planAdvice == nil ? guided.strings.start : WatchStartStrings.current.startAnyway)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.accent)
            .foregroundStyle(Theme.onAccent)
            .doubleTapPrimaryAction()
            .padding(.top, 4)
        }
    }
}

private struct GuidedAddPartButton: View {
    @Environment(GuidedWorkoutController.self) private var guided

    var body: some View {
        Button {
            guided.pickingPart = true
        } label: {
            Label(guided.strings.addPart, systemImage: "plus.circle.fill")
                .font(.footnote.weight(.semibold))
                .frame(maxWidth: .infinity)
        }
        .tint(Theme.seriesB)
    }
}

/// The runs that may join the plan today, sent by the phone with it.
private struct GuidedAddPartView: View {
    @Environment(GuidedWorkoutController.self) private var guided

    var body: some View {
        let s = guided.strings
        List {
            Section {
                ForEach(guided.addableParts) { segment in
                    Button {
                        guided.addPart(segment)
                    } label: {
                        Label {
                            Text(verbatim: segment.workout.title()).font(.footnote.weight(.semibold))
                        } icon: {
                            Image(systemName: segment.workout.workout.workoutClass == .hardNeuromuscular ? "bolt.fill" : "figure.run")
                                .foregroundStyle(Theme.accent)
                        }
                    }
                }
            } header: {
                Text(verbatim: s.addPart)
            }
        }
    }
}

/// The player's pace for the steady runs of this workout, and how pace taps feel.
private struct GuidedPaceOptions: View {
    @Environment(GuidedWorkoutController.self) private var guided
    let plan: GuidedPlan

    var body: some View {
        let s = guided.strings
        let pace = guided.customPace(for: plan)
        // One step below the range stands for "no target".
        let none = GuidedOptions.paceRange.lowerBound - GuidedOptions.paceStep
        let value = Binding<Double>(
            get: { guided.customPace(for: plan) ?? none },
            set: { guided.setPace($0 < GuidedOptions.paceRange.lowerBound ? nil : $0, for: plan) }
        )
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(verbatim: s.paceSection)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.secondary)
                Spacer()
                WatchInfoButton(title: s.paceSection, lines: [s.paceHint])
            }
            Stepper(value: value, in: none...GuidedOptions.paceRange.upperBound, step: GuidedOptions.paceStep) {
                Text(verbatim: pace.map { GuidedFormat.pace($0...$0) } ?? s.paceNone)
                    .font(.title3.bold())
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .accessibilityLabel(Text(verbatim: s.paceSection))
            .accessibilityIdentifier("plan.pace")
            .accessibilityValue(Text(verbatim: pace.map {
                Spoken.measurement($0, UnitSpeed.kilometersPerHour, digits: $0 == $0.rounded() ? 0 : 1)
            } ?? s.paceNone))
            if pace != nil {
                Button {
                    guided.cyclePaceHaptics()
                } label: {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(verbatim: s.paceTaps).font(.caption2).foregroundStyle(Theme.secondary)
                        Text(verbatim: style(guided.options.paceHaptics, s)).font(.caption2.weight(.semibold))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .multilineTextAlignment(.leading)
                    .padding(.vertical, 6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonBorderShape(.roundedRectangle(radius: 16))
            }
        }
    }

    private func style(_ style: PaceHapticStyle, _ s: GuidedStrings) -> String {
        switch style {
        case .taps: s.paceStyleTaps
        case .off: s.paceStyleOff
        }
    }
}

/// Rests that end when the heart rate is down, and the rate to wait for.
private struct GuidedRestOptions: View {
    @Environment(GuidedWorkoutController.self) private var guided
    let plan: GuidedPlan

    var body: some View {
        let s = guided.strings
        let on = Binding<Bool>(get: { guided.options.restByHeartRate }, set: { guided.setRestByHeartRate($0) })
        let target = Binding<Int>(get: { guided.restTarget(for: plan) }, set: { guided.setRestTarget($0) })
        let bpm = L10n.workouts.bpm("\(guided.restTarget(for: plan))")
        VStack(alignment: .leading, spacing: 4) {
            Toggle(isOn: on) {
                Text(verbatim: s.restByHeartRate).font(.caption2.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, 4)
            if guided.options.restByHeartRate {
                Stepper(value: target, in: GuidedOptions.restTargetRange, step: GuidedOptions.restTargetStep) {
                    Text(verbatim: bpm).font(.title3.bold()).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
                }
                .accessibilityLabel(Text(verbatim: Spoken.bpm(Double(guided.restTarget(for: plan)))))
                .accessibilityIdentifier("plan.restTarget")
                Text(verbatim: s.restRule(bpm)).font(.caption2).foregroundStyle(Theme.secondary)
            }
        }
    }
}

private struct GuidedLineView: View {
    let line: GuidedLine

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(verbatim: line.title).font(.caption2.weight(.semibold)).lineLimit(3)
            if !line.dose.isEmpty {
                Text(verbatim: line.dose).font(.caption.weight(.bold)).foregroundStyle(Theme.accent).monospacedDigit()
            }
            ForEach(line.details, id: \.self) { detail in
                Text(verbatim: detail).font(.caption2).foregroundStyle(Theme.secondary)
            }
        }
        .padding(.vertical, 2)
    }
}

/// The running workout: the countdown, a timed block, a rest or a set that waits for Done.
struct GuidedLiveView: View {
    @Environment(GuidedWorkoutController.self) private var guided

    var body: some View {
        @Bindable var guided = guided
        let run = guided.run
        ScrollView {
            VStack(alignment: .leading, spacing: 2) {
                if let notice = guided.notice {
                    RecordingNoticeLine(notice: notice).font(.caption2.weight(.semibold))
                }
                if run.isCountingDown(at: guided.now), !guided.isFreePhase {
                    GuidedCountdown()
                } else if guided.plan?.own != nil {
                    OwnRunLiveContent()
                } else if guided.isFreePhase {
                    GuidedFreeContent()
                } else if let block = run.current, guided.plan?.mobility != nil {
                    MobilityLiveContent(block: block)
                } else if let block = run.current {
                    switch (block.kind, block.isManual) {
                    case (.rest, _): GuidedRestContent(block: block)
                    case (.work, true): GuidedManualContent(block: block)
                    case (.work, false): GuidedTimedContent(block: block)
                    }
                } else {
                    ProgressView()
                }
                GuidedControls(showsSkip: !guided.isFreePhase && !(guided.plan?.own != nil && guided.plan?.steps.count == 1))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 4)
        }
        .modifier(ResumeTrackingAlert(isPresented: $guided.askToResume) { guided.resumeTracking() })
        .onChange(of: stepKey) { announceStep() }
        .onChange(of: guided.isFreePhase) {
            // An own run announces its own "Goal reached".
            if guided.isFreePhase, guided.plan?.own == nil { AccessibilityNotification.Announcement(guided.strings.planDone).post() }
        }
    }

    /// The block on screen; -1 during the countdown.
    private var stepKey: Int {
        guided.run.isCountingDown(at: guided.now) ? -1 : guided.run.index
    }

    /// A new block comes with a haptic, away from VoiceOver's focus: say which one it is.
    private func announceStep() {
        let run = guided.run
        guard stepKey >= 0, let plan = guided.plan, let block = run.current else { return }
        let s = guided.strings
        var parts: [String?] = []
        if block.kind == .rest {
            parts.append(s.rest)
            if plan.mobility != nil {
                parts.append(MobilityFormat.restTitle(after: run.index, in: run.blocks, plan: plan))
            } else {
                parts.append(GuidedFormat.restKind(block))
                parts.append(GuidedFormat.next(after: run.index, in: run.blocks, plan: plan))
            }
        } else {
            parts.append(plan.mobility != nil ? MobilityFormat.counter(block) : GuidedFormat.counter(block))
            parts.append(GuidedFormat.name(block, in: plan))
        }
        AccessibilityNotification.Announcement(parts.compactMap { $0 }.joined(separator: ", ")).post()
    }
}

private struct GuidedCountdown: View {
    @Environment(GuidedWorkoutController.self) private var guided

    var body: some View {
        let s = guided.strings
        Text(verbatim: s.getReady).font(.caption.weight(.semibold)).foregroundStyle(Theme.accent)
        GuidedBigNumber(text: "\(Int(ceil(guided.run.countdownRemaining(at: guided.now))))", color: Theme.accent)
        if let plan = guided.plan, let first = guided.run.current {
            Text(verbatim: GuidedFormat.name(first, in: plan)).font(.footnote).lineLimit(2)
        }
    }
}

/// The counter ("Set 2 of 4 · Rep 3 of 6") and the paused tag.
private struct GuidedHeader: View {
    @Environment(GuidedWorkoutController.self) private var guided
    let block: GuidedBlock
    let color: Color

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(verbatim: GuidedFormat.counter(block) ?? GuidedFormat.partTitle(block.part))
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 4)
            if guided.isPaused {
                Text(verbatim: guided.strings.paused).foregroundStyle(Theme.pause)
            }
        }
        .font(.caption2.weight(.semibold))
    }
}

/// A run, a hold or an interval on the clock: time left, the target and how it goes.
private struct GuidedTimedContent: View {
    @Environment(GuidedWorkoutController.self) private var guided
    let block: GuidedBlock

    var body: some View {
        if let plan = guided.plan {
            let step = plan.steps[block.step]
            GuidedHeader(block: block, color: Theme.accent)
            Text(verbatim: GuidedFormat.name(block, in: plan)).font(.footnote.weight(.semibold)).lineLimit(2)
            GuidedBigNumber(text: Format.duration(guided.run.remaining(at: guided.now) ?? 0),
                            color: guided.isPaused ? Theme.pause : Theme.accent,
                            spoken: Spoken.duration(guided.run.remaining(at: guided.now) ?? 0))
            if let target = step.heartRate {
                GuidedHeartRow(bpm: guided.heartRate, target: target,
                               rising: GuidedGuide.settleSeconds(blockSeconds: block.seconds).map { guided.run.elapsed(at: guided.now) < $0 } ?? false)
            } else {
                GuidedHeartRow(bpm: guided.heartRate, target: nil, rising: false)
            }
            // Above the pace: below it the distance fell under the fold on a 45 mm screen.
            GuidedDistanceRow()
            if let pace = guided.paceTarget(for: block) {
                GuidedPaceRow(speedKmh: guided.speedKmh, target: pace)
            }
            // The rows above already show the heart rate and pace targets.
            let shown = [step.heartRate.map { GuidedFormat.heartRate($0) }, step.paceKmh.map { GuidedFormat.pace($0) }]
            ForEach(GuidedFormat.intensity(step).filter { !shown.contains($0) }, id: \.self) { line in
                Text(verbatim: line).font(.caption2).foregroundStyle(Theme.secondary).lineLimit(2)
            }
            GuidedNextLine()
        }
    }
}

/// A set or a sprint: what to do, then Done (Double Tap works too).
private struct GuidedManualContent: View {
    @Environment(GuidedWorkoutController.self) private var guided
    let block: GuidedBlock

    var body: some View {
        if let plan = guided.plan {
            let s = guided.strings
            let step = plan.steps[block.step]
            GuidedHeader(block: block, color: Theme.accent)
            Text(verbatim: GuidedFormat.name(block, in: plan)).font(.footnote.weight(.semibold)).lineLimit(3)
                .minimumScaleFactor(0.8)
            if guided.reps.isCounting {
                RepLiveCount(dose: GuidedFormat.manualDose(block, in: plan))
            } else if let dose = GuidedFormat.manualDose(block, in: plan) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(verbatim: dose)
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(Theme.accent)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                    if step.reps != nil && !step.grouped {
                        Text(verbatim: s.repsLabel).font(.caption2).foregroundStyle(Theme.secondary)
                    }
                }
            }
            GuidedDistanceRow()
            ForEach(GuidedFormat.intensity(step), id: \.self) { line in
                // Where the load goes is a whole sentence.
                Text(verbatim: line).font(.caption2).foregroundStyle(Theme.secondary).lineLimit(step.load == nil ? 2 : nil)
                    .fixedSize(horizontal: false, vertical: step.load != nil)
            }
            if guided.reps.turnedOff {
                Text(verbatim: L10n.reps.countingOff).font(.caption2).foregroundStyle(Theme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Button {
                guided.complete()
            } label: {
                Text(verbatim: s.done).frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.accent)
            .foregroundStyle(Theme.onAccent)
            .doubleTapPrimaryAction()
            .padding(.top, 2)
            Text(verbatim: step.meters != nil && !step.grouped ? s.goWhenReady : s.tapDone)
                .font(.caption2)
                .foregroundStyle(Theme.secondary)
            GuidedNextLine()
        }
    }
}

/// Rest: time left, the heart rate coming down, what comes next.
private struct GuidedRestContent: View {
    @Environment(GuidedWorkoutController.self) private var guided
    let block: GuidedBlock

    var body: some View {
        let s = guided.strings
        HStack(alignment: .firstTextBaseline) {
            Text(verbatim: [s.rest, GuidedFormat.restKind(block)].compactMap { $0 }.joined(separator: " · "))
                .foregroundStyle(Theme.pause)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 4)
            if guided.isPaused {
                Text(verbatim: s.paused).foregroundStyle(Theme.pause)
            }
        }
        .font(.caption.weight(.semibold))
        if let rest = block.heartRateRest {
            GuidedHeartRateRest(rest: rest)
        } else {
            GuidedBigNumber(text: Format.duration(guided.run.remaining(at: guided.now) ?? 0), color: Theme.pause,
                            spoken: Spoken.duration(guided.run.remaining(at: guided.now) ?? 0))
            GuidedHeartRow(bpm: guided.heartRate, target: block.restHeartRate, rising: false)
        }
        if block.restRole == .part, let plan = guided.plan, plan.steps.indices.contains(block.step) {
            Label(plan.workout(of: plan.steps[block.step]).title(), systemImage: "arrow.turn.down.right")
                .font(.footnote.weight(.bold))
                .foregroundStyle(Theme.seriesB)
                .lineLimit(2)
        }
        GuidedDistanceRow()
        if let meters = guided.lastRepMeters {
            Text(verbatim: s.lastRep(meters)).font(.caption2).foregroundStyle(Theme.secondary)
        }
        GuidedNextLine(prominent: true)
        Button {
            guided.skip()
        } label: {
            Text(verbatim: s.skip).frame(maxWidth: .infinity)
        }
        .padding(.top, 2)
    }
}

/// A rest that ends on the heart rate: time so far, the heart rate against the target, the limits; the countdown
/// once the rate is down (or the planned rest is over without a heart rate).
private struct GuidedHeartRateRest: View {
    @Environment(GuidedWorkoutController.self) private var guided
    let rest: HeartRateRest

    var body: some View {
        let s = guided.strings
        let run = guided.run
        let elapsed = run.elapsed(at: guided.now)
        let ready = run.endsEarly
        let shown = ready ? run.remaining(at: guided.now) ?? 0 : elapsed
        GuidedBigNumber(text: Format.duration(shown), color: ready ? Theme.accent : Theme.pause, spoken: Spoken.duration(shown))
        GuidedHeartRow(bpm: guided.heartRate, target: rest.band, rising: false, recovering: true)
        Group {
            if ready {
                Text(verbatim: guided.hasFreshHeartRate ? s.restReady : s.getReady).foregroundStyle(Theme.accent)
            } else if !guided.hasFreshHeartRate {
                Text(verbatim: s.restNoHeartRate).foregroundStyle(Theme.secondary)
            } else if elapsed < Double(rest.minSeconds) {
                Text(verbatim: s.restAtLeast(Format.duration(Double(rest.minSeconds)))).foregroundStyle(Theme.secondary)
            } else {
                Text(verbatim: s.restAtMost(Format.duration(Double(rest.maxSeconds)))).foregroundStyle(Theme.secondary)
            }
        }
        .font(.caption2)
        .lineLimit(2)
    }
}

private struct GuidedNextLine: View {
    @Environment(GuidedWorkoutController.self) private var guided
    var prominent = false

    var body: some View {
        if let plan = guided.plan {
            Text(verbatim: GuidedFormat.next(after: guided.run.index, in: guided.run.blocks, plan: plan))
                .font(prominent ? .footnote.weight(.semibold) : .caption2)
                .foregroundStyle(prominent ? Theme.text : Theme.secondary)
                .lineLimit(2)
                .padding(.top, 2)
        }
    }
}

/// Current heart rate, coloured against the target band.
private struct GuidedHeartRow: View {
    let bpm: Double?
    let target: ClosedRange<Int>?
    let rising: Bool
    /// A rest waiting for the heart rate: above the target is expected, not a warning.
    var recovering = false

    var body: some View {
        let status = GuidedGuide.heart(bpm, target: target)
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Image(systemName: "heart.fill").foregroundStyle(Theme.heart).font(.caption)
                .accessibilityHidden(true)
            Text(verbatim: bpm.map { "\(Int($0.rounded()))" } ?? "--")
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(color(status))
                .accessibilityLabel(Text(verbatim: bpm.map { Spoken.bpm($0) } ?? "--"))
            if let target {
                VStack(alignment: .leading, spacing: 0) {
                    if let label = statusLabel(status) {
                        Text(verbatim: label).font(.caption2.bold()).foregroundStyle(color(status))
                    }
                    Text(verbatim: GuidedFormat.heartRate(target)).font(.caption2).foregroundStyle(Theme.secondary)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func statusLabel(_ status: GuidedHeartStatus) -> String? {
        if rising && status == .below { return L10n.guided.heartRising }
        if recovering && status == .above { return L10n.guided.heartRecovering }
        return GuidedFormat.heartStatus(status)
    }

    private func color(_ status: GuidedHeartStatus) -> Color {
        switch status {
        case .noSignal: Theme.text
        case .inRange: Theme.accent
        case .below: rising ? Theme.text : Theme.seriesB
        case .above: recovering ? Theme.text : Theme.warningFill
        }
    }
}

/// The workout's GPS distance so far, on every running screen of a GPS plan.
private struct GuidedDistanceRow: View {
    @Environment(GuidedWorkoutController.self) private var guided

    var body: some View {
        if let text = guided.distanceText {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Image(systemName: "point.topleft.down.to.point.bottomright.curvepath")
                    .foregroundStyle(Theme.seriesB)
                    .font(.caption)
                    .accessibilityHidden(true)
                Text(verbatim: text)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .accessibilityElement(children: .combine)
        }
    }
}

/// After the last block of a GPS run: the run goes on until End. Time since the plan ended, distance, heart rate, pace.
private struct GuidedFreeContent: View {
    @Environment(GuidedWorkoutController.self) private var guided

    var body: some View {
        let s = guided.strings
        HStack(alignment: .firstTextBaseline) {
            Label { Text(verbatim: s.planDone) } icon: { Image(systemName: "checkmark.circle.fill") }
                .foregroundStyle(Theme.accent)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 4)
            if guided.isPaused {
                Text(verbatim: s.paused).foregroundStyle(Theme.pause)
            }
        }
        .font(.caption.weight(.semibold))
        let since = max(0, guided.now - guided.freeStart)
        GuidedBigNumber(text: Format.duration(since), color: guided.isPaused ? Theme.pause : Theme.accent,
                        spoken: Spoken.duration(since))
        GuidedDistanceRow()
        GuidedHeartRow(bpm: guided.heartRate, target: nil, rising: false)
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Image(systemName: "speedometer").foregroundStyle(Theme.pause).font(.caption).accessibilityHidden(true)
            Text(verbatim: guided.speedKmh.map { Format.number($0, digits: 1) } ?? "--")
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .accessibilityLabel(Text(verbatim: guided.speedKmh.map { Spoken.measurement($0, UnitSpeed.kilometersPerHour, digits: 1) } ?? "--"))
            Text(verbatim: "km/h").font(.caption2).foregroundStyle(Theme.secondary).fixedSize().accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
        Text(verbatim: s.freeRunHint).font(.caption2).foregroundStyle(Theme.secondary).fixedSize(horizontal: false, vertical: true)
        if !guided.isPaused && !guided.addableParts.isEmpty {
            GuidedAddPartButton()
        }
    }
}

/// GPS speed against the target pace of a straight-line run.
private struct GuidedPaceRow: View {
    let speedKmh: Double?
    let target: ClosedRange<Double>

    var body: some View {
        let status = GuidedGuide.pace(speedKmh, target: target)
        let s = L10n.fitness
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(verbatim: speedKmh.map { Format.number($0, digits: 1) } ?? "--")
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(status == .onPace ? Theme.accent : status == .noSignal ? Theme.text : Theme.warningFill)
                .accessibilityLabel(Text(verbatim: speedKmh.map { Spoken.measurement($0, UnitSpeed.kilometersPerHour, digits: 1) } ?? "--"))
            Text(verbatim: "km/h").font(.caption2).foregroundStyle(Theme.secondary).fixedSize()
                .accessibilityHidden(true)
            Spacer(minLength: 2)
            Text(verbatim: label(status, s)).font(.caption2.bold()).lineLimit(1).minimumScaleFactor(0.7)
                .foregroundStyle(status == .onPace ? Theme.accent : Theme.secondary)
        }
        .accessibilityElement(children: .combine)
        Text(verbatim: L10n.guided.target(GuidedFormat.pace(target))).font(.caption2).foregroundStyle(Theme.secondary)
    }

    private func label(_ status: PaceGuidance, _ s: FitnessStrings) -> String {
        switch status {
        case .noSignal: s.paceNoGPS
        case .tooSlow: s.paceSlow
        case .onPace: s.paceOK
        case .tooFast: s.paceFast
        }
    }
}

/// Pause, skip and end, under every running screen.
private struct GuidedControls: View {
    @Environment(GuidedWorkoutController.self) private var guided
    @State private var confirmEnd = false
    var showsSkip = true

    var body: some View {
        let s = guided.strings
        HStack(spacing: 6) {
            GuidedControlButton(symbol: guided.isPaused ? "play.fill" : "pause.fill",
                                title: guided.isPaused ? s.resume : s.pause, color: Theme.pause) {
                guided.togglePause()
            }
            if showsSkip {
                GuidedControlButton(symbol: "forward.end.fill", title: s.skip, color: Theme.secondary) {
                    guided.skip()
                }
            }
            GuidedControlButton(symbol: "xmark", title: s.end, color: Theme.heart) {
                confirmEnd = true
            }
        }
        .padding(.top, 6)
        .confirmationDialog(Text(verbatim: s.endQuestion), isPresented: $confirmEnd) {
            Button { guided.end(save: true) } label: { Text(verbatim: s.endAndSave) }
            Button(role: .destructive) { guided.end(save: false) } label: { Text(verbatim: s.discard) }
        }
    }
}

private struct GuidedControlButton: View {
    let symbol: String
    let title: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Image(systemName: symbol)
                    .font(.footnote)
                    .foregroundStyle(color)
                    .frame(width: 36, height: 36)
                    .background(color.opacity(0.2), in: Circle())
                    .accessibilityHidden(true)
                Text(verbatim: title).font(.system(size: 10)).lineLimit(1).minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: title))
    }
}

/// The match's effort question, for the guided workout.
struct GuidedEffortView: View {
    @Environment(GuidedWorkoutController.self) private var guided

    var body: some View {
        @Bindable var guided = guided
        EffortPicker(effort: $guided.effort, estimate: guided.effortEstimate, onSkip: { guided.saveEffort(nil) }, onSave: { guided.saveEffort($0) })
    }
}

/// What was done and that it goes to the phone, where it counts in the load.
struct GuidedSummaryView: View {
    @Environment(GuidedWorkoutController.self) private var guided

    var body: some View {
        let s = guided.strings
        let lowBattery = guided.savedOnLowBattery
        ScrollViewReader { proxy in
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                if !guided.unsent {
                    SavedHeader(title: Text(verbatim: lowBattery ? s.batterySaved : s.saved), lowBattery: lowBattery)
                }
                let summary = guided.result.map { SavedSummary.workout($0, run: guided.runSummary, own: guided.plan?.own) }
                // With a GPS track the distance is the big number, and the workout's own numbers move down.
                let showsDistance = if case .distance? = summary?.big { true } else { false }
                if let summary {
                    SavedFigures(summary: summary)
                }
                if let message = guided.errorMessage {
                    Text(verbatim: message).font(.caption2).foregroundStyle(Theme.heart)
                }
                if let plan = guided.plan {
                    Text(verbatim: GuidedFormat.title(plan)).font(.footnote).foregroundStyle(Theme.secondary)
                }
                if let run = guided.runSummary {
                    GuidedRunNumbers(run: run, freeMeters: guided.freeMeters, inSummary: showsDistance)
                        .id(Self.numbersID)
                }
                if showsDistance, let result = guided.result {
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text(verbatim: L10n.workouts.duration("\(result.minutes)"))
                            .font(.system(.title3, design: .rounded).bold())
                            .monospacedDigit()
                        if let effort = result.effort {
                            Text(verbatim: s.effortValue(effort)).font(.footnote.bold()).foregroundStyle(Theme.accent)
                        }
                    }
                    // Blocks say nothing about a run of the player's own.
                    if guided.plan?.own == nil {
                        Text(verbatim: s.blocksDone(result.completedWork, result.totalWork)).font(.caption2)
                    }
                }
                if guided.plan?.own != nil, !guided.unsent {
                    OwnRunSummaryExtras()
                }
                if let source = guided.heartRateSource {
                    let f = L10n.fitness
                    Label { Text(verbatim: source == .strap ? f.sourceStrap : f.sourceWatch) } icon: {
                        Image(systemName: source == .strap ? "heart.circle" : "applewatch")
                    }
                    .font(.caption2)
                    .foregroundStyle(Theme.secondary)
                }
                VStack(alignment: .leading, spacing: 2) {
                    // Skipped effort or a dead battery: the phone logs it but leaves it out of the load.
                    Label { Text(verbatim: guided.result?.countsInLoad == false ? s.notInLoad : s.countsInLoad) } icon: {
                        Image(systemName: "iphone")
                    }
                        .font(.caption2)
                    if !guided.unsent {
                        Text(verbatim: s.waitsForPhone).font(.caption2).foregroundStyle(Theme.secondary)
                    }
                }
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
                if guided.unsent {
                    GuidedUnsentButtons()
                } else {
                    Button {
                        guided.close()
                    } label: {
                        Text(verbatim: s.done).frame(maxWidth: .infinity)
                    }
                    .doubleTapPrimaryAction()
                    .padding(.top, 4)
                }
            }
        }
        .onAppear {
            if guided.demoShowsOptions { proxy.scrollTo(Self.numbersID, anchor: .bottom) }
        }
        }
    }

    private static let numbersID = "numbers"
}

/// Storage full: the finished workout could not be handed over.
private struct GuidedUnsentButtons: View {
    @Environment(GuidedWorkoutController.self) private var guided
    @State private var confirmDiscard = false

    var body: some View {
        let s = RecordingNoticeStrings.current
        Button { guided.retrySend() } label: { Text(verbatim: s.tryAgain).frame(maxWidth: .infinity) }
            .buttonStyle(.borderedProminent)
            .foregroundStyle(Theme.onAccent)
        Button(role: .destructive) { confirmDiscard = true } label: { Text(verbatim: s.discard) }
            .confirmationDialog(Text(verbatim: s.discard), isPresented: $confirmDiscard) {
                Button(role: .destructive) { guided.discardUnsent() } label: { Text(verbatim: s.discard) }
            }
    }
}

/// The numbers of a finished GPS run, as big numbers with an icon each: what the phone's run detail shows, for a look at the wrist.
private struct GuidedRunNumbers: View {
    let run: GuidedRunRecord
    let freeMeters: Double?
    /// Distance, time and pace are already at the top of the summary.
    let inSummary: Bool

    var body: some View {
        let s = L10n.guided
        VStack(alignment: .leading, spacing: 8) {
            if !inSummary, let meters = run.meters {
                NumberRow(symbol: "point.topleft.down.to.point.bottomright.curvepath", color: Theme.seriesB,
                          value: RunDistanceFormat.text(meters: meters), big: true)
            }
            if !inSummary {
                NumberRow(symbol: "timer", color: Theme.accent, value: Format.duration(run.seconds), spoken: Spoken.duration(run.seconds))
            }
            if inSummary, let speed = run.averageSpeedKmh {
                NumberRow(symbol: "speedometer", color: Theme.pause, value: "\(Format.number(speed, digits: 1)) km/h")
            } else if let pace = run.averagePaceSeconds, let speed = run.averageSpeedKmh {
                NumberRow(symbol: "speedometer", color: Theme.pause, value: "\(RunFormat.pace(secondsPerKilometer: pace)) /km",
                          detail: "\(Format.number(speed, digits: 1)) km/h")
            }
            if let average = run.averageHeartRate {
                NumberRow(symbol: "heart.fill", color: Theme.heart, value: "\(Int(average.rounded())) \(s.summaryAverage)",
                          detail: run.maxHeartRate.map { "\(Int($0.rounded())) \(s.summaryMaximum)" }, spoken: Spoken.bpm(average))
            }
            if let cadence = run.averageCadence {
                NumberRow(symbol: "shoeprints.fill", color: Theme.warningFill, value: "\(Int(cadence.rounded())) spm")
            }
            if let fastest = run.fastestKilometerSeconds {
                NumberRow(symbol: "bolt.fill", color: Theme.accent, value: "\(RunFormat.pace(secondsPerKilometer: fastest)) /km",
                          detail: s.summaryFastestKm)
            }
            if let counted = run.repsOnTarget {
                NumberRow(symbol: "target", color: Theme.accent, value: s.summaryOnTarget(counted.met, counted.judged))
            }
            if let free = freeMeters, free > 0 {
                NumberRow(symbol: "flag.checkered", color: Theme.secondary, value: s.summaryFreePart(RunDistanceFormat.text(meters: free)))
            }
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
    }

    private struct NumberRow: View {
        let symbol: String
        let color: Color
        let value: String
        var detail: String?
        var big = false
        var spoken: String?

        var body: some View {
            HStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(.footnote)
                    .foregroundStyle(color)
                    .frame(width: 28, height: 28)
                    .background(color.opacity(0.2), in: Circle())
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: value)
                        .font(.system(size: big ? 24 : 18, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .accessibilityLabel(Text(verbatim: spoken ?? value))
                    if let detail {
                        Text(verbatim: detail).font(.caption2).foregroundStyle(Theme.secondary).lineLimit(1).minimumScaleFactor(0.7)
                    }
                }
            }
            .accessibilityElement(children: .combine)
        }
    }
}

private struct GuidedBigNumber: View {
    let text: String
    let color: Color
    /// The value as VoiceOver says it, e.g. a clock as "1 minute, 20 seconds".
    var spoken: String?

    var body: some View {
        Text(verbatim: text)
            .font(.system(size: 44, weight: .bold, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(color)
            .minimumScaleFactor(0.6)
            .lineLimit(1)
            .accessibilityLabel(Text(verbatim: spoken ?? text))
    }
}
