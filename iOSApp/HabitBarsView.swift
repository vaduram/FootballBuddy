import AppCore
import SwiftUI

/// The two averages of a habit as bars; VoiceOver reads the sentence with the counts instead.
struct HabitBarsView: View {
    let bars: HabitBars
    let sentence: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(verbatim: bars.measure).font(.subheadline.weight(.semibold))
            row(bars.with, color: Theme.seriesB)
            row(bars.without, color: Theme.seriesA)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: sentence))
    }

    private func row(_ bar: HabitBars.Bar, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            TrailingRow {
                Text(verbatim: bar.label).font(.footnote).foregroundStyle(Theme.secondary)
            } trailing: {
                Text(verbatim: bar.value).font(.subheadline.weight(.bold)).monospacedDigit()
            }
            GeometryReader { geometry in
                let width = geometry.size.width
                let low = min(bars.start, bar.end), high = max(bars.start, bar.end)
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.raised)
                    Capsule().fill(color)
                        .frame(width: max(6, width * (high - low)))
                        .offset(x: min(width - 6, width * low))
                    if bars.start > 0 {
                        // The player's usual, from which the bar goes up or down.
                        Rectangle().fill(Theme.text.opacity(0.6)).frame(width: 1.5, height: 16).offset(x: width * bars.start)
                    }
                }
                .frame(height: 10)
                .frame(maxHeight: .infinity)
            }
            .frame(height: 16)
        }
    }
}
