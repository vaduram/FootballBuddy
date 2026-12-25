import AppCore
import SwiftUI
import WidgetKit

/// The next match on the iPhone and the watch, from the readiness snapshot both already have.
struct MatchWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "FootballBuddyMatch", provider: MatchProvider()) { entry in
            MatchEntryView(entry: entry)
        }
        .configurationDisplayName(WidgetStrings.current.nextMatch)
        .description(PlayerWidgetStrings.current.matchDescription)
        .supportedFamilies(Self.families)
    }

    private static var families: [WidgetFamily] {
        #if os(watchOS)
        [.accessoryRectangular, .accessoryCircular, .accessoryCorner, .accessoryInline]
        #else
        [.systemSmall, .systemMedium, .accessoryRectangular, .accessoryCircular, .accessoryInline]
        #endif
    }
}

private struct MatchEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: ReadinessEntry

    var body: some View {
        MatchWidgetView(snapshot: entry.snapshot, now: entry.date, family: family)
            .widgetURL(URL(string: "footballbuddy://matches"))
            .containerBackground(for: .widget) {
                #if os(iOS)
                switch family {
                case .systemSmall, .systemMedium: Theme.surface
                default: Color.clear
                }
                #else
                Color.clear
                #endif
            }
    }
}

struct MatchProvider: TimelineProvider {
    func placeholder(in context: Context) -> ReadinessEntry {
        ReadinessEntry(date: Date(), snapshot: .sample(), relevance: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (ReadinessEntry) -> Void) {
        completion(ReadinessEntry(date: Date(), snapshot: ReadinessSnapshotStore.load() ?? (context.isPreview ? .sample() : nil), relevance: nil))
    }

    /// Now, the next seven midnights and the end of either known match, so the count goes down without the app.
    func getTimeline(in context: Context, completion: @escaping (Timeline<ReadinessEntry>) -> Void) {
        let now = Date()
        let calendar = Calendar.current
        let snapshot = ReadinessSnapshotStore.load()
        let midnights = (1...7).compactMap { calendar.date(byAdding: .day, value: $0, to: calendar.startOfDay(for: now)) }
        let last = midnights.last ?? now
        let ends = [snapshot?.nextMatch, snapshot?.followingMatch].compactMap { $0?.assumedEnd }.filter { $0 > now && $0 < last }
        let entries = ([now] + midnights + ends).sorted().map { date in
            let score: Float = switch snapshot?.daysToNextMatch(now: date, calendar: calendar) {
            case 0: 90
            case 1: 50
            default: 10
            }
            return ReadinessEntry(date: date, snapshot: snapshot, relevance: TimelineEntryRelevance(score: score, duration: 0))
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}
