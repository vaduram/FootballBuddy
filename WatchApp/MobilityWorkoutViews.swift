import AppCore
import SwiftUI

/// A block of a mobility set on the watch (MOBILITY_YOGA.md §5.2): the exercise and its side, the time left on a ring,
/// the count of a repetition block, the phase of breathing or contract–relax. A 5-s rest names the other side, a
/// 15-s rest the next exercise. Every block is timed; Done ends a hold early. The haptics are the guided workouts' own.
struct MobilityLiveContent: View {
    @Environment(GuidedWorkoutController.self) private var guided
    let block: GuidedBlock

    var body: some View {
        if let plan = guided.plan {
            let run = guided.run
            let remaining = run.remaining(at: guided.now) ?? 0
            let progress = block.seconds.map { $0 > 0 ? remaining / Double($0) : 0 } ?? 0
            if block.kind == .work {
                MobilityHeader(text: MobilityFormat.counter(block) ?? GuidedFormat.title(plan), color: Theme.accent)
                Text(verbatim: GuidedFormat.name(block, in: plan))
                    .font(.footnote.weight(.semibold))
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                HStack(spacing: 10) {
                    MobilityRing(text: Format.duration(remaining), progress: progress,
                                 color: guided.isPaused ? Theme.pause : Theme.accent, spoken: Spoken.duration(remaining))
                    VStack(alignment: .leading, spacing: 2) {
                        if let phase = MobilityFormat.phase(block, in: plan, elapsed: run.elapsed(at: guided.now)) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: MobilityFormat.phaseName(phase.0))
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(Theme.accent)
                                    .lineLimit(2)
                                    .minimumScaleFactor(0.7)
                                Text(verbatim: "\(phase.1)")
                                    .font(.title3.weight(.bold))
                                    .monospacedDigit()
                            }
                            .accessibilityElement(children: .combine)
                        }
                        if let dose = MobilityFormat.liveDose(block, in: plan) {
                            Text(verbatim: dose).font(.caption2).foregroundStyle(Theme.secondary).lineLimit(2)
                        }
                        if let bpm = guided.heartRate {
                            Label { Text(verbatim: "\(Int(bpm.rounded()))") } icon: { Image(systemName: "heart.fill").foregroundStyle(Theme.heart) }
                                .font(.caption2)
                                .monospacedDigit()
                                .accessibilityLabel(Text(verbatim: Spoken.bpm(bpm)))
                        }
                    }
                }
                Button {
                    guided.complete()
                } label: {
                    Text(verbatim: guided.strings.done).frame(maxWidth: .infinity)
                }
                .padding(.top, 2)
                Text(verbatim: MobilityFormat.next(after: run.index, in: run.blocks, plan: plan))
                    .font(.caption2)
                    .foregroundStyle(Theme.secondary)
                    .lineLimit(2)
            } else {
                MobilityHeader(text: guided.strings.rest, color: Theme.pause)
                Text(verbatim: MobilityFormat.restTitle(after: run.index, in: run.blocks, plan: plan))
                    .font(.footnote.weight(.semibold))
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                HStack(spacing: 10) {
                    MobilityRing(text: Format.duration(remaining), progress: progress, color: Theme.pause,
                                 spoken: Spoken.duration(remaining))
                    if run.index + 1 < run.blocks.count {
                        let next = run.blocks[run.index + 1]
                        VStack(alignment: .leading, spacing: 2) {
                            if let seconds = next.seconds {
                                Text(verbatim: GuidedFormat.time(seconds)).font(.footnote.weight(.semibold)).monospacedDigit()
                            }
                            if let counter = MobilityFormat.counter(next) {
                                Text(verbatim: counter).font(.caption2).foregroundStyle(Theme.secondary).lineLimit(2)
                            }
                        }
                    }
                }
            }
        }
    }
}

private struct MobilityHeader: View {
    @Environment(GuidedWorkoutController.self) private var guided
    let text: String
    let color: Color

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(verbatim: text)
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 4)
            if guided.isPaused {
                Text(verbatim: guided.strings.paused).foregroundStyle(Theme.pause)
            }
        }
        .font(.caption2.weight(.semibold))
    }
}

/// Time left of a hold, on a ring that empties.
private struct MobilityRing: View {
    let text: String
    let progress: Double
    let color: Color
    /// The time as VoiceOver says it: "25 seconds", not "0:25".
    let spoken: String

    var body: some View {
        ZStack {
            Circle().stroke(color.opacity(0.25), lineWidth: 6)
            Circle()
                .trim(from: 0, to: max(0, min(1, progress)))
                .stroke(color, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text(verbatim: text)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(color)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
                .padding(6)
        }
        .frame(width: 70, height: 70)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: spoken))
    }
}
