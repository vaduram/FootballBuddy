#if os(iOS)
import AppCore
import SwiftUI
import WidgetKit

/// Monday to Sunday as circles: what was done is filled, what is planned is dashed. The app's week strip and the widget's.
struct WeekDaysRow: View {
    let days: [WeekDayMark]
    /// Ringed in the strip; `nil` for a week that is over.
    var today: Date? = nil
    /// Empty places after the days, so that a second, shorter row lines up with the first.
    var spacers = 0

    @Environment(\.widgetRenderingMode) private var rendering

    var body: some View {
        HStack(spacing: 4) {
            ForEach(days) { day in
                VStack(spacing: 5) {
                    circle(day)
                        .aspectRatio(1, contentMode: .fit)
                        .frame(maxWidth: 40)
                        .overlay {
                            Image(systemName: symbol(day.kind))
                                .resizable()
                                .scaledToFit()
                                .fontWeight(.semibold)
                                .scaleEffect(0.5)
                                .foregroundStyle(ink(day))
                        }
                        .overlay {
                            if isToday(day) {
                                Circle().stroke(Color.primary, lineWidth: 2).padding(-2.5)
                            }
                        }
                        .frame(maxWidth: .infinity)
                    Text(day.day.formatted(.dateTime.weekday(.narrow)))
                        .font(.caption2.weight(isToday(day) ? .heavy : .regular))
                        .foregroundStyle(isToday(day) ? Color.primary : Color.secondary)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: day.day.formatted(.dateTime.weekday(.wide))))
                .accessibilityValue(Text(verbatim: words(day)))
            }
            ForEach(0..<spacers, id: \.self) { _ in
                Color.clear.frame(height: 1).frame(maxWidth: .infinity)
            }
        }
        .padding(.top, 3)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }

    private func isToday(_ day: WeekDayMark) -> Bool {
        today.map { Calendar.current.isDate(day.day, inSameDayAs: $0) } ?? false
    }

    /// Tinted and lock screen widgets draw everything in one colour, so only the opacity tells a fill from its icon there.
    private var oneColour: Bool { rendering != .fullColor }

    private func color(_ kind: WeekDayMark.Kind) -> Color {
        switch kind {
        case .match: Theme.accentFill
        case .training: Theme.seriesA
        case .run: Theme.seriesB
        case .extra: Theme.heartFill
        case .nothing, .ahead: Theme.divider
        }
    }

    @ViewBuilder
    private func circle(_ day: WeekDayMark) -> some View {
        if !day.kind.isActive {
            Circle().strokeBorder(oneColour ? Color.primary.opacity(0.25) : Theme.divider, lineWidth: 1.5)
        } else if day.isPlanned && day.kind != .match {
            Circle().strokeBorder(oneColour ? Color.primary.opacity(0.7) : color(day.kind),
                                  style: StrokeStyle(lineWidth: 1.5, dash: [3, 2.5]))
        } else {
            Circle()
                .fill(oneColour ? Color.primary.opacity(0.35) : color(day.kind).opacity(day.kind == .match ? 1 : 0.35))
                .widgetAccentable()
        }
    }

    private func ink(_ day: WeekDayMark) -> Color {
        if !day.kind.isActive { return .secondary }
        if day.kind == .match && !oneColour { return Theme.onAccent }
        return .primary
    }

    private func words(_ day: WeekDayMark) -> String {
        let title: String = switch day.kind {
        case .match: SessionKind.match.title
        case .training: SessionKind.training.title
        case .run: WorkoutActivity.running.title()
        case .extra(let activity): activity.title()
        case .nothing: L10n.weekReview.noSessions
        case .ahead: "–"
        }
        return day.isPlanned ? "\(title), \(PlayerWidgetStrings.current.planned)" : title
    }

    private func symbol(_ kind: WeekDayMark.Kind) -> String {
        switch kind {
        case .match: "soccerball"
        case .training: "figure.soccer"
        case .run: "figure.run"
        case .extra(let activity):
            switch activity {
            case .gymStrength, .gymUpperCore: "dumbbell.fill"
            case .swimming: "figure.pool.swim"
            case .cycling: "figure.outdoor.cycle"
            case .mobility: "figure.flexibility"
            case .easyRun, .intervals: "figure.run"
            }
        case .nothing, .ahead: "minus"
        }
    }
}

extension ActivitySlot {
    var symbol: String {
        switch self {
        case .strength: "dumbbell"
        case .conditioning: "figure.run"
        case .upperCore: "figure.strengthtraining.traditional"
        case .mobility: "figure.yoga"
        }
    }
}

/// One circle for every planned session, filled as they get done.
struct WeekGoalDots: View {
    let done: Int
    let planned: Int
    var size: CGFloat = 14

    var body: some View {
        HStack(spacing: size * 0.35) {
            ForEach(0..<min(max(planned, done), 7), id: \.self) { index in
                if index < done {
                    Circle().fill(Theme.accent).frame(width: size, height: size).widgetAccentable()
                } else {
                    Circle().strokeBorder(Color.primary.opacity(0.35), lineWidth: 1.5).frame(width: size, height: size)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: L10n.plans().doneOf(done, planned)))
    }
}

/// A line for each kind of extra: its icon, name and circles.
struct WeekGoalRows: View {
    let goals: [WeekGoal]

    var body: some View {
        VStack(spacing: 8) {
            ForEach(goals) { goal in
                HStack(spacing: 8) {
                    Image(systemName: goal.slot.symbol)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.secondary)
                        .frame(width: 22)
                        .accessibilityHidden(true)
                    Text(verbatim: L10n.plans().slotTitle(goal.slot)).font(.subheadline)
                    Spacer(minLength: 8)
                    WeekGoalDots(done: goal.done, planned: goal.planned)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

/// The same side by side and without names, for the widget.
struct WeekGoalStrip: View {
    let goals: [WeekGoal]
    var size: CGFloat = 10

    var body: some View {
        HStack(spacing: size) {
            ForEach(goals) { goal in
                HStack(spacing: 4) {
                    Image(systemName: goal.slot.symbol).font(.caption2.weight(.semibold)).accessibilityHidden(true)
                    WeekGoalDots(done: goal.done, planned: goal.planned, size: size)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel(Text(verbatim: "\(L10n.plans().slotTitle(goal.slot)): \(L10n.plans().doneOf(goal.done, goal.planned))"))
            }
        }
    }
}
#endif
