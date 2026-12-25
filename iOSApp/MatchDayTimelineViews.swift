import AppCore
import SwiftUI

extension AppModel {
    /// Today's match that is not over yet; `nil` on every other day.
    func matchToday(now: Date) -> Fixture? {
        MatchDayCard.openToday(fixtures: fixtures, now: matchDayNow(now), calendar: .current)
    }

    /// A match today that has not kicked off: the sleep card then stays whole, above the time axis.
    func isBeforeMatchToday(now: Date) -> Bool {
        guard let fixture = matchToday(now: now) else { return false }
        return !fixture.hasKickoffTime || matchDayNow(now) < fixture.kickoff(in: .current)
    }
}

/// On top of Today on a match day: the opponent on the pitch's green, home or away, the kickoff and the time left to it.
struct MatchTodayBoard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        TimelineView(.everyMinute) { context in
            if let fixture = model.matchToday(now: context.date) {
                NavigationLink(value: Route.fixtures) {
                    board(fixture, now: model.matchDayNow(context.date))
                }
                .buttonStyle(.press)
                .accessibilityIdentifier("matchTodayBoard")
            }
        }
    }

    private func board(_ fixture: Fixture, now: Date) -> some View {
        let kickoff = fixture.kickoff(in: .current)
        return VStack(alignment: .leading, spacing: 8) {
            TrailingRow {
                HStack(spacing: 8) {
                    SideBadge(isHome: fixture.isHome)
                    HStack(spacing: 4) {
                        Text("Kickoff")
                        if fixture.hasKickoffTime { Text(kickoff, format: .dateTime.hour().minute()).monospacedDigit() }
                    }
                    .font(.subheadline)
                    .foregroundStyle(Theme.onPitch.opacity(0.8))
                }
            } trailing: {
                if fixture.hasKickoffTime, now < kickoff {
                    Text(verbatim: MatchDayTimelineStrings.current.countdown(timeLeft(from: now, to: kickoff)))
                        .font(.subheadline.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(Theme.heat)
                }
            }
            Text(verbatim: fixture.opponent)
                .font(.title2.bold())
                .foregroundStyle(Theme.onPitch)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            PitchLines()
                .stroke(Theme.onPitch.opacity(0.1), lineWidth: 1.5)
                .background(Theme.pitch)
        }
        .clipShape(RoundedRectangle(cornerRadius: Corner.card, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func timeLeft(from now: Date, to kickoff: Date) -> String {
        let minutes = max(1, Int((kickoff.timeIntervalSince(now) / 60).rounded(.up)))
        return minutes < 60 ? L10n.sleepStages.minutes(minutes) : L10n.strings(.current).hours(minutes)
    }
}

/// One row of the axis: the time, the icon on the rail and what to do. The rail joins the icons down to the last row.
struct MatchDayTimelineRow<Content: View>: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .footnote) private var timeWidth: CGFloat = 48
    let entry: MatchDayTimelineEntry
    let showsTimes: Bool
    let isLast: Bool
    @ViewBuilder let content: Content

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            if showsTimes, !typeSize.isAccessibilitySize {
                time.frame(width: timeWidth, alignment: .trailing).padding(.top, 9)
            }
            rail
            VStack(alignment: .leading, spacing: 2) {
                if showsTimes, typeSize.isAccessibilitySize { time }
                content
            }
            .frame(maxWidth: .infinity, minHeight: 34, alignment: .leading)
            .padding(.bottom, isLast ? 0 : 14)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder private var time: some View {
        if let time = entry.time {
            Text(time, format: .dateTime.hour().minute())
                .font(.footnote.weight(.semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .foregroundStyle(entry.isNow ? Theme.accent : Theme.secondary)
        } else if !typeSize.isAccessibilitySize {
            Color.clear.frame(height: 1)
        }
    }

    private var rail: some View {
        VStack(spacing: 0) {
            Image(systemName: entry.symbol)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(iconColor)
                .frame(width: 34, height: 34)
                .background(fill, in: Circle())
            if !isLast {
                Rectangle().fill(Theme.divider).frame(width: 2).frame(maxHeight: .infinity)
            }
        }
        .accessibilityHidden(true)
    }

    private var fill: Color {
        if entry.isNow { return Theme.accentFill }
        return entry.kind == .kickoff ? Theme.pitch : Theme.raised
    }

    private var iconColor: Color {
        if entry.isNow { return Theme.onAccent }
        return entry.kind == .kickoff ? Theme.heat : Theme.text
    }
}

private extension MatchDayTimelineEntry {
    var symbol: String {
        switch kind {
        case .kickoff: "soccerball"
        case .step(let step):
            switch step {
            case .eveningBefore, .meal: "fork.knife"
            case .checkIn: "checklist"
            case .drink: "drop.fill"
            case .tried: "checkmark"
            case .watchRules: "applewatch"
            case .routine: "list.bullet"
            case .goalAndCue: "scope"
            case .breathing: "wind"
            case .warmUp: "figure.run"
            case .afterMatch: "square.and.pencil"
            case .eveningAfter: "moon.fill"
            }
        }
    }
}
