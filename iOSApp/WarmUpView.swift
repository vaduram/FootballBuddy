import AppCore
import SwiftUI

struct WarmUpView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var beforeMatch = false
    @State private var level = 1
    @State private var painUpdate: PainSheet?

    var body: some View {
        NavigationStack {
            List {
                if let sore = model.painAssessments.first {
                    // Stopping does not count the warm-up; the pain form opens to log the new level.
                    PainRoutineGuard { painUpdate = .entry(model.painAssessments.count == 1 ? sore.region : nil) }
                }
                Section {
                    Picker("When", selection: $beforeMatch) {
                        Text("Training · \(FIFA11Plus.minutes(beforeMatch: false)) min").tag(false)
                        Text("Before a match · \(FIFA11Plus.minutes(beforeMatch: true)) min").tag(true)
                    }
                    .pickerStyle(.segmented)
                    if !beforeMatch {
                        Picker("Level for part 2", selection: $level) {
                            ForEach(1...3, id: \.self) { Text("Level \($0)").tag($0) }
                        }
                    }
                    MetricInfoButton(explanation: MetricGuide.warmUp, label: "Why FIFA 11+?")
                } footer: {
                    Text("FIFA 11+ cut injuries in amateur football in randomised trials. Twice a week for training; before a match only the running parts. The FIFA 11+ manual shows how to do each exercise.")
                }

                ForEach(FIFA11Plus.parts.filter { !beforeMatch || $0.id != 2 }) { part in
                    Section("Part \(part.id) · \(part.title) · \(part.minutes) min") {
                        ForEach(FIFA11Plus.exercises(beforeMatch: beforeMatch).filter { $0.part == part.id }) { exercise in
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
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        if !beforeMatch { model.recordWarmUp() }
                        dismiss()
                    }
                    .bold()
                }
            }
            .sheet(item: $painUpdate, onDismiss: { dismiss() }) { PainFlowSheet(start: $0) }
        }
    }
}
