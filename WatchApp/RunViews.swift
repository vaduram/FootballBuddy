import AppCore
import SwiftUI

/// "Run": the quick goals and My runs. Texts from AppCore (`MyRunStrings`, `MyRunFormat`), as on the phone.
struct RunMenuView: View {
    @Environment(GuidedWorkoutController.self) private var guided

    var body: some View {
        let s = MyRunStrings.current
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                Text(verbatim: s.run)
                    .font(.headline)
                    .foregroundStyle(Theme.accent)
                RunGoalTile(symbol: "infinity", title: s.openGoal, detail: nil) {
                    guided.goalKind = .open
                    guided.startQuick()
                }
                let v = guided.pickerValues
                RunGoalTile(symbol: "timer", title: s.time, detail: GuidedFormat.time(v.minutes * 60)) { guided.pickGoal(.time) }
                RunGoalTile(symbol: "point.topleft.down.to.point.bottomright.curvepath", title: s.distance,
                            detail: MyRunFormat.distance(v.meters)) { guided.pickGoal(.distance) }
                RunGoalTile(symbol: "flame", title: s.calories, detail: MyRunFormat.kcal(v.kcal)) { guided.pickGoal(.energy) }
                RunGoalTile(symbol: "speedometer", title: s.pacer,
                            detail: MyRunFormat.name(.pacer(meters: v.pacerMeters, seconds: v.pacerMinutes * 60))) {
                    guided.pickGoal(.pacer)
                }
                Text(verbatim: s.myRuns)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.secondary)
                    .padding(.top, 6)
                if guided.myRuns.runs.isEmpty {
                    Text(verbatim: s.noRuns)
                        .font(.caption2)
                        .foregroundStyle(Theme.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                ForEach(guided.myRuns.recent) { run in
                    RunGoalTile(symbol: "figure.run", title: MyRunFormat.name(run), detail: MyRunFormat.estimate(run)) {
                        guided.openRun(run)
                    }
                }
                Button("Cancel", role: .cancel) { guided.close() }
                    .padding(.top, 4)
            }
        }
    }
}

private struct RunGoalTile: View {
    let symbol: String
    let title: String
    let detail: String?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: symbol)
                    .font(.title3)
                    .foregroundStyle(Theme.accent)
                    .frame(width: 28)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 1) {
                    Text(verbatim: title).font(.headline).lineLimit(2).minimumScaleFactor(0.8)
                    if let detail {
                        Text(verbatim: detail).font(.caption2).foregroundStyle(Theme.secondary).lineLimit(1).minimumScaleFactor(0.8)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }
}

/// One goal, set with the Digital Crown, then Start.
struct RunGoalView: View {
    @Environment(GuidedWorkoutController.self) private var guided
    /// The pacer has two values: the crown turns the one tapped.
    @State private var pacerEditsTime = false
    @State private var crown = 0.0
    @FocusState private var focused: Bool

    private enum Field { case minutes, meters, kcal, pacerMeters, pacerMinutes }

    private var field: Field {
        switch guided.goalKind {
        case .open, .time: .minutes
        case .distance: .meters
        case .energy: .kcal
        case .pacer: pacerEditsTime ? .pacerMinutes : .pacerMeters
        }
    }

    private var bounds: (from: Int, through: Int, by: Int) {
        switch field {
        case .minutes, .pacerMinutes: (RunPickerValues.minuteRange.lowerBound, RunPickerValues.minuteRange.upperBound, 1)
        case .meters, .pacerMeters:
            (RunPickerValues.meterRange.lowerBound, RunPickerValues.meterRange.upperBound, RunPickerValues.meterStep)
        case .kcal: (RunPickerValues.kcalRange.lowerBound, RunPickerValues.kcalRange.upperBound, RunPickerValues.kcalStep)
        }
    }

    private var value: Int {
        switch field {
        case .minutes: guided.pickerValues.minutes
        case .meters: guided.pickerValues.meters
        case .kcal: guided.pickerValues.kcal
        case .pacerMeters: guided.pickerValues.pacerMeters
        case .pacerMinutes: guided.pickerValues.pacerMinutes
        }
    }

    private var steps: Double { Double(value) / Double(bounds.by) }

    private func set(_ new: Int) {
        let limits = bounds
        let clamped = min(limits.through, max(limits.from, new))
        switch field {
        case .minutes: guided.pickerValues.minutes = clamped
        case .meters: guided.pickerValues.meters = clamped
        case .kcal: guided.pickerValues.kcal = clamped
        case .pacerMeters: guided.pickerValues.pacerMeters = clamped
        case .pacerMinutes: guided.pickerValues.pacerMinutes = clamped
        }
    }

    var body: some View {
        let s = MyRunStrings.current
        let v = guided.pickerValues
        VStack(spacing: 4) {
            Text(verbatim: title(s)).font(.caption.weight(.semibold)).foregroundStyle(Theme.accent).lineLimit(1)
            if guided.goalKind == .pacer {
                HStack(spacing: 4) {
                    pacerValue(MyRunFormat.distance(v.pacerMeters), selected: !pacerEditsTime) { pacerEditsTime = false }
                        .accessibilityIdentifier("run.pacerDistance")
                    pacerValue(GuidedFormat.time(v.pacerMinutes * 60), selected: pacerEditsTime) { pacerEditsTime = true }
                        .accessibilityIdentifier("run.pacerTime")
                }
                Text(verbatim: RunFormat.pace(secondsPerKilometer: Double(v.pacerMinutes * 60) / Double(v.pacerMeters) * 1000) + " /km")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
            } else {
                Text(verbatim: shown)
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .frame(maxWidth: .infinity)
                    .accessibilityIdentifier("run.goalValue")
            }
            Text(verbatim: s.lastSetting).font(.caption2).foregroundStyle(Theme.secondary)
            Button {
                guided.startQuick()
            } label: {
                Text(verbatim: s.start).frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.accent)
            .foregroundStyle(Theme.onAccent)
            .doubleTapPrimaryAction()
            Button("Cancel", role: .cancel) { guided.openRunMenu() }
                .font(.footnote)
        }
        .focusable()
        .focused($focused)
        // In steps, not metres: one step of a hundred metres would take as much turning as a hundred minutes.
        .digitalCrownRotation($crown, from: Double(bounds.from) / Double(bounds.by), through: Double(bounds.through) / Double(bounds.by), by: 1,
                              sensitivity: .medium, isContinuous: false, isHapticFeedbackEnabled: true)
        .onAppear {
            crown = steps
            focused = true
        }
        .onChange(of: pacerEditsTime) { crown = steps }
        .onChange(of: crown) { set(Int(crown.rounded()) * bounds.by) }
        .accessibilityElement(children: .contain)
        .accessibilityAdjustableAction { direction in
            set(value + (direction == .increment ? bounds.by : -bounds.by))
            crown = steps
        }
    }

    private func title(_ s: MyRunStrings) -> String {
        switch guided.goalKind {
        case .open: s.openGoal
        case .time: s.time
        case .distance: s.distance
        case .energy: s.calories
        case .pacer: s.pacer
        }
    }

    private var shown: String {
        switch field {
        case .minutes: GuidedFormat.time(value * 60)
        case .meters: MyRunFormat.distance(value)
        case .kcal: MyRunFormat.kcal(value)
        case .pacerMeters, .pacerMinutes: ""
        }
    }

    private func pacerValue(_ text: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(verbatim: text)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity, minHeight: 40)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
                .overlay {
                    if selected { RoundedRectangle(cornerRadius: 12).stroke(Theme.accent, lineWidth: 2) }
                }
        }
        .buttonStyle(.plain)
    }
}

/// The player's own run while it goes: what is left of the step, then time, distance, pace, heart rate and calories.
struct OwnRunLiveContent: View {
    @Environment(GuidedWorkoutController.self) private var guided

    var body: some View {
        let s = MyRunStrings.current
        let run = guided.run
        if let plan = guided.plan {
            let block = guided.isFreePhase ? nil : run.current
            let step = block.map { plan.steps[$0.step] }
            HStack(alignment: .firstTextBaseline) {
                // In the title's place, so the numbers below stay where they are.
                if let banner = guided.runBanner {
                    Text(verbatim: banner)
                        .foregroundStyle(Theme.onAccent)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .padding(.horizontal, 8)
                        .background(Theme.accent, in: Capsule())
                } else {
                    Text(verbatim: header(plan, block: block, s: s))
                        .foregroundStyle(block?.kind == .rest ? Theme.pause : Theme.accent)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                Spacer(minLength: 4)
                if guided.isPaused {
                    Text(verbatim: guided.strings.paused).foregroundStyle(Theme.pause)
                }
            }
            .font(.caption.weight(.semibold))
            Text(verbatim: big(block))
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .foregroundStyle(guided.isPaused || block?.kind == .rest ? Theme.pause : Theme.accent)
            if let block, let fraction = RunProgress.fraction(block, elapsed: run.elapsed(at: guided.now), meters: run.blockMeters,
                                                              kcal: run.blockKcal) {
                ProgressView(value: fraction).tint(block.kind == .rest ? Theme.pause : Theme.accent)
            }
            if block?.kcal != nil, RunProgress.energyIsMissing(kcal: guided.energyKcal.map(Double.init), seconds: guided.totalSeconds) {
                Text(verbatim: s.noCalories)
                    .font(.caption2)
                    .foregroundStyle(Theme.warningFill)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let block, let step, let goal = block.meters, let seconds = step.pacerSeconds {
                let status = PacerStatus(goalMeters: goal, goalSeconds: seconds, meters: run.blockMeters,
                                         elapsed: run.elapsed(at: guided.now))
                Text(verbatim: MyRunFormat.pacer(status))
                    .font(.title3.bold())
                    .foregroundStyle(status.isOnPace || status.seconds > 0 ? Theme.accent : Theme.warningFill)
            }
            RunNumbersGrid()
            if let step, let target = step.paceKmh {
                let status = GuidedGuide.pace(guided.speedKmh, target: target)
                Text(verbatim: MyRunFormat.paceRange(target))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(status == .onPace ? Theme.accent : status == .noSignal ? Theme.secondary : Theme.warningFill)
            } else if let step, let target = step.heartRate {
                let status = GuidedGuide.heart(guided.heartRate, target: target)
                Text(verbatim: GuidedFormat.heartRate(target))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(status == .inRange ? Theme.accent : status == .noSignal ? Theme.secondary : Theme.warningFill)
            }
            if guided.isFreePhase {
                Text(verbatim: s.keepRunning)
                    .font(.caption2)
                    .foregroundStyle(Theme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else if let block {
                if plan.steps.count > 1 {
                    Text(verbatim: GuidedFormat.next(after: run.index, in: run.blocks, plan: plan))
                        .font(.caption2)
                        .foregroundStyle(Theme.secondary)
                        .lineLimit(2)
                    if block.seconds == nil, block.meters == nil, block.kcal == nil {
                        Button {
                            guided.complete()
                        } label: {
                            Text(verbatim: s.next).frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Theme.accent)
                        .foregroundStyle(Theme.onAccent)
                        .doubleTapPrimaryAction()
                    }
                }
            }
        }
    }

    private func header(_ plan: GuidedPlan, block: GuidedBlock?, s: MyRunStrings) -> String {
        guard let block else { return plan.own?.quickGoal != nil ? s.goalReached : s.runDone }
        if plan.steps.count == 1 { return GuidedFormat.title(plan) }
        let name = GuidedFormat.name(block, in: plan)
        return block.bouts > 1 ? "\(name) \(block.bout)/\(block.bouts)" : name
    }

    /// What is left of the step; for an open one, and after the goal, the run's own clock.
    private func big(_ block: GuidedBlock?) -> String {
        guard let block else { return Format.duration(guided.totalSeconds) }
        if let seconds = guided.run.remaining(at: guided.now) { return Format.duration(seconds) }
        if let meters = block.meters {
            let left = max(0, Double(meters) - guided.run.blockMeters)
            return left < 1000 ? "\(Int((left / 10).rounded(.up)) * 10) m" : RunDistanceFormat.text(meters: left)
        }
        if let kcal = block.kcal {
            return MyRunFormat.kcal(max(0, kcal - Int((guided.run.blockKcal ?? 0).rounded(.down))))
        }
        return Format.duration(guided.totalSeconds)
    }
}

/// Time, distance, pace now and on average, heart rate with its zone, calories.
private struct RunNumbersGrid: View {
    @Environment(GuidedWorkoutController.self) private var guided

    var body: some View {
        let s = MyRunStrings.current
        let average = RunProgress.averagePaceSeconds(meters: guided.runMeters, seconds: guided.totalSeconds)
        let now = guided.speedKmh.flatMap { RunFormat.paceSeconds(kmh: $0) }
        let zone = guided.heartRate.flatMap { guided.heartZones.bandIndex(for: $0) }
        Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 2) {
            GridRow {
                cell(Format.duration(guided.totalSeconds), s.time, spoken: Spoken.duration(guided.totalSeconds))
                cell(RunDistanceFormat.text(meters: guided.runMeters), s.distance)
            }
            GridRow {
                cell(now.map { RunFormat.pace(secondsPerKilometer: $0) } ?? "--", "/km " + s.nowShort)
                cell(guided.heartRate.map { "\(Int($0.rounded()))" } ?? "--", zone.map { "bpm · Z\($0 + 1)" } ?? "bpm",
                     color: Theme.heart, spoken: guided.heartRate.map { Spoken.bpm($0) })
            }
            GridRow {
                cell(average.map { RunFormat.pace(secondsPerKilometer: $0) } ?? "--", "/km " + s.avgShort)
                cell(guided.energyKcal.map { "\($0)" } ?? "--", "kcal")
            }
        }
    }

    private func cell(_ value: String, _ caption: String, color: Color = Theme.text, spoken: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: -2) {
            Text(verbatim: value)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .accessibilityLabel(Text(verbatim: spoken ?? value))
            Text(verbatim: caption).font(.system(size: 11)).foregroundStyle(Theme.secondary).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// Under the summary of an own run: calories, kilometre splits, save to My runs and run again.
struct OwnRunSummaryExtras: View {
    @Environment(GuidedWorkoutController.self) private var guided

    var body: some View {
        let s = MyRunStrings.current
        VStack(alignment: .leading, spacing: 6) {
            if let kcal = guided.energyKcal {
                Text(verbatim: MyRunFormat.kcal(kcal))
                    .font(.system(.title3, design: .rounded).bold())
                    .monospacedDigit()
                Text(verbatim: s.kcalNote)
                    .font(.caption2)
                    .foregroundStyle(Theme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if guided.runIsSaved {
                Label { Text(verbatim: s.savedToMyRuns) } icon: { Image(systemName: "checkmark") }
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.accent)
            } else {
                Button {
                    guided.saveRun()
                } label: {
                    Label { Text(verbatim: s.saveToMyRuns) } icon: { Image(systemName: "bookmark") }
                        .font(.footnote.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
            }
            Button {
                guided.runAgain()
            } label: {
                Label { Text(verbatim: s.runAgain) } icon: { Image(systemName: "arrow.counterclockwise") }
                    .font(.footnote.weight(.semibold))
                    .frame(maxWidth: .infinity)
            }
            if let splits = guided.runSummary?.splits {
                Text(verbatim: s.splits).font(.caption.weight(.semibold)).foregroundStyle(Theme.secondary).padding(.top, 4)
                ForEach(Array(splits.enumerated()), id: \.offset) { index, seconds in
                    HStack {
                        Text(verbatim: s.kilometer(index + 1))
                        Spacer()
                        Text(verbatim: Format.duration(seconds)).monospacedDigit()
                    }
                    .font(.footnote)
                }
            }
        }
    }
}
