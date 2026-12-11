import AppCore
import SwiftUI
import WidgetKit

/// Today's readiness and suggested session; the same widget on the iPhone (home and lock screen)
/// and on Apple Watch (watch face and Smart Stack). The phone app computes the snapshot.
struct ReadinessWidget: Widget {
    static let kind = "FootballBuddyReadiness"
    /// H15 applies to the iPhone's widget only: opening the watch app does not refresh the snapshot.
    #if os(iOS)
    static let onPhone = true
    #else
    static let onPhone = false
    #endif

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

    /// Entries now, at midnight, 5:00, 11:00 and when today's match is over, so the stale state, the next match
    /// and the Smart Stack relevance change without the app; the app reloads the timeline whenever the data changes.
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
        if let end = snapshot?.nextMatch?.assumedEnd, end > now, let last = dates.max(), end < last {
            dates.append(end)
        }
        let entries = dates.sorted().map { date in
            ReadinessEntry(date: date, snapshot: snapshot, relevance: snapshot.map {
                TimelineEntryRelevance(score: Float($0.relevance(now: date, calendar: calendar, onPhone: ReadinessWidget.onPhone)), duration: 0)
            })
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct ReadinessWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: ReadinessEntry
    /// S12: the system redacts the views marked `privacySensitive` (score, level, signs, illness) where the player chose
    /// that; colours that tell the level go neutral then too.
    @Environment(\.redactionReasons) private var redactionReasons

    private var hidesPrivate: Bool { redactionReasons.contains(.privacy) }

    private var strings: WidgetStrings { .current }
    private var scoreStrings: ScoreStrings { L10n.score }

    /// "82 · Ready" with a number, else the level's word.
    private func headline(_ snapshot: ReadinessSnapshot) -> String {
        scoreStrings.headline(snapshot, widget: strings)
    }

    /// "Football readiness 82 out of 100, Ready, based on 4 of 4 signs. Light training" for VoiceOver; `nil` without a number.
    private func spokenScore(_ snapshot: ReadinessSnapshot) -> String? {
        if hidesPrivate { return spokenNeutral(snapshot) }
        return scoreStrings.widgetAccessibility(snapshot, widget: strings).map { "\($0) \(snapshot.adviceTitle)" }
    }

    /// `nil` when there is nothing to show or the snapshot is from another day.
    private var current: ReadinessSnapshot? {
        guard let snapshot = entry.snapshot, !snapshot.isStale(now: entry.date) else { return nil }
        return snapshot
    }

    var body: some View {
        content
            .widgetURL(URL(string: ReadinessSnapshot.widgetOpensCheckIn(entry.snapshot, now: entry.date, onPhone: ReadinessWidget.onPhone)
                           ? "footballbuddy://checkin" : "footballbuddy://today"))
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
        if hidesPrivate { return Theme.secondary }
        return switch level {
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
        if hidesPrivate { return Theme.secondary }
        return switch status {
        case .normal: Theme.accent
        case .deviation: Theme.warningFill
        case .insufficientData: Theme.secondary
        }
    }

    /// S12: while the system hides the private values, VoiceOver gets only what stays visible: "Readiness. Light training".
    private func spokenNeutral(_ snapshot: ReadinessSnapshot) -> String {
        "\(strings.readiness). \(snapshot.adviceTitle)"
    }

    /// "Readiness: Ready. 1 of 4 signs off your usual." for VoiceOver on the small accessory faces.
    private func spokenState(_ snapshot: ReadinessSnapshot) -> String {
        if hidesPrivate { return spokenNeutral(snapshot) }
        var parts = ["\(strings.readiness): \(strings.title(snapshot))", snapshot.adviceTitle]
        if snapshot.checkInDone && snapshot.signsCounted > 0 && !snapshot.isIll {
            parts.append(strings.signsLine(snapshot))
        }
        return parts.joined(separator: ". ")
    }

    #if os(iOS)
    private func statusName(_ status: ReadinessSnapshot.SignStatus) -> Text {
        switch status {
        case .normal: Text("Usual")
        case .deviation: Text("Off your usual")
        case .insufficientData: Text("Still learning")
        }
    }
    #endif

    private func matchOrCheckInLine(_ snapshot: ReadinessSnapshot) -> String {
        strings.matchOrCheckInLine(snapshot, now: entry.date, onPhone: ReadinessWidget.onPhone)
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
        if let s = current, let score = s.shownScore {
            Gauge(value: Double(score), in: 0...100) {
                Image(systemName: symbol(s))
            } currentValueLabel: {
                Text(String(score)).monospacedDigit()
            }
            .gaugeStyle(.accessoryCircularCapacity)
            .tint(levelColor(s.level))
            .widgetAccentable()
            .accessibilityLabel(spokenScore(s) ?? spokenState(s))
            .privacySensitive()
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
                .privacySensitive()
            } else {
                Image(systemName: "soccerball").font(.title3)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(current.map { spokenState($0) } ?? "\(strings.readiness): \(strings.openToUpdate)")
    }

    private var rectangular: some View {
        Group {
            if let s = current {
                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 4) {
                        Image(systemName: symbol(s))
                            .foregroundStyle(levelColor(s.level))
                            .widgetAccentable()
                            .accessibilityHidden(true)
                        Text(headline(s)).font(.headline).lineLimit(1)
                            .accessibilityLabel(Text(verbatim: spokenScore(s) ?? "\(strings.readiness): \(strings.title(s))"))
                    }
                    .privacySensitive()
                    ViewThatFits(in: .horizontal) {
                        Text(s.adviceTitle)
                        Text(strings.shortAdviceTitle(s))
                    }
                    .font(.body).lineLimit(1)
                    Text(matchOrCheckInLine(s)).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
            } else {
                stale.frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    /// One line of text: a hidden score would hide the suggestion too, so when redacted (S12) the line is the short
    /// suggestion alone.
    @ViewBuilder
    private var inline: some View {
        if let s = current {
            let short = strings.shortAdviceTitle(s)
            if hidesPrivate {
                Label(short, systemImage: "soccerball")
            } else {
                ViewThatFits {
                    Label("\(headline(s)) · \(s.adviceTitle)", systemImage: symbol(s))
                    Label("\(headline(s)) · \(short)", systemImage: symbol(s))
                    Label(short, systemImage: symbol(s))
                }
                .privacySensitive()
            }
        } else {
            Label(strings.openToUpdate, systemImage: "soccerball")
        }
    }

    #if os(watchOS)
    @ViewBuilder
    private var corner: some View {
        if let s = current, let score = s.shownScore {
            Text(String(score))
                .font(.title3.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(levelColor(s.level))
                .widgetAccentable()
                .privacySensitive()
                .widgetLabel(strings.shortAdviceTitle(s))
                .accessibilityLabel(spokenScore(s) ?? spokenState(s))
        } else {
            Image(systemName: current.map { symbol($0) } ?? "soccerball")
                .font(.title3.weight(.bold))
                .foregroundStyle(current.map { levelColor($0.level) } ?? Theme.accent)
                .widgetAccentable()
                .privacySensitive(current != nil)
                .widgetLabel(current.map { strings.shortAdviceTitle($0) } ?? strings.readiness)
                .accessibilityLabel(current.map { spokenState($0) } ?? "\(strings.readiness): \(strings.openToUpdate)")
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
            .minimumScaleFactor(0.75)
            .accessibilityLabel(Text(verbatim: spokenScore(snapshot) ?? "\(strings.readiness): \(strings.title(snapshot))"))
            .privacySensitive()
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
                        .privacySensitive(s.checkInDone)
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
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel(Text(strings.sign(sign.id)))
                            .accessibilityValue(s.points(of: sign.id).map { statusName(sign.status) + Text(verbatim: ", \(ReadinessScoring.signed($0))") }
                                                ?? statusName(sign.status))
                            .privacySensitive()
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
