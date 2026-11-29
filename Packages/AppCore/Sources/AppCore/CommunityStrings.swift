import Foundation

/// Text for the comparison and friends features, kept apart from `Strings` so these screens can
/// grow without touching the shared tables. Same rule: a missing translation does not compile.
public struct CommunityStrings: Sendable {
    public let metricDistance: String
    public let metricHighSpeed: String
    public let metricSprints: String
    public let metricTopSpeed: String
    public let metricAccelerations: String
    /// "9,8 km" → "9,8 km / 90 min".
    public let per90: @Sendable (String) -> String
    /// Number of peers (without the player).
    public let scopePosition: @Sendable (Int) -> String
    public let scopeEveryone: @Sendable (Int) -> String
    public let scopeNobody: String
    /// Minutes so far, minutes needed.
    public let notEnoughMinutes: @Sendable (Int, Int) -> String
    public let goalkeeperNotRanked: String
    public let youLead: String
    /// Metric title and target value as one step: "sprints to 12 / 90 min".
    public let improveStep: @Sendable (String, String) -> String
    /// The steps, the handle of the player to overtake.
    public let improve: @Sendable ([String], String) -> String
    public let followErrorYourself: String
    public let followErrorAlreadyFollowing: String
    public let followErrorAlreadyRequested: String
    public let followErrorNotAccepting: String
    public let followErrorNotFound: String
}

extension L10n {
    public static var community: CommunityStrings { communityStrings(.current) }

    public static func communityStrings(_ language: AppLanguage) -> CommunityStrings {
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

/// "a, b and c" with the language's "and".
private func list(_ items: [String], _ and: String) -> String {
    guard items.count > 1, let last = items.last else { return items.first ?? "" }
    return items.dropLast().joined(separator: ", ") + " \(and) " + last
}

private func lowerFirst(_ text: String) -> String {
    guard let first = text.first else { return text }
    return first.lowercased() + text.dropFirst()
}

extension CommunityStrings {
    static let en = CommunityStrings(
        metricDistance: "Distance",
        metricHighSpeed: "High-speed running",
        metricSprints: "Sprints",
        metricTopSpeed: "Top speed",
        metricAccelerations: "Accelerations",
        per90: { "\($0) / 90 min" },
        scopePosition: { $0 == 1 ? "Compared with 1 player in your position" : "Compared with \($0) players in your position" },
        scopeEveryone: { $0 == 1 ? "Compared with 1 other player (too few in your position)"
                                 : "Compared with all \($0) other ranked players (too few in your position)" },
        scopeNobody: "No one to compare with yet.",
        notEnoughMinutes: { "Not ranked yet: \($0) of \($1) match minutes in the last 4 weeks." },
        goalkeeperNotRanked: "Goalkeepers aren't ranked on running metrics.",
        youLead: "You lead your group.",
        improveStep: { "\(lowerFirst($0)) to \($1)" },
        improve: { "Raise \(list($0, "and")) to overtake \($1)." },
        followErrorYourself: "That's you.",
        followErrorAlreadyFollowing: "You already follow this player.",
        followErrorAlreadyRequested: "Your request is waiting for an answer.",
        followErrorNotAccepting: "This player doesn't accept follow requests.",
        followErrorNotFound: "The request no longer exists."
    )

    static let cs = CommunityStrings(
        metricDistance: "Vzdálenost",
        metricHighSpeed: "Rychlý běh",
        metricSprints: "Sprinty",
        metricTopSpeed: "Nejvyšší rychlost",
        metricAccelerations: "Zrychlení",
        per90: { "\($0) / 90 min" },
        scopePosition: { $0 == 1 ? "Porovnání s 1 hráčem na tvé pozici" : "Porovnání s \($0) hráči na tvé pozici" },
        scopeEveryone: { $0 == 1 ? "Porovnání s 1 dalším hráčem (na tvé pozici je jich málo)"
                                 : "Porovnání se všemi \($0) hodnocenými hráči (na tvé pozici je jich málo)" },
        scopeNobody: "Zatím není s kým porovnávat.",
        notEnoughMinutes: { "Zatím nehodnoceno: \($0) z \($1) minut v zápasech za poslední 4 týdny." },
        goalkeeperNotRanked: "Brankáři se v běžeckých metrikách nehodnotí.",
        youLead: "Ve skupině vedeš.",
        improveStep: { "\(lowerFirst($0)) na \($1)" },
        improve: { "Zvedni \(list($0, "a")) a předběhneš \($1)." },
        followErrorYourself: "To jsi ty.",
        followErrorAlreadyFollowing: "Tohoto hráče už sleduješ.",
        followErrorAlreadyRequested: "Tvoje žádost čeká na odpověď.",
        followErrorNotAccepting: "Tento hráč nepřijímá žádosti o sledování.",
        followErrorNotFound: "Žádost už neexistuje."
    )

    static let de = CommunityStrings(
        metricDistance: "Distanz",
        metricHighSpeed: "Schnelle Läufe",
        metricSprints: "Sprints",
        metricTopSpeed: "Höchstgeschwindigkeit",
        metricAccelerations: "Beschleunigungen",
        per90: { "\($0) / 90 Min." },
        scopePosition: { $0 == 1 ? "Verglichen mit 1 Spieler auf deiner Position" : "Verglichen mit \($0) Spielern auf deiner Position" },
        scopeEveryone: { $0 == 1 ? "Verglichen mit 1 anderen Spieler (zu wenige auf deiner Position)"
                                 : "Verglichen mit allen \($0) gewerteten Spielern (zu wenige auf deiner Position)" },
        scopeNobody: "Noch niemand zum Vergleichen.",
        notEnoughMinutes: { "Noch nicht gewertet: \($0) von \($1) Spielminuten in den letzten 4 Wochen." },
        goalkeeperNotRanked: "Torhüter werden bei Laufwerten nicht gewertet.",
        youLead: "Du führst deine Gruppe an.",
        improveStep: { "\($0) auf \($1)" },
        improve: { "Steigere \(list($0, "und")), um \($1) zu überholen." },
        followErrorYourself: "Das bist du.",
        followErrorAlreadyFollowing: "Du folgst diesem Spieler bereits.",
        followErrorAlreadyRequested: "Deine Anfrage wartet auf eine Antwort.",
        followErrorNotAccepting: "Dieser Spieler nimmt keine Folgeanfragen an.",
        followErrorNotFound: "Die Anfrage gibt es nicht mehr."
    )

    static let fr = CommunityStrings(
        metricDistance: "Distance",
        metricHighSpeed: "Course à haute intensité",
        metricSprints: "Sprints",
        metricTopSpeed: "Vitesse max.",
        metricAccelerations: "Accélérations",
        per90: { "\($0) / 90 min" },
        scopePosition: { $0 == 1 ? "Comparé à 1 joueur à votre poste" : "Comparé à \($0) joueurs à votre poste" },
        scopeEveryone: { $0 == 1 ? "Comparé à 1 autre joueur (trop peu à votre poste)"
                                 : "Comparé aux \($0) autres joueurs classés (trop peu à votre poste)" },
        scopeNobody: "Personne à qui vous comparer pour l’instant.",
        notEnoughMinutes: { "Pas encore classé : \($0) sur \($1) minutes de match ces 4 dernières semaines." },
        goalkeeperNotRanked: "Les gardiens ne sont pas classés sur les données de course.",
        youLead: "Vous êtes en tête de votre groupe.",
        improveStep: { "\(lowerFirst($0)) à \($1)" },
        improve: { "Portez \(list($0, "et")) pour dépasser \($1)." },
        followErrorYourself: "C’est vous.",
        followErrorAlreadyFollowing: "Vous suivez déjà ce joueur.",
        followErrorAlreadyRequested: "Votre demande attend une réponse.",
        followErrorNotAccepting: "Ce joueur n’accepte pas les demandes de suivi.",
        followErrorNotFound: "Cette demande n’existe plus."
    )

    static let es = CommunityStrings(
        metricDistance: "Distancia",
        metricHighSpeed: "Carrera a alta velocidad",
        metricSprints: "Sprints",
        metricTopSpeed: "Velocidad máxima",
        metricAccelerations: "Aceleraciones",
        per90: { "\($0) / 90 min" },
        scopePosition: { $0 == 1 ? "Comparado con 1 jugador de tu posición" : "Comparado con \($0) jugadores de tu posición" },
        scopeEveryone: { $0 == 1 ? "Comparado con 1 jugador más (pocos en tu posición)"
                                 : "Comparado con los \($0) jugadores clasificados (pocos en tu posición)" },
        scopeNobody: "Todavía no hay con quién compararte.",
        notEnoughMinutes: { "Aún sin clasificar: \($0) de \($1) minutos de partido en las últimas 4 semanas." },
        goalkeeperNotRanked: "Los porteros no se clasifican en métricas de carrera.",
        youLead: "Lideras tu grupo.",
        improveStep: { "\(lowerFirst($0)) a \($1)" },
        improve: { "Sube \(list($0, "y")) para superar a \($1)." },
        followErrorYourself: "Eres tú.",
        followErrorAlreadyFollowing: "Ya sigues a este jugador.",
        followErrorAlreadyRequested: "Tu solicitud espera respuesta.",
        followErrorNotAccepting: "Este jugador no acepta solicitudes de seguimiento.",
        followErrorNotFound: "La solicitud ya no existe."
    )

    static let pl = CommunityStrings(
        metricDistance: "Dystans",
        metricHighSpeed: "Bieg z dużą prędkością",
        metricSprints: "Sprinty",
        metricTopSpeed: "Prędkość maks.",
        metricAccelerations: "Przyspieszenia",
        per90: { "\($0) / 90 min" },
        scopePosition: { $0 == 1 ? "W porównaniu z 1 zawodnikiem na twojej pozycji" : "W porównaniu z \($0) zawodnikami na twojej pozycji" },
        scopeEveryone: { $0 == 1 ? "W porównaniu z 1 innym zawodnikiem (za mało na twojej pozycji)"
                                 : "W porównaniu ze wszystkimi \($0) sklasyfikowanymi zawodnikami (za mało na twojej pozycji)" },
        scopeNobody: "Na razie nie ma z kim się porównać.",
        notEnoughMinutes: { "Jeszcze bez klasyfikacji: \($0) z \($1) minut meczowych w ostatnich 4 tygodniach." },
        goalkeeperNotRanked: "Bramkarze nie są klasyfikowani w metrykach biegowych.",
        youLead: "Prowadzisz w swojej grupie.",
        improveStep: { "\(lowerFirst($0)) do \($1)" },
        improve: { "Podnieś \(list($0, "i")), aby wyprzedzić \($1)." },
        followErrorYourself: "To ty.",
        followErrorAlreadyFollowing: "Już obserwujesz tego zawodnika.",
        followErrorAlreadyRequested: "Twoja prośba czeka na odpowiedź.",
        followErrorNotAccepting: "Ten zawodnik nie przyjmuje próśb o obserwowanie.",
        followErrorNotFound: "Ta prośba już nie istnieje."
    )
}

extension PlayerStanding {
    /// The sentence under the player's score: who they were compared with, or why they are not ranked.
    public func scopeText(_ language: AppLanguage = .current) -> String {
        let s = L10n.communityStrings(language)
        switch status {
        case .goalkeeper: return s.goalkeeperNotRanked
        case .notEnoughMinutes(let have, let need): return s.notEnoughMinutes(have, need)
        case .ranked:
            switch scope {
            case .position(_, let n): return s.scopePosition(n)
            case .everyone(let n): return s.scopeEveryone(n)
            case .nobody: return s.scopeNobody
            }
        }
    }
}

extension ImprovementHint {
    public func text(_ language: AppLanguage = .current) -> String {
        let s = L10n.communityStrings(language)
        let items = steps.map { s.improveStep(title($0.metric, language), $0.metric.formatted($0.target, language: language)) }
        return s.improve(items, overtakes.handle)
    }

    private func title(_ metric: ComparisonMetric, _ language: AppLanguage) -> String {
        let s = L10n.communityStrings(language)
        switch metric {
        case .distance: return s.metricDistance
        case .highSpeed: return s.metricHighSpeed
        case .sprints: return s.metricSprints
        case .topSpeed: return s.metricTopSpeed
        case .accelerations: return s.metricAccelerations
        }
    }
}
