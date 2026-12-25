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
        case .accessoryRectangular:
            VStack(spacing: 4) {
                if data == nil {
                    empty
                } else {
                    WeekDaysRow(days: week.days, today: now)
                    WeekGoalStrip(goals: Array(week.goals.prefix(3)), size: 6)
                }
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

/// The last match or training in numbers, private on a locked phone where the player chose that (S12).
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
        last.date.formatted(.dateTime.weekday(.abbreviated).day().month(.defaultDigits))
    }

    private func minutes(_ last: PlayerWidgetData.Last) -> String { "\(Int((last.seconds / 60).rounded())) min" }

    /// The big number: the distance, or the time without GPS.
    private func main(_ last: PlayerWidgetData.Last) -> String { last.meters.map { Format.kilometers($0) } ?? minutes(last) }

    var body: some View {
        switch family {
        case .systemMedium: medium
        case .accessoryRectangular: rectangular
        default: small
        }
    }

    private var heading: some View {
        WidgetHeading(title: strings.lastSession, symbol: "chart.bar.fill", tint: Theme.accent)
    }

    private var empty: some View {
        Text(data == nil ? WidgetStrings.current.openToUpdate : strings.noSessionYet).font(.headline)
    }

    private func headline(_ last: PlayerWidgetData.Last) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(main(last)).font(.title2.weight(.heavy)).monospacedDigit().foregroundStyle(Theme.text)
                .lineLimit(1).minimumScaleFactor(0.6).widgetAccentable().privacySensitive()
            Text(title(last)).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.text).lineLimit(1).minimumScaleFactor(0.8)
            Text(day(last)).font(.caption).foregroundStyle(Theme.secondary).lineLimit(1)
        }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 4) {
            heading
            Spacer(minLength: 0)
            if let last {
                headline(last)
                if let sprints = last.sprints, let top = last.topSpeed {
                    Label("\(Format.speedKmh(top)) · \(sprints)×", systemImage: "bolt.fill")
                        .font(.caption.weight(.semibold)).foregroundStyle(Theme.secondary).lineLimit(1).minimumScaleFactor(0.7)
                        .accessibilityLabel("\(strings.topSpeed) \(Format.speedKmh(top)), \(strings.sprints) \(sprints)")
                        .privacySensitive()
                }
            } else {
                empty.foregroundStyle(Theme.text)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var medium: some View {
        VStack(alignment: .leading, spacing: 4) {
            heading
            Spacer(minLength: 0)
            if let last {
                HStack(alignment: .bottom, spacing: 16) {
                    headline(last).frame(maxWidth: .infinity, alignment: .leading)
                    VStack(spacing: 5) {
                        if last.meters != nil { row(strings.time, minutes(last)) }
                        if let top = last.topSpeed { row(strings.topSpeed, Format.speedKmh(top)) }
                        if let sprints = last.sprints { row(strings.sprints, String(sprints)) }
                    }
                    .frame(width: 150)
                }
                if let share = last.distanceOfUsual {
                    Text(strings.ofUsualDistance(share)).font(.caption).foregroundStyle(Theme.accent).lineLimit(1)
                        .padding(.top, 2).privacySensitive()
                }
            } else {
                empty.foregroundStyle(Theme.text)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func row(_ name: String, _ value: String) -> some View {
        HStack(spacing: 6) {
            Text(name).font(.caption).foregroundStyle(Theme.secondary).lineLimit(1).minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(value).font(.caption.weight(.bold)).monospacedDigit().foregroundStyle(Theme.text).lineLimit(1)
                .fixedSize(horizontal: true, vertical: false).privacySensitive()
        }
        .accessibilityElement(children: .combine)
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 1) {
            if let last {
                Text(main(last)).font(.headline).widgetAccentable().privacySensitive()
                Text(title(last)).font(.body).lineLimit(1)
                Text(day(last)).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            } else {
                Text(strings.lastSession).font(.headline)
                empty.font(.caption).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
#endif
