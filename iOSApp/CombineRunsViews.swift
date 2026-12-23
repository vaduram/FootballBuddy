import AppCore
import SwiftUI

/// Builds one session out of two or three runs (WORKOUTS.md §5.8): the parts in the player's order, what may still be
/// added today, the length, and "Start on watch".
struct CombineRunsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var parts: [WorkoutID]
    @State private var openingOnWatch = false
    @State private var launch: GuidedLaunchOutcome?

    init(parts: [WorkoutID]) {
        _parts = State(initialValue: parts)
    }

    var body: some View {
        let g = L10n.guided
        let planner = model.combinePlanner
        let plan = planner.guidedPlan(parts, anchors: model.workoutAnchors)
        let blocked = planner.block(forParts: parts)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Card {
                        ForEach(Array(parts.enumerated()), id: \.element) { index, id in
                            partRow(index, id)
                        }
                        if let plan {
                            Label(g.aboutMinutes(plan.plannedMinutes), systemImage: "timer")
                                .font(.title3.bold())
                                .foregroundStyle(Theme.accent)
                        }
                        if parts.count > 1 {
                            Text(verbatim: g.partsRule).font(.footnote).foregroundStyle(Theme.secondary)
                        }
                    }
                    if let order = GuidedCombo.speedFirst(parts), planner.block(forParts: order) == nil {
                        Card {
                            Label(g.speedFirst, systemImage: "bolt.fill")
                                .font(.footnote)
                                .foregroundStyle(Theme.warningFill)
                            Button {
                                parts = order
                            } label: {
                                Label(g.swapOrder, systemImage: "arrow.up.arrow.down")
                                    .font(.subheadline.weight(.semibold))
                                    .frame(minHeight: 44)
                            }
                            .tint(Theme.accent)
                        }
                    }
                    if parts.count < GuidedCombo.maxParts {
                        addCard(planner)
                    }
                    if let blocked {
                        Card {
                            Text(verbatim: blocked.workout.title()).font(.subheadline.weight(.semibold))
                            Text(verbatim: WorkoutFormat.block(blocked.block)).font(.footnote).foregroundStyle(Theme.heart)
                        }
                    } else if parts.count > 1 {
                        StartOnWatchButton(sentToday: false, opening: openingOnWatch, outcome: launch) {
                            openingOnWatch = true
                            Task {
                                launch = await model.sendToWatch(parts: parts)
                                openingOnWatch = false
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .background(Theme.background)
            .navigationTitle(g.combineTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(g.done) { dismiss() }
                }
            }
        }
        .onChange(of: parts) { launch = nil }
    }

    private func partRow(_ index: Int, _ id: WorkoutID) -> some View {
        let g = L10n.guided
        return HStack(spacing: 10) {
            Text(verbatim: "\(index + 1)")
                .font(.headline)
                .foregroundStyle(Theme.onAccent)
                .frame(width: 30, height: 30)
                .background(Theme.accentFill, in: Circle())
                .accessibilityHidden(true)
            Text(verbatim: id.title()).font(.headline)
            Spacer(minLength: 4)
            if parts.count > 1 {
                iconButton("chevron.up", g.moveUp, disabled: index == 0) { parts.swapAt(index, index - 1) }
                iconButton("chevron.down", g.moveDown, disabled: index == parts.count - 1) { parts.swapAt(index, index + 1) }
                iconButton("xmark", g.removePart, disabled: false) { parts.remove(at: index) }
            }
        }
    }

    private func iconButton(_ symbol: String, _ label: String, disabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).frame(width: 32, height: 44)
        }
        .buttonStyle(.borderless)
        .tint(Theme.accent)
        .disabled(disabled)
        .accessibilityLabel(Text(verbatim: label))
    }

    private func addCard(_ planner: WorkoutPlanner) -> some View {
        let g = L10n.guided
        let options = planner.addableWorkouts(to: parts)
        return Card {
            Text(verbatim: g.addPart).font(.headline)
            if options.isEmpty {
                Text(verbatim: g.nothingToAdd).font(.footnote).foregroundStyle(Theme.secondary)
            }
            ForEach(options, id: \.self) { id in
                Button {
                    parts.append(id)
                } label: {
                    HStack {
                        Image(systemName: "plus.circle.fill").foregroundStyle(Theme.accent).accessibilityHidden(true)
                        Text(verbatim: id.title()).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.text)
                        Spacer()
                    }
                    .frame(minHeight: 44)
                }
                .buttonStyle(.press)
            }
        }
    }
}
