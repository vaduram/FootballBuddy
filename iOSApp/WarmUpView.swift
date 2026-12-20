import AppCore
import SwiftUI

struct WarmUpView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var mode = WarmUpMode.training
    @State private var level = 1
    @State private var painUpdate: PainSheet?

    var body: some View {
        let p = L10n.planning()
        NavigationStack {
            List {
                if let sore = model.painAssessments.first {
                    // Stopping does not count the warm-up; the pain form opens to log the new level.
                    PainRoutineGuard { painUpdate = .entry(model.painAssessments.count == 1 ? sore.region : nil) }
                }
                Section {
                    Picker("When", selection: $mode) {
                        Text(p.warmUpModeTraining(FIFA11Plus.minutes(mode: .training))).tag(WarmUpMode.training)
                        Text(p.warmUpModeMatch(FIFA11Plus.minutes(mode: .beforeMatch))).tag(WarmUpMode.beforeMatch)
                        Text(p.warmUpModeSplit(FIFA11Plus.minutes(mode: .beforeTrainingSplit))).tag(WarmUpMode.beforeTrainingSplit)
                        Text(p.warmUpModeAfter(FIFA11Plus.minutes(mode: .afterTraining))).tag(WarmUpMode.afterTraining)
                    }
                    .pickerStyle(.menu)
                    if mode != .beforeMatch, mode != .beforeTrainingSplit {
                        Picker("Level for part 2", selection: $level) {
                            ForEach(1...3, id: \.self) { Text("Level \($0)").tag($0) }
                        }
                        if let next = model.suggestedWarmUpLevel, level < next {
                            Text(p.levelSuggestion(FIFA11Plus.sessionsPerLevel, next))
                                .font(.footnote)
                                .foregroundStyle(Theme.accent)
                        }
                    }
                    if mode == .afterTraining || mode == .beforeTrainingSplit {
                        Text(p.warmUpAfterNote).font(.footnote).foregroundStyle(Theme.secondary)
                        Text(p.postTrainingThisWeek(model.postTrainingWarmUpsThisWeek))
                            .font(.footnote)
                            .foregroundStyle(Theme.secondary)
                    }
                    if mode == .training {
                        if model.warmUpLowAdherence {
                            Text(p.lowAdherence).font(.footnote).foregroundStyle(Theme.secondary)
                        }
                        if let days = model.teamLedWarmUpDays {
                            Text(p.teamLedNoReminders(days)).font(.footnote).foregroundStyle(Theme.secondary)
                        }
                    }
                    MetricInfoButton(explanation: MetricGuide.warmUp, label: "Why FIFA 11+?")
                } footer: {
                    Text(p.warmUpFooter)
                }

                ForEach(FIFA11Plus.parts(mode: mode)) { part in
                    Section("Part \(part.id) · \(part.title) · \(part.minutes) min") {
                        ForEach(FIFA11Plus.exercises(mode: mode).filter { $0.part == part.id }) { exercise in
                            HStack(alignment: .firstTextBaseline, spacing: 10) {
                                Text("\(exercise.id)").font(.footnote.bold()).foregroundStyle(Theme.secondary).frame(width: 22)
                                Text(exercise.name(level: level))
                            }
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .readableWidth()
            .background(Theme.background)
            .navigationTitle("FIFA 11+ warm-up")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear { level = model.settings.warmUpLevel }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        model.setWarmUpLevel(level)
                        switch mode {
                        case .training: model.recordWarmUp()
                        case .afterTraining: model.recordPostTrainingWarmUp()
                        case .beforeTrainingSplit: model.recordSplitWarmUpBefore()
                        case .beforeMatch: break
                        }
                        dismiss()
                    }
                    .bold()
                }
            }
            .sheet(item: $painUpdate, onDismiss: { dismiss() }) { PainFlowSheet(start: $0) }
        }
    }
}
