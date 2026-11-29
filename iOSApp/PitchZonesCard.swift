import AppCore
import SwiftUI

/// Thirds and channels as a 3 × 3 grid drawn like the pitch above it: attacking up, left on the left.
struct PitchZonesCard: View {
    let zones: PitchZones
    let isMatch: Bool
    @State private var metric: PitchZoneTotals.Metric = .time
    /// -1 is the whole session, else the period index.
    @State private var period = -1

    var body: some View {
        let strings = L10n.motivation
        let totals = period >= 0 && period < zones.periods.count ? zones.periods[period] : zones.total
        Card {
            CardHeader(title: "Zones")
            Picker("Measure", selection: $metric) {
                Text("Time").tag(PitchZoneTotals.Metric.time)
                Text("Distance").tag(PitchZoneTotals.Metric.distance)
            }
            .pickerStyle(.segmented)
            if zones.periods.count > 1 {
                Picker("Period", selection: $period) {
                    Text("Total").tag(-1)
                    ForEach(zones.periods.indices, id: \.self) { index in
                        periodTitle(index).tag(index)
                    }
                }
                .pickerStyle(.segmented)
            }

            grid(totals, strings: strings)

            if let sentence = PitchZones.sentence(totals, metric, strings: strings) {
                Text(verbatim: sentence).font(.subheadline)
            }
            if totals.outsideSeconds >= 60 {
                Text(verbatim: strings.zonesOutside(Int(totals.outsideSeconds / 60)))
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
            }
            if zones.estimatedPitch {
                Label {
                    Text(verbatim: strings.zonesEstimated)
                } icon: {
                    Image(systemName: "exclamationmark.triangle")
                }
                .font(.footnote)
                .foregroundStyle(Theme.secondary)
            }
        }
    }

    private func periodTitle(_ index: Int) -> Text {
        switch (isMatch && zones.periods.count == 2, index) {
        case (true, 0): Text("1st half")
        case (true, 1): Text("2nd half")
        default: Text("Period \(index + 1)")
        }
    }

    private func grid(_ totals: PitchZoneTotals, strings: MotivationStrings) -> some View {
        let shares = PitchZoneTotals.Third.allCases.flatMap { third in
            PitchZoneTotals.Channel.allCases.map { totals.share(third, $0, metric) }
        }
        let peak = max(shares.max() ?? 0, 0.01)
        return VStack(spacing: 6) {
            ForEach(PitchZoneTotals.Third.allCases.reversed(), id: \.self) { third in
                HStack(spacing: 6) {
                    Text(verbatim: strings.third(third))
                        .font(.caption)
                        .foregroundStyle(Theme.secondary)
                        .lineLimit(2)
                        .frame(width: 78, alignment: .leading)
                    ForEach(PitchZoneTotals.Channel.allCases, id: \.self) { channel in
                        let share = totals.share(third, channel, metric)
                        Text(verbatim: "\(Int((share * 100).rounded())) %")
                            .font(.subheadline.weight(.semibold).monospacedDigit())
                            .foregroundStyle(Theme.onPitch)
                            .frame(maxWidth: .infinity, minHeight: 46)
                            .background(Theme.heat.opacity(0.08 + 0.62 * share / peak), in: RoundedRectangle(cornerRadius: 8))
                            .background(Theme.pitch, in: RoundedRectangle(cornerRadius: 8))
                            .accessibilityLabel(Text(verbatim: "\(strings.third(third)), \(strings.channel(channel)): \(Int((share * 100).rounded())) %"))
                    }
                }
            }
            HStack(spacing: 6) {
                Color.clear.frame(width: 78, height: 1)
                ForEach(PitchZoneTotals.Channel.allCases, id: \.self) { channel in
                    Text(verbatim: strings.channel(channel))
                        .font(.caption)
                        .foregroundStyle(Theme.secondary)
                        .frame(maxWidth: .infinity)
                }
            }
            .accessibilityHidden(true)
        }
    }
}
