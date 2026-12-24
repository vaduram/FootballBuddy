import Foundation

/// Texts of the "Next match", "My week" and "Last session" widgets; what they share with the readiness widget is in `WidgetStrings`.
public struct PlayerWidgetStrings: Sendable {
    public let myWeek: String
    public let myWeekDescription: String
    public let matchDescription: String
    public let lastSession: String
    public let lastSessionDescription: String
    public let freeDay: String
    public let nothingPlanned: String
    public let noSessionYet: String
    public let then: String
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
        myWeekDescription: "What is planned for the next seven days, and today's plan in words.",
        matchDescription: "Days to your next match, the opponent and the kick-off.",
        lastSession: "Last session",
        lastSessionDescription: "Distance, top speed and sprints of your last match or training.",
        freeDay: "Free day",
        nothingPlanned: "Nothing planned this week",
        noSessionYet: "No session yet",
        then: "Then",
        distance: "Distance",
        topSpeed: "Top speed",
        sprints: "Sprints",
        time: "Time",
        ofUsualDistance: { "\($0) % of your usual distance" }
    )

    static let cs = PlayerWidgetStrings(
        myWeek: "Můj týden",
        myWeekDescription: "Co tě čeká v příštích sedmi dnech a dnešní plán slovy.",
        matchDescription: "Kolik dní zbývá do zápasu, soupeř a výkop.",
        lastSession: "Poslední výkon",
        lastSessionDescription: "Vzdálenost, nejvyšší rychlost a sprinty z posledního zápasu nebo tréninku.",
        freeDay: "Volný den",
        nothingPlanned: "Tento týden nic v plánu",
        noSessionYet: "Zatím žádný výkon",
        then: "Potom",
        distance: "Vzdálenost",
        topSpeed: "Nejvyšší rychlost",
        sprints: "Sprinty",
        time: "Čas",
        ofUsualDistance: { "\($0) % tvé obvyklé vzdálenosti" }
    )

    static let de = PlayerWidgetStrings(
        myWeek: "Meine Woche",
        myWeekDescription: "Was in den nächsten sieben Tagen ansteht, mit dem heutigen Plan in Worten.",
        matchDescription: "Tage bis zum nächsten Spiel, Gegner und Anstoß.",
        lastSession: "Letzte Einheit",
        lastSessionDescription: "Distanz, Höchsttempo und Sprints aus dem letzten Spiel oder Training.",
        freeDay: "Freier Tag",
        nothingPlanned: "Diese Woche nichts geplant",
        noSessionYet: "Noch keine Einheit",
        then: "Danach",
        distance: "Distanz",
        topSpeed: "Höchsttempo",
        sprints: "Sprints",
        time: "Zeit",
        ofUsualDistance: { "\($0) % deiner üblichen Distanz" }
    )

    static let fr = PlayerWidgetStrings(
        myWeek: "Ma semaine",
        myWeekDescription: "Ce qui t’attend dans les sept prochains jours, avec le programme du jour.",
        matchDescription: "Jours avant ton prochain match, adversaire et coup d’envoi.",
        lastSession: "Dernière séance",
        lastSessionDescription: "Distance, vitesse max et sprints de ton dernier match ou entraînement.",
        freeDay: "Jour libre",
        nothingPlanned: "Rien de prévu cette semaine",
        noSessionYet: "Aucune séance pour l’instant",
        then: "Ensuite",
        distance: "Distance",
        topSpeed: "Vitesse max",
        sprints: "Sprints",
        time: "Temps",
        ofUsualDistance: { "\($0) % de ta distance habituelle" }
    )

    static let es = PlayerWidgetStrings(
        myWeek: "Mi semana",
        myWeekDescription: "Lo que te espera en los próximos siete días y el plan de hoy en palabras.",
        matchDescription: "Días hasta tu próximo partido, rival y hora de inicio.",
        lastSession: "Última sesión",
        lastSessionDescription: "Distancia, velocidad máxima y sprints de tu último partido o entrenamiento.",
        freeDay: "Día libre",
        nothingPlanned: "Nada previsto esta semana",
        noSessionYet: "Aún no hay sesiones",
        then: "Después",
        distance: "Distancia",
        topSpeed: "Velocidad máx.",
        sprints: "Sprints",
        time: "Tiempo",
        ofUsualDistance: { "\($0) % de tu distancia habitual" }
    )

    static let pl = PlayerWidgetStrings(
        myWeek: "Mój tydzień",
        myWeekDescription: "Co cię czeka przez najbliższe siedem dni i dzisiejszy plan słowami.",
        matchDescription: "Ile dni do następnego meczu, rywal i godzina rozpoczęcia.",
        lastSession: "Ostatnia sesja",
        lastSessionDescription: "Dystans, najwyższa prędkość i sprinty z ostatniego meczu lub treningu.",
        freeDay: "Dzień wolny",
        nothingPlanned: "Nic w planach w tym tygodniu",
        noSessionYet: "Brak sesji",
        then: "Potem",
        distance: "Dystans",
        topSpeed: "Prędkość maks.",
        sprints: "Sprinty",
        time: "Czas",
        ofUsualDistance: { "\($0) % twojego zwykłego dystansu" }
    )
}
