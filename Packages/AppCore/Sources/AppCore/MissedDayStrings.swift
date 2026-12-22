import Foundation

/// Text for a missed day in the break plan (BreakMissed.swift) in the six app languages: the notifications, the plan's marks and
/// the setting. Strict, a little cheeky, never about body or looks, and gender-neutral (no past tense about the player; French
/// addresses them with "tu").
public struct MissedDayStrings: Sendable {
    public let settingTitle: String
    public let settingFooter: String
    public let eveningTitle: String
    /// The sessions still open today, "Title, 20 min".
    public let eveningBody: @Sendable (String) -> String
    public let morningTitle: String
    /// What the adapted plan asks today.
    public let morningToday: @Sendable (String) -> String
    /// The weekday the session moved to.
    public let morningLater: @Sendable (String) -> String
    public let morningDropped: String
    /// Library title and minutes.
    public let session: @Sendable (String, Int) -> String
    public let missedMark: String
    /// The weekday it moved from.
    public let movedFrom: @Sendable (String) -> String
    public let droppedMark: String

    public static var current: MissedDayStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> MissedDayStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }

    static let en = MissedDayStrings(
        settingTitle: "Missed training days",
        settingFooter: "An evening reminder when a planned session is still open, and a morning one after a missed day. The plan adapts at once.",
        eveningTitle: "Today's session is still open",
        eveningBody: { "\($0). Still open. Don't let today become a missed day." },
        morningTitle: "Yesterday's session is missing",
        morningToday: { "Your plan moved. Today: \($0). No excuses, go." },
        morningLater: { "New day: \($0). Don't let it slip twice." },
        morningDropped: "There was no room left this week, so it is dropped. Don't skip the next one.",
        session: { "\($0), \($1) min" },
        missedMark: "Missed",
        movedFrom: { "Moved from \($0)" },
        droppedMark: "Dropped")

    static let cs = MissedDayStrings(
        settingTitle: "Zameškané tréninky",
        settingFooter: "Večer, když je plánovaný trénink ještě nesplněný, a ráno po zameškaném dni. Plán se hned upraví.",
        eveningTitle: "Dnešní trénink pořád čeká",
        eveningBody: { "\($0). Je ještě nesplněný. Ať dnešek není další zameškaný den." },
        morningTitle: "Včerejší trénink chybí",
        morningToday: { "Plán se upravil. Dnes: \($0). Žádné výmluvy, jdi na to." },
        morningLater: { "Nový termín: \($0). Podruhé ho neodkládej." },
        morningDropped: "Tenhle týden už nebylo místo, takže z plánu vypadl. Další už nevynechávej.",
        session: { "\($0), \($1) min" },
        missedMark: "Zameškáno",
        movedFrom: { "Původně: \($0)" },
        droppedMark: "Vypuštěno")

    static let de = MissedDayStrings(
        settingTitle: "Verpasste Trainingstage",
        settingFooter: "Abends, wenn eine geplante Einheit noch offen ist, und morgens nach einem verpassten Tag. Der Plan passt sich sofort an.",
        eveningTitle: "Das heutige Training ist noch offen",
        eveningBody: { "\($0). Noch offen. Lass aus heute keinen verpassten Tag werden." },
        morningTitle: "Das gestrige Training fehlt",
        morningToday: { "Dein Plan hat sich angepasst. Heute: \($0). Keine Ausreden, los." },
        morningLater: { "Neuer Tag: \($0). Nicht noch einmal aufschieben." },
        morningDropped: "Diese Woche war kein Platz mehr, also entfällt es. Das nächste lässt du nicht ausfallen.",
        session: { "\($0), \($1) Min." },
        missedMark: "Verpasst",
        movedFrom: { "Verschoben von \($0)" },
        droppedMark: "Gestrichen")

    static let fr = MissedDayStrings(
        settingTitle: "Entraînements manqués",
        settingFooter: "Le soir quand une séance prévue reste à faire, et le matin après un jour manqué. Le plan s'adapte tout de suite.",
        eveningTitle: "L'entraînement du jour est encore à faire",
        eveningBody: { "\($0). Toujours à faire. Ne laisse pas cette journée devenir une journée manquée." },
        morningTitle: "L'entraînement d'hier manque à l'appel",
        morningToday: { "Ton plan a changé. Aujourd'hui : \($0). Pas d'excuses, on y va." },
        morningLater: { "Nouveau jour : \($0). Ne le repousse pas une deuxième fois." },
        morningDropped: "Il n'y avait plus de place cette semaine, donc il saute. Ne rate pas le prochain.",
        session: { "\($0), \($1) min" },
        missedMark: "Manqué",
        movedFrom: { "Décalé depuis \($0)" },
        droppedMark: "Supprimé")

    static let es = MissedDayStrings(
        settingTitle: "Entrenamientos perdidos",
        settingFooter: "Por la tarde, cuando una sesión prevista sigue pendiente, y por la mañana tras un día perdido. El plan se ajusta al momento.",
        eveningTitle: "El entrenamiento de hoy sigue pendiente",
        eveningBody: { "\($0). Sigue pendiente. Que hoy no sea otro día perdido." },
        morningTitle: "Falta el entrenamiento de ayer",
        morningToday: { "Tu plan ha cambiado. Hoy: \($0). Sin excusas, a por ello." },
        morningLater: { "Nuevo día: \($0). No lo aplaces otra vez." },
        morningDropped: "Esta semana ya no había hueco, así que se descarta. No te saltes el siguiente.",
        session: { "\($0), \($1) min" },
        missedMark: "Sin hacer",
        movedFrom: { "Movido desde el \($0)" },
        droppedMark: "Descartado")

    static let pl = MissedDayStrings(
        settingTitle: "Opuszczone dni treningowe",
        settingFooter: "Wieczorem, gdy zaplanowany trening jest jeszcze niezrobiony, i rano po opuszczonym dniu. Plan zmienia się od razu.",
        eveningTitle: "Dzisiejszy trening wciąż czeka",
        eveningBody: { "\($0). Nadal niezrobiony. Niech dziś nie będzie kolejnym opuszczonym dniem." },
        morningTitle: "Wczorajszego treningu brakuje",
        morningToday: { "Plan się zmienił. Dziś: \($0). Bez wymówek, ruszaj." },
        morningLater: { "Nowy termin: \($0). Nie przekładaj go drugi raz." },
        morningDropped: "W tym tygodniu nie ma już miejsca, więc odpada. Następnego nie omijaj.",
        session: { "\($0), \($1) min" },
        missedMark: "Pominięty",
        movedFrom: { "Pierwotnie: \($0)" },
        droppedMark: "Odpada")
}
