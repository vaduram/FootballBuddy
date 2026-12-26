import Foundation

/// The settings screen's picture of a day with its reminders. It only places times the schedulers already worked out on an
/// axis; it decides nothing about when or whether a reminder comes.
public struct ReminderDayMark: Sendable, Hashable, Identifiable {
    public enum Item: String, Sendable, CaseIterable {
        case checkIn, warmUp, bedtime, weeklyReview, missedDay
    }

    public var item: Item
    /// Minutes after the midnight the axis starts at; a bedtime after midnight is above 1440.
    public var minutes: Int
    /// Comes only when something was missed.
    public var conditional: Bool

    public var id: Int { minutes * 10 + (Item.allCases.firstIndex(of: item) ?? 0) }
    /// The time of day to print.
    public var clockMinutes: Int { minutes % (24 * 60) }
}

public enum ReminderDay {
    /// A bedtime reminder earlier than this belongs to the end of the evening, not to the start of the day.
    static let nightEndsMinutes = 4 * 60

    /// The marks of the reminders that are on, in time order. A `nil` time means off or nothing planned.
    public static func marks(checkInHour: Int?, warmUp: Date?, bedtime: Date?, weeklyReview: Date?, missedDay: Bool,
                             calendar: Calendar) -> [ReminderDayMark] {
        func minutes(_ date: Date) -> Int {
            let time = calendar.dateComponents([.hour, .minute], from: date)
            return (time.hour ?? 0) * 60 + (time.minute ?? 0)
        }
        var marks: [ReminderDayMark] = []
        func add(_ item: ReminderDayMark.Item, _ minutes: Int?, conditional: Bool = false) {
            if let minutes { marks.append(ReminderDayMark(item: item, minutes: minutes, conditional: conditional)) }
        }
        add(.checkIn, checkInHour.map { $0 * 60 })
        add(.warmUp, warmUp.map(minutes))
        add(.bedtime, bedtime.map(minutes).map { $0 < nightEndsMinutes ? $0 + 24 * 60 : $0 })
        add(.weeklyReview, weeklyReview.map(minutes))
        if missedDay {
            add(.missedDay, BreakMissed.morningHour * 60, conditional: true)
            add(.missedDay, BreakMissed.eveningHour * 60, conditional: true)
        }
        return marks.sorted { $0.minutes != $1.minutes ? $0.minutes < $1.minutes : $0.id < $1.id }
    }

    /// 6:00 to 24:00, widened to hold every mark.
    public static func span(_ marks: [ReminderDayMark]) -> ClosedRange<Int> {
        let first = marks.map(\.minutes).min() ?? 6 * 60, last = marks.map(\.minutes).max() ?? 24 * 60
        return min(6 * 60, first / 60 * 60)...max(24 * 60, (last + 59) / 60 * 60)
    }

    /// A row for each mark (0 is the one on the axis) so that two marks closer than `gap` minutes do not cover each other.
    /// `marks` are in time order.
    public static func rows(_ marks: [ReminderDayMark], gap: Int) -> [Int] {
        var lastInRow: [Int] = []
        return marks.map { mark in
            if let row = lastInRow.firstIndex(where: { mark.minutes - $0 >= gap }) {
                lastInRow[row] = mark.minutes
                return row
            }
            lastInRow.append(mark.minutes)
            return lastInRow.count - 1
        }
    }
}

public struct ReminderDayStrings: Sendable {
    public let title: String
    public let noneOn: String
    /// Hours.
    public let beforeTraining: @Sendable (Int) -> String
    /// Minutes.
    public let beforeBed: @Sendable (Int) -> String
    public let sunday: String
    public let ifMissed: String
    /// Acted on, sent.
    public let reacted: @Sendable (Int, Int) -> String
    public let noneSent: String

    public static func strings(_ language: AppLanguage) -> ReminderDayStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }

    static let en = ReminderDayStrings(
        title: "When it rings",
        noneOn: "No reminder is on.",
        beforeTraining: { "\($0) h before training" },
        beforeBed: { "\($0) min before bedtime" },
        sunday: "Sunday",
        ifMissed: "Only if a session is missed",
        reacted: { "Reacted to \($0) of \($1)" },
        noneSent: "No reminders sent yet"
    )

    static let cs = ReminderDayStrings(
        title: "Kdy ti zazvoní",
        noneOn: "Žádná upomínka není zapnutá.",
        beforeTraining: { "\($0) h před tréninkem" },
        beforeBed: { "\($0) min před časem do postele" },
        sunday: "Neděle",
        ifMissed: "Jen když trénink vynecháš",
        reacted: { "Zareagoval jsi: \($0) z \($1)" },
        noneSent: "Zatím nepřišla žádná upomínka"
    )

    static let de = ReminderDayStrings(
        title: "Wann es klingelt",
        noneOn: "Keine Erinnerung ist an.",
        beforeTraining: { "\($0) h vor dem Training" },
        beforeBed: { "\($0) Min. vor der Schlafenszeit" },
        sunday: "Sonntag",
        ifMissed: "Nur wenn eine Einheit ausfällt",
        reacted: { "Reagiert auf \($0) von \($1)" },
        noneSent: "Noch keine Erinnerung gesendet"
    )

    static let fr = ReminderDayStrings(
        title: "Quand ça sonne",
        noneOn: "Aucun rappel n’est activé.",
        beforeTraining: { "\($0) h avant l’entraînement" },
        beforeBed: { "\($0) min avant l’heure du coucher" },
        sunday: "Dimanche",
        ifMissed: "Seulement si une séance est manquée",
        reacted: { "Réaction à \($0) sur \($1)" },
        noneSent: "Aucun rappel envoyé pour l’instant"
    )

    static let es = ReminderDayStrings(
        title: "Cuándo suena",
        noneOn: "No hay ningún recordatorio activado.",
        beforeTraining: { "\($0) h antes del entrenamiento" },
        beforeBed: { "\($0) min antes de acostarte" },
        sunday: "Domingo",
        ifMissed: "Solo si te saltas una sesión",
        reacted: { "Has reaccionado a \($0) de \($1)" },
        noneSent: "Aún no se ha enviado ningún recordatorio"
    )

    static let pl = ReminderDayStrings(
        title: "Kiedy zadzwoni",
        noneOn: "Żadne przypomnienie nie jest włączone.",
        beforeTraining: { "\($0) godz. przed treningiem" },
        beforeBed: { "\($0) min przed porą snu" },
        sunday: "Niedziela",
        ifMissed: "Tylko gdy opuścisz trening",
        reacted: { "Twoje reakcje: \($0) z \($1)" },
        noneSent: "Nie wysłano jeszcze przypomnień"
    )
}
