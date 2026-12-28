#if os(iOS)
import AppCore
import SwiftUI
import WidgetKit

struct WidgetHeading: View {
    let title: String
    let symbol: String
    let tint: Color

    var body: some View {
        Label(title.uppercased(), systemImage: symbol)
            .font(.caption2.weight(.bold))
            .foregroundStyle(tint)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }
}

/// In place of the week and the last session for a player without Plus.
private struct PlusWidgetView: View {
    let title: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label { Text(verbatim: title) } icon: { Image(systemName: "lock.fill") }.font(.headline)
            Text(verbatim: PlusStrings.current.partOfPlus).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .combine)
    }
}

/// This week filling up: the strip of days and a circle for every planned extra.
struct WeekWidgetView: View {
    let data: PlayerWidgetData?
    let now: Date
    let family: WidgetFamily

    private var strings: PlayerWidgetStrings { .current }
    private var week: WeekProgress { data?.week(now: now) ?? WeekProgress(days: [], goals: []) }

    var body: some View {
        let week = self.week
        switch family {
        case _ where data?.locked == true:
            PlusWidgetView(title: strings.myWeek)
        case .accessoryRectangular:
            // The lock screen has room for the days only.
            if data == nil {
                empty
            } else {
                WeekDaysRow(days: week.days, today: now)
            }
        default:
            VStack(alignment: .leading, spacing: 6) {
                WidgetHeading(title: strings.myWeek, symbol: "calendar", tint: Theme.accent)
                Spacer(minLength: 0)
                if data == nil {
                    empty.foregroundStyle(Theme.text)
                } else if family == .systemMedium {
                    WeekDaysRow(days: week.days, today: now)
                    Spacer(minLength: 0)
                    WeekGoalStrip(goals: week.goals).foregroundStyle(Theme.text)
                } else {
                    // Seven circles side by side are too small to read in the small size.
                    WeekDaysRow(days: Array(week.days.prefix(4)), today: now)
                    WeekDaysRow(days: Array(week.days.dropFirst(4)), today: now, spacers: 1)
                }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    private var empty: some View {
        Text(WidgetStrings.current.openToUpdate).font(.headline)
    }
}

/// The last match or training: its distance against the player's usual range. Private on a locked phone where the
/// player chose that (S12).
struct LastSessionWidgetView: View {
    let data: PlayerWidgetData?
    let family: WidgetFamily

    private var strings: PlayerWidgetStrings { .current }
    private var last: PlayerWidgetData.Last? { data?.last }

    private func title(_ last: PlayerWidgetData.Last) -> String {
        guard let opponent = last.opponent, !opponent.isEmpty else { return last.kind.title }
        return WidgetStrings.current.versus(opponent).firstUppercased
    }

    private func day(_ last: PlayerWidgetData.Last) -> String {
        Format.day(last.date)
    }

    /// The big number: the distance, or the time without GPS.
    private func main(_ last: PlayerWidgetData.Last) -> String {
        last.meters.map { Format.kilometers($0) } ?? "\(Int((last.seconds / 60).rounded())) min"
    }

    var body: some View {
        switch family {
        case _ where data?.locked == true: PlusWidgetView(title: strings.lastSession)
        case .accessoryRectangular: rectangular
        default: home
        }
    }

    private var empty: some View {
        Text(data == nil ? WidgetStrings.current.openToUpdate : strings.noSessionYet).font(.headline)
    }

    private var home: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let last {
                HStack(alignment: .firstTextBaseline) {
                    Text(title(last)).font(.subheadline.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8)
                    if family == .systemMedium {
                        Spacer(minLength: 8)
                        Text(day(last)).font(.caption).foregroundStyle(Theme.secondary).lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
                Text(main(last)).font(.system(.title, design: .rounded).weight(.heavy)).monospacedDigit()
                    .lineLimit(1).minimumScaleFactor(0.6).widgetAccentable().privacySensitive()
                if let bar = last.usualBar {
                    UsualRangeBar(bar: bar, height: 12).privacySensitive()
                    Text(strings.usual).font(.caption2).foregroundStyle(Theme.secondary)
                        .accessibilityLabel(last.distanceOfUsual.map(strings.ofUsualDistance) ?? strings.usual)
                        .privacySensitive()
                } else {
                    Text(day(last)).font(.caption).foregroundStyle(Theme.secondary)
                }
                if family == .systemMedium, let sprints = last.sprints, let top = last.topSpeed {
                    Label("\(Format.speedKmh(top)) · \(sprints)×", systemImage: "bolt.fill")
                        .font(.caption.weight(.semibold)).foregroundStyle(Theme.secondary).lineLimit(1)
                        .accessibilityLabel("\(strings.topSpeed) \(Format.speedKmh(top)), \(strings.sprints) \(sprints)")
                        .privacySensitive()
                }
            } else {
                empty
            }
        }
        .foregroundStyle(Theme.text)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .combine)
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 3) {
            if let last {
                Text(main(last)).font(.headline).widgetAccentable().privacySensitive()
                if let bar = last.usualBar {
                    UsualRangeBar(bar: bar, height: 9)
                        .accessibilityElement()
                        .accessibilityLabel(last.distanceOfUsual.map(strings.ofUsualDistance) ?? strings.usual)
                        .privacySensitive()
                }
                Text(title(last)).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            } else {
                Text(strings.lastSession).font(.headline)
                empty.font(.caption).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// The player's usual range as a band and this session as a dot on it; opacity alone keeps them apart in one colour.
private struct UsualRangeBar: View {
    let bar: PlayerWidgetData.UsualBar
    let height: CGFloat

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            ZStack(alignment: .leading) {
                Capsule().fill(Color.primary.opacity(0.12))
                Capsule().fill(Color.primary.opacity(0.35))
                    .frame(width: max(height, width * (bar.high - bar.low)))
                    .offset(x: width * bar.low)
                Circle().fill(Theme.accent)
                    .frame(width: height + 4, height: height + 4)
                    .offset(x: min(max(0, width * bar.value - (height + 4) / 2), width - height - 4))
                    .widgetAccentable()
            }
            .frame(height: height)
            .frame(maxHeight: .infinity)
        }
        .frame(height: height + 4)
    }
}
#endif
