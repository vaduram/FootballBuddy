import Foundation

/// Texts of the "Next match", "My week" and "Last session" widgets; what they share with the readiness widget is in `WidgetStrings`.
public struct PlayerWidgetStrings: Sendable {
    public let myWeek: String
    public let myWeekDescription: String
    public let matchDescription: String
    public let lastSession: String
    public let lastSessionDescription: String
    public let noSessionYet: String
    public let then: String
    /// A day of the week strip that is still to come.
    public let planned: String
    public let distance: String
    public let topSpeed: String
    public let sprints: String
    public let time: String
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
        lastSessionDescription: "Distance, top speed and sprints of your last match or training.",
        noSessionYet: "No session yet",
        then: "Then",
        planned: "planned",
        distance: "Distance",
        topSpeed: "Top speed",
        sprints: "Sprints",
        time: "Time",
        ofUsualDistance: { "\($0) % of your usual distance" }
    )

    static let cs = PlayerWidgetStrings(
        myWeek: "Můj týden",
        myWeekDescription: "Tento týden: co máš hotové, co je v plánu a kolik tréninků zbývá.",
        matchDescription: "Kolik dní zbývá do zápasu, soupeř a výkop.",
        lastSession: "Poslední výkon",
        lastSessionDescription: "Vzdálenost, nejvyšší rychlost a sprinty z posledního zápasu nebo tréninku.",
        noSessionYet: "Zatím žádný výkon",
        then: "Potom",
        planned: "v plánu",
        distance: "Vzdálenost",
        topSpeed: "Nejvyšší rychlost",
        sprints: "Sprinty",
        time: "Čas",
        ofUsualDistance: { "\($0) % tvé obvyklé vzdálenosti" }
    )

    static let de = PlayerWidgetStrings(
        myWeek: "Meine Woche",
        myWeekDescription: "Diese Woche: was geschafft ist, was ansteht und wie viele Einheiten fehlen.",
        matchDescription: "Tage bis zum nächsten Spiel, Gegner und Anstoß.",
        lastSession: "Letzte Einheit",
        lastSessionDescription: "Distanz, Höchsttempo und Sprints aus dem letzten Spiel oder Training.",
        noSessionYet: "Noch keine Einheit",
        then: "Danach",
        planned: "geplant",
        distance: "Distanz",
        topSpeed: "Höchsttempo",
        sprints: "Sprints",
        time: "Zeit",
        ofUsualDistance: { "\($0) % deiner üblichen Distanz" }
    )

    static let fr = PlayerWidgetStrings(
        myWeek: "Ma semaine",
        myWeekDescription: "Cette semaine : ce qui est fait, ce qui est prévu et les séances restantes.",
        matchDescription: "Jours avant ton prochain match, adversaire et coup d’envoi.",
        lastSession: "Dernière séance",
        lastSessionDescription: "Distance, vitesse max et sprints de ton dernier match ou entraînement.",
        noSessionYet: "Aucune séance pour l’instant",
        then: "Ensuite",
        planned: "prévu",
        distance: "Distance",
        topSpeed: "Vitesse max",
        sprints: "Sprints",
        time: "Temps",
        ofUsualDistance: { "\($0) % de ta distance habituelle" }
    )

    static let es = PlayerWidgetStrings(
        myWeek: "Mi semana",
        myWeekDescription: "Esta semana: lo hecho, lo previsto y las sesiones que quedan.",
        matchDescription: "Días hasta tu próximo partido, rival y hora de inicio.",
        lastSession: "Última sesión",
        lastSessionDescription: "Distancia, velocidad máxima y sprints de tu último partido o entrenamiento.",
        noSessionYet: "Aún no hay sesiones",
        then: "Después",
        planned: "previsto",
        distance: "Distancia",
        topSpeed: "Velocidad máx.",
        sprints: "Sprints",
        time: "Tiempo",
        ofUsualDistance: { "\($0) % de tu distancia habitual" }
    )

    static let pl = PlayerWidgetStrings(
        myWeek: "Mój tydzień",
        myWeekDescription: "Ten tydzień: co zrobione, co w planie i ile sesji zostało.",
        matchDescription: "Ile dni do następnego meczu, rywal i godzina rozpoczęcia.",
        lastSession: "Ostatnia sesja",
        lastSessionDescription: "Dystans, najwyższa prędkość i sprinty z ostatniego meczu lub treningu.",
        noSessionYet: "Brak sesji",
        then: "Potem",
        planned: "w planie",
        distance: "Dystans",
        topSpeed: "Prędkość maks.",
        sprints: "Sprinty",
        time: "Czas",
        ofUsualDistance: { "\($0) % twojego zwykłego dystansu" }
    )
}
