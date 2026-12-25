import AppCore
import SwiftUI

/// The two averages of a habit as bars; VoiceOver reads the sentence under them instead.
struct HabitBarsView: View {
    let bars: HabitBars

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            row(bars.with, color: Theme.seriesB)
            row(bars.without, color: Theme.seriesA)
        }
        .padding(.vertical, 2)
        .accessibilityHidden(true)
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

/// Monday to Sunday of the reviewed week, each day as a circle with what was on it.
struct WeekDaysRow: View {
    let days: [WeekDayMark]

    var body: some View {
        HStack(spacing: 4) {
            ForEach(days) { day in
                VStack(spacing: 6) {
                    Image(systemName: symbol(day.kind))
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(day.kind == .match ? Theme.onAccent : day.kind.isActive ? Theme.text : Theme.secondary)
                        .frame(maxWidth: 40)
                        .aspectRatio(1, contentMode: .fit)
                        .frame(maxWidth: .infinity)
                        .background {
                            if day.kind == .match {
                                Circle().fill(Theme.accentFill)
                            } else if day.kind.isActive {
                                Circle().fill(Theme.raised)
                            } else {
                                Circle().strokeBorder(Theme.divider, lineWidth: 1.5)
                            }
                        }
                    Text(day.day.formatted(.dateTime.weekday(.narrow)))
                        .font(.caption2)
                        .foregroundStyle(Theme.secondary)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: day.day.formatted(.dateTime.weekday(.wide))))
                .accessibilityValue(Text(verbatim: title(day.kind)))
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }

    private func title(_ kind: WeekDayMark.Kind) -> String {
        switch kind {
        case .match: SessionKind.match.title
        case .training: SessionKind.training.title
        case .run: String(localized: "Run")
        case .extra(let activity): activity.title()
        case .nothing: L10n.weekReview.noSessions
        case .ahead: "–"
        }
    }

    private func symbol(_ kind: WeekDayMark.Kind) -> String {
        switch kind {
        case .match: "soccerball"
        case .training: "figure.soccer"
        case .run: "figure.run"
        case .extra(let activity):
            switch activity {
            case .gymStrength, .gymUpperCore: "dumbbell.fill"
            case .swimming: "figure.pool.swim"
            case .cycling: "figure.outdoor.cycle"
            case .mobility: "figure.flexibility"
            case .easyRun, .intervals: "figure.run"
            }
        case .nothing, .ahead: "minus"
        }
    }
}
