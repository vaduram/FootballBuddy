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

extension PlayerWidgetData.Mark {
    var symbol: String {
        switch self {
        case .match: "soccerball"
        case .team: "person.3.fill"
        case .strength: "dumbbell"
        case .upperBody: "figure.strengthtraining.traditional"
        case .run: "figure.run"
        case .intervals: "stopwatch"
        case .mobility: "figure.yoga"
        case .swimming: "figure.pool.swim"
        case .cycling: "figure.outdoor.cycle"
        case .other: "circle.fill"
        }
    }

    /// The colours of the week on the Training tab.
    var tint: Color {
        switch self {
        case .match, .run, .intervals: Theme.heart
        case .team: Theme.accent
        case .strength, .upperBody: Theme.seriesB
        case .mobility: Theme.sleepDeep
        case .swimming, .cycling, .other: Theme.secondary
        }
    }
}

/// The next seven days: medium as a strip with today in words, small as the next three days, the lock screen as today and tomorrow.
struct WeekWidgetView: View {
    let data: PlayerWidgetData?
    let now: Date
    let family: WidgetFamily

    private var strings: PlayerWidgetStrings { .current }
    private var shared: WidgetStrings { .current }
    private var days: [PlayerWidgetData.Day] { data?.upcoming(now: now) ?? [] }

    private func words(_ day: PlayerWidgetData.Day) -> String {
        day.items.isEmpty ? strings.freeDay : day.items.map(\.title).joined(separator: ", ")
    }

    private func dayName(_ day: PlayerWidgetData.Day) -> String {
        let calendar = Calendar.current
        let distance = calendar.dateComponents([.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: day.date)).day ?? 0
        return distance < 2 ? shared.inDays(distance).firstUppercased : day.date.formatted(.dateTime.weekday(.wide)).firstUppercased
    }

    var body: some View {
        switch family {
        case .systemMedium: medium
        case .accessoryRectangular: rectangular
        default: small
        }
    }

    private var medium: some View {
        VStack(alignment: .leading, spacing: 8) {
            WidgetHeading(title: strings.myWeek, symbol: "calendar", tint: Theme.accent)
            if days.isEmpty {
                Text(shared.openToUpdate).font(.headline).foregroundStyle(Theme.text)
            } else {
                HStack(spacing: 2) {
                    ForEach(days, id: \.date) { day in
                        column(day)
                    }
                }
                .accessibilityHidden(true)
                Spacer(minLength: 0)
                lines(2)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func column(_ day: PlayerWidgetData.Day) -> some View {
        let isToday = Calendar.current.isDate(day.date, inSameDayAs: now)
        return VStack(spacing: 4) {
            Text(day.date.formatted(.dateTime.weekday(.abbreviated)))
                .font(.caption2.weight(.bold))
                .foregroundStyle(isToday ? Theme.accent : Theme.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            if let mark = day.items.first?.mark {
                Image(systemName: mark.symbol)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(mark.tint)
                    .frame(width: 28, height: 28)
                    .background(mark.tint.opacity(0.2), in: Circle())
                    .widgetAccentable()
            } else {
                Circle().fill(Theme.divider).frame(width: 7, height: 7).frame(width: 28, height: 28)
            }
        }
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity)
        .background(isToday ? Theme.divider.opacity(0.6) : Color.clear, in: RoundedRectangle(cornerRadius: 10))
    }

    /// "Today: Team training 18:00": today and the next busy day after it.
    private func lines(_ count: Int) -> some View {
        let today = days.first
        let later = days.dropFirst().first { !$0.items.isEmpty }
        return VStack(alignment: .leading, spacing: 2) {
            ForEach([today, later].compactMap { $0 }.prefix(count), id: \.date) { day in
                (Text(verbatim: dayName(day) + ": ").foregroundStyle(Theme.secondary) + Text(verbatim: words(day)).foregroundStyle(Theme.text))
                    .font(.caption)
                    .lineLimit(1)
            }
        }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 6) {
            WidgetHeading(title: strings.myWeek, symbol: "calendar", tint: Theme.accent)
            if days.isEmpty {
                Text(shared.openToUpdate).font(.headline).foregroundStyle(Theme.text)
            } else {
                ForEach(days.prefix(3), id: \.date) { day in
                    HStack(spacing: 8) {
                        Image(systemName: day.items.first?.mark.symbol ?? "moon.zzz")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(day.items.first?.mark.tint ?? Theme.secondary)
                            .frame(width: 20)
                            .widgetAccentable()
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 0) {
                            Text(dayName(day)).font(.caption2).foregroundStyle(Theme.secondary).lineLimit(1)
                            Text(words(day)).font(.caption.weight(.semibold)).foregroundStyle(Theme.text).lineLimit(1)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 1) {
            if days.isEmpty {
                Text(strings.myWeek).font(.headline)
                Text(shared.openToUpdate).font(.caption).foregroundStyle(.secondary)
            } else {
                ForEach(days.prefix(3), id: \.date) { day in
                    Label("\(dayName(day)): \(words(day))", systemImage: day.items.first?.mark.symbol ?? "moon.zzz")
                        .font(.caption)
                        .lineLimit(1)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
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
