import Foundation

/// Text on and around the player card, in the six app languages.
public struct PlayerCardStrings: Sendable {
    /// Short label printed on the card.
    public let names: [CardAttribute: String]
    /// One line on what the number is made of, for the card editor.
    public let explanations: [CardAttribute: String]
    /// Under the card while the per-90 numbers rest on fewer minutes than the threshold.
    public let provisional: @Sendable (Int) -> String
    public let goalkeeperNote: String
    /// The card has no numbers yet.
    public let notEnoughData: String
    /// How the scale works.
    public let scaleNote: String
    /// How the overall is weighted for this position (the title as given by `PlayingPosition`).
    public let overallNote: @Sendable (String) -> String
    public let overallNoteNoPosition: String
    public let photoPrivacy: String
    public let photoNoPerson: String

    public static var current: PlayerCardStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> PlayerCardStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }

    public func name(_ attribute: CardAttribute) -> String { names[attribute] ?? attribute.rawValue }
    public func explanation(_ attribute: CardAttribute) -> String { explanations[attribute] ?? "" }

    static let en = PlayerCardStrings(
        names: [.speed: "Speed", .sprints: "Sprints", .fastRunning: "Fast running", .bursts: "Bursts",
                .stamina: "Stamina", .regularity: "Regularity"],
        explanations: [
            .speed: "Your top speed this season.",
            .sprints: "Sprints per 90 minutes.",
            .fastRunning: "Metres above 19.8 km/h per 90 minutes.",
            .bursts: "Quick accelerations per 90 minutes.",
            .stamina: "Kilometres per 90 minutes.",
            .regularity: "Sessions per week over the last six weeks.",
        ],
        provisional: { "Provisional until you have \($0) minutes of football this season." },
        goalkeeperNote: "Goalkeepers get no overall: the watch measures running, not saves.",
        notEnoughData: "Play 90 minutes with the watch and your numbers appear here.",
        scaleNote: "Each number compares your recordings with published match data from amateur players: around 72 is a typical amateur match, the high 90s is professional level. The watch measures GPS once a second, which reads short sprints a little low.",
        overallNote: { "The overall weighs the six numbers for a \($0.lowercased())." },
        overallNoteNoPosition: "The overall weighs all six numbers the same until you choose your position in Settings.",
        photoPrivacy: "Your photo stays on this iPhone and in your backups. It is never uploaded or shown to other players, only in images you share yourself.",
        photoNoPerson: "No person found in the photo, so it is used as it is."
    )

    static let cs = PlayerCardStrings(
        names: [.speed: "Rychlost", .sprints: "Sprinty", .fastRunning: "Rychlý běh", .bursts: "Starty",
                .stamina: "Výdrž", .regularity: "Pravidelnost"],
        explanations: [
            .speed: "Tvoje nejvyšší rychlost v této sezóně.",
            .sprints: "Sprinty na 90 minut.",
            .fastRunning: "Metry nad 19,8 km/h na 90 minut.",
            .bursts: "Prudká zrychlení na 90 minut.",
            .stamina: "Kilometry na 90 minut.",
            .regularity: "Tréninky a zápasy za týden v posledních šesti týdnech.",
        ],
        provisional: { "Předběžné, dokud nebudeš mít v sezóně \($0) minut fotbalu." },
        goalkeeperNote: "Brankáři celkové hodnocení nemají: hodinky měří běh, ne zákroky.",
        notEnoughData: "Odehraj s hodinkami 90 minut a tvoje čísla se tu objeví.",
        scaleNote: "Každé číslo porovnává tvoje záznamy s publikovanými daty ze zápasů amatérů: kolem 72 je běžný amatérský zápas, vysoké devadesátky profesionální úroveň. Hodinky měří GPS jednou za sekundu, takže krátké sprinty vycházejí o něco níž.",
        overallNote: { "Celkové hodnocení váží šest čísel podle pozice: \($0.lowercased())." },
        overallNoteNoPosition: "Celkové hodnocení počítá všech šest čísel stejně, dokud si v Nastavení nevybereš pozici.",
        photoPrivacy: "Tvoje fotka zůstává v tomto iPhonu a ve tvých zálohách. Nikam se nenahrává a ostatní hráči ji neuvidí, jen na obrázcích, které sám nasdílíš.",
        photoNoPerson: "Na fotce se nenašel člověk, proto se použije celá."
    )

    static let de = PlayerCardStrings(
        names: [.speed: "Tempo", .sprints: "Sprints", .fastRunning: "Schnelle Läufe", .bursts: "Antritte",
                .stamina: "Ausdauer", .regularity: "Regelmäßig"],
        explanations: [
            .speed: "Dein Höchsttempo in dieser Saison.",
            .sprints: "Sprints pro 90 Minuten.",
            .fastRunning: "Meter über 19,8 km/h pro 90 Minuten.",
            .bursts: "Schnelle Beschleunigungen pro 90 Minuten.",
            .stamina: "Kilometer pro 90 Minuten.",
            .regularity: "Einheiten pro Woche in den letzten sechs Wochen.",
        ],
        provisional: { "Vorläufig, bis du in dieser Saison \($0) Minuten Fußball hast." },
        goalkeeperNote: "Torhüter bekommen keine Gesamtwertung: Die Uhr misst Laufen, keine Paraden.",
        notEnoughData: "Spiel 90 Minuten mit der Uhr, dann erscheinen hier deine Werte.",
        scaleNote: "Jeder Wert vergleicht deine Aufzeichnungen mit veröffentlichten Spieldaten von Amateuren: um 72 ist ein typisches Amateurspiel, die hohen 90er sind Profiniveau. Die Uhr misst GPS einmal pro Sekunde, kurze Sprints fallen dadurch etwas niedriger aus.",
        overallNote: { "Die Gesamtwertung gewichtet die sechs Werte für die Position: \($0)." },
        overallNoteNoPosition: "Die Gesamtwertung zählt alle sechs Werte gleich, bis du in den Einstellungen deine Position wählst.",
        photoPrivacy: "Dein Foto bleibt auf diesem iPhone und in deinen Backups. Es wird nie hochgeladen oder anderen Spielern gezeigt, nur in Bildern, die du selbst teilst.",
        photoNoPerson: "Auf dem Foto wurde keine Person gefunden, daher wird es unverändert verwendet."
    )

    static let fr = PlayerCardStrings(
        names: [.speed: "Vitesse", .sprints: "Sprints", .fastRunning: "Course rapide", .bursts: "Démarrages",
                .stamina: "Endurance", .regularity: "Régularité"],
        explanations: [
            .speed: "Ta vitesse maximale de la saison.",
            .sprints: "Sprints par 90 minutes.",
            .fastRunning: "Mètres au-dessus de 19,8 km/h par 90 minutes.",
            .bursts: "Accélérations vives par 90 minutes.",
            .stamina: "Kilomètres par 90 minutes.",
            .regularity: "Séances par semaine sur les six dernières semaines.",
        ],
        provisional: { "Provisoire jusqu’à \($0) minutes de football cette saison." },
        goalkeeperNote: "Les gardiens n’ont pas de note globale : la montre mesure la course, pas les arrêts.",
        notEnoughData: "Joue 90 minutes avec la montre et tes chiffres apparaîtront ici.",
        scaleNote: "Chaque chiffre compare tes enregistrements aux données publiées de matchs amateurs : autour de 72, c’est un match amateur typique, le haut des 90 correspond au niveau professionnel. La montre mesure le GPS une fois par seconde, ce qui sous-estime un peu les sprints courts.",
        overallNote: { "La note globale pondère les six chiffres pour le poste : \($0.lowercased())." },
        overallNoteNoPosition: "La note globale compte les six chiffres à égalité tant que tu n’as pas choisi ton poste dans les Réglages.",
        photoPrivacy: "Ta photo reste sur cet iPhone et dans tes sauvegardes. Elle n’est jamais envoyée ni montrée aux autres joueurs, seulement dans les images que tu partages toi-même.",
        photoNoPerson: "Aucune personne trouvée sur la photo, elle est donc utilisée telle quelle."
    )

    static let es = PlayerCardStrings(
        names: [.speed: "Velocidad", .sprints: "Sprints", .fastRunning: "Carrera rápida", .bursts: "Arranques",
                .stamina: "Resistencia", .regularity: "Constancia"],
        explanations: [
            .speed: "Tu velocidad máxima de la temporada.",
            .sprints: "Sprints por 90 minutos.",
            .fastRunning: "Metros por encima de 19,8 km/h por 90 minutos.",
            .bursts: "Aceleraciones rápidas por 90 minutos.",
            .stamina: "Kilómetros por 90 minutos.",
            .regularity: "Sesiones por semana en las últimas seis semanas.",
        ],
        provisional: { "Provisional hasta que tengas \($0) minutos de fútbol esta temporada." },
        goalkeeperNote: "Los porteros no tienen valoración global: el reloj mide la carrera, no las paradas.",
        notEnoughData: "Juega 90 minutos con el reloj y aquí aparecerán tus números.",
        scaleNote: "Cada número compara tus registros con datos publicados de partidos amateur: alrededor de 72 es un partido amateur típico; los noventa altos, nivel profesional. El reloj mide el GPS una vez por segundo, por lo que los sprints cortos salen algo más bajos.",
        overallNote: { "La valoración global pondera los seis números para la posición: \($0.lowercased())." },
        overallNoteNoPosition: "La valoración global cuenta los seis números por igual hasta que elijas tu posición en Ajustes.",
        photoPrivacy: "Tu foto se queda en este iPhone y en tus copias de seguridad. Nunca se sube ni se muestra a otros jugadores, solo en las imágenes que compartas tú.",
        photoNoPerson: "No se ha encontrado ninguna persona en la foto, así que se usa tal cual."
    )

    static let pl = PlayerCardStrings(
        names: [.speed: "Szybkość", .sprints: "Sprinty", .fastRunning: "Szybki bieg", .bursts: "Zrywy",
                .stamina: "Wytrzymałość", .regularity: "Regularność"],
        explanations: [
            .speed: "Twoja najwyższa prędkość w tym sezonie.",
            .sprints: "Sprinty na 90 minut.",
            .fastRunning: "Metry powyżej 19,8 km/h na 90 minut.",
            .bursts: "Gwałtowne przyspieszenia na 90 minut.",
            .stamina: "Kilometry na 90 minut.",
            .regularity: "Jednostki w tygodniu z ostatnich sześciu tygodni.",
        ],
        provisional: { "Wstępne, dopóki nie zbierzesz w sezonie \($0) minut gry." },
        goalkeeperNote: "Bramkarze nie mają oceny ogólnej: zegarek mierzy bieganie, nie obrony.",
        notEnoughData: "Zagraj 90 minut z zegarkiem, a Twoje liczby pojawią się tutaj.",
        scaleNote: "Każda liczba porównuje Twoje nagrania z opublikowanymi danymi z meczów amatorów: około 72 to typowy mecz amatorski, wysokie 90 to poziom zawodowy. Zegarek mierzy GPS raz na sekundę, więc krótkie sprinty wychodzą trochę niżej.",
        overallNote: { "Ocena ogólna waży sześć liczb według pozycji: \($0.lowercased())." },
        overallNoteNoPosition: "Ocena ogólna liczy wszystkie sześć liczb jednakowo, dopóki nie wybierzesz pozycji w Ustawieniach.",
        photoPrivacy: "Twoje zdjęcie zostaje na tym iPhonie i w Twoich kopiach zapasowych. Nigdy nie jest wysyłane ani pokazywane innym graczom, tylko na obrazach, które sam udostępnisz.",
        photoNoPerson: "Na zdjęciu nie znaleziono osoby, więc zostanie użyte w całości."
    )
}
