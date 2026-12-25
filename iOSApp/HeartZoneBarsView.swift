import AppCore
import SwiftUI

/// The heart rate zones as five bars with their time on them. The limits in beats per minute, and whatever else the
/// card adds to them, open with a tap.
struct HeartZoneBarsView<Details: View>: View {
    let bands: [ZoneBand]
    let seconds: [Double]
    @ViewBuilder let details: Details
    @State private var expanded = false
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .subheadline) private var barHeight: CGFloat = 18

    var body: some View {
        let bars = ZoneBar.bars(zones: bands.count, seconds: seconds)
        VStack(alignment: .leading, spacing: 8) {
            rows(bars)
                .contentShape(Rectangle())
                .onTapGesture { withAnimation(reduceMotion ? nil : .default) { expanded.toggle() } }
                .accessibilityRepresentation {
                    VStack {
                        ForEach(bars) { bar in
                            Text(verbatim: bands[bar.number - 1].title)
                                .accessibilityValue(Text(verbatim: spokenRange(bar.number - 1) + ", " + Spoken.duration(bar.seconds)))
                        }
                    }
                }
            DisclosureGroup("Zone limits", isExpanded: $expanded) {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(Array(bands.enumerated()), id: \.offset) { index, band in
                        LegendRow(color: Theme.heartZones[index % 5], title: band.title,
                                  value: Fmt.range(bands, index: index, digits: 0) + " bpm", spoken: spokenRange(index))
                    }
                    details
                }
                .padding(.top, 6)
            }
            .font(.subheadline.weight(.semibold))
            .tint(Theme.accent)
        }
    }

    @ViewBuilder
    private func rows(_ bars: [ZoneBar]) -> some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(bars) { bar in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: "\(bands[bar.number - 1].title): \(bar.time)")
                            .font(.subheadline.weight(.bold))
                            .monospacedDigit()
                        line(bar)
                    }
                }
            }
        } else {
            Grid(alignment: .leading, horizontalSpacing: 10, verticalSpacing: 7) {
                ForEach(bars) { bar in
                    GridRow {
                        Text(verbatim: "\(bar.number)")
                        line(bar)
                        Text(verbatim: bar.time).fontWeight(.bold).gridColumnAlignment(.trailing)
                    }
                }
            }
            .font(.subheadline)
            .monospacedDigit()
        }
    }

    private func line(_ bar: ZoneBar) -> some View {
        GeometryReader { proxy in
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(Theme.heartZones[(bar.number - 1) % 5])
                .frame(width: bar.seconds > 0 ? max(4, proxy.size.width * bar.fraction) : 0)
        }
        .frame(height: barHeight)
    }

    private func spokenRange(_ index: Int) -> String {
        Fmt.spokenRange(bands, index: index, digits: 0, unit: String(localized: "beats per minute"))
    }
}
