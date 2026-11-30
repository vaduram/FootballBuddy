import AppCore
import SwiftUI
import WidgetKit

/// Today's readiness and suggested session; the same widget on the iPhone (home and lock screen)
/// and on Apple Watch (watch face and Smart Stack). The phone app computes the snapshot.
struct ReadinessWidget: Widget {
    static let kind = "FootballBuddyReadiness"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: ReadinessProvider()) { entry in
            ReadinessWidgetView(entry: entry)
        }
        .configurationDisplayName(WidgetStrings.current.readiness)
        .description(Text("widget.readiness.description"))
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

struct ReadinessEntry: TimelineEntry {
    let date: Date
    let snapshot: ReadinessSnapshot?
    let relevance: TimelineEntryRelevance?
}

struct ReadinessProvider: TimelineProvider {
    func placeholder(in context: Context) -> ReadinessEntry {
        ReadinessEntry(date: Date(), snapshot: ReadinessSnapshot.sample(), relevance: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (ReadinessEntry) -> Void) {
        let stored = ReadinessSnapshotStore.load()
        completion(ReadinessEntry(date: Date(), snapshot: stored ?? (context.isPreview ? ReadinessSnapshot.sample() : nil), relevance: nil))
    }

    /// Entries now, at midnight, 5:00 and 11:00 so the stale state and the Smart Stack relevance change
    /// without the app; the app reloads the timeline whenever the data changes.
    func getTimeline(in context: Context, completion: @escaping (Timeline<ReadinessEntry>) -> Void) {
        let now = Date()
        let calendar = Calendar.current
        let snapshot = ReadinessSnapshotStore.load()
        var dates = [now]
        for hour in [0, 5, 11] {
            if let date = calendar.nextDate(after: now, matching: DateComponents(hour: hour, minute: 0), matchingPolicy: .nextTime) {
                dates.append(date)
            }
        }
        let entries = dates.sorted().map { date in
            ReadinessEntry(date: date, snapshot: snapshot, relevance: snapshot.map {
                TimelineEntryRelevance(score: Float($0.relevance(now: date, calendar: calendar)), duration: 0)
            })
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct ReadinessWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: ReadinessEntry

    private var strings: WidgetStrings { .current }
    private var scoreStrings: ScoreStrings { L10n.score }

    /// "82 · Ready" with a number, else the level's word.
    private func headline(_ snapshot: ReadinessSnapshot) -> String {
        scoreStrings.headline(snapshot, widget: strings)
    }

    /// `nil` when there is nothing to show or the snapshot is from another day.
    private var current: ReadinessSnapshot? {
        guard let snapshot = entry.snapshot, !snapshot.isStale(now: entry.date) else { return nil }
        return snapshot
    }

    var body: some View {
        content
            .widgetURL(URL(string: (current?.checkInDone ?? true) ? "footballbuddy://today" : "footballbuddy://checkin"))
            .containerBackground(for: .widget) { background }
    }

    @ViewBuilder
    private var background: some View {
        #if os(iOS)
        switch family {
        case .systemSmall, .systemMedium: Theme.surface
        default: Color.clear
        }
        #else
        Color.clear
        #endif
    }

    @ViewBuilder
    private var content: some View {
        switch family {
        #if os(iOS)
        case .systemSmall: small
        case .systemMedium: medium
        #endif
        #if os(watchOS)
        case .accessoryCorner: corner
        #endif
        case .accessoryCircular: circular
        case .accessoryInline: inline
        default: rectangular
        }
    }

    // MARK: Shared pieces

    private func levelColor(_ level: ReadinessSnapshot.Level) -> Color {
        switch level {
        case .green: Theme.accentFill
        case .orange: Theme.warningFill
        case .red: Theme.heartFill
        case .unknown: Theme.secondary
        }
    }

    private func levelSymbol(_ level: ReadinessSnapshot.Level) -> String {
        switch level {
        case .green: "checkmark"
        case .orange: "minus"
        case .red: "exclamationmark"
        case .unknown: "hourglass"
        }
    }

    /// The level's symbol, or a bed on a day marked ill (as the Today badge).
    private func symbol(_ snapshot: ReadinessSnapshot) -> String {
        snapshot.isIll ? "bed.double.fill" : levelSymbol(snapshot.level)
    }

    private func statusSymbol(_ status: ReadinessSnapshot.SignStatus) -> String {
        switch status {
        case .normal: "checkmark.circle.fill"
        case .deviation: "exclamationmark.triangle.fill"
        case .insufficientData: "hourglass"
        }
    }

    private func statusColor(_ status: ReadinessSnapshot.SignStatus) -> Color {
        switch status {
        case .normal: Theme.accent
        case .deviation: Theme.warningFill
        case .insufficientData: Theme.secondary
        }
    }

    private func matchOrCheckInLine(_ snapshot: ReadinessSnapshot) -> String {
        if !snapshot.checkInDone {
            return "\(strings.checkInPrompt) · \(strings.checkInAction)"
        }
        if let match = snapshot.nextMatch, let days = snapshot.daysToNextMatch(now: entry.date) {
            return strings.matchLine(match, days: days)
        }
        return strings.noMatchPlanned
    }

    @ViewBuilder
    private var stale: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(strings.readiness).font(.headline)
            Text(strings.openToUpdate).font(.caption).foregroundStyle(.secondary)
        }
    }

    // MARK: Accessory (lock screen, watch face, Smart Stack)

    @ViewBuilder
    private var circular: some View {
        if let s = current, let score = s.score, !s.isIll {
            Gauge(value: Double(score), in: 0...100) {
                Image(systemName: symbol(s))
            } currentValueLabel: {
                Text(String(score)).monospacedDigit()
            }
            .gaugeStyle(.accessoryCircularCapacity)
            .tint(levelColor(s.level))
            .widgetAccentable()
            .accessibilityLabel(scoreStrings.widgetAccessibility(s, widget: strings) ?? strings.title(s))
        } else {
            levelCircle
        }
    }

    private var levelCircle: some View {
        ZStack {
            AccessoryWidgetBackground()
            if let s = current {
                VStack(spacing: 0) {
                    Image(systemName: symbol(s))
                        .font(.title3.weight(.bold))
                        .foregroundStyle(levelColor(s.level))
                        .widgetAccentable()
                    if s.signsCounted > 0 && !s.isIll {
                        Text("\(s.signsOff)/\(s.signsCounted)").font(.caption2).monospacedDigit()
                    }
                }
            } else {
                Image(systemName: "soccerball").font(.title3)
            }
        }
        .accessibilityLabel(current.map { strings.title($0) } ?? strings.openToUpdate)
    }

    private var rectangular: some View {
        Group {
            if let s = current {
                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 4) {
                        Image(systemName: symbol(s))
                            .foregroundStyle(levelColor(s.level))
                            .widgetAccentable()
                        Text(headline(s)).font(.headline).lineLimit(1)
                    }
                    Text(s.adviceTitle).font(.body).lineLimit(1)
                    Text(matchOrCheckInLine(s)).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                stale.frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    @ViewBuilder
    private var inline: some View {
        if let s = current {
            Label("\(headline(s)) · \(s.adviceTitle)", systemImage: symbol(s))
        } else {
            Label(strings.openToUpdate, systemImage: "soccerball")
        }
    }

    #if os(watchOS)
    @ViewBuilder
    private var corner: some View {
        if let s = current, let score = s.score, !s.isIll {
            Text(String(score))
                .font(.title3.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(levelColor(s.level))
                .widgetAccentable()
                .widgetLabel("\(strings.title(s)) · \(s.adviceTitle)")
                .accessibilityLabel(scoreStrings.widgetAccessibility(s, widget: strings) ?? strings.title(s))
        } else {
            Image(systemName: current.map { symbol($0) } ?? "soccerball")
                .font(.title3.weight(.bold))
                .foregroundStyle(current.map { levelColor($0.level) } ?? Theme.accent)
                .widgetAccentable()
                .widgetLabel(current.map { "\(strings.title($0)) · \($0.adviceTitle)" } ?? strings.readiness)
        }
    }
    #endif

    // MARK: Home screen (iPhone)

    #if os(iOS)
    private func badge(_ snapshot: ReadinessSnapshot) -> some View {
        let level = snapshot.level
        return Label(headline(snapshot), systemImage: symbol(snapshot))
            .font(.caption.weight(.bold))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(levelColor(level), in: Capsule())
            .foregroundStyle(level == .unknown ? Theme.text : Theme.onAccent)
            .lineLimit(1)
    }

    private var small: some View {
        Group {
            if let s = current {
                VStack(alignment: .leading, spacing: 6) {
                    badge(s)
                    Spacer(minLength: 0)
                    Text(strings.today.uppercased()).font(.caption2.weight(.bold)).foregroundStyle(Theme.secondary)
                    Text(s.adviceTitle).font(.headline).foregroundStyle(Theme.text).lineLimit(2).minimumScaleFactor(0.8)
                    Text(s.checkInDone ? strings.signsLine(s) : strings.checkInPrompt)
                        .font(.caption).foregroundStyle(s.checkInDone ? Theme.secondary : Theme.accent).lineLimit(2)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            } else {
                stale.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        }
    }

    private var medium: some View {
        Group {
            if let s = current {
                HStack(alignment: .top, spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        badge(s)
                        Spacer(minLength: 0)
                        Text(strings.today.uppercased()).font(.caption2.weight(.bold)).foregroundStyle(Theme.secondary)
                        Text(s.adviceTitle).font(.headline).foregroundStyle(Theme.text).lineLimit(2)
                        Text(matchOrCheckInLine(s)).font(.caption)
                            .foregroundStyle(s.checkInDone ? Theme.secondary : Theme.accent).lineLimit(2)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(s.signs, id: \.id) { sign in
                            HStack(spacing: 6) {
                                Image(systemName: statusSymbol(sign.status))
                                    .foregroundStyle(statusColor(sign.status))
                                    .frame(width: 16)
                                Text(strings.sign(sign.id)).font(.caption).foregroundStyle(Theme.text).lineLimit(1)
                                Spacer(minLength: 4)
                                if let points = s.points(of: sign.id) {
                                    Text(ReadinessScoring.signed(points))
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(Theme.text)
                                        .monospacedDigit()
                                }
                            }
                        }
                        if let ratio = s.loadRatio {
                            Text(strings.loadOfUsual(Int((ratio * 100).rounded())))
                                .font(.caption2).foregroundStyle(Theme.secondary).lineLimit(1)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
            } else {
                stale.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        }
    }
    #endif
}
