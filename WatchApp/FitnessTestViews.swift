import AppCore
import SwiftUI

/// Text comes from AppCore's `FitnessStrings`, so the watch and the phone word the test the same.
struct FitnessTestRootView: View {
    @Environment(FitnessTestController.self) private var test

    var body: some View {
        switch test.screen {
        case .closed, .choose: FitnessChooseView()
        case .intro: FitnessIntroView()
        case .running:
            if test.kind == .submax { SubmaxRunView() } else { IFTRunView() }
        case .enterStage: IFTStageEntryView()
        case .finished: FitnessResultView()
        }
    }
}

private func kmh(_ value: Double) -> String { FitnessStrings.kmh(value) }

struct FitnessChooseView: View {
    @Environment(FitnessTestController.self) private var test

    var body: some View {
        let s = test.strings
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                Text(verbatim: s.title)
                    .font(.headline)
                    .foregroundStyle(Theme.accent)
                FitnessTile(title: s.submaxName, subtitle: s.submaxSubtitle, symbol: "figure.run") {
                    test.choose(.submax)
                }
                FitnessTile(title: s.iftName, subtitle: s.iftSubtitle, symbol: "arrow.left.and.right") {
                    test.choose(.ift3015)
                }
                Button("Cancel", role: .cancel) { test.close() }
                    .padding(.top, 4)
            }
        }
    }
}

struct FitnessIntroView: View {
    @Environment(FitnessTestController.self) private var test

    var body: some View {
        let s = test.strings
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                Text(verbatim: test.kind == .submax ? s.submaxName : s.iftName)
                    .font(.headline)
                    .foregroundStyle(Theme.accent)
                ForEach(Array((test.kind == .submax ? s.submaxSteps : s.iftSteps).enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(verbatim: "\(index + 1)").font(.caption2.bold()).foregroundStyle(Theme.accent)
                        Text(verbatim: step).font(.caption2)
                    }
                }
                if test.kind == .ift3015 {
                    Label { Text(verbatim: s.iftSafety) } icon: { Image(systemName: "exclamationmark.triangle.fill") }
                        .font(.caption2)
                        .foregroundStyle(Theme.warningFill)
                }
                Button {
                    test.start()
                } label: {
                    Text(verbatim: s.start).frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.accent)
                .foregroundStyle(Theme.onAccent)
                .padding(.top, 4)
                Button("Cancel", role: .cancel) { test.open() }
            }
        }
    }
}

struct SubmaxRunView: View {
    @Environment(FitnessTestController.self) private var test

    var body: some View {
        let s = test.strings
        let plan = test.plan
        ScrollView {
            VStack(alignment: .leading, spacing: 2) {
                if test.elapsed < 0 {
                    Text(verbatim: s.next(kmh(plan.speedsKmh[0]))).font(.caption.weight(.semibold)).foregroundStyle(Theme.accent)
                    BigNumber(text: "\(Int(ceil(-test.elapsed)))", color: Theme.accent)
                } else {
                    switch plan.phase(at: test.elapsed) {
                    case .stage(let index, _, let remaining):
                        HStack {
                            Text(verbatim: s.stageOf(index + 1, plan.speedsKmh.count)).foregroundStyle(Theme.accent)
                            Spacer()
                            Text(verbatim: s.target(kmh(plan.speedsKmh[index]))).foregroundStyle(Theme.secondary)
                        }
                        .font(.caption2.weight(.semibold))
                        BigNumber(text: Format.duration(remaining), color: Theme.accent)
                        PaceRow(speedKmh: test.speedKmh, guidance: test.guidance, strings: s)
                        HeartRow(bpm: test.heartRate, note: plan.isCapturing(at: test.elapsed) ? s.measuring : nil)
                    case .rest(let next, let remaining):
                        Text(verbatim: s.restStill).font(.caption.weight(.semibold)).foregroundStyle(Theme.pause)
                        BigNumber(text: Format.duration(remaining), color: Theme.pause)
                        Text(verbatim: s.next(kmh(plan.speedsKmh[min(next, plan.speedsKmh.count - 1)])))
                            .font(.footnote).foregroundStyle(Theme.secondary)
                        HeartRow(bpm: test.heartRate, note: nil)
                    case .recovery(let remaining):
                        Text(verbatim: s.recoveryStill).font(.caption.weight(.semibold)).foregroundStyle(Theme.pause)
                        BigNumber(text: Format.duration(remaining), color: Theme.pause)
                        HeartRow(bpm: test.heartRate, note: s.measuring)
                    case .done:
                        ProgressView()
                    }
                }
                StopButton(title: s.stop) { test.stop() }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 4)
        }
    }
}

struct IFTRunView: View {
    @Environment(FitnessTestController.self) private var test

    var body: some View {
        let s = test.strings
        ScrollView {
            VStack(alignment: .leading, spacing: 2) {
                if test.elapsed < 0 {
                    Text(verbatim: s.iftStage(1, kmh(IFT3015.speedKmh(stage: 1)))).font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                    BigNumber(text: "\(Int(ceil(-test.elapsed)))", color: Theme.accent)
                } else {
                    switch IFT3015.phase(at: test.elapsed) {
                    case .run(let stage, _, let remaining):
                        Text(verbatim: s.iftStage(stage, kmh(IFT3015.speedKmh(stage: stage))))
                            .font(.caption.weight(.semibold)).foregroundStyle(Theme.accent)
                        BigNumber(text: "\(Int(ceil(remaining)))", color: Theme.accent)
                        Text(verbatim: s.iftRun).font(.title3.bold())
                    case .recover(let next, let remaining):
                        Text(verbatim: s.iftStage(next, kmh(IFT3015.speedKmh(stage: next))))
                            .font(.caption.weight(.semibold)).foregroundStyle(Theme.secondary)
                        BigNumber(text: "\(Int(ceil(remaining)))", color: Theme.pause)
                        Text(verbatim: s.iftWalk).font(.title3.bold()).foregroundStyle(Theme.pause)
                    }
                }
                HeartRow(bpm: test.heartRate, note: nil)
                StopButton(title: s.stop) { test.stop() }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 4)
        }
    }
}

struct IFTStageEntryView: View {
    @Environment(FitnessTestController.self) private var test

    var body: some View {
        @Bindable var test = test
        let s = test.strings
        VStack(spacing: 6) {
            Text(verbatim: s.iftEnterStage).font(.footnote.weight(.semibold))
            Picker(selection: $test.enteredStage) {
                ForEach(0...IFT3015.maxStage, id: \.self) { stage in
                    Text(verbatim: stage == 0 ? "–" : s.iftStage(stage, kmh(IFT3015.speedKmh(stage: stage)))).tag(stage)
                }
            } label: {
                Text(verbatim: s.iftEnterStage)
            }
            .labelsHidden()
            .pickerStyle(.wheel)
            Button {
                test.saveEnteredStage()
            } label: {
                Text(verbatim: s.done).frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.accent)
            .foregroundStyle(Theme.onAccent)
        }
    }
}

struct FitnessResultView: View {
    @Environment(FitnessTestController.self) private var test

    var body: some View {
        let s = test.strings
        let bpm = L10n.insights.bpm
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                Text(verbatim: test.kind == .submax ? s.submaxName : s.iftName)
                    .font(.headline)
                    .foregroundStyle(Theme.accent)
                if let outcome = test.outcome {
                    if outcome.kind == .submax {
                        ForEach(Array(outcome.stages.enumerated()), id: \.offset) { _, stage in
                            VStack(alignment: .leading, spacing: 0) {
                                HStack {
                                    Text(verbatim: kmh(stage.targetKmh)).font(.footnote)
                                    Spacer()
                                    Text(verbatim: stage.heartRate.map { "\(Int($0.rounded())) \(bpm)" } ?? s.noHeartRate)
                                        .font(.footnote.bold())
                                        .foregroundStyle(stage.comparable ? Theme.text : Theme.secondary)
                                }
                                if !stage.onPace {
                                    Text(verbatim: s.offPace(stage.speedKmh.map { kmh($0) } ?? "--"))
                                        .font(.caption2).foregroundStyle(Theme.warningFill)
                                }
                            }
                        }
                        if let drop = outcome.recoveryDrop {
                            Text(verbatim: s.recoveryDrop(Int(drop.rounded()))).font(.caption2).foregroundStyle(Theme.secondary)
                        }
                        if !outcome.complete {
                            Text(verbatim: s.partial).font(.caption2).foregroundStyle(Theme.secondary)
                        }
                    } else if let vift = outcome.viftKmh {
                        BigNumber(text: s.vift(kmh(vift)), color: Theme.accent, size: 30)
                        Text(verbatim: s.viftNote).font(.caption2).foregroundStyle(Theme.secondary)
                    }
                }
                Text(verbatim: s.sentToPhone).font(.caption2).foregroundStyle(Theme.secondary)
                Button {
                    test.close()
                } label: {
                    Text(verbatim: s.done).frame(maxWidth: .infinity)
                }
                .padding(.top, 4)
            }
        }
    }
}

private struct FitnessTile: View {
    let title: String
    let subtitle: String
    let symbol: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: symbol)
                    .font(.title3)
                    .foregroundStyle(Theme.accent)
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: title).font(.headline)
                    Text(verbatim: subtitle).font(.caption2).foregroundStyle(Theme.secondary)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 64)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
        }
        .buttonStyle(.plain)
    }
}

private struct BigNumber: View {
    let text: String
    let color: Color
    var size: CGFloat = 44

    var body: some View {
        Text(verbatim: text)
            .font(.system(size: size, weight: .bold, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(color)
            .minimumScaleFactor(0.6)
            .lineLimit(1)
    }
}

private struct PaceRow: View {
    let speedKmh: Double?
    let guidance: PaceGuidance
    let strings: FitnessStrings

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(verbatim: speedKmh.map { Format.number($0, digits: 1) } ?? "--")
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .monospacedDigit()
            Text(verbatim: "km/h").font(.caption2).foregroundStyle(Theme.secondary)
            Spacer()
            Label { Text(verbatim: label) } icon: { Image(systemName: symbol) }
                .font(.caption.bold())
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .layoutPriority(1)
        }
    }

    private var label: String {
        switch guidance {
        case .noSignal: strings.paceNoGPS
        case .tooSlow: strings.paceSlow
        case .onPace: strings.paceOK
        case .tooFast: strings.paceFast
        }
    }

    private var symbol: String {
        switch guidance {
        case .noSignal: "location.slash"
        case .tooSlow: "arrow.up"
        case .onPace: "checkmark"
        case .tooFast: "arrow.down"
        }
    }

    private var color: Color {
        switch guidance {
        case .noSignal: Theme.secondary
        case .onPace: Theme.accent
        case .tooSlow, .tooFast: Theme.warningFill
        }
    }
}

private struct HeartRow: View {
    let bpm: Double?
    let note: String?

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "heart.fill").foregroundStyle(Theme.heart).font(.caption)
            Text(verbatim: bpm.map { "\(Int($0.rounded()))" } ?? "--")
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .monospacedDigit()
            if let note {
                Text(verbatim: note)
                    .font(.caption2.bold())
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Theme.heartFill, in: Capsule())
                    .foregroundStyle(Theme.onAccent)
            }
        }
    }
}

private struct StopButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(role: .destructive, action: action) {
            Text(verbatim: title).font(.footnote).frame(maxWidth: .infinity)
        }
        .padding(.top, 6)
    }
}
