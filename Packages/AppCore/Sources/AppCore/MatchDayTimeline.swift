import Foundation

/// One row of the match-day card's time axis: a step of the card, the end of the warm-up still ahead, or the kickoff.
public struct MatchDayTimelineEntry: Sendable, Equatable, Identifiable {
    public enum Kind: Sendable, Hashable {
        case step(MatchDayStep)
        case kickoff
    }

    public var kind: Kind
    /// `nil` for a step that has no hour of its own.
    public var time: Date?
    /// Its time is now: the row stands out.
    public var isNow: Bool

    public var id: Kind { kind }
}

public enum MatchDayTimeline {
    /// The meal starts 4 hours before kickoff (`MatchDayCard.mealOverMinutes` ends it at 3).
    public static let mealFromMinutes = 240
    /// The warm-up is done 15 minutes before kickoff, the longer end of the break the step's sentence names.
    public static let warmUpDoneMinutes = 15

    /// The rows for the card's `steps`, in time order. Before a kickoff with a known time the axis ends with the kickoff, and
    /// the warm-up is on it from the morning. The day before, after the match and without a kickoff time it is the steps alone.
    public static func entries(steps: [MatchDayStep], now: Date, kickoff: Date, hasKickoffTime: Bool, warmUpAllowed: Bool,
                               calendar: Calendar) -> [MatchDayTimelineEntry] {
        guard hasKickoffTime, now < kickoff, calendar.isDate(now, inSameDayAs: kickoff) else {
            return steps.map { MatchDayTimelineEntry(kind: .step($0), time: nil, isNow: false) }
        }
        let minutes = kickoff.timeIntervalSince(now) / 60
        func before(_ minutes: Int) -> Date { kickoff.addingTimeInterval(TimeInterval(-minutes * 60)) }
        var rows = steps.map { step in
            switch step {
            case .meal:
                MatchDayTimelineEntry(kind: .step(step), time: before(mealFromMinutes), isNow: minutes <= Double(mealFromMinutes))
            case .routine:
                MatchDayTimelineEntry(kind: .step(step), time: before(MatchDayCard.routineFromMinutes), isNow: true)
            case .warmUp:
                MatchDayTimelineEntry(kind: .step(step), time: before(warmUpDoneMinutes), isNow: true)
            default:
                MatchDayTimelineEntry(kind: .step(step), time: nil, isNow: step == .checkIn)
            }
        }
        if warmUpAllowed, !steps.contains(.warmUp), minutes > Double(MatchDayCard.warmUpOverMinutes) {
            rows.append(MatchDayTimelineEntry(kind: .step(.warmUp), time: before(warmUpDoneMinutes), isNow: false))
        }
        rows.append(MatchDayTimelineEntry(kind: .kickoff, time: kickoff, isNow: false))
        return rows
    }
}

extension MatchDayCard {
    /// Today's match that is not over, for the strip on top of Today; it does not depend on the card's switch.
    public static func openToday(fixtures: [Fixture], now: Date, calendar: Calendar) -> Fixture? {
        guard let fixture = focus(fixtures: fixtures, now: now, calendar: calendar),
              calendar.isDate(fixture.kickoff(in: calendar), inSameDayAs: now) else { return nil }
        if let end = fixture.assumedEnd, end <= now { return nil }
        return fixture
    }
}

/// The short words on the time axis. VoiceOver reads the whole sentence of the step from `MatchDayStrings`.
public struct MatchDayTimelineStrings: Sendable {
    public let countdown: @Sendable (String) -> String
    public let dinner: String
    public let dinnerNote: String
    public let checkIn: String
    public let meal: String
    public let mealNote: String
    public let drink: String
    public let drinkNote: String
    public let tried: String
    public let triedNote: String
    public let watch: String
    public let watchNote: String
    public let breathing: String
    public let breathingNote: String
    public let warmUp: String
    public let warmUpNote: String
    public let afterMatch: String
    public let afterMatchNote: String

    public static var current: MatchDayTimelineStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> MatchDayTimelineStrings {
        switch language {
        case .en: en
        case .cs: cs
        case .de: de
        case .fr: fr
        case .es: es
        case .pl: pl
        }
    }

    /// Title and note of a step; `nil` for the steps that show the player's own words or their whole sentence.
    public func words(_ step: MatchDayStep) -> (title: String, note: String?)? {
        switch step {
        case .eveningBefore: (dinner, dinnerNote)
        case .checkIn: (checkIn, nil)
        case .meal: (meal, mealNote)
        case .drink: (drink, drinkNote)
        case .tried: (tried, triedNote)
        case .watchRules: (watch, watchNote)
        case .breathing: (breathing, breathingNote)
        case .warmUp: (warmUp, warmUpNote)
        case .afterMatch: (afterMatch, afterMatchNote)
        case .routine, .goalAndCue, .eveningAfter: nil
        }
    }

    static let en = MatchDayTimelineStrings(
        countdown: { "in \($0)" },
        dinner: "Bigger side dish", dinnerNote: "Rice, pasta or potatoes",
        checkIn: "Morning check-in",
        meal: "Meal", mealNote: "3–4 hours before kickoff",
        drink: "Drink", drinkNote: "With the meal and after it",
        tried: "Nothing new", triedNote: "What you have tried in training",
        watch: "Watch", watchNote: "Your competition's rules",
        breathing: "Slow breathing", breathingNote: "Two minutes",
        warmUp: "Warm-up done", warmUpNote: "10–15 minutes before kickoff",
        afterMatch: "After the match", afterMatchNote: "Effort and diary"
    )

    static let cs = MatchDayTimelineStrings(
        countdown: { "za \($0)" },
        dinner: "Větší příloha", dinnerNote: "Rýže, těstoviny nebo brambory",
        checkIn: "Ranní dotazník",
        meal: "Jídlo", mealNote: "3–4 hodiny před výkopem",
        drink: "Pití", drinkNote: "K jídlu a po něm",
        tried: "Nic nového", triedNote: "Jen vyzkoušené z tréninku",
        watch: "Hodinky", watchNote: "Pravidla tvé soutěže",
        breathing: "Pomalé dýchání", breathingNote: "Dvě minuty",
        warmUp: "Konec rozcvičky", warmUpNote: "10–15 minut před výkopem",
        afterMatch: "Po zápase", afterMatchNote: "Náročnost a deník"
    )

    static let de = MatchDayTimelineStrings(
        countdown: { "in \($0)" },
        dinner: "Größere Beilage", dinnerNote: "Reis, Nudeln oder Kartoffeln",
        checkIn: "Morgen-Check-in",
        meal: "Mahlzeit", mealNote: "3–4 Stunden vor dem Anstoß",
        drink: "Trinken", drinkNote: "Zum Essen und danach",
        tried: "Nichts Neues", triedNote: "Nur im Training Erprobtes",
        watch: "Uhr", watchNote: "Regeln deines Wettbewerbs",
        breathing: "Langsames Atmen", breathingNote: "Zwei Minuten",
        warmUp: "Aufwärmen beendet", warmUpNote: "10–15 Minuten vor dem Anstoß",
        afterMatch: "Nach dem Spiel", afterMatchNote: "Anstrengung und Tagebuch"
    )

    static let fr = MatchDayTimelineStrings(
        countdown: { "dans \($0)" },
        dinner: "Plus de féculents", dinnerNote: "Riz, pâtes ou pommes de terre",
        checkIn: "Questionnaire du matin",
        meal: "Repas", mealNote: "3–4 heures avant le coup d'envoi",
        drink: "Boire", drinkNote: "Pendant le repas et après",
        tried: "Rien de nouveau", triedNote: "Ce que tu as testé à l'entraînement",
        watch: "Montre", watchNote: "Règles de ta compétition",
        breathing: "Respiration lente", breathingNote: "Deux minutes",
        warmUp: "Échauffement fini", warmUpNote: "10–15 minutes avant le coup d'envoi",
        afterMatch: "Après le match", afterMatchNote: "Effort et journal"
    )

    static let es = MatchDayTimelineStrings(
        countdown: { "en \($0)" },
        dinner: "Más guarnición", dinnerNote: "Arroz, pasta o patatas",
        checkIn: "Cuestionario matinal",
        meal: "Comida", mealNote: "3–4 horas antes del inicio",
        drink: "Beber", drinkNote: "Con la comida y después",
        tried: "Nada nuevo", triedNote: "Lo que has probado entrenando",
        watch: "Reloj", watchNote: "Reglas de tu competición",
        breathing: "Respiración lenta", breathingNote: "Dos minutos",
        warmUp: "Fin del calentamiento", warmUpNote: "10–15 minutos antes del inicio",
        afterMatch: "Después del partido", afterMatchNote: "Esfuerzo y diario"
    )

    static let pl = MatchDayTimelineStrings(
        countdown: { "za \($0)" },
        dinner: "Większy dodatek", dinnerNote: "Ryż, makaron lub ziemniaki",
        checkIn: "Poranna ankieta",
        meal: "Posiłek", mealNote: "3–4 godziny przed meczem",
        drink: "Picie", drinkNote: "Do posiłku i po nim",
        tried: "Nic nowego", triedNote: "To, co znasz z treningu",
        watch: "Zegarek", watchNote: "Zasady twoich rozgrywek",
        breathing: "Wolny oddech", breathingNote: "Dwie minuty",
        warmUp: "Koniec rozgrzewki", warmUpNote: "10–15 minut przed meczem",
        afterMatch: "Po meczu", afterMatchNote: "Wysiłek i dziennik"
    )
}
