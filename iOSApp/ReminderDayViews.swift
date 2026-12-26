import AppCore
import SwiftUI

extension ReminderDayMark.Item {
    var symbol: String {
        switch self {
        case .checkIn: "sun.max.fill"
        case .warmUp: "figure.flexibility"
        case .bedtime: "moon.fill"
        case .weeklyReview: "calendar"
        case .missedDay: "arrow.uturn.backward"
        }
    }

    var title: String {
        switch self {
        case .checkIn: String(localized: "Morning check-in")
        case .warmUp: String(localized: "FIFA 11+ on training days")
        case .bedtime: String(localized: "Bedtime")
        case .weeklyReview: L10n.weekReview.reminderToggle
        case .missedDay: MissedDayStrings.current.settingTitle
        }
    }
}

/// The label of a reminder's switch: its icon on the axis, its name and a few words on when.
struct ReminderRowLabel: View {
    let item: ReminderDayMark.Item
    var detail: String?

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: item.symbol)
                .foregroundStyle(Theme.accent)
                .frame(width: 24)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: item.title)
                if let detail {
                    Text(verbatim: detail).font(.footnote).foregroundStyle(Theme.secondary)
                }
            }
        }
    }
}

/// The day as an axis with an icon where each reminder that is on rings; the rules are behind its ⓘ.
struct ReminderDayAxis: View {
    @Environment(AppModel.self) private var model

    private static let rowHeight: CGFloat = 40
    private static let width: CGFloat = 44

    private var strings: ReminderDayStrings { ReminderDayStrings.strings(.current) }

    private var marks: [ReminderDayMark] {
        let s = model.settings
        return ReminderDay.marks(checkInHour: s.checkInReminderHour,
                                 warmUp: s.warmUpReminder ? model.plannedWarmUpReminders(now: Date()).first?.date : nil,
                                 bedtime: s.bedtimeReminder ? model.plannedBedtimeReminders(now: Date()).first?.date : nil,
                                 weeklyReview: s.weeklyReviewReminder ? model.nextWeeklyReviewDate : nil,
                                 missedDay: s.missedDayReminder, calendar: .current)
    }

    var body: some View {
        let marks = marks
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(verbatim: strings.title).font(.subheadline.weight(.semibold))
                Spacer(minLength: 0)
                InfoTextButton(title: strings.title, lines: rules)
                    .padding(.vertical, -12)
            }
            if marks.isEmpty {
                Text(verbatim: strings.noneOn).font(.footnote).foregroundStyle(Theme.secondary)
            } else {
                axis(marks)
            }
        }
        .padding(.vertical, 4)
    }

    private func axis(_ marks: [ReminderDayMark]) -> some View {
        let span = ReminderDay.span(marks)
        let length = span.upperBound - span.lowerBound
        // About one mark's width on the narrowest iPhone.
        let rows = ReminderDay.rows(marks, gap: length / 6)
        let height = CGFloat((rows.max() ?? 0) + 1) * Self.rowHeight
        return GeometryReader { geometry in
            let usable = geometry.size.width - Self.width
            ZStack(alignment: .bottomLeading) {
                Capsule().fill(Theme.divider).frame(height: 6).offset(y: -9)
                ForEach(Array(zip(marks, rows)), id: \.0.id) { mark, row in
                    VStack(spacing: 2) {
                        Text(verbatim: time(mark))
                            .font(.caption2.weight(.semibold))
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                        Image(systemName: mark.item.symbol)
                            .font(.caption)
                            .foregroundStyle(mark.conditional ? Theme.accent : Theme.onAccent)
                            .frame(width: 24, height: 24)
                            .background(mark.conditional ? Theme.card : Theme.accentFill, in: Circle())
                            .overlay(Circle().stroke(Theme.accentFill, lineWidth: mark.conditional ? 1.5 : 0))
                    }
                    .frame(width: Self.width)
                    .offset(x: usable * CGFloat(mark.minutes - span.lowerBound) / CGFloat(length),
                            y: -CGFloat(row) * Self.rowHeight)
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height, alignment: .bottomLeading)
        }
        .frame(height: height + 4)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(marks.map { "\($0.item.title) \(time($0))" }.joined(separator: ", "))
        .accessibilityIdentifier("reminders.axis")
    }

    private func time(_ mark: ReminderDayMark) -> String {
        ScheduleFormat.time(minutes: mark.clockMinutes, language: .current)
    }

    /// What the section's footer used to say, for every switch.
    private var rules: [String] {
        var lines = [
            String(localized: "Two hours before each team training (the evening before for one that starts at \(ScheduleFormat.time(minutes: FIFA11Plus.eveningBeforeLatestStart, language: .current)) or earlier), until you have done the warm-up twice that week."),
            String(localized: "30 minutes before the suggested bedtime, worked out from your sleep need and tomorrow's kickoff."),
            L10n.weekReview.reminderFooter,
            MissedDayStrings.current.settingFooter,
        ]
        if model.settings.checkInReminderHour != nil, !model.settings.checkInHourChosen, let wake = model.usualWakeMinutes {
            lines.append(String(localized: "Follows when you usually wake up (\(ScheduleFormat.time(minutes: wake, language: .current))). Change the time to set it yourself."))
        }
        if model.settings.weeklyReviewReminder, model.settings.weeklyReviewMinutes == nil, let next = model.nextWeeklyReviewDate {
            let c = Calendar.current.dateComponents([.hour, .minute], from: next)
            lines.append(L10n.weekReview.reminderFollows(ScheduleFormat.time(minutes: (c.hour ?? 19) * 60 + (c.minute ?? 0), language: .current)))
        }
        return lines
    }
}
