import AppCore
import SwiftUI

// "Mobility and yoga" in Add a training: sets by body area and whole sets, each with its exact length, today's
// verdict, every exercise with its dose, and Start on watch. Texts come from AppCore's MobilityStrings; the day rules
// and the pain gate are MobilityRules (docs/MOBILITY.md).

extension MobilitySetID {
    var symbol: String {
        switch self {
        case .preTraining: "figure.run"
        case .recovery: "figure.cooldown"
        case .morning: "sunrise"
        case .evening: "moon.stars"
        case .yoga: "figure.yoga"
        case .breathing: "wind"
        default: "figure.flexibility"
        }
    }
}

/// The section in Add a training: by body area, whole sets.
struct MobilitySection: View {
    var body: some View {
        let m = L10n.mobility
        Section {
            NavigationLink(value: Route.mobilityAreas) {
                MobilityEntryRow(title: m.byArea, detail: m.byAreaDetail, symbol: "figure.flexibility")
            }
            NavigationLink(value: Route.mobilitySets) {
                MobilityEntryRow(title: m.wholeSets, detail: m.wholeSetsDetail, symbol: "figure.mind.and.body")
            }
        } header: {
            SettingsHeader(m.sectionTitle, [m.sectionFooter])
        }
    }
}

private struct MobilityEntryRow: View {
    let title: String
    let detail: String
    let symbol: String

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: title)
                Text(verbatim: detail).font(.footnote).foregroundStyle(Theme.secondary)
            }
        } icon: {
            Image(systemName: symbol).foregroundStyle(Theme.activity(.stretching))
        }
    }
}

struct MobilityAreasView: View {
    @Environment(AppModel.self) private var model
    /// Without the body there is nothing to tap: the areas are a list.
    @State private var store = FigureStore.shared

    var body: some View {
        let m = L10n.mobility
        Group {
            if store.failed {
                MobilitySetList(ids: MobilitySetID.areaSets, planner: model.workoutPlanner, title: m.byArea, note: m.areasFooter)
            } else {
                MobilityBodyView(planner: model.workoutPlanner)
                    .toolbar {
                        ToolbarItem(placement: .primaryAction) { InfoTextButton(title: m.byArea, lines: [m.areasFooter]) }
                    }
            }
        }
        .navigationTitle(m.byArea)
    }
}

struct MobilityWholeSetsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let m = L10n.mobility
        MobilitySetList(ids: MobilitySetID.wholeSets, planner: model.workoutPlanner, title: m.wholeSets, note: m.wholeSetsFooter)
            .navigationTitle(m.wholeSets)
    }
}

private struct MobilitySetList: View {
    let ids: [MobilitySetID]
    let planner: WorkoutPlanner
    let title: String
    let note: String

    var body: some View {
        List {
            Section {
                ForEach(ids) { id in
                    NavigationLink(value: Route.mobilitySet(id)) {
                        MobilitySetRow(id: id, options: planner.mobilityOptions(id))
                    }
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) { InfoTextButton(title: title, lines: [note]) }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
    }
}

/// A set in a list: name, the minutes of every length ("4 / 10 min"), what it is for, and what fits today.
struct MobilitySetRow: View {
    let id: MobilitySetID
    let options: [MobilityOption]

    var body: some View {
        let m = L10n.mobility
        let allowed = options.filter(\.availability.isAllowed)
        VStack(alignment: .leading, spacing: 4) {
            TrailingRow(alignment: .firstTextBaseline) {
                Label(id.title(), systemImage: id.symbol).font(.headline)
            } trailing: {
                Text(verbatim: MobilityFormat.minutes(options.map(\.set)))
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
                    .monospacedDigit()
                    // "Short · 4 min, Long · 10 min" instead of "4 slash 10 min".
                    .accessibilityLabel(Text(verbatim: options.map {
                        MobilityFormat.picker($0.set.key, minutes: $0.set.plannedMinutes)
                    }.joined(separator: ", ")))
            }
            Text(verbatim: m.setPurpose(id)).font(.subheadline)
            if !allowed.isEmpty {
                let shortOnly = allowed.count < options.count && allowed.contains { $0.set.key.length == .short }
                Text(verbatim: shortOnly ? m.shortFitsToday : L10n.workouts.fitsToday)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.accent)
            } else if let first = options.first, let block = first.availability.block {
                MobilityBlockLines(block: block, nextDay: first.nextDay)
            }
            if let omitted = options.first.flatMap({ MobilityFormat.omitted($0.set) }) {
                Text(verbatim: omitted).font(.caption).foregroundStyle(Theme.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

/// Why not today and, unless the player's state is the reason, the nearest day it fits.
struct MobilityBlockLines: View {
    let block: MobilityBlock
    let nextDay: Date?

    var body: some View {
        Text(verbatim: MobilityFormat.block(block)).font(.footnote).foregroundStyle(Theme.heart)
        if !block.dependsOnState {
            Text(verbatim: WorkoutFormat.next(nextDay, today: Date(), calendar: .current))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.secondary)
        }
    }
}

/// One set: short or long, today's verdict, every exercise with its hold, sides and the total, why, safety, then
/// Start on watch or Done.
struct MobilitySetView: View {
    @Environment(AppModel.self) private var model
    let id: MobilitySetID
    var startLength: MobilityLength?
    @State private var length: MobilityLength?
    @State private var logging = false
    @State private var logged = false
    @State private var openingOnWatch = false
    @State private var launch: GuidedLaunchOutcome?

    var body: some View {
        let m = L10n.mobility, s = L10n.workouts
        let options = model.workoutPlanner.mobilityOptions(id)
        let open = model.allows(.longMobility)
        let advised = startLength ?? options.first(where: \.availability.isAllowed)?.set.key.length ?? id.lengths[0]
        let selected = length ?? (open ? advised : .short)
        let option = options.first { $0.set.key.length == selected } ?? options[0]
        let set = option.set
        let onWatch = model.mobilitySentToWatchToday(id)
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Picker(selection: Binding(get: { selected }, set: { length = $0 })) {
                    ForEach(options) { option in
                        Text(verbatim: MobilityFormat.picker(option.set.key, minutes: option.set.plannedMinutes)).tag(option.set.key.length)
                    }
                } label: {
                    Text(verbatim: id.title())
                }
                .pickerStyle(.segmented)
                if !open && selected != .short {
                    PlusLockedCard(feature: .longMobility)
                } else {
                    Card {
                        HStack {
                            Text(verbatim: m.setPurpose(id)).font(.title3.bold()).accessibilityAddTraits(.isHeader)
                            if set.isDynamicOnly {
                                Spacer()
                                InfoTextButton(title: id.title(), lines: [m.dynamicOnly])
                            }
                        }
                        Text(verbatim: s.duration("\(set.plannedMinutes)"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.accent)
                            .monospacedDigit()
                        if !set.equipment.isEmpty {
                            Text(verbatim: s.youNeed.labelled(set.equipment.map { m.equipment($0) }.joined(separator: ", ")))
                                .font(.footnote)
                                .foregroundStyle(Theme.secondary)
                        }
                    }
                    Card {
                        Text(verbatim: s.todaySection).font(.headline).accessibilityAddTraits(.isHeader)
                        if let block = option.availability.block {
                            MobilityBlockLines(block: block, nextDay: option.nextDay)
                        } else {
                            Label(s.fitsToday, systemImage: "checkmark.circle.fill")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.accent)
                        }
                        ForEach(option.availability.notes, id: \.self) { note in
                            Text(verbatim: MobilityFormat.note(note)).font(.footnote)
                        }
                        if let omitted = MobilityFormat.omitted(set) {
                            Text(verbatim: omitted).font(.footnote).foregroundStyle(Theme.secondary)
                        }
                    }
                    MobilityExercisesCard(set: set)
                    Card {
                        InfoTitle(s.whyItWorks, [m.setWhy(id), s.source(id.sources)])
                    }
                    Card {
                        Label(s.safety, systemImage: "exclamationmark.shield").font(.headline).accessibilityAddTraits(.isHeader)
                        Text(verbatim: m.cautionStop).font(.footnote)
                        ForEach(set.cautions, id: \.self) { caution in
                            Text(verbatim: m.caution(caution)).font(.footnote)
                        }
                        Text(verbatim: m.cautionProfessional).font(.footnote).foregroundStyle(Theme.secondary)
                    }
                    if option.availability.isAllowed && !logged {
                        StartOnWatchButton(sentToday: onWatch, opening: openingOnWatch, outcome: launch) {
                            openingOnWatch = true
                            Task {
                                launch = await model.sendMobilityToWatch(set.key)
                                openingOnWatch = false
                            }
                        }
                    }
                    if logged {
                        Label(s.logged, systemImage: "checkmark.circle.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.accent)
                    } else if option.availability.isAllowed {
                        if onWatch {
                            Text(verbatim: L10n.guided.doneAfterWatch).font(.footnote).foregroundStyle(Theme.secondary)
                        }
                        Button {
                            logging = true
                        } label: {
                            Text(verbatim: s.done)
                                .font(onWatch ? .subheadline.weight(.semibold) : .headline)
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.action(.secondary))
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background(Theme.background)
        .navigationTitle(id.title())
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $logging) {
            MobilityLogSheet(minutes: set.plannedMinutes, effort: set.targetEffort.upperBound, target: set.targetEffort) { minutes, effort in
                model.logMobility(set.key, minutes: minutes, effort: effort)
                logged = true
            }
        }
    }
}

/// Every exercise of the set in order with its dose, then how the total adds up.
private struct MobilityExercisesCard: View {
    let set: MobilitySet

    var body: some View {
        let m = L10n.mobility
        Card {
            TrailingRow(alignment: .firstTextBaseline) {
                Text(verbatim: m.exercisesTitle).font(.headline).accessibilityAddTraits(.isHeader)
            } trailing: {
                Text(verbatim: L10n.workouts.duration("\(set.plannedMinutes)"))
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
                    .monospacedDigit()
            }
            ForEach(Array(set.items.enumerated()), id: \.offset) { _, item in
                NavigationLink(value: Route.mobilityExercise(item.exercise)) {
                    HStack(spacing: 12) {
                        picture(item.exercise)
                            .frame(width: 52, height: 52)
                            .background(Theme.raised, in: RoundedRectangle(cornerRadius: Corner.chip, style: .continuous))
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: item.exercise.title())
                                .font(.subheadline.weight(.semibold))
                                .multilineTextAlignment(.leading)
                            Text(verbatim: MobilityFormat.dose(item))
                                .font(.subheadline)
                                .foregroundStyle(Theme.accent)
                                .monospacedDigit()
                                .multilineTextAlignment(.leading)
                        }
                        Spacer(minLength: 8)
                        Image(systemName: "chevron.right").font(.caption2.weight(.semibold)).foregroundStyle(Theme.secondary)
                            .accessibilityHidden(true)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.press)
            }
            Text(verbatim: MobilityFormat.breakdown(set)).font(.caption).foregroundStyle(Theme.secondary)
        }
    }

    @ViewBuilder private func picture(_ id: MobilityExerciseID) -> some View {
        if let animation = id.animation {
            ExerciseThumbnail(animation: animation.animation)
        } else if let area = id.exercise.areas.first {
            MobilityAreaPicture(area: area)
        } else {
            Image(systemName: "wind").font(.title3).foregroundStyle(Theme.accent)
        }
    }
}

/// One exercise: its drawing or the stretched part of the body, name, areas and kind, what it needs, how, the common
/// mistake and what to take care of.
struct MobilityExerciseView: View {
    let id: MobilityExerciseID

    var body: some View {
        let m = L10n.mobility
        let text = m.exercise(id)
        let exercise = id.exercise
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Card {
                    if let animation = id.animation {
                        ExerciseDrawing(id: animation, moving: true)
                    } else if let area = exercise.areas.first {
                        MobilityAreaPicture(area: area).frame(height: 190).frame(maxWidth: .infinity)
                    }
                    Text(verbatim: text.name).font(.title3.bold()).accessibilityAddTraits(.isHeader)
                    Text(verbatim: MobilityFormat.areasAndKind(exercise)).font(.subheadline).foregroundStyle(Theme.secondary)
                    if !exercise.equipment.isEmpty {
                        Text(verbatim: L10n.workouts.youNeed.labelled(exercise.equipment.map { m.equipment($0) }.joined(separator: ", ")))
                            .font(.footnote)
                            .foregroundStyle(Theme.secondary)
                    }
                }
                Card {
                    Text(verbatim: m.howTitle).font(.headline).accessibilityAddTraits(.isHeader)
                    Text(verbatim: text.how).font(.subheadline)
                }
                Card {
                    Text(verbatim: m.mistakeTitle).font(.headline).accessibilityAddTraits(.isHeader)
                    Text(verbatim: text.mistake).font(.subheadline)
                }
                Card {
                    Label(m.takeCareTitle, systemImage: "exclamationmark.shield").font(.headline).accessibilityAddTraits(.isHeader)
                    ForEach(exercise.cautions, id: \.self) { caution in
                        Text(verbatim: m.caution(caution)).font(.footnote)
                    }
                    Text(verbatim: m.cautionStop).font(.footnote)
                    Text(verbatim: m.cautionProfessional).font(.footnote).foregroundStyle(Theme.secondary)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background(Theme.background)
        .navigationTitle(text.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Minutes and effort for the load; preset to the set's length and effort 2 (breathing 1).
struct MobilityLogSheet: View {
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
                    Stepper(value: $minutes, in: 1...90) {
                        LabeledContent(s.minutesLabel, value: s.duration("\(minutes)"))
                    }
                    EffortPicker(effort: $effort)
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
            }
            .saveBar(s.save, save: { onSave(minutes, effort) }, finish: { dismiss() })
        }
        .presentationDetents([.medium])
        .presentationBackground(Theme.background)
    }
}
