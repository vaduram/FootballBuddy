import Foundation

/// Texts the readiness widgets compose from a `ReadinessSnapshot`, in the six app languages.
/// Kept apart from `Strings` so the widget work does not touch the shared tables.
public struct WidgetStrings: Sendable {
    public let readiness: String
    public let levelReady: String
    public let levelGoEasier: String
    public let levelEasyDay: String
    public let levelLearning: String
    /// Marked ill today: shown instead of the level and the count of signs.
    public let levelIll: String
    public let today: String
    public let nextMatch: String
    public let noMatchPlanned: String
    public let checkInPrompt: String
    public let checkInAction: String
    public let openToUpdate: String
    public let signCheckIn: String
    public let signSleep: String
    public let signRestingHR: String
    public let signHRV: String
    public let home: String
    public let away: String
    /// "1 of 4 signs off".
    public let signsOff: @Sendable (_ off: Int, _ counted: Int) -> String
    /// "today", "tomorrow", "in 3 days".
    public let inDays: @Sendable (Int) -> String
    /// "vs FK Dubina".
    public let versus: @Sendable (String) -> String
    /// "Load 90 % of usual".
    public let loadOfUsual: @Sendable (Int) -> String

    public static var current: WidgetStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> WidgetStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }

    /// The level's word, or rest on a day marked ill.
    public func title(_ snapshot: ReadinessSnapshot) -> String {
        snapshot.isIll ? levelIll : level(snapshot.level)
    }

    /// "1 of 3 signs off", or rest on a day marked ill: an ill day is not judged by its signs.
    public func signsLine(_ snapshot: ReadinessSnapshot) -> String {
        snapshot.isIll ? levelIll : signsOff(snapshot.signsOff, snapshot.signsCounted)
    }

    public func level(_ level: ReadinessSnapshot.Level) -> String {
        switch level {
        case .green: levelReady
        case .orange: levelGoEasier
        case .red: levelEasyDay
        case .unknown: levelLearning
        }
    }

    public func sign(_ id: String) -> String {
        switch id {
        case "wellness": signCheckIn
        case "sleep": signSleep
        case "restingHR": signRestingHR
        case "hrv": signHRV
        default: id
        }
    }

    /// "vs FK Dubina · home" or just the date words when the opponent is unknown.
    public func matchLine(_ match: ReadinessSnapshot.NextMatch, days: Int, separator: String = " · ") -> String {
        var parts: [String] = []
        if let opponent = match.opponent, !opponent.isEmpty {
            parts.append(versus(opponent))
        }
        if let isHome = match.isHome {
            parts.append(isHome ? home : away)
        }
        parts.append(inDays(days))
        return parts.joined(separator: separator)
    }
}

extension WidgetStrings {
    /// Czech: 1 den, 2–4 dny, 5+ dní.
    static func czechDays(_ n: Int) -> String {
        switch n {
        case 1: "den"
        case 2...4: "dny"
        default: "dní"
        }
    }

    static let en = WidgetStrings(
        readiness: "Readiness",
        levelReady: "Ready", levelGoEasier: "Go easier", levelEasyDay: "Easy day", levelLearning: "Learning", levelIll: "Rest today",
        today: "Today", nextMatch: "Next match", noMatchPlanned: "No match planned",
        checkInPrompt: "Morning check-in", checkInAction: "Tap to answer",
        openToUpdate: "Open Football Buddy to update",
        signCheckIn: "Check-in", signSleep: "Sleep", signRestingHR: "Resting HR", signHRV: "HRV",
        home: "home", away: "away",
        signsOff: { off, counted in "\(off) of \(counted) signs off" },
        inDays: { n in n == 0 ? "today" : n == 1 ? "tomorrow" : "in \(n) days" },
        versus: { "vs \($0)" },
        loadOfUsual: { "Load \($0) % of usual" }
    )

    static let cs = WidgetStrings(
        readiness: "Připravenost",
        levelReady: "Připraven", levelGoEasier: "Ubrat", levelEasyDay: "Lehký den", levelLearning: "Učím se", levelIll: "Dnes odpočinek",
        today: "Dnes", nextMatch: "Další zápas", noMatchPlanned: "Žádný zápas v plánu",
        checkInPrompt: "Ranní dotazník", checkInAction: "Klepni a vyplň",
        openToUpdate: "Otevři Football Buddy pro aktualizaci",
        signCheckIn: "Dotazník", signSleep: "Spánek", signRestingHR: "Klidový tep", signHRV: "HRV",
        home: "doma", away: "venku",
        signsOff: { off, counted in "\(off) ze \(counted) mimo normál" },
        inDays: { n in n == 0 ? "dnes" : n == 1 ? "zítra" : "za \(n) \(czechDays(n))" },
        versus: { "proti \($0)" },
        loadOfUsual: { "Zátěž \($0) % obvyklé" }
    )

    static let de = WidgetStrings(
        readiness: "Bereitschaft",
        levelReady: "Bereit", levelGoEasier: "Etwas ruhiger", levelEasyDay: "Lockerer Tag", levelLearning: "Lernt noch", levelIll: "Heute Ruhe",
        today: "Heute", nextMatch: "Nächstes Spiel", noMatchPlanned: "Kein Spiel geplant",
        checkInPrompt: "Morgen-Check-in", checkInAction: "Tippen zum Ausfüllen",
        openToUpdate: "Football Buddy öffnen zum Aktualisieren",
        signCheckIn: "Check-in", signSleep: "Schlaf", signRestingHR: "Ruhepuls", signHRV: "HRV",
        home: "Heim", away: "auswärts",
        signsOff: { off, counted in "\(off) von \(counted) außerhalb der Norm" },
        inDays: { n in n == 0 ? "heute" : n == 1 ? "morgen" : "in \(n) Tagen" },
        versus: { "gegen \($0)" },
        loadOfUsual: { "Belastung \($0) % des Üblichen" }
    )

    static let fr = WidgetStrings(
        readiness: "Forme du jour",
        levelReady: "Prêt", levelGoEasier: "Allez-y doucement", levelEasyDay: "Journée facile", levelLearning: "Apprentissage", levelIll: "Repos aujourd’hui",
        today: "Aujourd’hui", nextMatch: "Prochain match", noMatchPlanned: "Aucun match prévu",
        checkInPrompt: "Check-in du matin", checkInAction: "Touchez pour répondre",
        openToUpdate: "Ouvrez Football Buddy pour actualiser",
        signCheckIn: "Check-in", signSleep: "Sommeil", signRestingHR: "FC au repos", signHRV: "VFC",
        home: "domicile", away: "extérieur",
        signsOff: { off, counted in "\(off) sur \(counted) hors de votre norme" },
        inDays: { n in n == 0 ? "aujourd’hui" : n == 1 ? "demain" : "dans \(n) jours" },
        versus: { "contre \($0)" },
        loadOfUsual: { "Charge \($0) % de l’habitude" }
    )

    static let es = WidgetStrings(
        readiness: "Preparación",
        levelReady: "Listo", levelGoEasier: "Más suave", levelEasyDay: "Día suave", levelLearning: "Aprendiendo", levelIll: "Hoy descanso",
        today: "Hoy", nextMatch: "Próximo partido", noMatchPlanned: "Sin partido previsto",
        checkInPrompt: "Check-in matutino", checkInAction: "Toca para responder",
        openToUpdate: "Abre Football Buddy para actualizar",
        signCheckIn: "Check-in", signSleep: "Sueño", signRestingHR: "FC en reposo", signHRV: "VFC",
        home: "en casa", away: "fuera",
        signsOff: { off, counted in "\(off) de \(counted) fuera de lo habitual" },
        inDays: { n in n == 0 ? "hoy" : n == 1 ? "mañana" : "en \(n) días" },
        versus: { "contra \($0)" },
        loadOfUsual: { "Carga \($0) % de lo habitual" }
    )

    static let pl = WidgetStrings(
        readiness: "Gotowość",
        levelReady: "Gotowy", levelGoEasier: "Zwolnij", levelEasyDay: "Lekki dzień", levelLearning: "Uczę się", levelIll: "Dziś odpoczynek",
        today: "Dziś", nextMatch: "Następny mecz", noMatchPlanned: "Brak zaplanowanego meczu",
        checkInPrompt: "Poranna ankieta", checkInAction: "Dotknij, aby wypełnić",
        openToUpdate: "Otwórz Football Buddy, aby odświeżyć",
        signCheckIn: "Ankieta", signSleep: "Sen", signRestingHR: "Tętno spocz.", signHRV: "HRV",
        home: "u siebie", away: "na wyjeździe",
        signsOff: { off, counted in "\(off) z \(counted) poza normą" },
        inDays: { n in n == 0 ? "dziś" : n == 1 ? "jutro" : "za \(n) dni" },
        versus: { "z \($0)" },
        loadOfUsual: { "Obciążenie \($0) % zwykłego" }
    )
}
