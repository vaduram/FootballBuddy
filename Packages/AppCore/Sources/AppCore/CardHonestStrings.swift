import Foundation

/// The texts of the honest player card (package B7b): bands for fast running and sprints, the range of two amateur
/// references and its "Why?", the card without a comparison ("I play for fun"), and the two blocks the card screen
/// opens with. Kept apart from `PlayerCardStrings` so the older table is not touched.
public struct CardHonestStrings: Sendable {
    /// Short band words printed on the card.
    public let bandBelowShort: String
    public let bandWithinShort: String
    public let bandAboveShort: String
    /// The same in a full phrase, for the editor and for VoiceOver.
    public let bandBelow: String
    public let bandWithin: String
    public let bandAbove: String
    /// "Two amateur studies: 84–141 m per 90 minutes" (low and high already formatted).
    public let rangeMetres: @Sendable (String, String) -> String
    public let rangeKilometres: @Sendable (String, String) -> String
    /// VoiceOver for a banded number: the metres and the full band phrase.
    public let spokenBanded: @Sendable (String, String) -> String
    /// Why bands, and which two studies the range is between.
    public let whyBands: String
    /// The editor and the card when "I play for fun" is on.
    public let funNote: String
    /// The two blocks of the card screen: first the player's own history, then the comparison.
    public let developmentTitle: String
    public let comparisonTitle: String

    public static var current: CardHonestStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> CardHonestStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }

    public func bandShort(_ band: CardReferences.Band) -> String {
        switch band {
        case .below: bandBelowShort
        case .within: bandWithinShort
        case .above: bandAboveShort
        }
    }

    public func bandPhrase(_ band: CardReferences.Band) -> String {
        switch band {
        case .below: bandBelow
        case .within: bandWithin
        case .above: bandAbove
        }
    }

    /// The range of two references as text, in metres or kilometres per 90 minutes.
    public func rangeText(_ attribute: CardAttribute, _ range: CardReferences.Range, language: AppLanguage = .current) -> String {
        if attribute == .stamina {
            return rangeKilometres(Format.number(range.low, digits: 1, language: language),
                                   Format.number(range.high, digits: 1, language: language))
        }
        return rangeMetres(Format.number(range.low, digits: 0, language: language),
                           Format.number(range.high, digits: 0, language: language))
    }

    /// VoiceOver for a banded attribute.
    public func spoken(_ score: AttributeScore, language: AppLanguage = .current) -> String? {
        guard let band = score.rangeBand else { return nil }
        return spokenBanded(Format.number(score.value, digits: 0, language: language), bandPhrase(band))
    }

    static let en = CardHonestStrings(
        bandBelowShort: "Below range", bandWithinShort: "In range", bandAboveShort: "Above range",
        bandBelow: "Below the usual range", bandWithin: "In the usual range", bandAbove: "Above the usual range",
        rangeMetres: { "Two amateur studies: \($0)–\($1) m per 90 minutes" },
        rangeKilometres: { "Two amateur studies: \($0)–\($1) km per 90 minutes" },
        spokenBanded: { "\($0) metres per 90 minutes, \($1)" },
        whyBands: "Why bands? Fast running and sprint distances are very uneven between players, so a T-score would pretend a precision the data do not have. The range runs between the averages of two amateur studies, which can differ up to about twofold: Miguel et al. 2022 (one Portuguese regional team, 20 players, 23 matches) and Tojo et al. 2023 (179 players of 12 Portuguese teams of the 4th and 5th level, friendly matches; we doubled its per-half values). Both measured with 10 Hz GPS. The edges of the range and the words are our choice, not a norm. Stamina is compared with Miguel et al. as before; its range shows the same two studies.",
        funNote: "“I play for fun” is on, so the card shows your numbers without comparing them with anyone: no scores, bands or overall.",
        developmentTitle: "Your development",
        comparisonTitle: "Compared with amateur matches"
    )

    static let cs = CardHonestStrings(
        bandBelowShort: "Pod rozsahem", bandWithinShort: "V rozsahu", bandAboveShort: "Nad rozsahem",
        bandBelow: "Pod obvyklým rozsahem", bandWithin: "V obvyklém rozsahu", bandAbove: "Nad obvyklým rozsahem",
        rangeMetres: { "Dvě amatérské studie: \($0)–\($1) m na 90 minut" },
        rangeKilometres: { "Dvě amatérské studie: \($0)–\($1) km na 90 minut" },
        spokenBanded: { "\($0) metrů na 90 minut, \($1)" },
        whyBands: "Proč pásma? Metry rychlého běhu a sprintů se mezi hráči hodně liší, takže T-skóre by předstíralo přesnost, kterou data nemají. Rozsah leží mezi průměry dvou amatérských studií, které se mohou lišit až asi dvojnásobně: Miguel et al. 2022 (jeden portugalský regionální tým, 20 hráčů, 23 zápasů) a Tojo et al. 2023 (179 hráčů z 12 portugalských týmů 4. a 5. úrovně, přátelské zápasy; jeho hodnoty za poločas jsme zdvojnásobili). Obě měřily GPS s 10 Hz. Meze rozsahu i slova jsou naše volba, ne norma. Výdrž se jako dřív porovnává s Miguel et al.; její rozsah ukazuje tytéž dvě studie.",
        funNote: "„Hraju pro radost“ je zapnuto, takže karta ukazuje tvoje čísla bez srovnání s kýmkoli: bez hodnocení, pásem a celkového hodnocení.",
        developmentTitle: "Tvůj vývoj",
        comparisonTitle: "Srovnání s amatérskými zápasy"
    )

    static let de = CardHonestStrings(
        bandBelowShort: "Unter Bereich", bandWithinShort: "Im Bereich", bandAboveShort: "Über Bereich",
        bandBelow: "Unter dem üblichen Bereich", bandWithin: "Im üblichen Bereich", bandAbove: "Über dem üblichen Bereich",
        rangeMetres: { "Zwei Amateurstudien: \($0)–\($1) m pro 90 Minuten" },
        rangeKilometres: { "Zwei Amateurstudien: \($0)–\($1) km pro 90 Minuten" },
        spokenBanded: { "\($0) Meter pro 90 Minuten, \($1)" },
        whyBands: "Warum Bereiche? Die Meter beim schnellen Laufen und bei Sprints unterscheiden sich zwischen Spielern stark, ein T-Wert würde also eine Genauigkeit vortäuschen, die die Daten nicht haben. Der Bereich liegt zwischen den Durchschnitten zweier Amateurstudien, die sich bis auf etwa das Doppelte unterscheiden können: Miguel et al. 2022 (ein portugiesisches Regionalteam, 20 Spieler, 23 Spiele) und Tojo et al. 2023 (179 Spieler aus 12 portugiesischen Teams der 4. und 5. Spielklasse, Freundschaftsspiele; seine Werte pro Halbzeit haben wir verdoppelt). Beide maßen mit 10-Hz-GPS. Die Grenzen des Bereichs und die Wörter sind unsere Wahl, keine Norm. Die Ausdauer wird wie bisher mit Miguel et al. verglichen; ihr Bereich zeigt dieselben zwei Studien.",
        funNote: "„Ich spiele zum Spaß“ ist an, daher zeigt die Karte deine Werte ohne Vergleich mit anderen: ohne Bewertungen, Bereiche und Gesamtwertung.",
        developmentTitle: "Deine Entwicklung",
        comparisonTitle: "Vergleich mit Amateurspielen"
    )

    static let fr = CardHonestStrings(
        bandBelowShort: "Sous la plage", bandWithinShort: "Dans la plage", bandAboveShort: "Au-dessus",
        bandBelow: "Sous la plage habituelle", bandWithin: "Dans la plage habituelle", bandAbove: "Au-dessus de la plage habituelle",
        rangeMetres: { "Deux études d’amateurs : \($0) à \($1) m par 90 minutes" },
        rangeKilometres: { "Deux études d’amateurs : \($0) à \($1) km par 90 minutes" },
        spokenBanded: { "\($0) mètres par 90 minutes, \($1)" },
        whyBands: "Pourquoi des plages ? Les mètres de course rapide et de sprints varient beaucoup d’un joueur à l’autre ; un score T donnerait une précision que les données n’ont pas. La plage va d’une moyenne à l’autre de deux études d’amateurs, qui peuvent différer jusqu’à environ le double : Miguel et al. 2022 (une équipe régionale portugaise, 20 joueurs, 23 matchs) et Tojo et al. 2023 (179 joueurs de 12 équipes portugaises des 4e et 5e niveaux, matchs amicaux ; nous avons doublé ses valeurs par mi-temps). Toutes deux mesuraient en GPS à 10 Hz. Les bornes de la plage et les mots sont notre choix, pas une norme. L’endurance est comparée comme avant à Miguel et al. ; sa plage montre les deux mêmes études.",
        funNote: "« Je joue pour le plaisir » est activé : la carte affiche tes chiffres sans les comparer à personne, sans notes, plages ni note globale.",
        developmentTitle: "Ton évolution",
        comparisonTitle: "Comparaison avec des matchs amateurs"
    )

    static let es = CardHonestStrings(
        bandBelowShort: "Bajo el rango", bandWithinShort: "En el rango", bandAboveShort: "Sobre el rango",
        bandBelow: "Por debajo del rango habitual", bandWithin: "En el rango habitual", bandAbove: "Por encima del rango habitual",
        rangeMetres: { "Dos estudios amateur: \($0)–\($1) m por 90 minutos" },
        rangeKilometres: { "Dos estudios amateur: \($0)–\($1) km por 90 minutos" },
        spokenBanded: { "\($0) metros por 90 minutos, \($1)" },
        whyBands: "¿Por qué rangos? Los metros de carrera rápida y de sprints varían mucho entre jugadores, así que una puntuación T aparentaría una precisión que los datos no tienen. El rango va de la media de un estudio amateur a la de otro, que pueden diferir hasta aproximadamente el doble: Miguel et al. 2022 (un equipo regional portugués, 20 jugadores, 23 partidos) y Tojo et al. 2023 (179 jugadores de 12 equipos portugueses de 4.º y 5.º nivel, partidos amistosos; hemos duplicado sus valores por parte). Ambos midieron con GPS de 10 Hz. Los límites del rango y las palabras son nuestra elección, no una norma. La resistencia se compara como antes con Miguel et al.; su rango muestra los mismos dos estudios.",
        funNote: "«Juego por diversión» está activado, así que la carta muestra tus números sin compararlos con nadie: sin puntuaciones, rangos ni valoración global.",
        developmentTitle: "Tu evolución",
        comparisonTitle: "Comparación con partidos amateur"
    )

    static let pl = CardHonestStrings(
        bandBelowShort: "Poniżej", bandWithinShort: "W przedziale", bandAboveShort: "Powyżej",
        bandBelow: "Poniżej zwykłego przedziału", bandWithin: "W zwykłym przedziale", bandAbove: "Powyżej zwykłego przedziału",
        rangeMetres: { "Dwa badania amatorów: \($0)–\($1) m na 90 minut" },
        rangeKilometres: { "Dwa badania amatorów: \($0)–\($1) km na 90 minut" },
        spokenBanded: { "\($0) metrów na 90 minut, \($1)" },
        whyBands: "Dlaczego przedziały? Metry szybkiego biegu i sprintów bardzo różnią się między zawodnikami, więc wynik T udawałby dokładność, której dane nie mają. Przedział leży między średnimi dwóch badań amatorów, które mogą się różnić nawet około dwukrotnie: Miguel et al. 2022 (jedna portugalska drużyna regionalna, 20 zawodników, 23 mecze) i Tojo et al. 2023 (179 zawodników z 12 portugalskich drużyn 4. i 5. poziomu, mecze towarzyskie; jego wartości za połowę podwoiliśmy). Oba badania mierzyły GPS 10 Hz. Granice przedziału i słowa to nasz wybór, nie norma. Wytrzymałość porównujemy jak dotąd z Miguel et al.; jej przedział pokazuje te same dwa badania.",
        funNote: "Włączono „Gram dla przyjemności”, więc karta pokazuje twoje liczby bez porównywania z kimkolwiek: bez ocen, przedziałów i oceny ogólnej.",
        developmentTitle: "Twój rozwój",
        comparisonTitle: "Porównanie z meczami amatorów"
    )
}
