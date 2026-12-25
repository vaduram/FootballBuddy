import AppCore
import SwiftUI
import WidgetKit

/// The next match: days to go, opponent, kick-off. It keeps counting without the app, so an old snapshot still helps.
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

    private var circular: some View {
        ZStack {
            AccessoryWidgetBackground()
            if let match, let days {
                VStack(spacing: 0) {
                    Image(systemName: "soccerball").font(.caption2).widgetAccentable()
                    if days > 0 {
                        Text(String(days)).font(.title2.weight(.bold)).monospacedDigit()
                    } else if match.hasKickoffTime {
                        Text(kickOff(match)).font(.caption.weight(.bold)).minimumScaleFactor(0.6).lineLimit(1)
                    } else {
                        Text(strings.today).font(.caption2.weight(.bold)).minimumScaleFactor(0.6).lineLimit(1)
                    }
                }
                .padding(4)
            } else {
                Image(systemName: "soccerball").font(.title3)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(match.flatMap { m in days.map { spoken(m, $0) } } ?? emptyText)
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 1) {
            if let match, let days {
                Label(strings.inDays(days).firstUppercased, systemImage: "soccerball").font(.headline).widgetAccentable().lineLimit(1)
                Text(name(match)).font(.body).lineLimit(1)
                Text(when(match)).font(.caption).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.8)
            } else {
                Text(strings.nextMatch).font(.headline)
                Text(emptyText).font(.caption).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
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
        VStack(alignment: .leading, spacing: 4) {
            WidgetHeading(title: strings.nextMatch, symbol: "soccerball", tint: Theme.heart)
            Spacer(minLength: 0)
            if let match, let days {
                HStack(alignment: .bottom, spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(strings.inDays(days).firstUppercased).font(.title2.weight(.heavy)).foregroundStyle(Theme.text)
                            .lineLimit(1).minimumScaleFactor(0.6).widgetAccentable()
                        Text(name(match)).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.text)
                            .lineLimit(2).minimumScaleFactor(0.8)
                        whenLines(match)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if wide, let after = snapshot?.matchAfterUpcoming(now: now) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(PlayerWidgetStrings.current.then).font(.caption2.weight(.bold)).foregroundStyle(Theme.secondary)
                            Text(name(after)).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.text)
                                .lineLimit(2).minimumScaleFactor(0.8)
                            whenLines(after)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            } else {
                Text(emptyText).font(.headline).foregroundStyle(Theme.text)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .combine)
    }
    #endif
}

extension String {
    /// "in 3 days" at the start of a line.
    var firstUppercased: String { prefix(1).uppercased() + dropFirst() }
}
