import AppCore
import SwiftUI

/// The session played back on the pitch: the player's dot with its trail over the heat map, the sprints and marks as
/// small dots, and a slider over the whole playing time.
struct MatchReplayView: View {
    let replay: MatchReplay
    let heatmap: Heatmap?
    let drawing: PitchDrawing
    @State private var time = 0.0
    @State private var playing = false

    /// One minute of play a second (our choice): a whole match in a minute and a half.
    private static let speed = 60.0

    var body: some View {
        let s = MatchReplayStrings.current
        VStack(spacing: 12) {
            PitchCanvas(heatmap: heatmap, orientation: .vertical, drawing: drawing)
                .opacity(0.55)
                .background(Theme.pitch, in: RoundedRectangle(cornerRadius: Corner.chip))
                .overlay { ReplayLayer(replay: replay, time: time) }
                .accessibilityElement(children: .ignore)
                .accessibilityAddTraits(.isImage)
                .accessibilityLabel(Text(verbatim: s.pitchLabel))
                .accessibilityValue(Text(verbatim: spoken))
                .padding(.horizontal, 10)
            HStack(spacing: 8) {
                step(s.previous, "backward.end.fill", to: replay.previousEvent(before: time))
                Button {
                    if !playing, time >= replay.duration { time = 0 }
                    playing.toggle()
                } label: {
                    Image(systemName: playing ? "pause.fill" : "play.fill")
                        .font(.title3)
                        .frame(width: 52, height: 52)
                        .background(Theme.accentFill, in: Circle())
                        .foregroundStyle(Theme.onAccent)
                }
                .buttonStyle(.press)
                .accessibilityLabel(Text(verbatim: playing ? s.pause : s.play))
                step(s.next, "forward.end.fill", to: replay.nextEvent(after: time))
                Slider(value: Binding(get: { time }, set: { time = $0; playing = false }), in: 0...replay.duration)
                    .tint(Theme.accent)
                    .accessibilityLabel(Text(verbatim: s.position))
                    .accessibilityValue(Text(verbatim: spoken))
                Text(verbatim: "\(replay.minute(at: time))′")
                    .font(.subheadline.weight(.bold))
                    .monospacedDigit()
                    .frame(minWidth: 34, alignment: .trailing)
                    .accessibilityHidden(true)
            }
            // Always one line high, so the page does not jump while it plays.
            Text(verbatim: replay.event(at: time).map(line) ?? " ")
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .task(id: playing) { await run() }
    }

    private func step(_ label: String, _ symbol: String, to event: MatchReplay.Event?) -> some View {
        Button {
            guard let event else { return }
            playing = false
            time = event.time
        } label: {
            Image(systemName: symbol).frame(width: 44, height: 44)
        }
        .foregroundStyle(event == nil ? Theme.secondary.opacity(0.5) : Theme.accent)
        .disabled(event == nil)
        .accessibilityLabel(Text(verbatim: label))
    }

    private func run() async {
        guard playing else { return }
        var last = ContinuousClock.now
        while !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(33))
            guard !Task.isCancelled else { return }
            let now = ContinuousClock.now
            time = min(replay.duration, time + (now - last) / .seconds(1) * Self.speed)
            last = now
            if time >= replay.duration {
                playing = false
                return
            }
        }
    }

    private var spoken: String {
        ["\(replay.minute(at: time))′", replay.event(at: time).map(line)].compactMap { $0 }.joined(separator: ", ")
    }

    private func line(_ event: MatchReplay.Event) -> String {
        let what = switch event.kind {
        case let .sprint(meters, topSpeed): MatchReplayStrings.current.sprint(Fmt.number(meters, digits: 0), Fmt.kmh(topSpeed))
        case .mark(let kind): kind.title
        }
        return "\(event.minute)′ \(what)"
    }
}

/// What moves, over the still pitch. The same places as `PitchCanvas` with the vertical orientation: attacking up.
private struct ReplayLayer: View {
    let replay: MatchReplay
    let time: Double

    var body: some View {
        Canvas { context, size in
            func point(_ u: Double, _ v: Double) -> CGPoint {
                CGPoint(x: min(max(v, 0), 1) * size.width, y: (1 - min(max(u, 0), 1)) * size.height)
            }
            for event in replay.events {
                let isMark = if case .mark = event.kind { true } else { false }
                let passed = event.time <= time
                let radius: CGFloat = isMark ? 6 : 3.5
                let at = point(event.u, event.v)
                let dot = Path(ellipseIn: CGRect(x: at.x - radius, y: at.y - radius, width: 2 * radius, height: 2 * radius))
                context.fill(dot, with: .color((isMark ? Theme.heart : Theme.onPitch).opacity(passed ? 0.95 : 0.3)))
            }
            for line in replay.trail(at: time) {
                var path = Path()
                path.addLines(line.map { point($0.u, $0.v) })
                context.stroke(path, with: .color(Theme.onPitch.opacity(0.85)), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
            }
            let place = replay.position(at: time), at = point(place.u, place.v)
            let me = Path(ellipseIn: CGRect(x: at.x - 8, y: at.y - 8, width: 16, height: 16))
            context.fill(me, with: .color(Theme.accentFill))
            context.stroke(me, with: .color(Theme.onAccent), lineWidth: 2)
        }
    }
}
