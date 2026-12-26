import AppCore
import SwiftUI

// What each first-run question gets the player, drawn. Sample values, never the player's data.

/// A sleep card and a resting heart rate, marked as an example.
struct SleepExamplePicture: View {
    var body: some View {
        let t = OnboardingStrings.current
        let hours = L10n.strings(.current).hours(460)
        VStack(alignment: .leading, spacing: 10) {
            Text(verbatim: t.example).font(.caption.weight(.bold)).foregroundStyle(Theme.secondary)
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: "moon.fill").foregroundStyle(Theme.sleepREM)
                    Text(verbatim: hours).font(.title.bold())
                }
                GeometryReader { geometry in
                    HStack(spacing: 2) {
                        ForEach(Array([(0.3, Theme.sleepCore), (0.2, Theme.sleepDeep), (0.25, Theme.sleepCore),
                                       (0.15, Theme.sleepREM), (0.1, Theme.sleepCore)].enumerated()), id: \.offset) { _, part in
                            part.1.frame(width: max(0, geometry.size.width * part.0 - 2))
                        }
                    }
                }
                .frame(height: 14)
                .clipShape(Capsule())
            }
            .padding(14)
            .background(Theme.sleepTint, in: RoundedRectangle(cornerRadius: Corner.row))
            HStack {
                Image(systemName: "heart.fill").foregroundStyle(Theme.heart)
                Text(verbatim: t.restingHeartRate).font(.subheadline.weight(.semibold))
                Spacer()
                Text(verbatim: "51").font(.title2.bold())
            }
            .padding(14)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.row))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(t.example): \(hours), \(t.restingHeartRate) 51"))
    }
}

/// The five heart rate zones as rising bars.
struct HeartZonesPicture: View {
    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            ForEach(Array(Theme.heartZones.enumerated()), id: \.offset) { index, color in
                RoundedRectangle(cornerRadius: 8).fill(color).frame(height: 36 + CGFloat(index) * 16)
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: OnboardingStrings.current.zonesPicture))
    }
}

/// A week around the match: recovery after it, the hard session a few days before the next one.
struct MatchWeekPicture: View {
    var body: some View {
        let t = OnboardingStrings.current
        HStack(spacing: 8) {
            day("soccerball", t.matchDay, Theme.accent)
            day("figure.walk", t.recoveryDay, Theme.sleepREM)
            day("bolt.fill", t.hardDay, Theme.heart)
            day("soccerball", t.matchDay, Theme.accent)
        }
        .accessibilityElement(children: .combine)
    }

    private func day(_ symbol: String, _ title: String, _ color: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: symbol).font(.title3).foregroundStyle(color).accessibilityHidden(true)
            Text(verbatim: title).font(.caption2.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.chip))
    }
}

/// A pitch with a run across it: what the watch brings back.
struct PlayedPitchPicture: View {
    var body: some View {
        PitchCanvas(heatmap: nil, arrows: [PitchArrow(from: (0.2, 0.25), to: (0.78, 0.7))], orientation: .horizontal)
            .frame(height: 140)
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: OnboardingStrings.current.watchPicture))
    }
}
