import AppCore
import SwiftUI

/// The speed zones on one ruler, light to orange, with the player's top speed marked. At accessibility text sizes,
/// and when a zone is too short to be named, the zones are listed instead.
struct SpeedRulerView: View {
    let bands: [ZoneBand]
    let topSpeedKmh: Double?
    @Environment(\.dynamicTypeSize) private var typeSize
    /// The height of one line of the labels.
    @ScaledMetric(relativeTo: .caption) private var line: CGFloat = 17

    private static let barHeight: CGFloat = 26

    var body: some View {
        let ruler = SpeedRuler(bands: bands, topSpeedKmh: topSpeedKmh)
        if typeSize.isAccessibilitySize || !ruler.namesFit {
            list
        } else {
            drawing(ruler)
                .accessibilityRepresentation { list }
        }
    }

    private var list: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(Array(bands.enumerated()), id: \.offset) { index, band in
                LegendRow(color: Theme.speedRuler[index % 5], title: band.title, value: Fmt.range(bands, index: index),
                          spoken: Fmt.spokenRange(bands, index: index, unit: Spoken.kmhUnit))
            }
            if let topSpeedKmh {
                LegendRow(color: Theme.text, title: String(localized: "Your top speed"),
                          value: "\(Fmt.number(topSpeedKmh, digits: 1)) km/h", spoken: Spoken.kmh(topSpeedKmh / 3.6))
            }
        }
    }

    private func drawing(_ ruler: SpeedRuler) -> some View {
        let barTop = line + 6
        let numbers = barTop + Self.barHeight + 4
        let lines = CGFloat((ruler.bounds.map(\.line).max() ?? 0) + 1)
        let mark = numbers + lines * line
        return GeometryReader { proxy in
            let width = proxy.size.width
            ZStack(alignment: .topLeading) {
                ForEach(ruler.segments) { segment in
                    let length = max(0, width * segment.length - 2)
                    Text(verbatim: segment.name)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .frame(width: length, height: line)
                        .offset(x: width * segment.start + 1)
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Theme.speedRuler[segment.id % 5])
                        .frame(width: length, height: Self.barHeight)
                        .offset(x: width * segment.start + 1, y: barTop)
                }
                ForEach(ruler.bounds, id: \.self) { bound in
                    Text(verbatim: bound.label)
                        .fixedSize()
                        .frame(width: 0, height: line)
                        .offset(x: width * bound.place, y: numbers + CGFloat(bound.line) * line)
                }
                if let top = ruler.topSpeed {
                    Rectangle()
                        .fill(Theme.text)
                        .frame(width: 3, height: Self.barHeight + 8)
                        .offset(x: width * top.place - 1.5, y: barTop - 4)
                    Text(verbatim: top.label)
                        .fontWeight(.bold)
                        .foregroundStyle(Theme.text)
                        .frame(width: width, height: line, alignment: .trailing)
                        .offset(x: min(0, width * top.place + 24 - width), y: mark)
                }
            }
        }
        .frame(height: mark + (ruler.topSpeed == nil ? 0 : line))
        .font(.caption)
        .monospacedDigit()
        .foregroundStyle(Theme.secondary)
    }
}
