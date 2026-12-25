import AppCore
import SwiftUI
import WidgetKit

/// The next match as a ring that fills toward it. It keeps counting without the app, so an old snapshot still helps.
struct MatchWidgetView: View {
    let snapshot: ReadinessSnapshot?
    let now: Date
    let family: WidgetFamily

    private var strings: WidgetStrings { .current }
    private var match: ReadinessSnapshot.NextMatch? { snapshot?.upcomingMatch(now: now) }
    private var days: Int? { snapshot?.daysToNextMatch(now: now) }

    /// Nothing known: a fresh snapshot says there is no match, an old one only that the app should be opened.
    private var emptyText: String {
        guard let snapshot, !snapshot.isStale(now: now) else { return strings.openToUpdate }
        return strings.noMatchPlanned
    }

    var body: some View {
        switch family {
        #if os(iOS)
        case .systemSmall: home(wide: false)
        case .systemMedium: home(wide: true)
        #endif
        #if os(watchOS)
        case .accessoryCorner: corner
        #endif
        case .accessoryCircular: circular
        case .accessoryInline: inline
        default: rectangular
        }
    }

    private func name(_ match: ReadinessSnapshot.NextMatch) -> String {
        guard let opponent = match.opponent, !opponent.isEmpty else { return SessionKind.match.title }
        return strings.versus(opponent)
    }

    /// "Sat 17:00 · home"; the day alone without a kick-off time.
    private func when(_ match: ReadinessSnapshot.NextMatch) -> String {
        [dayAndTime(match), place(match)].compactMap { $0 }.joined(separator: " · ")
    }

    private func dayAndTime(_ match: ReadinessSnapshot.NextMatch) -> String {
        let day = match.date(in: .current).formatted(.dateTime.weekday(.abbreviated).day().month(.defaultDigits))
        return match.hasKickoffTime ? "\(day) · \(kickOff(match))" : day
    }

    private func place(_ match: ReadinessSnapshot.NextMatch) -> String? {
        match.isHome.map { $0 ? strings.home : strings.away }
    }

    private func kickOff(_ match: ReadinessSnapshot.NextMatch) -> String {
        match.date.formatted(.dateTime.hour().minute())
    }

    private func spoken(_ match: ReadinessSnapshot.NextMatch, _ days: Int) -> String {
        "\(strings.nextMatch): \(strings.inDays(days)), \(name(match)), \(when(match))"
    }

    // MARK: Lock screen, watch face, Smart Stack

    /// The days to go inside the ring; on the day the kick-off, or the ball alone.
    private func ring(lineWidth: CGFloat, unit: Bool, track: Color = .primary.opacity(0.2), tint: Color = .primary) -> some View {
        ZStack {
            Circle().stroke(track, lineWidth: lineWidth)
            if let days {
                Circle()
                    .trim(from: 0, to: ReadinessSnapshot.countdownShare(days: days))
                    .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .widgetAccentable()
            }
            VStack(spacing: -2) {
                if let match, let days, days > 0 || match.hasKickoffTime {
                    Text(days > 0 ? String(days) : kickOff(match))
                        .font(.system(.title, design: .rounded).weight(.heavy)).monospacedDigit()
                    if unit {
                        Text(days > 0 ? PlayerWidgetStrings.current.daysUnit(days) : strings.today).font(.caption2)
                    }
                } else {
                    Image(systemName: "soccerball").font(.title2)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.4)
            .padding(lineWidth + 1)
        }
        .aspectRatio(1, contentMode: .fit)
        .padding(lineWidth / 2)
    }

    private var circular: some View {
        ZStack {
            AccessoryWidgetBackground()
            ring(lineWidth: 4, unit: false)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(match.flatMap { m in days.map { spoken(m, $0) } } ?? emptyText)
    }

    private var rectangular: some View {
        HStack(spacing: 8) {
            ring(lineWidth: 4, unit: false)
            VStack(alignment: .leading, spacing: 1) {
                if let match {
                    Text(name(match)).font(.headline).lineLimit(1).minimumScaleFactor(0.8)
                    Text(dayAndTime(match)).font(.caption).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.8)
                } else {
                    Text(emptyText).font(.caption)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(match.flatMap { m in days.map { spoken(m, $0) } } ?? emptyText)
    }

    @ViewBuilder
    private var inline: some View {
        if let match, let days {
            ViewThatFits {
                Label("\(strings.inDays(days).firstUppercased) · \(name(match))", systemImage: "soccerball")
                Label(strings.inDays(days).firstUppercased, systemImage: "soccerball")
            }
        } else {
            Label(emptyText, systemImage: "soccerball")
        }
    }

    #if os(watchOS)
    private var corner: some View {
        Group {
            if let match, let days {
                Text(days > 0 ? String(days) : "0").font(.title3.weight(.bold)).monospacedDigit().widgetAccentable()
                    .widgetLabel(strings.inDays(days).firstUppercased)
                    .accessibilityLabel(spoken(match, days))
            } else {
                Image(systemName: "soccerball").font(.title3.weight(.bold)).widgetAccentable()
                    .widgetLabel(strings.nextMatch)
                    .accessibilityLabel(emptyText)
            }
        }
    }
    #endif

    // MARK: Home screen

    #if os(iOS)
    /// One line, or the place on its own line where the widget is too narrow.
    private func whenLines(_ match: ReadinessSnapshot.NextMatch) -> some View {
        ViewThatFits(in: .horizontal) {
            Text(when(match)).lineLimit(1)
            VStack(alignment: .leading, spacing: 0) {
                Text(dayAndTime(match)).lineLimit(1).minimumScaleFactor(0.8)
                if let place = place(match) { Text(place).lineLimit(1) }
            }
        }
        .font(.caption)
        .foregroundStyle(Theme.secondary)
    }

    private func home(wide: Bool) -> some View {
        let big = ring(lineWidth: 10, unit: true, track: Theme.divider, tint: Theme.accent).foregroundStyle(Theme.text)
        return Group {
            if let match {
                if wide {
                    HStack(spacing: 16) {
                        big
                        VStack(alignment: .leading, spacing: 4) {
                            Text(name(match)).font(.headline).foregroundStyle(Theme.text).lineLimit(2).minimumScaleFactor(0.8)
                            whenLines(match)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                } else {
                    VStack(spacing: 6) {
                        big
                        Text(name(match)).font(.footnote.weight(.semibold)).foregroundStyle(Theme.text)
                            .lineLimit(1).minimumScaleFactor(0.7)
                    }
                }
            } else {
                VStack(spacing: 6) {
                    big
                    Text(emptyText).font(.footnote.weight(.semibold)).foregroundStyle(Theme.text)
                        .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.7)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(match.flatMap { m in days.map { spoken(m, $0) } } ?? emptyText)
    }
    #endif
}

extension String {
    /// "in 3 days" at the start of a line.
    var firstUppercased: String { prefix(1).uppercased() + dropFirst() }
}
