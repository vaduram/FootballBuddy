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
    /// Beside a shared rank: "2nd · level".
    public let level: String
    public let tooFewRanked: String
    /// How the score is made; the window in weeks.
    public let scoreNote: @Sendable (Int) -> String
    /// A metric against the group; the argument is the signed z, e.g. "+0.9".
    public let zClearlyAbove: @Sendable (String) -> String
    public let zAbove: @Sendable (String) -> String
    public let zAverage: @Sendable (String) -> String
    public let zBelow: @Sendable (String) -> String
    public let zClearlyBelow: @Sendable (String) -> String
    public let followErrorYourself: String
    public let followErrorAlreadyFollowing: String
    public let followErrorAlreadyRequested: String
    public let followErrorNotAccepting: String
    public let followErrorNotFound: String
    /// `CommunityError` and `CommunityAvailability`: why sharing does not work right now.
    public let sharingNeedsICloud: String
    public let signInToICloud: String
    public let communityBusy: String
    public let notYourRecord: String
    /// Any other failure: no network, a backend error.
    public let communityUnreachable: String
    /// Consent and profile: who can read what.
    public let whoSees: String
    public let whoSeesComparison: String
    public let whoSeesFriends: String
    /// What stays readable to any iCloud user of the app's database.
    public let whoSeesOpen: String
    public let minors: String
    public let hubFooter: String
    /// What deleting does, and what it leaves for a while.
    public let deleteNote: String
    public let friendWaiting: String
    public let handleRefused: String
    public let report: String
    public let reportName: String
    public let reportNumbers: String
    public let reportOther: String
    public let reportNote: String
    public let reportSent: String
    public let block: String
    public let unblock: String
    /// Section with the blocked players.
    public let blocked: String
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
        scopeEveryone: { $0 == 1 ? "Compared with 1 other player, adjusted for position (too few in your position)"
                                 : "Compared with all \($0) other ranked players, adjusted for position (too few in your position)" },
        scopeNobody: "No one to compare with yet.",
        notEnoughMinutes: { "Not ranked yet: \($0) of \($1) match minutes in the last 6 weeks." },
        goalkeeperNotRanked: "Goalkeepers aren't ranked on running metrics.",
        youLead: "You lead your group.",
        improveStep: { "\(lowerFirst($0)) to \($1)" },
        improve: { "Raise \(list($0, "and")) to overtake \($1)." },
        level: "level",
        tooFewRanked: "Fewer than 4 players have enough match minutes, so there is no table yet: here are your own numbers.",
        scoreNote: { "Matches of at least 30 minutes, last \($0) weeks. The score is 50 plus 10 × the average of five values measured against the group (distance, high-speed running, sprints and accelerations per 90 minutes, and top speed); with few minutes each value is pulled towards the middle. Players less than 3 points apart are level. A comparison of running output, nothing more." },
        zClearlyAbove: { "Clearly above the group (\($0) SD)" },
        zAbove: { "Above the group (\($0) SD)" },
        zAverage: { "About average (\($0) SD)" },
        zBelow: { "Below the group (\($0) SD)" },
        zClearlyBelow: { "Clearly below the group (\($0) SD)" },
        followErrorYourself: "That's you.",
        followErrorAlreadyFollowing: "You already follow this player.",
        followErrorAlreadyRequested: "Your request is waiting for an answer.",
        followErrorNotAccepting: "This player doesn't accept follow requests.",
        followErrorNotFound: "The request no longer exists.",
        sharingNeedsICloud: "Sharing is not switched on in this version. Your choices are saved on this iPhone.",
        signInToICloud: "To share with other players, sign in to iCloud in the iPhone Settings app. Until then your choices stay on this iPhone.",
        communityBusy: "The community is busy right now. Try again in a few minutes.",
        notYourRecord: "Some of the shared data belongs to another iCloud account, so it can't be changed from this iPhone.",
        communityUnreachable: "The community could not be reached. Try again later.",
        whoSees: "Who sees it",
        whoSeesComparison: "Comparison: anyone using the app can see your weekly totals.",
        whoSeesFriends: "Friends: only those you approve can read your weekly totals. They are encrypted for them.",
        whoSeesOpen: "Your profile and who asked to follow whom are not encrypted.",
        minors: "Under 16? Agree on this with a parent first.",
        hubFooter: "Never shared: heart rate, sleep, check-ins, location or notes.",
        deleteNote: "Your profile, weekly totals and requests are deleted now. Requests others sent you disappear once they open the app. Your own sessions stay on this iPhone.",
        friendWaiting: "The weeks appear once your friend opens the app.",
        handleRefused: "Choose another handle, this one isn't allowed.",
        report: "Report",
        reportName: "Offensive name",
        reportNumbers: "Made-up numbers",
        reportOther: "Something else",
        reportNote: "The report goes to the people who run the app. The player won't know.",
        reportSent: "Thanks, the report was sent.",
        block: "Block",
        unblock: "Unblock",
        blocked: "Blocked"
    )

    static let cs = CommunityStrings(
        metricDistance: "Vzdálenost",
        metricHighSpeed: "Rychlý běh",
        metricSprints: "Sprinty",
        metricTopSpeed: "Nejvyšší rychlost",
        metricAccelerations: "Zrychlení",
        per90: { "\($0) / 90 min" },
        scopePosition: { $0 == 1 ? "Porovnání s 1 hráčem na tvé pozici" : "Porovnání s \($0) hráči na tvé pozici" },
        scopeEveryone: { $0 == 1 ? "Porovnání s 1 dalším hráčem, upravené podle pozice (na tvé pozici je jich málo)"
                                 : "Porovnání se všemi \($0) hodnocenými hráči, upravené podle pozice (na tvé pozici je jich málo)" },
        scopeNobody: "Zatím není s kým porovnávat.",
        notEnoughMinutes: { "Zatím nehodnoceno: \($0) z \($1) minut v zápasech za posledních 6 týdnů." },
        goalkeeperNotRanked: "Brankáři se v běžeckých metrikách nehodnotí.",
        youLead: "Ve skupině vedeš.",
        improveStep: { "\(lowerFirst($0)) na \($1)" },
        improve: { "Zvedni \(list($0, "a")) a předběhneš \($1)." },
        level: "stejně",
        tooFewRanked: "Dost minut v zápasech mají zatím méně než 4 hráči, tabulka proto ještě není: tady jsou tvoje vlastní čísla.",
        scoreNote: { "Zápasy od 30 minut, posledních \($0) týdnů. Skóre je 50 plus 10 × průměr pěti hodnot měřených proti skupině (vzdálenost, rychlý běh, sprinty a zrychlení na 90 minut a nejvyšší rychlost); při malém počtu minut se každá hodnota táhne ke středu. Hráči, kteří se liší o méně než 3 body, jsou na stejném místě. Je to srovnání běžeckého výkonu, nic víc." },
        zClearlyAbove: { "Jasně nad skupinou (\($0) SO)" },
        zAbove: { "Nad skupinou (\($0) SO)" },
        zAverage: { "Zhruba průměr (\($0) SO)" },
        zBelow: { "Pod skupinou (\($0) SO)" },
        zClearlyBelow: { "Jasně pod skupinou (\($0) SO)" },
        followErrorYourself: "To jsi ty.",
        followErrorAlreadyFollowing: "Tohoto hráče už sleduješ.",
        followErrorAlreadyRequested: "Tvoje žádost čeká na odpověď.",
        followErrorNotAccepting: "Tento hráč nepřijímá žádosti o sledování.",
        followErrorNotFound: "Žádost už neexistuje.",
        sharingNeedsICloud: "Sdílení v této verzi ještě není zapnuté. Tvoje volby jsou uložené v tomto iPhonu.",
        signInToICloud: "Pro sdílení s ostatními hráči se přihlas k iCloudu v aplikaci Nastavení v iPhonu. Do té doby zůstanou tvoje volby v tomto iPhonu.",
        communityBusy: "Komunita je teď přetížená. Zkus to za pár minut.",
        notYourRecord: "Část sdílených dat patří k jinému účtu iCloud, proto je z tohoto iPhonu nejde změnit.",
        communityUnreachable: "Komunita není dostupná. Zkus to později.",
        whoSees: "Kdo to uvidí",
        whoSeesComparison: "Srovnání: tvoje týdenní součty uvidí každý, kdo appku používá.",
        whoSeesFriends: "Kamarádi: tvoje týdenní součty přečtou jen ti, které schválíš. Jsou pro ně zašifrované.",
        whoSeesOpen: "Tvůj profil a to, kdo koho požádal o sledování, zašifrované není.",
        minors: "Je ti méně než 16? Domluv se nejdřív s rodiči.",
        hubFooter: "Nikdy se nesdílí tep, spánek, dotazníky, poloha ani poznámky.",
        deleteNote: "Tvůj profil, týdenní součty a žádosti se smažou hned. Žádosti, které ti poslali jiní, zmizí, až si otevřou appku. Tvoje tréninky zůstanou v tomto iPhonu.",
        friendWaiting: "Týdny se objeví, až si kamarád otevře appku.",
        handleRefused: "Vyber jinou přezdívku, tahle není povolená.",
        report: "Nahlásit",
        reportName: "Urážlivé jméno",
        reportNumbers: "Vymyšlená čísla",
        reportOther: "Něco jiného",
        reportNote: "Nahlášení dostanou lidé, kteří appku provozují. Hráč se to nedozví.",
        reportSent: "Díky, nahlášení je odeslané.",
        block: "Zablokovat",
        unblock: "Odblokovat",
        blocked: "Zablokovaní"
    )

    static let de = CommunityStrings(
        metricDistance: "Distanz",
        metricHighSpeed: "Schnelle Läufe",
        metricSprints: "Sprints",
        metricTopSpeed: "Höchstgeschwindigkeit",
        metricAccelerations: "Beschleunigungen",
        per90: { "\($0) / 90 Min." },
        scopePosition: { $0 == 1 ? "Verglichen mit 1 Spieler auf deiner Position" : "Verglichen mit \($0) Spielern auf deiner Position" },
        scopeEveryone: { $0 == 1 ? "Verglichen mit 1 anderen Spieler, nach Position angepasst (zu wenige auf deiner Position)"
                                 : "Verglichen mit allen \($0) gewerteten Spielern, nach Position angepasst (zu wenige auf deiner Position)" },
        scopeNobody: "Noch niemand zum Vergleichen.",
        notEnoughMinutes: { "Noch nicht gewertet: \($0) von \($1) Spielminuten in den letzten 6 Wochen." },
        goalkeeperNotRanked: "Torhüter werden bei Laufwerten nicht gewertet.",
        youLead: "Du führst deine Gruppe an.",
        improveStep: { "\($0) auf \($1)" },
        improve: { "Steigere \(list($0, "und")), um \($1) zu überholen." },
        level: "gleichauf",
        tooFewRanked: "Weniger als 4 Spieler haben genug Spielminuten, daher gibt es noch keine Tabelle: Hier sind deine eigenen Werte.",
        scoreNote: { "Spiele ab 30 Minuten, letzte \($0) Wochen. Die Punktzahl ist 50 plus 10 × der Durchschnitt von fünf Werten im Vergleich zur Gruppe (Distanz, schnelles Laufen, Sprints und Beschleunigungen pro 90 Minuten sowie Höchsttempo); bei wenigen Minuten wird jeder Wert zur Mitte gezogen. Spieler, die weniger als 3 Punkte trennen, sind gleichauf. Ein Vergleich der Laufleistung, mehr nicht." },
        zClearlyAbove: { "Klar über der Gruppe (\($0) SD)" },
        zAbove: { "Über der Gruppe (\($0) SD)" },
        zAverage: { "Etwa Durchschnitt (\($0) SD)" },
        zBelow: { "Unter der Gruppe (\($0) SD)" },
        zClearlyBelow: { "Klar unter der Gruppe (\($0) SD)" },
        followErrorYourself: "Das bist du.",
        followErrorAlreadyFollowing: "Du folgst diesem Spieler bereits.",
        followErrorAlreadyRequested: "Deine Anfrage wartet auf eine Antwort.",
        followErrorNotAccepting: "Dieser Spieler nimmt keine Folgeanfragen an.",
        followErrorNotFound: "Die Anfrage gibt es nicht mehr.",
        sharingNeedsICloud: "Teilen ist in dieser Version noch nicht eingeschaltet. Deine Einstellungen sind auf diesem iPhone gespeichert.",
        signInToICloud: "Um mit anderen Spielern zu teilen, melde dich in der Einstellungen-App des iPhone bei iCloud an. Bis dahin bleibt deine Auswahl auf diesem iPhone.",
        communityBusy: "Die Community ist gerade ausgelastet. Versuche es in ein paar Minuten erneut.",
        notYourRecord: "Ein Teil der geteilten Daten gehört zu einem anderen iCloud-Account und lässt sich auf diesem iPhone nicht ändern.",
        communityUnreachable: "Die Community ist nicht erreichbar. Versuche es später erneut.",
        whoSees: "Wer es sieht",
        whoSeesComparison: "Vergleich: Alle, die die App nutzen, sehen deine Wochensummen.",
        whoSeesFriends: "Freunde: Nur wen du bestätigst, kann deine Wochensummen lesen. Sie sind dafür verschlüsselt.",
        whoSeesOpen: "Dein Profil und wer wem folgen wollte, ist nicht verschlüsselt.",
        minors: "Unter 16? Sprich zuerst mit deinen Eltern.",
        hubFooter: "Nie geteilt: Herzfrequenz, Schlaf, Check-ins, Standort oder Notizen.",
        deleteNote: "Dein Profil, deine Wochensummen und Anfragen werden sofort gelöscht. Anfragen anderer an dich verschwinden, sobald sie die App öffnen. Deine Einheiten bleiben auf diesem iPhone.",
        friendWaiting: "Die Wochen erscheinen, sobald dein Freund die App öffnet.",
        handleRefused: "Wähle einen anderen Namen, dieser ist nicht erlaubt.",
        report: "Melden",
        reportName: "Beleidigender Name",
        reportNumbers: "Erfundene Werte",
        reportOther: "Etwas anderes",
        reportNote: "Die Meldung geht an die Betreiber der App. Der Spieler erfährt nichts davon.",
        reportSent: "Danke, die Meldung ist gesendet.",
        block: "Blockieren",
        unblock: "Freigeben",
        blocked: "Blockiert"
    )

    static let fr = CommunityStrings(
        metricDistance: "Distance",
        metricHighSpeed: "Course à haute intensité",
        metricSprints: "Sprints",
        metricTopSpeed: "Vitesse max.",
        metricAccelerations: "Accélérations",
        per90: { "\($0) / 90 min" },
        scopePosition: { $0 == 1 ? "Comparé à 1 joueur à ton poste" : "Comparé à \($0) joueurs à ton poste" },
        scopeEveryone: { $0 == 1 ? "Comparé à 1 autre joueur, ajusté selon le poste (trop peu à ton poste)"
                                 : "Comparé aux \($0) autres joueurs classés, ajusté selon le poste (trop peu à ton poste)" },
        scopeNobody: "Personne à qui te comparer pour l’instant.",
        notEnoughMinutes: { "Pas encore classé : \($0) sur \($1) minutes de match ces 6 dernières semaines." },
        goalkeeperNotRanked: "Les gardiens ne sont pas classés sur les données de course.",
        youLead: "Tu es en tête de ton groupe.",
        improveStep: { "\(lowerFirst($0)) à \($1)" },
        improve: { "Porte \(list($0, "et")) pour dépasser \($1)." },
        level: "à égalité",
        tooFewRanked: "Moins de 4 joueurs ont assez de minutes de match, il n’y a donc pas encore de classement : voici tes propres chiffres.",
        scoreNote: { "Matchs d’au moins 30 minutes, \($0) dernières semaines. Le score vaut 50 plus 10 × la moyenne de cinq valeurs mesurées par rapport au groupe (distance, course à haute vitesse, sprints et accélérations par 90 minutes, et vitesse maximale) ; avec peu de minutes, chaque valeur est ramenée vers le milieu. Les joueurs à moins de 3 points d’écart sont à égalité. Une comparaison de la course, rien de plus." },
        zClearlyAbove: { "Nettement au-dessus du groupe (\($0) ET)" },
        zAbove: { "Au-dessus du groupe (\($0) ET)" },
        zAverage: { "Dans la moyenne (\($0) ET)" },
        zBelow: { "En dessous du groupe (\($0) ET)" },
        zClearlyBelow: { "Nettement en dessous du groupe (\($0) ET)" },
        followErrorYourself: "C’est toi.",
        followErrorAlreadyFollowing: "Tu suis déjà ce joueur.",
        followErrorAlreadyRequested: "Ta demande attend une réponse.",
        followErrorNotAccepting: "Ce joueur n’accepte pas les demandes de suivi.",
        followErrorNotFound: "Cette demande n’existe plus.",
        sharingNeedsICloud: "Le partage n’est pas encore activé dans cette version. Tes choix sont enregistrés sur cet iPhone.",
        signInToICloud: "Pour partager avec d’autres joueurs, connecte-toi à iCloud dans l’app Réglages de l’iPhone. D’ici là, tes choix restent sur cet iPhone.",
        communityBusy: "La communauté est surchargée pour le moment. Réessaie dans quelques minutes.",
        notYourRecord: "Une partie des données partagées appartient à un autre compte iCloud : impossible de la modifier depuis cet iPhone.",
        communityUnreachable: "La communauté est injoignable. Réessaie plus tard.",
        whoSees: "Qui le voit",
        whoSeesComparison: "Comparaison : tous ceux qui utilisent l’app voient tes totaux de la semaine.",
        whoSeesFriends: "Amis : seuls ceux que tu acceptes peuvent lire tes totaux de la semaine. Ils sont chiffrés pour eux.",
        whoSeesOpen: "Ton profil et les demandes de suivi ne sont pas chiffrés.",
        minors: "Moins de 16 ans ? Parles-en d’abord avec un parent.",
        hubFooter: "Jamais partagés : fréquence cardiaque, sommeil, questionnaires, position et notes.",
        deleteNote: "Ton profil, tes totaux et tes demandes sont supprimés tout de suite. Les demandes que tu as reçues disparaissent quand leurs auteurs ouvrent l’app. Tes séances restent sur cet iPhone.",
        friendWaiting: "Les semaines s’affichent dès que ton ami ouvre l’app.",
        handleRefused: "Choisis un autre pseudo, celui-ci n’est pas autorisé.",
        report: "Signaler",
        reportName: "Nom offensant",
        reportNumbers: "Chiffres inventés",
        reportOther: "Autre chose",
        reportNote: "Le signalement va aux personnes qui gèrent l’app. Le joueur n’en saura rien.",
        reportSent: "Merci, le signalement est envoyé.",
        block: "Bloquer",
        unblock: "Débloquer",
        blocked: "Bloqués"
    )

    static let es = CommunityStrings(
        metricDistance: "Distancia",
        metricHighSpeed: "Carrera a alta velocidad",
        metricSprints: "Sprints",
        metricTopSpeed: "Velocidad máxima",
        metricAccelerations: "Aceleraciones",
        per90: { "\($0) / 90 min" },
        scopePosition: { $0 == 1 ? "Comparado con 1 jugador de tu posición" : "Comparado con \($0) jugadores de tu posición" },
        scopeEveryone: { $0 == 1 ? "Comparado con 1 jugador más, ajustado por posición (pocos en tu posición)"
                                 : "Comparado con los \($0) jugadores clasificados, ajustado por posición (pocos en tu posición)" },
        scopeNobody: "Todavía no hay con quién compararte.",
        notEnoughMinutes: { "Aún sin clasificar: \($0) de \($1) minutos de partido en las últimas 6 semanas." },
        goalkeeperNotRanked: "Los porteros no se clasifican en métricas de carrera.",
        youLead: "Lideras tu grupo.",
        improveStep: { "\(lowerFirst($0)) a \($1)" },
        improve: { "Sube \(list($0, "y")) para superar a \($1)." },
        level: "empatado",
        tooFewRanked: "Menos de 4 jugadores tienen suficientes minutos de partido, así que aún no hay tabla: aquí están tus propios números.",
        scoreNote: { "Partidos de al menos 30 minutos, últimas \($0) semanas. La puntuación es 50 más 10 × la media de cinco valores medidos frente al grupo (distancia, carrera a alta velocidad, sprints y aceleraciones por 90 minutos, y velocidad máxima); con pocos minutos cada valor se acerca al centro. Los jugadores separados por menos de 3 puntos están empatados. Una comparación del rendimiento de carrera, nada más." },
        zClearlyAbove: { "Claramente por encima del grupo (\($0) DE)" },
        zAbove: { "Por encima del grupo (\($0) DE)" },
        zAverage: { "En la media (\($0) DE)" },
        zBelow: { "Por debajo del grupo (\($0) DE)" },
        zClearlyBelow: { "Claramente por debajo del grupo (\($0) DE)" },
        followErrorYourself: "Eres tú.",
        followErrorAlreadyFollowing: "Ya sigues a este jugador.",
        followErrorAlreadyRequested: "Tu solicitud espera respuesta.",
        followErrorNotAccepting: "Este jugador no acepta solicitudes de seguimiento.",
        followErrorNotFound: "La solicitud ya no existe.",
        sharingNeedsICloud: "Compartir aún no está activado en esta versión. Tus opciones se guardan en este iPhone.",
        signInToICloud: "Para compartir con otros jugadores, inicia sesión en iCloud en la app Ajustes del iPhone. Hasta entonces tus opciones se quedan en este iPhone.",
        communityBusy: "La comunidad está saturada ahora mismo. Inténtalo de nuevo en unos minutos.",
        notYourRecord: "Parte de los datos compartidos pertenece a otra cuenta de iCloud, así que no se puede cambiar desde este iPhone.",
        communityUnreachable: "No se puede conectar con la comunidad. Inténtalo más tarde.",
        whoSees: "Quién lo ve",
        whoSeesComparison: "Comparación: todos los que usan la app ven tus totales semanales.",
        whoSeesFriends: "Amigos: solo quienes apruebes pueden leer tus totales semanales. Están cifrados para ellos.",
        whoSeesOpen: "Tu perfil y quién pidió seguir a quién no están cifrados.",
        minors: "¿Tienes menos de 16 años? Háblalo antes con tus padres.",
        hubFooter: "Nunca se comparten: frecuencia cardiaca, sueño, cuestionarios, ubicación ni notas.",
        deleteNote: "Tu perfil, tus totales semanales y tus solicitudes se eliminan ahora. Las solicitudes que te enviaron desaparecen cuando sus autores abren la app. Tus sesiones se quedan en este iPhone.",
        friendWaiting: "Las semanas aparecen cuando tu amigo abre la app.",
        handleRefused: "Elige otro apodo, este no está permitido.",
        report: "Denunciar",
        reportName: "Nombre ofensivo",
        reportNumbers: "Números inventados",
        reportOther: "Otra cosa",
        reportNote: "La denuncia llega a quienes gestionan la app. El jugador no lo sabrá.",
        reportSent: "Gracias, la denuncia se ha enviado.",
        block: "Bloquear",
        unblock: "Desbloquear",
        blocked: "Bloqueados"
    )

    static let pl = CommunityStrings(
        metricDistance: "Dystans",
        metricHighSpeed: "Bieg z dużą prędkością",
        metricSprints: "Sprinty",
        metricTopSpeed: "Prędkość maks.",
        metricAccelerations: "Przyspieszenia",
        per90: { "\($0) / 90 min" },
        scopePosition: { $0 == 1 ? "W porównaniu z 1 zawodnikiem na twojej pozycji" : "W porównaniu z \($0) zawodnikami na twojej pozycji" },
        scopeEveryone: { $0 == 1 ? "W porównaniu z 1 innym zawodnikiem, z korektą na pozycję (za mało na twojej pozycji)"
                                 : "W porównaniu ze wszystkimi \($0) sklasyfikowanymi zawodnikami, z korektą na pozycję (za mało na twojej pozycji)" },
        scopeNobody: "Na razie nie ma z kim się porównać.",
        notEnoughMinutes: { "Jeszcze bez klasyfikacji: \($0) z \($1) minut meczowych w ostatnich 6 tygodniach." },
        goalkeeperNotRanked: "Bramkarze nie są klasyfikowani w metrykach biegowych.",
        youLead: "Prowadzisz w swojej grupie.",
        improveStep: { "\(lowerFirst($0)) do \($1)" },
        improve: { "Podnieś \(list($0, "i")), aby wyprzedzić \($1)." },
        level: "ex aequo",
        tooFewRanked: "Mniej niż 4 zawodników ma dość minut meczowych, więc tabeli jeszcze nie ma: oto twoje własne liczby.",
        scoreNote: { "Mecze od 30 minut, ostatnie \($0) tygodni. Wynik to 50 plus 10 × średnia pięciu wartości mierzonych względem grupy (dystans, szybki bieg, sprinty i przyspieszenia na 90 minut oraz prędkość maksymalna); przy niewielu minutach każda wartość jest przyciągana do środka. Zawodnicy różniący się o mniej niż 3 punkty są ex aequo. To porównanie wydolności biegowej, nic więcej." },
        zClearlyAbove: { "Wyraźnie powyżej grupy (\($0) SD)" },
        zAbove: { "Powyżej grupy (\($0) SD)" },
        zAverage: { "Mniej więcej średnio (\($0) SD)" },
        zBelow: { "Poniżej grupy (\($0) SD)" },
        zClearlyBelow: { "Wyraźnie poniżej grupy (\($0) SD)" },
        followErrorYourself: "To ty.",
        followErrorAlreadyFollowing: "Już obserwujesz tego zawodnika.",
        followErrorAlreadyRequested: "Twoja prośba czeka na odpowiedź.",
        followErrorNotAccepting: "Ten zawodnik nie przyjmuje próśb o obserwowanie.",
        followErrorNotFound: "Ta prośba już nie istnieje.",
        sharingNeedsICloud: "Udostępnianie nie jest jeszcze włączone w tej wersji. Twoje wybory są zapisane na tym iPhonie.",
        signInToICloud: "Aby udostępniać innym zawodnikom, zaloguj się do iCloud w aplikacji Ustawienia na iPhonie. Do tego czasu twoje wybory zostają na tym iPhonie.",
        communityBusy: "Społeczność jest teraz przeciążona. Spróbuj za kilka minut.",
        notYourRecord: "Część udostępnionych danych należy do innego konta iCloud, więc nie można jej zmienić na tym iPhonie.",
        communityUnreachable: "Brak połączenia ze społecznością. Spróbuj później.",
        whoSees: "Kto to widzi",
        whoSeesComparison: "Porównanie: twoje sumy tygodniowe widzi każdy, kto używa aplikacji.",
        whoSeesFriends: "Znajomi: twoje sumy tygodniowe odczytają tylko ci, których zaakceptujesz. Są dla nich zaszyfrowane.",
        whoSeesOpen: "Twój profil i to, kto kogo poprosił o obserwowanie, nie są zaszyfrowane.",
        minors: "Masz mniej niż 16 lat? Najpierw uzgodnij to z rodzicem.",
        hubFooter: "Nigdy nie udostępniamy tętna, snu, ankiet, lokalizacji ani notatek.",
        deleteNote: "Twój profil, sumy tygodniowe i prośby zostaną usunięte od razu. Prośby wysłane do ciebie znikną, gdy ich autorzy otworzą aplikację. Twoje treningi zostaną na tym iPhonie.",
        friendWaiting: "Tygodnie pojawią się, gdy znajomy otworzy aplikację.",
        handleRefused: "Wybierz inny pseudonim, ten jest niedozwolony.",
        report: "Zgłoś",
        reportName: "Obraźliwa nazwa",
        reportNumbers: "Zmyślone liczby",
        reportOther: "Coś innego",
        reportNote: "Zgłoszenie trafi do osób prowadzących aplikację. Zawodnik się o tym nie dowie.",
        reportSent: "Dziękujemy, zgłoszenie wysłano.",
        block: "Zablokuj",
        unblock: "Odblokuj",
        blocked: "Zablokowani"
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

extension MetricStanding {
    /// "Clearly above the group (+0.9 SD)": 0.2 SD is the smallest worthwhile difference and 0.6 SD
    /// a moderate one [Hopkins 2004]; `nil` when not ranked.
    public func verdict(_ language: AppLanguage = .current) -> String? {
        guard let z else { return nil }
        let s = L10n.communityStrings(language)
        let rounded = (z * 10).rounded() / 10
        let text = (rounded > 0 ? "+" : rounded < 0 ? "−" : "±") + Format.number(abs(rounded), digits: 1, language: language)
        switch z {
        case 0.6...: return s.zClearlyAbove(text)
        case 0.2..<0.6: return s.zAbove(text)
        case -0.2..<0.2: return s.zAverage(text)
        case -0.6 ..< -0.2: return s.zBelow(text)
        default: return s.zClearlyBelow(text)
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

extension CommunityError {
    /// What the player reads when a community call fails; any other error (no network, a backend error) reads
    /// as unreachable.
    public static func message(for error: any Error, language: AppLanguage = .current) -> String {
        let s = L10n.communityStrings(language)
        switch error as? CommunityError {
        case .notConfigured?: return s.sharingNeedsICloud
        case .notSignedIn?: return s.signInToICloud
        case .rateLimited?: return s.communityBusy
        case .notOwner?: return s.notYourRecord
        case nil: return s.communityUnreachable
        }
    }

    /// What a refresh the player did not ask for says: nothing while sharing is off for a reason the Community tab
    /// already shows in its footer (`CommunityAvailability`), else the same as `message(for:)`.
    public static func refreshMessage(for error: any Error, language: AppLanguage = .current) -> String? {
        switch error as? CommunityError {
        case .notConfigured?, .notSignedIn?: return nil
        default: return message(for: error, language: language)
        }
    }
}
