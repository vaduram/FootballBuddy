import AppCore
import Observation
import SwiftUI
import UIKit

/// Morning HRV with a chest strap: settle for 30 s, then record beat-to-beat intervals for
/// 2 minutes lying down. AppCore's HRVRecording analyses the last 90 s and keeps lnRMSSD and the
/// mean heart rate. The watch's own SDNN samples are too noisy for it.
@MainActor
@Observable
final class HRVMeasurement {
    enum Phase: Equatable {
        case idle
        /// The strap connected: the measurement starts by itself unless the player cancels.
        case countdown(remaining: Int)
        case settling(remaining: Int)
        case recording(remaining: Int)
        case done(rmssd: Double, heartRate: Double, minutesLate: Int?)
        case failed(String)
    }

    static let settleSeconds = HRVRecording.settleSeconds
    static let recordSeconds = HRVRecording.recordSeconds

    var phase: Phase = .idle
    var status: StrapConnection.Status = .off
    var candidates: [StrapConnection.Candidate] = []
    var heartRate: Int?

    @ObservationIgnored private let strap = StrapConnection()
    @ObservationIgnored private var intervals: [Double] = []
    @ObservationIgnored private var timer: Task<Void, Never>?
    @ObservationIgnored private var begun = false
    @ObservationIgnored private var autoStart = HRVAutoStart(measuredToday: true)
    @ObservationIgnored private var countdown: Task<Void, Never>?
    /// When the player woke up, for the "measured later than usual" note.
    @ObservationIgnored var wokeAt: Date?

    /// No Bluetooth here: SwiftUI evaluates a `@State` initial value on every view init and
    /// throws the extra instances away, so the strap is started by `begin()` instead.
    init() {
        strap.onStatus = { [weak self] status in
            Task { @MainActor in
                self?.status = status
                self?.statusChanged()
            }
        }
        strap.onCandidates = { [weak self] list in Task { @MainActor in self?.candidates = list } }
        strap.onMeasurement = { [weak self] measurement, _ in
            Task { @MainActor in self?.receive(measurement) }
        }
    }

    /// Reconnects the saved strap or starts searching; once per measurement screen. With
    /// `measuredToday` false the measurement starts by itself once the strap connects.
    func begin(measuredToday: Bool) {
        guard !begun else { return }
        begun = true
        autoStart = HRVAutoStart(measuredToday: measuredToday)
        if strap.savedIdentifier != nil {
            strap.start()
        } else {
            strap.search()
        }
    }

    var isConnected: Bool {
        if case .connected = status { return true }
        return false
    }

    func search() { strap.search() }
    func connect(_ id: UUID) { strap.connect(id) }

    /// The strap is only needed while this screen is open; keep it from draining its battery.
    func end() {
        timer?.cancel()
        countdown?.cancel()
        strap.stop()
        begun = false
        UIApplication.shared.isIdleTimerDisabled = false
    }

    /// The demo `hrvauto` screen: a connected strap, a few seconds before the automatic start.
    func showDemoCountdown() {
        begun = true
        status = .connected("Polar H10")
        heartRate = 54
        phase = .countdown(remaining: 7)
    }

    private func statusChanged() {
        guard begun else { return }
        if isConnected {
            if phase == .idle, autoStart.strapConnected() { runCountdown() }
        } else if case .countdown = phase {
            countdown?.cancel()
            autoStart.strapLost()
            phase = .idle
        } else if isMeasuring {
            fail(String(localized: "The strap disconnected during the measurement. Put it on, wet it and try again."))
        }
    }

    private var isMeasuring: Bool {
        switch phase {
        case .settling, .recording: true
        default: false
        }
    }

    /// The app left the screen mid-measurement; the readings after that would not be a lying-down morning value.
    func interrupt() {
        guard isMeasuring else { return }
        fail(String(localized: "The measurement was interrupted because the app was in the background. Try again."))
    }

    private func fail(_ message: String) {
        timer?.cancel()
        UIApplication.shared.isIdleTimerDisabled = false
        phase = .failed(message)
    }

    /// Counts `seconds` by the clock, not by iterations. False when cancelled, or when the app was suspended
    /// (a locked screen) for longer than a tick, in which case the measurement has failed.
    private func run(_ seconds: Int, _ phase: (Int) -> Phase) async -> Bool {
        let clock = ContinuousClock()
        let end = clock.now + .seconds(seconds)
        while true {
            let left = Int(((end - clock.now) / .seconds(1)).rounded(.up))
            if left <= 0 { return true }
            self.phase = phase(left)
            let before = clock.now
            try? await Task.sleep(for: .seconds(1))
            if Task.isCancelled { return false }
            if clock.now - before > .seconds(3) {
                fail(String(localized: "The measurement was interrupted because the app was in the background. Try again."))
                return false
            }
        }
    }

    private func runCountdown() {
        countdown?.cancel()
        phase = .countdown(remaining: autoStart.remaining ?? HRVAutoStart.countdownSeconds)
        countdown = Task { [weak self] in
            while true {
                try? await Task.sleep(for: .seconds(1))
                guard let self, !Task.isCancelled, case .countdown = self.phase else { return }
                if self.autoStart.tick() {
                    self.start()
                    return
                }
                self.phase = .countdown(remaining: self.autoStart.remaining ?? 0)
            }
        }
    }

    func start() {
        countdown?.cancel()
        autoStart.cancel()
        intervals = []
        timer?.cancel()
        UIApplication.shared.isIdleTimerDisabled = true
        timer = Task { [weak self] in
            guard await self?.run(Self.settleSeconds, { .settling(remaining: $0) }) == true else { return }
            self?.intervals = []
            guard await self?.run(Self.recordSeconds, { .recording(remaining: $0) }) == true else { return }
            self?.finish()
        }
    }

    func cancel() {
        timer?.cancel()
        countdown?.cancel()
        autoStart.cancel()
        UIApplication.shared.isIdleTimerDisabled = false
        phase = .idle
    }

    private func receive(_ measurement: HeartRateMeasurement) {
        heartRate = measurement.bpm
        if case .recording = phase {
            intervals.append(contentsOf: measurement.rrIntervals)
        }
    }

    private func finish() {
        UIApplication.shared.isIdleTimerDisabled = false
        switch HRVRecording.analyse(intervals) {
        case .ok(let measurement):
            phase = .done(rmssd: measurement.rmssd, heartRate: measurement.heartRate,
                          minutesLate: HRVRecording.minutesLate(measuredAt: Date(), wokeAt: wokeAt))
        case .noIntervals:
            phase = .failed(String(localized: "The strap sent no beat-to-beat intervals. Some armbands send heart rate only."))
        case .noisy:
            phase = .failed(String(localized: "Too many irregular beats to measure. Lie still, wet the strap and try again."))
        }
    }
}

struct HRVMeasurementView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @State private var measurement = HRVMeasurement()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Measure right after waking, lying on your back, breathing normally. Same time and position every day makes the trend meaningful.")
                        .foregroundStyle(Theme.secondary)
                    MetricInfoButton(explanation: MetricGuide.hrv, label: "What is HRV and why measure it?")
                    strapSection
                    measureSection
                }
                .padding(20)
            }
            .background(Theme.background)
            .navigationTitle("Morning HRV")
            .navigationBarTitleDisplayMode(.inline)
            .task {
                if model.demoScreen == "hrvauto" {
                    measurement.showDemoCountdown()
                } else {
                    measurement.wokeAt = model.sleepNights.first { Calendar.current.isStoredDay($0.day, sameDayAs: Date()) }?.endedAt
                    measurement.begin(measuredToday: model.morningHRV.contains { Calendar.current.isStoredDay($0.day, sameDayAs: Date()) })
                }
            }
            .onDisappear { measurement.end() }
            .onChange(of: scenePhase) { _, new in
                if new == .background { measurement.interrupt() }
            }
            .sensoryFeedback(trigger: measurement.phase) { old, new -> SensoryFeedback? in
                switch (old, new) {
                case (.idle, .countdown): return .impact(weight: .medium)
                case (.countdown, .settling): return .start
                case (.recording, .done): return .success
                case (_, .failed): return .error
                default: return nil
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") {
                        measurement.cancel()
                        dismiss()
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var strapSection: some View {
        Card {
            switch measurement.status {
            case .connected(let name):
                Label(name, systemImage: "checkmark.circle.fill").foregroundStyle(Theme.accent)
                if let bpm = measurement.heartRate {
                    Text("\(bpm) bpm").font(.title2.bold()).monospacedDigit()
                }
            case .connecting(let name):
                ProgressView("Connecting to \(name)")
            case .bluetoothUnavailable:
                Text("Bluetooth is off or not allowed for Football Buddy.").foregroundStyle(Theme.heart)
            case .searching, .off:
                Text("Put the strap on and wet the electrodes.").font(.subheadline).foregroundStyle(Theme.secondary)
                ForEach(measurement.candidates) { candidate in
                    Button(candidate.name) { measurement.connect(candidate.id) }
                }
                Button("Search again") { measurement.search() }.font(.footnote)
            }
        }
    }

    @ViewBuilder
    private var measureSection: some View {
        switch measurement.phase {
        case .idle:
            ReasonButton(reason: measurement.isConnected ? nil : FeedbackStrings.current.needsStrap) {
                measurement.start()
            } label: {
                Text("Start 2.5 min measurement")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(measurement.isConnected ? Theme.accentFill : Theme.raised, in: RoundedRectangle(cornerRadius: Corner.button))
                    .foregroundStyle(measurement.isConnected ? Theme.onAccent : Theme.secondary)
            }
            .buttonStyle(.press)
        case .countdown(let remaining):
            Card {
                Text("Lie on your back and breathe normally").font(.headline)
                Text("The measurement starts by itself in \(remaining) s.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondary)
                    .monospacedDigit()
                ProgressView(value: Double(HRVAutoStart.countdownSeconds - remaining), total: Double(HRVAutoStart.countdownSeconds))
                    .tint(Theme.accent)
                HStack(spacing: 10) {
                    Button {
                        measurement.start()
                    } label: {
                        Text("Start now")
                            .font(.subheadline.weight(.bold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(Theme.accentFill, in: RoundedRectangle(cornerRadius: Corner.button))
                            .foregroundStyle(Theme.onAccent)
                    }
                    .buttonStyle(.press)
                    Button {
                        measurement.cancel()
                    } label: {
                        Text("Cancel")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(Theme.raised, in: RoundedRectangle(cornerRadius: Corner.button))
                            .foregroundStyle(Theme.text)
                    }
                    .buttonStyle(.press)
                }
            }
        case .settling(let remaining):
            progress(title: "Settle down", remaining: remaining, total: HRVMeasurement.settleSeconds)
        case .recording(let remaining):
            progress(title: "Recording, stay still", remaining: remaining, total: HRVMeasurement.recordSeconds)
        case .done(let rmssd, let heartRate, let minutesLate):
            Card {
                VStack(alignment: .leading, spacing: 12) {
                    Text("RMSSD").font(.footnote).foregroundStyle(Theme.secondary)
                    Text("\(Int(rmssd.rounded())) ms").scaledFont(size: 40, weight: .bold).monospacedDigit()
                        .accessibilityLabel(Text(verbatim: Spoken.measurement(rmssd, UnitDuration.milliseconds, digits: 0)))
                }
                .accessibilityElement(children: .combine)
                Text("Resting heart rate \(Int(heartRate.rounded())) bpm").font(.subheadline).monospacedDigit()
                    .accessibilityLabel(Text("Resting heart rate \(Spoken.bpm(heartRate))"))
                Text("Compare it with your own trend, not with other people.").font(.footnote).foregroundStyle(Theme.secondary)
                if let minutesLate {
                    Text(L10n.readiness(.current).lateMeasurement(minutesLate)).font(.footnote).foregroundStyle(Theme.secondary)
                }
                Button {
                    model.saveMorningHRV(lnRMSSD: log(rmssd), heartRate: heartRate)
                    model.doneNotice = DoneNotice(text: FeedbackStrings.current.saved)
                    dismiss()
                } label: {
                    Text("Save")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(Theme.accentFill, in: RoundedRectangle(cornerRadius: Corner.button))
                        .foregroundStyle(Theme.onAccent)
                }
                .buttonStyle(.press)
            }
        case .failed(let message):
            Card {
                Text(message).foregroundStyle(Theme.heart)
                Button("Try again") { measurement.start() }
            }
        }
    }

    private func progress(title: LocalizedStringKey, remaining: Int, total: Int) -> some View {
        Card {
            Text(title).font(.headline)
            ProgressView(value: Double(total - remaining), total: Double(total)).tint(Theme.accent)
            Text("\(remaining) s").font(.title3.bold()).monospacedDigit()
        }
    }
}
