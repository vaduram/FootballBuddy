import AppCore
import SwiftUI
import WidgetKit

struct PlayerWidgetEntry: TimelineEntry {
    let date: Date
    let data: PlayerWidgetData?
}

/// The week moves on at midnight without the app.
struct PlayerWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> PlayerWidgetEntry { PlayerWidgetEntry(date: Date(), data: .sample()) }

    func getSnapshot(in context: Context, completion: @escaping (PlayerWidgetEntry) -> Void) {
        completion(PlayerWidgetEntry(date: Date(), data: PlayerWidgetStore.load() ?? (context.isPreview ? .sample() : nil)))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PlayerWidgetEntry>) -> Void) {
        let now = Date()
        let calendar = Calendar.current
        let data = PlayerWidgetStore.load()
        let midnights = (1...7).compactMap { calendar.date(byAdding: .day, value: $0, to: calendar.startOfDay(for: now)) }
        completion(Timeline(entries: ([now] + midnights).map { PlayerWidgetEntry(date: $0, data: data) }, policy: .atEnd))
    }
}

private struct PlayerWidgetBackground: ViewModifier {
    @Environment(\.widgetFamily) private var family

    func body(content: Content) -> some View {
        content.containerBackground(for: .widget) {
            if family == .accessoryRectangular { Color.clear } else { Theme.surface }
        }
    }
}

struct WeekWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: PlayerWidgetStore.weekKind, provider: PlayerWidgetProvider()) { entry in
            WeekEntryView(entry: entry)
                .widgetURL(URL(string: "footballbuddy://week"))
                .modifier(PlayerWidgetBackground())
        }
        .configurationDisplayName(PlayerWidgetStrings.current.myWeek)
        .description(PlayerWidgetStrings.current.myWeekDescription)
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}

private struct WeekEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PlayerWidgetEntry

    var body: some View { WeekWidgetView(data: entry.data, now: entry.date, family: family) }
}

struct LastSessionWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: PlayerWidgetStore.lastSessionKind, provider: PlayerWidgetProvider()) { entry in
            LastSessionEntryView(entry: entry)
                .widgetURL(URL(string: "footballbuddy://session" + (entry.data?.last.map { "?id=\($0.id.uuidString)" } ?? "")))
                .modifier(PlayerWidgetBackground())
        }
        .configurationDisplayName(PlayerWidgetStrings.current.lastSession)
        .description(PlayerWidgetStrings.current.lastSessionDescription)
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}

private struct LastSessionEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PlayerWidgetEntry

    var body: some View { LastSessionWidgetView(data: entry.data, family: family) }
}
