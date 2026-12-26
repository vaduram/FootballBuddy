import AppCore
import SwiftUI

/// The first line of every summary.
struct SavedHeader: View {
    let title: Text
    let lowBattery: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: lowBattery ? "battery.25" : "checkmark.circle.fill")
                .font(.title2)
                .foregroundStyle(lowBattery ? Theme.heart : Theme.accent)
                .accessibilityHidden(true)
            title.font(.headline)
        }
    }
}

/// One big number, the smaller ones under it and the praise, when there is something to praise.
struct SavedFigures: View {
    let summary: SavedSummary
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let words = SavedSummaryStrings.current
        VStack(alignment: .leading, spacing: 6) {
            let big = words.text(summary.big)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(verbatim: big.value)
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .monospacedDigit()
                Text(verbatim: big.caption).font(.headline).foregroundStyle(Theme.secondary)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: spoken(summary.big)))
            // One under the other at accessibility sizes: side by side two numbers ran into one.
            let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                                                      : AnyLayout(HStackLayout(alignment: .top))
            layout {
                ForEach(Array(summary.pair.enumerated()), id: \.offset) { _, figure in
                    let text = words.text(figure)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(verbatim: text.value).font(.system(.title3, design: .rounded).bold()).monospacedDigit()
                        Text(verbatim: text.caption).font(.caption2).foregroundStyle(Theme.secondary)
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(verbatim: spoken(figure)))
                }
            }
            if let praise = summary.praise {
                Text(verbatim: words.praise(praise))
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.accent.opacity(0.18), in: RoundedRectangle(cornerRadius: 14))
            }
        }
    }

    /// The number with its word; times and units as VoiceOver should say them.
    private func spoken(_ figure: SavedSummary.Figure) -> String {
        let text = SavedSummaryStrings.current.text(figure)
        return switch figure {
        case .time(let seconds): Spoken.duration(seconds)
        case .topSpeed(let speed): String(localized: "Top speed") + ", " + Spoken.kmh(speed)
        case .heartRate(let bpm): Spoken.bpm(bpm)
        default: "\(text.value) \(text.caption)"
        }
    }
}
