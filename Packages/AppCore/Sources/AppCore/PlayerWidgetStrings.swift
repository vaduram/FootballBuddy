import Foundation

/// Texts of the "Next match", "My week" and "Last session" widgets; what they share with the readiness widget is in `WidgetStrings`.
public struct PlayerWidgetStrings: Sendable {
    public let myWeek: String
    public let myWeekDescription: String
    public let matchDescription: String
    public let lastSession: String
    public let lastSessionDescription: String
    public let noSessionYet: String
    /// "days" under the number of days to go.
    public let daysUnit: @Sendable (Int) -> String
    /// Under the bar of the usual range.
    public let usual: String
    /// A day of the week strip that is still to come.
    public let planned: String
    public let topSpeed: String
    public let sprints: String
    /// "106 % of your usual distance".
    public let ofUsualDistance: @Sendable (Int) -> String

    public static var current: PlayerWidgetStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> PlayerWidgetStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }
}

extension PlayerWidgetStrings {
    static let en = PlayerWidgetStrings(
        myWeek: "My week",
        myWeekDescription: "This week: what you have done, what is planned and how many sessions are left.",
        matchDescription: "Days to your next match, the opponent and the kick-off.",
        lastSession: "Last session",
        lastSessionDescription: "Distance of your last match or training against your usual.",
        noSessionYet: "No session yet",
        daysUnit: { $0 == 1 ? "day" : "days" },
        usual: "usual",
        planned: "planned",
        topSpeed: "Top speed",
        sprints: "Sprints",
        ofUsualDistance: { "\($0) % of your usual distance" }
    )

    static let cs = PlayerWidgetStrings(
        myWeek: "Můj týden",
        myWeekDescription: "Tento týden: co máš hotové, co je v plánu a kolik tréninků zbývá.",
        matchDescription: "Kolik dní zbývá do zápasu, soupeř a výkop.",
        lastSession: "Poslední výkon",
        lastSessionDescription: "Vzdálenost z posledního zápasu nebo tréninku proti tvé obvyklé.",
        noSessionYet: "Zatím žádný výkon",
        daysUnit: { $0 == 1 ? "den" : (2...4).contains($0) ? "dny" : "dní" },
        usual: "obvyklé",
        planned: "v plánu",
        topSpeed: "Nejvyšší rychlost",
        sprints: "Sprinty",
        ofUsualDistance: { "\($0) % tvé obvyklé vzdálenosti" }
    )

    static let de = PlayerWidgetStrings(
        myWeek: "Meine Woche",
        myWeekDescription: "Diese Woche: was geschafft ist, was ansteht und wie viele Einheiten fehlen.",
        matchDescription: "Tage bis zum nächsten Spiel, Gegner und Anstoß.",
        lastSession: "Letzte Einheit",
        lastSessionDescription: "Distanz aus dem letzten Spiel oder Training im Vergleich zu deiner üblichen.",
        noSessionYet: "Noch keine Einheit",
        daysUnit: { $0 == 1 ? "Tag" : "Tage" },
        usual: "üblich",
        planned: "geplant",
        topSpeed: "Höchsttempo",
        sprints: "Sprints",
        ofUsualDistance: { "\($0) % deiner üblichen Distanz" }
    )

    static let fr = PlayerWidgetStrings(
        myWeek: "Ma semaine",
        myWeekDescription: "Cette semaine : ce qui est fait, ce qui est prévu et les séances restantes.",
        matchDescription: "Jours avant ton prochain match, adversaire et coup d’envoi.",
        lastSession: "Dernière séance",
        lastSessionDescription: "Distance du dernier match ou entraînement comparée à ton habitude.",
        noSessionYet: "Aucune séance pour l’instant",
        daysUnit: { $0 == 1 ? "jour" : "jours" },
        usual: "habituel",
        planned: "prévu",
        topSpeed: "Vitesse max",
        sprints: "Sprints",
        ofUsualDistance: { "\($0) % de ta distance habituelle" }
    )

    static let es = PlayerWidgetStrings(
        myWeek: "Mi semana",
        myWeekDescription: "Esta semana: lo hecho, lo previsto y las sesiones que quedan.",
        matchDescription: "Días hasta tu próximo partido, rival y hora de inicio.",
        lastSession: "Última sesión",
        lastSessionDescription: "Distancia del último partido o entrenamiento frente a la habitual.",
        noSessionYet: "Aún no hay sesiones",
        daysUnit: { $0 == 1 ? "día" : "días" },
        usual: "habitual",
        planned: "previsto",
        topSpeed: "Velocidad máx.",
        sprints: "Sprints",
        ofUsualDistance: { "\($0) % de tu distancia habitual" }
    )

    static let pl = PlayerWidgetStrings(
        myWeek: "Mój tydzień",
        myWeekDescription: "Ten tydzień: co zrobione, co w planie i ile sesji zostało.",
        matchDescription: "Ile dni do następnego meczu, rywal i godzina rozpoczęcia.",
        lastSession: "Ostatnia sesja",
        lastSessionDescription: "Dystans z ostatniego meczu lub treningu na tle twojego zwykłego.",
        noSessionYet: "Brak sesji",
        daysUnit: { $0 == 1 ? "dzień" : "dni" },
        usual: "zwykle",
        planned: "w planie",
        topSpeed: "Prędkość maks.",
        sprints: "Sprinty",
        ofUsualDistance: { "\($0) % twojego zwykłego dystansu" }
    )
}
