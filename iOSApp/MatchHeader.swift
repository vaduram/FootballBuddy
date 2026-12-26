import AppCore
import SwiftUI

/// The top of a match's summary: the result and where the player moved, before any number.
struct MatchHeader: View {
    let id: UUID
    let record: SessionRecord
    let analysis: SessionAnalysis
    let subtitle: String
    @Environment(\.dynamicTypeSize) private var typeSize

    private var score: (scored: Int, conceded: Int)? {
        guard let scored = record.details.goalsFor, let conceded = record.details.goalsAgainst else { return nil }
        return (scored, conceded)
    }

    private var opponent: String? {
        record.details.opponent.flatMap { $0.isEmpty ? nil : $0 }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            AdaptiveStack(spacing: 8) {
                KindChip(kind: .match)
                Text(verbatim: subtitle).font(.footnote).foregroundStyle(Theme.onPitch.opacity(0.75))
                if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
                if let score { outcome(score) }
            }
            VStack(alignment: .leading, spacing: 2) {
                if let score {
                    Text(verbatim: Format.score(score.scored, score.conceded))
                        .scaledFont(size: 48, weight: .bold)
                        .monospacedDigit()
                        .accessibilityLabel(Text("\(score.scored) scored, \(score.conceded) conceded"))
                }
                Text(verbatim: opponent.map(SeasonStrings.current.versus) ?? record.details.name)
                    .font(score == nil ? .largeTitle.bold() : .title3.bold())
                    .accessibilityAddTraits(.isHeader)
                if let opponent, let name = SessionKind.match.ownName(record.details.name, opponent: opponent) {
                    Text(verbatim: name).font(.subheadline).foregroundStyle(Theme.onPitch.opacity(0.75))
                }
            }
            if let heatmap = analysis.heatmap {
                NavigationLink(value: Route.pitch(id)) {
                    PitchCanvas(heatmap: heatmap, orientation: .horizontal, drawing: analysis.pitchDrawing)
                }
                .buttonStyle(.press)
                .accessibilityHint(Text("Full pitch"))
                if !analysis.pitchIsEstimated {
                    HStack {
                        Text("Own goal")
                        Spacer()
                        Text("Attacking →")
                    }
                    .font(.footnote)
                    .foregroundStyle(Theme.onPitch.opacity(0.75))
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text("Own goal on the left, attacking to the right"))
                }
            }
        }
        .foregroundStyle(Theme.onPitch)
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.pitch, in: RoundedRectangle(cornerRadius: Corner.card, style: .continuous))
    }

    private func outcome(_ score: (scored: Int, conceded: Int)) -> some View {
        let won = score.scored > score.conceded, drawn = score.scored == score.conceded
        return Text(won ? "Win" : drawn ? "Draw" : "Loss" as LocalizedStringKey)
            .font(.footnote.weight(.bold))
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .foregroundStyle(won ? Theme.onAccent : Theme.onPitch)
            .background(won ? Theme.accentFill : Theme.onPitch.opacity(0.16), in: Capsule())
    }
}

/// The player's usual range as a band and this value as a dot, under a number.
struct MetricUsualBand: View {
    let value: Double
    let usual: UsualRange

    var body: some View {
        let track = usual.track(value)
        GeometryReader { geometry in
            let width = geometry.size.width
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.raised).frame(height: 8)
                Capsule().fill(Theme.seriesA.opacity(0.55))
                    .frame(width: max(6, width * (track.high - track.low)), height: 8)
                    .offset(x: width * track.low)
                Circle()
                    .fill(Theme.text)
                    .overlay(Circle().stroke(Theme.surface, lineWidth: 2))
                    .frame(width: 14, height: 14)
                    .offset(x: (width - 14) * track.value)
            }
            .frame(height: 14)
        }
        .frame(height: 14)
        .accessibilityHidden(true)
    }
}

/// What the band under the numbers is.
struct UsualBandLegend: View {
    var body: some View {
        HStack(spacing: 6) {
            Capsule().fill(Theme.seriesA.opacity(0.55)).frame(width: 18, height: 8).accessibilityHidden(true)
            Text("Your usual range").font(.footnote).foregroundStyle(Theme.secondary)
        }
    }
}
