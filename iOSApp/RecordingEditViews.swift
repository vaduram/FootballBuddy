import AppCore
import Charts
import SwiftUI

/// The match line "On the pitch 0–32, 51–78 min" with the mark "Edited" and the way back to the watch's recording
/// (package D1). Shown for a match where a half holds more than one stretch or the recording was edited
/// (`RecordingEdit.showsStretches`).
struct StretchesCard: View {
    let id: UUID
    let record: SessionRecord
    @Environment(AppModel.self) private var model
    @State private var confirmRestore = false

    var body: some View {
        let strings = RecordingEditStrings.current
        let line = strings.pitchLine(RecordingEdit.pitchMinutesText(of: record))
        Card {
            TrailingRow {
                Text(verbatim: line).font(.headline)
            } trailing: {
                if record.isEdited {
                    Text(verbatim: strings.editedMark)
                        .font(.footnote.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Theme.raised, in: Capsule())
                        .foregroundStyle(Theme.secondary)
                }
            }
            .accessibilityElement(children: .combine)
            if record.isEdited {
                Text(verbatim: strings.editedNote).font(.footnote).foregroundStyle(Theme.secondary)
                Button(strings.restore) { confirmRestore = true }
                    .font(.subheadline.weight(.semibold))
                    .frame(minHeight: 44, alignment: .leading)
                    .accessibilityIdentifier("session.restoreRecording")
            }
            NavigationLink(value: Route.editRecording(id)) {
                Text(verbatim: strings.entryTitle).font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            }
        }
        .confirmationDialog(strings.restoreConfirm, isPresented: $confirmRestore, titleVisibility: .visible) {
            Button(strings.restore) {
                model.saveRecordingEdit(id, stretches: record.originalIntervals)
            }
            Button(strings.cancel, role: .cancel) {}
        }
    }
}

/// The row in the session summary that opens the edit screen.
struct EditRecordingLink: View {
    let id: UUID

    var body: some View {
        let strings = RecordingEditStrings.current
        NavigationLink(value: Route.editRecording(id)) {
            Card {
                TrailingRow {
                    Text(verbatim: strings.entryTitle).font(.headline)
                } trailing: {
                    Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(Theme.accent)
                        .accessibilityHidden(true)
                }
                Text(verbatim: strings.entryDetail).font(.footnote).foregroundStyle(Theme.secondary)
            }
        }
        .buttonStyle(.press)
    }
}

/// "Edit recording": one curve over time with the stretches drawn on it, the list of stretches per half with their start
/// and end as times of day, the buttons to add and remove time off the pitch, to go back to the watch's recording and to save.
/// Nothing is saved before "Save"; the readings and the marks are never changed.
struct RecordingEditView: View {
    let id: UUID
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var stretches: [ActiveInterval]?
    @State private var message: String?
    @State private var addingOff = false
    @State private var dismissedHints: Set<RecordingEditHints.Edge> = []

    var body: some View {
        Group {
            if let session = model.session(id) {
                content(record: session.record)
            } else {
                ContentUnavailableView("Session not found", systemImage: "exclamationmark.triangle")
            }
        }
        .background(Theme.background)
        .navigationTitle(RecordingEditStrings.current.screenTitle)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if stretches == nil { stretches = model.session(id)?.record.intervals }
        }
    }

    private func content(record: SessionRecord) -> some View {
        let strings = RecordingEditStrings.current
        let basis = RecordingEdit.Basis(record: record)
        let current = stretches ?? record.intervals
        let changed = current != record.intervals
        let hints = RecordingEditHints.trims(for: record, position: record.details.diary?.position ?? model.settings.position)
            .filter { !dismissedHints.contains($0.edge) && !alreadyApplied($0, in: current) }
        return ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                curveCard(record: record, stretches: current)
                ForEach(hints, id: \.edge) { hint in
                    hintCard(hint, record: record, basis: basis, current: current)
                }
                stretchesCard(record: record, basis: basis, current: current)
                if let message {
                    Text(verbatim: message)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.heart)
                        .accessibilityAddTraits(.isStaticText)
                }
                summaryCard(record: record, current: current, changed: changed)
                VStack(alignment: .leading, spacing: 8) {
                    Text(verbatim: strings.footKept)
                    Text(verbatim: strings.footHealth)
                    Text(verbatim: strings.footLoad)
                }
                .font(.footnote)
                .foregroundStyle(Theme.secondary)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 32)
        }
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                ReasonButton(Text(strings.save).bold(), reason: changed ? nil : FeedbackStrings.current.nothingChanged) { save(current) }
            }
        }
        .sheet(isPresented: $addingOff) {
            AddTimeOffSheet(record: record, basis: basis, stretches: current) { result in
                stretches = result
                message = nil
            }
        }
    }

    private func alreadyApplied(_ hint: RecordingEditHints.Trim, in current: [ActiveInterval]) -> Bool {
        switch hint.edge {
        case .start: (current.first?.start ?? 0) >= hint.time - 1
        case .end: (current.last?.end ?? 0) <= hint.time + 1
        }
    }

    private func save(_ current: [ActiveInterval]) {
        if let refusal = model.saveRecordingEdit(id, stretches: current) {
            message = RecordingEditStrings.current.text(for: refusal)
        } else {
            model.doneNotice = DoneNotice(text: FeedbackStrings.current.saved)
            dismiss()
        }
    }

    private func apply(_ step: () throws -> [ActiveInterval]) {
        do {
            stretches = try step()
            message = nil
        } catch let refusal as RecordingEdit.Refusal {
            message = RecordingEditStrings.current.text(for: refusal)
        } catch {
            message = nil
        }
    }

    // MARK: Cards

    private func curveCard(record: SessionRecord, stretches current: [ActiveInterval]) -> some View {
        let strings = RecordingEditStrings.current
        return Card {
            if let curve = RecordingEditHints.curve(of: record) {
                let isSpeed = curve.unit == .kmh
                Text(verbatim: isSpeed ? strings.curveSpeed : strings.curveHeart)
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Chart {
                    ForEach(Array(current.enumerated()), id: \.offset) { _, stretch in
                        RectangleMark(xStart: .value("From", record.startDate.addingTimeInterval(stretch.start)),
                                      xEnd: .value("To", record.startDate.addingTimeInterval(stretch.end)))
                            .foregroundStyle(Theme.accent.opacity(0.18))
                    }
                    ForEach(curveSeries(curve)) { point in
                        LineMark(x: .value("Time", record.startDate.addingTimeInterval(point.time)),
                                 y: .value("Value", point.value), series: .value("Part", point.part))
                            .foregroundStyle(isSpeed ? Theme.accent : Theme.heart)
                    }
                }
                .chartYScale(domain: isSpeed ? 0...max(10, (curve.points.map(\.value).max() ?? 10) * 1.1)
                             : HeartRateAnalyzer.chartDomain(curve.points.map(\.value)))
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                        AxisGridLine()
                        AxisValueLabel(format: .dateTime.hour().minute())
                    }
                }
                .frame(height: 160)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: isSpeed ? strings.curveSpeedLabel : strings.curveHeartLabel))
            }
        }
    }

    private struct CurvePoint: Identifiable {
        let time: Double
        let value: Double
        let part: Int
        var id: Double { time }
    }

    /// The curve as points with a part number that changes at every gap, so no line crosses half-time.
    private func curveSeries(_ curve: RecordingEditHints.Curve) -> [CurvePoint] {
        var part = 0
        var previous: Double?
        var out: [CurvePoint] = []
        for point in curve.points {
            if let previous, point.time - previous > 60 { part += 1 }
            previous = point.time
            out.append(CurvePoint(time: point.time, value: point.value, part: part))
        }
        return out
    }

    private func hintCard(_ hint: RecordingEditHints.Trim, record: SessionRecord, basis: RecordingEdit.Basis,
                          current: [ActiveInterval]) -> some View {
        let strings = RecordingEditStrings.current
        let time = record.startDate.addingTimeInterval(hint.time).formatted(date: .omitted, time: .shortened)
        return Card {
            Text(verbatim: hint.edge == .end ? strings.hintEnd(time) : strings.hintStart(time))
                .font(.subheadline)
            FittingStack(spacing: 8, stackedSpacing: 8) {
                Button(strings.hintApply) {
                    apply { try hint.edge == .end ? basis.trimEnd(current, to: hint.time) : basis.trimStart(current, to: hint.time) }
                }
                .buttonStyle(.action(.primary))
                Button(strings.hintDismiss) { dismissedHints.insert(hint.edge) }
                    .buttonStyle(.action(.secondary))
            }
        }
    }

    private func stretchesCard(record: SessionRecord, basis: RecordingEdit.Basis, current: [ActiveInterval]) -> some View {
        let strings = RecordingEditStrings.current
        let several = Set(current.map(\.period)).count > 1
        return Card {
            Text(verbatim: strings.stretchesHeader).font(.headline).accessibilityAddTraits(.isHeader)
            ForEach(Array(current.enumerated()), id: \.offset) { index, stretch in
                if index > 0, current[index - 1].period == stretch.period {
                    offRow(index: index, current: current, basis: basis)
                }
                VStack(alignment: .leading, spacing: 6) {
                    if several, index == 0 || current[index - 1].period != stretch.period {
                        Text(verbatim: strings.halfLabel(String(stretch.period + 1)))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.secondary)
                    }
                    FittingStack(spacing: 16, stackedSpacing: 4) {
                        timePicker(strings.fromLabel, record: record, seconds: stretch.start) { seconds in
                            apply { try basis.moveStart(of: index, in: current, to: seconds) }
                        }
                        timePicker(strings.toLabel, record: record, seconds: stretch.end) { seconds in
                            apply { try basis.moveEnd(of: index, in: current, to: seconds) }
                        }
                    }
                }
            }
            Button(strings.addOff) { addingOff = true }
                .font(.subheadline.weight(.semibold))
                .frame(minHeight: 44, alignment: .leading)
            Button(strings.restore) {
                stretches = basis.restore()
                message = nil
            }
            .font(.subheadline.weight(.semibold))
            .frame(minHeight: 44, alignment: .leading)
            .disabled(current == basis.watch)
        }
    }

    private func offRow(index: Int, current: [ActiveInterval], basis: RecordingEdit.Basis) -> some View {
        let strings = RecordingEditStrings.current
        let minutes = Int(((current[index].start - current[index - 1].end) / 60).rounded())
        return TrailingRow {
            Text(verbatim: strings.offLine(String(minutes))).font(.footnote).foregroundStyle(Theme.secondary)
        } trailing: {
            Button(strings.removeOff) {
                apply { try basis.removeTimeOff(after: index - 1, in: current) }
            }
            .font(.footnote.weight(.semibold))
            .frame(minHeight: 44)
        }
        .accessibilityElement(children: .combine)
    }

    /// A time of day on the session's own day. A change of less than half a minute is the picker rounding to its minute,
    /// not the player's choice.
    private func timePicker(_ title: String, record: SessionRecord, seconds: Double, onChange: @escaping (Double) -> Void)
        -> some View {
        let binding = Binding<Date>(
            get: { record.startDate.addingTimeInterval(seconds) },
            set: { picked in
                let new = picked.timeIntervalSince(record.startDate)
                if abs(new - seconds) >= 30 { onChange(new) }
            }
        )
        return DatePicker(title, selection: binding, displayedComponents: .hourAndMinute)
    }

    private func summaryCard(record: SessionRecord, current: [ActiveInterval], changed: Bool) -> some View {
        let strings = RecordingEditStrings.current
        let before = Int((record.activeSeconds / 60).rounded())
        let after = Int((current.reduce(0) { $0 + $1.duration } / 60).rounded())
        return Card {
            if changed {
                Text(verbatim: strings.beforeAfter(String(before), String(after))).font(.headline)
            } else {
                Text(verbatim: strings.unchanged).font(.subheadline).foregroundStyle(Theme.secondary)
            }
            if record.kind == .match, let diaryMinutes = record.details.diary?.minutesPlayed, diaryMinutes != after {
                Text(verbatim: strings.diaryNote(String(diaryMinutes))).font(.footnote).foregroundStyle(Theme.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// Asks for the two times of a time off the pitch and hands the new stretches back; a refusal stays in the sheet.
private struct AddTimeOffSheet: View {
    let record: SessionRecord
    let basis: RecordingEdit.Basis
    let stretches: [ActiveInterval]
    let onAdd: ([ActiveInterval]) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var from: Date
    @State private var to: Date
    @State private var message: String?

    init(record: SessionRecord, basis: RecordingEdit.Basis, stretches: [ActiveInterval],
         onAdd: @escaping ([ActiveInterval]) -> Void) {
        self.record = record
        self.basis = basis
        self.stretches = stretches
        self.onAdd = onAdd
        let longest = stretches.max { $0.duration < $1.duration } ?? ActiveInterval(period: 0, start: 0, end: 600)
        let start = longest.start + longest.duration * 0.4
        _from = State(initialValue: record.startDate.addingTimeInterval(start))
        _to = State(initialValue: record.startDate.addingTimeInterval(start + min(300, longest.duration * 0.2)))
    }

    var body: some View {
        let strings = RecordingEditStrings.current
        return NavigationStack {
            Form {
                DatePicker(strings.fromLabel, selection: $from, displayedComponents: .hourAndMinute)
                DatePicker(strings.toLabel, selection: $to, displayedComponents: .hourAndMinute)
                if let message {
                    Text(verbatim: message).foregroundStyle(Theme.heart)
                }
            }
            .navigationTitle(strings.addOffTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(strings.cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(strings.addOffAdd) { add() }.bold()
                }
            }
        }
        .presentationDetents([.medium])
        .presentationBackground(Theme.background)
    }

    private func add() {
        do {
            let result = try basis.addTimeOff(stretches, from: from.timeIntervalSince(record.startDate),
                                              to: to.timeIntervalSince(record.startDate))
            onAdd(result)
            dismiss()
        } catch let refusal as RecordingEdit.Refusal {
            message = RecordingEditStrings.current.text(for: refusal)
        } catch {
            message = nil
        }
    }
}

extension AppModel {
    /// The demo match for the D1 screenshots: its start trimmed and ten minutes off the pitch in the first half; with
    /// `standingAtTheEnd` its last minutes stand still, so the edit screen offers a trim.
    static func demoEditedMatch(_ record: SessionRecord, standingAtTheEnd: Bool) -> SessionRecord {
        var source = record
        if standingAtTheEnd, let anchor = source.locations.last(where: { $0.time < 5900 })?.coordinate {
            source.locations = source.locations.map { sample in
                var copy = sample
                if sample.time >= 5900 { copy.coordinate = anchor }
                return copy
            }
        }
        let basis = RecordingEdit.Basis(record: source)
        guard let trimmed = try? basis.trimStart(source.intervals, to: 420),
              let withOff = try? basis.addTimeOff(trimmed, from: 1500, to: 2100) else { return source }
        return RecordingEdit.applying(withOff, to: source)
    }
}
