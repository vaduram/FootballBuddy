import AppCore
import SwiftUI

/// Quick run goals and My runs. Texts from AppCore (`MyRunStrings`, `MyRunFormat`), as on the watch.
struct MyRunsView: View {
    @Environment(AppModel.self) private var model
    @State private var quick: QuickRunKind?
    @State private var plus: PlusFeature?
    @State private var renaming: MyRun?
    @State private var newName = ""
    @State private var outcomes: [UUID: GuidedLaunchOutcome] = [:]
    @State private var opening: UUID?

    var body: some View {
        let s = MyRunStrings.current
        let library = model.settings.myRuns
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                sectionLabel(s.quickGoals)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 10)], spacing: 10) {
                    ForEach(QuickRunKind.allCases) { kind in
                        Button {
                            if kind == .pacer { own { quick = kind } } else { quick = kind }
                        } label: {
                            Label { Text(verbatim: kind.title(s)) } icon: { Image(systemName: kind.symbol) }
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.action(.secondary))
                    }
                }

                sectionLabel(s.myRuns)
                if library.runs.allSatisfy({ model.isDeleting("myRun", $0.id) }) {
                    Card {
                        Text(verbatim: s.noRuns).font(.subheadline).foregroundStyle(Theme.secondary)
                    }
                }
                ForEach(library.recent.filter { !model.isDeleting("myRun", $0.id) }) { run in
                    runCard(run, s: s)
                }
                Button {
                    own { model.runEditor = RunEditorTarget(run: RunBuilderView.newRun, isNew: true) }
                } label: {
                    Label { Text(verbatim: s.newRun) } icon: { Image(systemName: "plus") }
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.action(.primary))
                .disabled(library.isFull)
                if library.isFull {
                    Text(verbatim: s.full(RunLimits.savedRuns)).font(.footnote).foregroundStyle(Theme.secondary)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 32)
        }
        .background(Theme.background)
        .navigationTitle(Text(verbatim: s.run))
        .plusSheet($plus)
        .sheet(item: $quick) { QuickRunSheet(kind: $0) }
        .sheet(item: Bindable(model).runEditor) { RunBuilderView(target: $0) }
        .alert(Text(verbatim: s.rename), isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } }),
               presenting: renaming) { run in
            TextField(s.name, text: $newName)
            Button(s.save) { model.renameRun(run.id, to: newName) }
            Button(s.cancel, role: .cancel) {}
        }
        .undoBar()
    }

    /// Making and changing own runs belongs to Plus; the ones already saved can always be run, renamed and deleted.
    private func own(_ action: () -> Void) {
        if model.allows(.ownRuns) { action() } else { plus = .ownRuns }
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(verbatim: text)
            .textCase(.uppercase)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Theme.secondary)
            .accessibilityAddTraits(.isHeader)
    }

    private func runCard(_ run: MyRun, s: MyRunStrings) -> some View {
        Card {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(verbatim: MyRunFormat.name(run)).font(.headline)
                    Text(verbatim: MyRunFormat.estimate(run)).font(.footnote).foregroundStyle(Theme.secondary)
                }
                Spacer(minLength: 8)
                Menu {
                    Button {
                        own { model.runEditor = RunEditorTarget(run: run, isNew: false) }
                    } label: {
                        Label(s.editRun, systemImage: "slider.horizontal.3")
                    }
                    Button {
                        newName = MyRunFormat.name(run)
                        renaming = run
                    } label: {
                        Label(s.rename, systemImage: "pencil")
                    }
                    Button {
                        own { model.duplicateRun(run) }
                    } label: {
                        Label(s.duplicate, systemImage: "plus.square.on.square")
                    }
                    .disabled(model.settings.myRuns.isFull)
                    Button(role: .destructive) {
                        model.deleteWithUndo(myRun: run.id)
                    } label: {
                        Label(s.delete, systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.title3)
                        .frame(width: 44, height: 44)
                        .accessibilityLabel(Text(verbatim: s.editRun))
                }
            }
            if run.quickGoal == nil {
                ForEach(Array(MyRunFormat.lines(run).enumerated()), id: \.offset) { _, line in
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(verbatim: line.title).font(.subheadline)
                            if !line.details.isEmpty {
                                Text(verbatim: line.details.joined(separator: " · ")).font(.caption).foregroundStyle(Theme.secondary)
                            }
                        }
                        Spacer(minLength: 8)
                        Text(verbatim: line.dose).font(.subheadline.weight(.semibold)).monospacedDigit().foregroundStyle(Theme.accent)
                    }
                }
            }
            StartOnWatchButton(sentToday: false, prominent: false, opening: opening == run.id, outcome: outcomes[run.id]) {
                opening = run.id
                Task {
                    outcomes[run.id] = await model.startOnWatch(run)
                    opening = nil
                }
            }
        }
    }
}

enum QuickRunKind: String, CaseIterable, Identifiable {
    case open, time, distance, energy, pacer

    var id: String { rawValue }

    func title(_ s: MyRunStrings) -> String {
        switch self {
        case .open: s.openGoal
        case .time: s.time
        case .distance: s.distance
        case .energy: s.calories
        case .pacer: s.pacer
        }
    }

    var symbol: String {
        switch self {
        case .open: "infinity"
        case .time: "timer"
        case .distance: "point.topleft.down.to.point.bottomright.curvepath"
        case .energy: "flame"
        case .pacer: "speedometer"
        }
    }
}

/// One quick goal: set the value, start it on the watch or keep it in My runs.
private struct QuickRunSheet: View {
    let kind: QuickRunKind
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var values = RunPickerValues.decode(UserDefaults.standard.data(forKey: QuickRunSheet.key))
    /// Kept while the sheet is open, so starting twice and saving keep one run.
    @State private var runID = UUID()
    @State private var outcome: GuidedLaunchOutcome?
    @State private var opening = false

    private static let key = "runPickerValues"

    private var run: MyRun {
        let goal: RunGoal = switch kind {
        case .open: .open
        case .time: .time(seconds: values.minutes * 60)
        case .distance: .distance(meters: values.meters)
        case .energy: .energy(kcal: values.kcal)
        case .pacer: .pacer(meters: values.pacerMeters, seconds: values.pacerMinutes * 60)
        }
        return MyRun.quick(goal, id: runID)
    }

    var body: some View {
        let s = MyRunStrings.current
        NavigationStack {
            Form {
                Section {
                    switch kind {
                    case .open:
                        Text(verbatim: s.openHint)
                    case .time:
                        stepper(s.time, GuidedFormat.time(values.minutes * 60), $values.minutes,
                                in: RunPickerValues.minuteRange, step: values.minutes < 60 ? 1 : 5)
                    case .distance:
                        stepper(s.distance, MyRunFormat.distance(values.meters), $values.meters,
                                in: RunPickerValues.meterRange, step: RunPickerValues.meterStep)
                    case .energy:
                        stepper(s.calories, MyRunFormat.kcal(values.kcal), $values.kcal,
                                in: RunPickerValues.kcalRange, step: RunPickerValues.kcalStep)
                    case .pacer:
                        stepper(s.distance, MyRunFormat.distance(values.pacerMeters), $values.pacerMeters,
                                in: RunPickerValues.meterRange, step: RunPickerValues.meterStep)
                        stepper(s.time, GuidedFormat.time(values.pacerMinutes * 60), $values.pacerMinutes,
                                in: RunPickerValues.minuteRange, step: 1)
                        Text(verbatim: RunFormat.pace(secondsPerKilometer: Double(values.pacerMinutes * 60)
                                                      / Double(values.pacerMeters) * 1000) + " /km")
                            .foregroundStyle(Theme.secondary)
                    }
                } footer: {
                    if kind == .energy { Text(verbatim: s.kcalNote) }
                    if kind == .pacer { Text(verbatim: s.pacerHint) }
                }
                Section {
                    StartOnWatchButton(sentToday: false, opening: opening, outcome: outcome) {
                        remember()
                        opening = true
                        Task {
                            outcome = await model.startOnWatch(run)
                            opening = false
                        }
                    }
                    if model.settings.myRuns.run(runID) != nil {
                        Label(s.savedToMyRuns, systemImage: "checkmark").foregroundStyle(Theme.accent)
                    } else if model.allows(.ownRuns) {
                        Button {
                            remember()
                            model.saveRun(run)
                        } label: {
                            Label(s.saveToMyRuns, systemImage: "bookmark")
                        }
                        .disabled(model.settings.myRuns.isFull)
                    }
                }
            }
            .navigationTitle(Text(verbatim: kind.title(s)))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(s.cancel) { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func remember() {
        if let data = values.encoded() { UserDefaults.standard.set(data, forKey: Self.key) }
    }

    private func stepper(_ label: String, _ shown: String, _ value: Binding<Int>, in range: ClosedRange<Int>, step: Int) -> some View {
        Stepper {
            LabeledContent(label, value: shown)
        } onIncrement: {
            value.wrappedValue = min(range.upperBound, value.wrappedValue + step)
        } onDecrement: {
            value.wrappedValue = max(range.lowerBound, value.wrappedValue - step)
        }
    }
}

/// The player's own run: warm-up, blocks repeated n times, cool-down, with the expected length on top.
struct RunBuilderView: View {
    let target: RunEditorTarget
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var warmUp: StepDraft?
    @State private var coolDown: StepDraft?
    @State private var blocks: [BlockDraft]
    @State private var expanded: Set<UUID>

    struct StepDraft: Identifiable {
        var id = UUID()
        var step: RunStep
    }

    struct BlockDraft: Identifiable {
        var id = UUID()
        var repeats: Int
        var steps: [StepDraft]
    }

    static var newRun: MyRun { MyRun(blocks: [RunBlock(steps: [RunStep(.work, .distance(1_000))])]) }

    init(target: RunEditorTarget) {
        self.target = target
        let run = target.run
        let drafts = run.blocks.map { BlockDraft(repeats: $0.repeats, steps: $0.steps.map { StepDraft(step: $0) }) }
        _name = State(initialValue: run.name ?? "")
        _warmUp = State(initialValue: run.warmUp.map { StepDraft(step: $0) })
        _coolDown = State(initialValue: run.coolDown.map { StepDraft(step: $0) })
        _blocks = State(initialValue: drafts)
        _expanded = State(initialValue: Set(drafts.first?.steps.prefix(1).map(\.id) ?? []))
    }

    private var draft: MyRun {
        MyRun(id: target.run.id, name: name, created: target.run.created, lastUsed: target.run.lastUsed,
              warmUp: warmUp?.step,
              blocks: blocks.map { RunBlock(repeats: $0.repeats, steps: $0.steps.map(\.step)) },
              coolDown: coolDown?.step)
    }

    var body: some View {
        let s = MyRunStrings.current
        let run = draft
        NavigationStack {
            Form {
                Section {
                    TextField(MyRunFormat.name(run), text: $name)
                        .accessibilityLabel(Text(verbatim: s.name))
                    LabeledContent(s.totalLabel, value: MyRunFormat.estimate(run))
                }
                optionalPart(s.warmUp, $warmUp, kind: .warmUp)
                ForEach(Array(blocks.enumerated()), id: \.element.id) { index, block in
                    blockSection(block, index: index)
                }
                Section {
                    Button {
                        let step = StepDraft(step: RunStep(.work, .distance(1_000)))
                        blocks.append(BlockDraft(repeats: 1, steps: [step]))
                        expanded.insert(step.id)
                    } label: {
                        Label(s.addBlock, systemImage: "plus.rectangle.on.rectangle")
                    }
                    .disabled(blocks.count >= RunLimits.blocks)
                }
                optionalPart(s.coolDown, $coolDown, kind: .coolDown)
                if hasEnergy(run) {
                    Section {} footer: { Text(verbatim: s.kcalNote) }
                }
            }
            .navigationTitle(Text(verbatim: target.isNew ? s.newRun : s.editRun))
            .navigationBarTitleDisplayMode(.inline)
            .undoBar()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(s.cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(s.save) {
                        if model.saveRun(run) { dismiss() }
                    }
                    .disabled(run.isEmpty || (model.settings.myRuns.isFull && model.settings.myRuns.run(run.id) == nil))
                }
            }
        }
        .interactiveDismissDisabled()
        // The draft the bar would restore goes with the editor.
        .onDisappear { model.finishPendingDelete() }
    }

    private func blockSection(_ block: BlockDraft, index: Int) -> some View {
        let s = MyRunStrings.current
        return Section {
            Stepper {
                Text(verbatim: s.repeats(block.repeats)).font(.headline)
            } onIncrement: {
                change(block.id) { $0.repeats = min(RunLimits.repeats.upperBound, $0.repeats + 1) }
            } onDecrement: {
                change(block.id) { $0.repeats = max(RunLimits.repeats.lowerBound, $0.repeats - 1) }
            }
            ForEach(block.steps) { item in
                disclosure(stepBinding(block.id, item.id), id: item.id, fixedKind: false)
            }
            Button {
                add(to: block.id)
            } label: {
                Label(s.addStep, systemImage: "plus")
            }
            .disabled(block.steps.count >= RunLimits.stepsPerBlock)
            if blocks.count > 1 {
                if index > 0 {
                    Button {
                        blocks.swapAt(index, index - 1)
                    } label: {
                        Label(s.moveUp, systemImage: "arrow.up")
                    }
                }
                Button(role: .destructive) {
                    remove(block)
                } label: {
                    Label(s.removeBlock, systemImage: "trash")
                }
            }
        }
    }

    private func hasEnergy(_ run: MyRun) -> Bool {
        run.expanded.contains { item in
            if case .energy = item.step.end { return true }
            return false
        }
    }

    private func optionalPart(_ title: String, _ part: Binding<StepDraft?>, kind: RunStepKind) -> some View {
        Section {
            Toggle(title, isOn: Binding(
                get: { part.wrappedValue != nil },
                set: { on in
                    let step = StepDraft(step: RunStep(kind, .time(kind == .warmUp ? 600 : 300)))
                    part.wrappedValue = on ? step : nil
                    if on { expanded.insert(step.id) }
                }))
            if let item = part.wrappedValue {
                disclosure(Binding(get: { part.wrappedValue ?? item }, set: { part.wrappedValue = $0 }), id: item.id, fixedKind: true)
            }
        }
    }

    private func disclosure(_ item: Binding<StepDraft>, id: UUID, fixedKind: Bool) -> some View {
        let step = item.wrappedValue.step
        var summary = MyRunFormat.end(step.end)
        if let target = MyRunFormat.target(step) { summary += " · " + target }
        if let seconds = step.pacerSeconds { summary += " · " + Format.duration(Double(seconds)) }
        return DisclosureGroup(isExpanded: Binding(
            get: { expanded.contains(id) },
            set: { if $0 { expanded.insert(id) } else { expanded.remove(id) } })) {
            RunStepEditor(step: item.step, fixedKind: fixedKind)
            if !fixedKind { stepActions(id) }
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: MyRunFormat.kind(step.kind)).font(.subheadline.weight(.semibold))
                    .foregroundStyle(step.kind == .recovery ? Theme.secondary : Theme.accent)
                Text(verbatim: summary).font(.subheadline)
            }
        }
    }

    @ViewBuilder
    private func stepActions(_ id: UUID) -> some View {
        let s = MyRunStrings.current
        if let block = blocks.first(where: { $0.steps.contains { $0.id == id } }),
           let index = block.steps.firstIndex(where: { $0.id == id }) {
            Menu {
                if index > 0 {
                    Button {
                        change(block.id) { $0.steps.swapAt(index, index - 1) }
                    } label: {
                        Label(s.moveUp, systemImage: "arrow.up")
                    }
                }
                if index < block.steps.count - 1 {
                    Button {
                        change(block.id) { $0.steps.swapAt(index, index + 1) }
                    } label: {
                        Label(s.moveDown, systemImage: "arrow.down")
                    }
                }
                if block.steps.count < RunLimits.stepsPerBlock {
                    Button {
                        change(block.id) { $0.steps.insert(StepDraft(step: $0.steps[index].step), at: index + 1) }
                    } label: {
                        Label(s.duplicateStep, systemImage: "plus.square.on.square")
                    }
                }
                if block.steps.count > 1 {
                    Button(role: .destructive) {
                        remove(step: index, of: block.id)
                    } label: {
                        Label(s.removeStep, systemImage: "trash")
                    }
                }
            } label: {
                // The whole row opens the menu, not only its small icon.
                Label(s.editRun, systemImage: "ellipsis.circle").labelStyle(.iconOnly)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
            }
        }
    }

    /// The draft changes at once; "Undo" puts the part back without touching what was edited since.
    private func remove(_ block: BlockDraft) {
        guard let index = blocks.firstIndex(where: { $0.id == block.id }) else { return }
        blocks.remove(at: index)
        let parts = $blocks
        model.delete(.init(message: UndoStrings.current.blockRemoved, undo: {
            Reinsert.element(block, at: index, in: &parts.wrappedValue)
        }), key: "runBlock:\(block.id)")
    }

    private func remove(step index: Int, of block: UUID) {
        guard let found = blocks.first(where: { $0.id == block }), found.steps.indices.contains(index) else { return }
        let step = found.steps[index]
        change(block) { _ = $0.steps.remove(at: index) }
        let parts = $blocks
        model.delete(.init(message: UndoStrings.current.stepRemoved, undo: {
            guard let at = parts.wrappedValue.firstIndex(where: { $0.id == block }) else { return }
            Reinsert.element(step, at: index, in: &parts.wrappedValue[at].steps)
        }), key: "runStep:\(step.id)")
    }

    private func change(_ block: UUID, _ edit: (inout BlockDraft) -> Void) {
        guard let index = blocks.firstIndex(where: { $0.id == block }) else { return }
        edit(&blocks[index])
    }

    /// The step's place by id: an index would go stale when a step or block is removed.
    private func stepBinding(_ block: UUID, _ id: UUID) -> Binding<StepDraft> {
        Binding(
            get: {
                blocks.first { $0.id == block }?.steps.first { $0.id == id }
                    ?? StepDraft(id: id, step: RunStep(.work, .open))
            },
            set: { new in
                change(block) { draft in
                    if let index = draft.steps.firstIndex(where: { $0.id == id }) { draft.steps[index] = new }
                }
            })
    }

    private func add(to block: UUID) {
        guard let last = blocks.first(where: { $0.id == block })?.steps.last?.step else { return }
        // After a work step comes a recovery, as intervals are built.
        let step = StepDraft(step: last.kind == .work ? RunStep(.recovery, .time(90)) : RunStep(.work, .distance(400)))
        change(block) { $0.steps.append(step) }
        expanded.insert(step.id)
    }
}

/// How one step ends and what it aims at.
private struct RunStepEditor: View {
    @Binding var step: RunStep
    let fixedKind: Bool

    private enum EndKind: Hashable { case open, time, distance, energy }
    private enum TargetKind: Hashable { case none, pace, heart, pacer }

    private var endKind: EndKind {
        switch step.end {
        case .open: .open
        case .time: .time
        case .distance: .distance
        case .energy: .energy
        }
    }

    private var targetKind: TargetKind {
        if step.pacerSeconds != nil { return .pacer }
        if step.paceKmh != nil { return .pace }
        return step.heartRate == nil ? .none : .heart
    }

    var body: some View {
        let s = MyRunStrings.current
        if !fixedKind {
            Picker(s.stepType, selection: $step.kind) {
                Text(verbatim: s.work).tag(RunStepKind.work)
                Text(verbatim: s.recovery).tag(RunStepKind.recovery)
            }
        }
        Picker(s.endsBy, selection: Binding(get: { endKind }, set: { setEnd($0) })) {
            Text(verbatim: s.time).tag(EndKind.time)
            Text(verbatim: s.distance).tag(EndKind.distance)
            Text(verbatim: s.calories).tag(EndKind.energy)
            Text(verbatim: s.endTap).tag(EndKind.open)
        }
        switch step.end {
        case .open:
            EmptyView()
        case .time(let seconds):
            stepper(GuidedFormat.time(seconds)) { up in
                let size = Self.rung(seconds, up: up, [(60, 10), (300, 15), (1200, 60)], above: 300)
                step.end = RunEnd.time(seconds + (up ? size : -size)).clamped
            }
        case .distance(let meters):
            stepper(MyRunFormat.distance(meters)) { up in
                let size = Self.rung(meters, up: up, [(1000, 50), (3000, 100), (10_000, 500)], above: 1000)
                step.end = RunEnd.distance(meters + (up ? size : -size)).clamped
            }
        case .energy(let kcal):
            stepper(MyRunFormat.kcal(kcal)) { up in
                step.end = RunEnd.energy(kcal + (up ? 10 : -10)).clamped
            }
        }
        Picker(s.target, selection: Binding(get: { targetKind }, set: { setTarget($0) })) {
            Text(verbatim: s.noTarget).tag(TargetKind.none)
            Text(verbatim: s.paceTarget).tag(TargetKind.pace)
            Text(verbatim: s.heartTarget).tag(TargetKind.heart)
            if endKind == .distance { Text(verbatim: s.inTime).tag(TargetKind.pacer) }
        }
        if let range = step.paceKmh {
            // Kept in km/h, set in minutes per kilometre, 5 s a tap.
            let fast = Int((3600 / range.upperBound).rounded()), slow = Int((3600 / range.lowerBound).rounded())
            stepper(s.fastest + " " + RunFormat.pace(secondsPerKilometer: Double(fast)) + " /km") { up in
                setPace(fast: fast + (up ? 5 : -5), slow: max(slow, fast + (up ? 5 : -5)))
            }
            stepper(s.slowest + " " + RunFormat.pace(secondsPerKilometer: Double(slow)) + " /km") { up in
                setPace(fast: min(fast, slow + (up ? 5 : -5)), slow: slow + (up ? 5 : -5))
            }
        }
        if let range = step.heartRate {
            stepper(s.from + " \(range.lowerBound) bpm") { up in
                let low = min(RunLimits.heartRate.upperBound, max(RunLimits.heartRate.lowerBound, range.lowerBound + (up ? 5 : -5)))
                step.heartRate = low...max(low, range.upperBound)
            }
            stepper(s.to + " \(range.upperBound) bpm") { up in
                let high = min(RunLimits.heartRate.upperBound, max(RunLimits.heartRate.lowerBound, range.upperBound + (up ? 5 : -5)))
                step.heartRate = min(range.lowerBound, high)...high
            }
        }
        if let seconds = step.pacerSeconds {
            stepper(s.inTime + " " + Format.duration(Double(seconds))) { up in
                let size = Self.rung(seconds, up: up, [(600, 10)], above: 60)
                step.pacerSeconds = min(RunLimits.seconds.upperBound, max(RunLimits.seconds.lowerBound, seconds + (up ? size : -size)))
            }
        }
    }

    /// The size of one tap: finer for small values, the same size up to a border and back down from it.
    private static func rung(_ value: Int, up: Bool, _ rungs: [(below: Int, size: Int)], above: Int) -> Int {
        for rung in rungs where value < rung.below || (!up && value == rung.below) { return rung.size }
        return above
    }

    private func stepper(_ text: String, change: @escaping (Bool) -> Void) -> some View {
        Stepper {
            Text(verbatim: text).monospacedDigit()
        } onIncrement: {
            change(true)
        } onDecrement: {
            change(false)
        }
    }

    private func setEnd(_ kind: EndKind) {
        guard kind != endKind else { return }
        switch kind {
        case .open: step.end = .open
        case .time: step.end = .time(120)
        case .distance: step.end = .distance(1_000)
        case .energy: step.end = .energy(100)
        }
        if kind != .distance { step.pacerSeconds = nil }
    }

    private func setTarget(_ kind: TargetKind) {
        guard kind != targetKind else { return }
        step.paceKmh = nil
        step.heartRate = nil
        step.pacerSeconds = nil
        switch kind {
        case .none: break
        // Starting values of the editor only (design choice): 5:00-5:30 /km, 130-150 bpm, 6:00 per km.
        case .pace: setPace(fast: 300, slow: 330)
        case .heart: step.heartRate = 130...150
        case .pacer:
            if case .distance(let meters) = step.end { step.pacerSeconds = max(10, meters * 36 / 100) }
        }
    }

    private func setPace(fast: Int, slow: Int) {
        func kmh(_ seconds: Int) -> Double {
            min(RunLimits.paceKmh.upperBound, max(RunLimits.paceKmh.lowerBound, 3600 / Double(max(1, seconds))))
        }
        let low = kmh(slow)
        step.paceKmh = low...max(low, kmh(fast))
    }
}

/// On a finished own run: save it, run it again on the watch, and its kilometre splits.
struct OwnRunCard: View {
    let run: MyRun
    let splits: [Double]
    @Environment(AppModel.self) private var model
    @State private var outcome: GuidedLaunchOutcome?
    @State private var opening = false

    var body: some View {
        let s = MyRunStrings.current
        let saved = model.settings.myRuns.run(run.id)
        Card {
            Text(verbatim: MyRunFormat.name(saved ?? run)).font(.headline)
            if saved != nil {
                Label(s.savedToMyRuns, systemImage: "checkmark")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.accent)
            } else if model.allows(.ownRuns) {
                Button {
                    model.saveRun(run)
                } label: {
                    Label(s.saveToMyRuns, systemImage: "bookmark")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.action(.secondary))
                .disabled(model.settings.myRuns.isFull)
            }
            StartOnWatchButton(sentToday: false, opening: opening, outcome: outcome) {
                opening = true
                Task {
                    outcome = await model.startOnWatch(saved ?? run)
                    opening = false
                }
            }
        }
        if !splits.isEmpty {
            Card {
                Text(verbatim: s.splits).font(.headline)
                ForEach(Array(splits.enumerated()), id: \.offset) { index, seconds in
                    LabeledContent(s.kilometer(index + 1), value: Format.duration(seconds))
                        .monospacedDigit()
                }
            }
        }
    }
}
