import AppCore
import SwiftUI

/// What the sheet opens with: the planned training that has no recording, or now.
struct AddSessionPrefill: Identifiable {
    let id = UUID()
    var start: Date
    var minutes: Int
}

/// A session trained without the watch: kind, start, length and effort (decision C8). It counts in the weekly load.
struct AddSessionSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var kind = SessionKind.training
    @State private var start: Date
    @State private var minutes: Int
    @State private var effort = 5

    init(prefill: AddSessionPrefill) {
        _start = State(initialValue: prefill.start)
        _minutes = State(initialValue: min(ManualSession.minutes.upperBound, max(ManualSession.minutes.lowerBound, prefill.minutes)))
    }

    var body: some View {
        let s = L10n.srpe
        NavigationStack {
            Form {
                Picker(selection: $kind) {
                    ForEach(SessionKind.allCases, id: \.self) { Text(verbatim: $0.title).tag($0) }
                } label: {
                    Text(verbatim: s.addSessionTitle)
                }
                .pickerStyle(.segmented)
                DatePicker(selection: $start, in: ...Date(), displayedComponents: [.date, .hourAndMinute]) {
                    Text(verbatim: s.sessionStart)
                }
                Stepper(value: $minutes, in: ManualSession.minutes, step: 5) {
                    HStack {
                        Text(verbatim: s.sessionLength)
                        Spacer()
                        Text(verbatim: s.minutesValue(minutes)).foregroundStyle(Theme.secondary).monospacedDigit()
                    }
                }
                Picker(selection: $effort) {
                    ForEach(1...10, id: \.self) { value in
                        Text(verbatim: "\(value) · \(DetailsView.effortLabel(value))").tag(value)
                    }
                } label: {
                    Text(verbatim: s.sessionEffort)
                }
                .pickerStyle(.menu)
            }
            .navigationTitle(s.addSessionTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        model.addManualSession(kind: kind, start: start, minutes: minutes, effort: effort)
                        model.doneNotice = DoneNotice(text: FeedbackStrings.current.saved)
                        dismiss()
                    }
                    .bold()
                }
            }
        }
    }
}
