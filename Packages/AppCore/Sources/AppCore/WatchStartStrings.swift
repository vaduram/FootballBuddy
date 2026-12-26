/// The watch's start screen and "All workouts" list.
public struct WatchStartStrings: Sendable {
    public let today: String
    public let allWorkouts: String
    public let openPhoneOnce: String
    public let restDay: String
    public let doneToday: String
    public let startAnyway: String
    public let match: String
    /// Next to the match length on the set-up screen.
    public let change: String

    public static var current: WatchStartStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> WatchStartStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }

    static let en = WatchStartStrings(
        today: "Today", allWorkouts: "All workouts", openPhoneOnce: "Open Football Buddy on your iPhone once.",
        restDay: "Rest day: nothing planned.", doneToday: "Done for today.", startAnyway: "Start anyway", match: "Match",
        change: "change")
    static let cs = WatchStartStrings(
        today: "Dnes", allWorkouts: "Všechny tréninky", openPhoneOnce: "Otevři jednou Football Buddy na iPhonu.",
        restDay: "Volný den: nic v plánu.", doneToday: "Dnes hotovo.", startAnyway: "Spustit i tak", match: "Zápas",
        change: "změnit")
    static let de = WatchStartStrings(
        today: "Heute", allWorkouts: "Alle Workouts", openPhoneOnce: "Öffne Football Buddy einmal auf deinem iPhone.",
        restDay: "Ruhetag: nichts geplant.", doneToday: "Für heute erledigt.", startAnyway: "Trotzdem starten", match: "Spiel",
        change: "ändern")
    static let fr = WatchStartStrings(
        today: "Aujourd’hui", allWorkouts: "Toutes les séances", openPhoneOnce: "Ouvre Football Buddy une fois sur ton iPhone.",
        restDay: "Repos : rien de prévu.", doneToday: "C’est fait pour aujourd’hui.", startAnyway: "Lancer quand même",
        match: "Match", change: "modifier")
    static let es = WatchStartStrings(
        today: "Hoy", allWorkouts: "Todos los entrenos", openPhoneOnce: "Abre Football Buddy una vez en tu iPhone.",
        restDay: "Descanso: nada previsto.", doneToday: "Hecho por hoy.", startAnyway: "Empezar igualmente", match: "Partido",
        change: "cambiar")
    static let pl = WatchStartStrings(
        today: "Dziś", allWorkouts: "Wszystkie treningi", openPhoneOnce: "Otwórz raz Football Buddy na iPhonie.",
        restDay: "Dzień wolny: nic w planie.", doneToday: "Na dziś zrobione.", startAnyway: "Rozpocznij mimo to", match: "Mecz",
        change: "zmień")
}
