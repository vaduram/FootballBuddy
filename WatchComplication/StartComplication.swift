import SwiftUI
import WidgetKit

/// Watch face complication and Smart Stack widget that only opens the app: there is nothing
/// to show before a session starts, so the timeline is a single static entry.
struct StartComplication: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "FootballBuddyStart", provider: StartProvider()) { _ in
            StartComplicationView()
        }
        .configurationDisplayName("Football Buddy")
        .description("Start a match or training.")
        .supportedFamilies([.accessoryCircular, .accessoryCorner, .accessoryRectangular, .accessoryInline])
    }
}

struct StartEntry: TimelineEntry {
    let date: Date
}

struct StartProvider: TimelineProvider {
    func placeholder(in context: Context) -> StartEntry {
        StartEntry(date: Date())
    }

    func getSnapshot(in context: Context, completion: @escaping (StartEntry) -> Void) {
        completion(StartEntry(date: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StartEntry>) -> Void) {
        completion(Timeline(entries: [StartEntry(date: Date())], policy: .never))
    }
}

struct StartComplicationView: View {
    @Environment(\.widgetFamily) private var family

    var body: some View {
        content
            .containerBackground(for: .widget) { Color.clear }
    }

    @ViewBuilder
    private var content: some View {
        switch family {
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                ball.font(.title2)
            }
        case .accessoryCorner:
            ball
                .font(.title3)
                .widgetLabel("Football Buddy")
        case .accessoryRectangular:
            HStack(spacing: 8) {
                ball.font(.title2).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 0) {
                    Text("Football Buddy").font(.headline)
                    Text("Start")
                        .foregroundStyle(Theme.accent)
                        .widgetAccentable()
                }
                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Start a session with Football Buddy"))
        case .accessoryInline:
            Label("Football Buddy · Start", systemImage: "soccerball")
        default:
            ball
        }
    }

    private var ball: some View {
        Image(systemName: "soccerball")
            .foregroundStyle(Theme.accent)
            .widgetAccentable()
            .accessibilityLabel(Text("Start a session with Football Buddy"))
    }
}
