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
    /// The season has no 11-a-side match of 60 or more played minutes: the card shows the numbers without comparison.
    public let noComparableNote: String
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
        bandBelowShort: "Below averages", bandWithinShort: "Between averages", bandAboveShort: "Above averages",
        bandBelow: "Below the averages of both amateur studies", bandWithin: "Between the averages of the two amateur studies", bandAbove: "Above the averages of both amateur studies",
        rangeMetres: { "Averages of two amateur studies: \($0) m and \($1) m per 90 minutes" },
        rangeKilometres: { "Averages of two amateur studies: \($0) km and \($1) km per 90 minutes" },
        spokenBanded: { "\($0) metres per 90 minutes, \($1)" },
        whyBands: "Why bands? Fast running and sprint distances are very uneven between players, so a T-score would pretend a precision the data do not have. The card only says where your metres stand against the averages of two amateur studies: Miguel et al. 2022 (one Portuguese regional team, 20 players, 23 matches) and Tojo et al. 2023 (179 players of 12 Portuguese teams of the 4th and 5th level, 6 friendly matches; we doubled its values per 45 minutes). Both measured with 10 Hz GPS vests. For sprints the two team averages are about 148 m and 84 m per 90 minutes, almost twofold apart. Tojo et al. give no averages by position, so for some positions the two numbers lie further apart. Between the two averages is not a norm and above them is not a grade: the words are our choice. Stamina is compared with Miguel et al. as before; its line shows the same two studies.",
        funNote: "“I play for fun” is on, so the card shows your numbers without comparing them with anyone: no scores, bands or overall.",
        noComparableNote: "None of this season's matches is an 11-a-side match with 60 or more played minutes (veterans matches are left out too), so the card shows your numbers without a comparison: the studies it compares with measured whole 11-a-side matches of adult amateurs.",
        developmentTitle: "Your development",
        comparisonTitle: "Compared with amateur matches"
    )

    static let cs = CardHonestStrings(
        bandBelowShort: "Pod průměry", bandWithinShort: "Mezi průměry", bandAboveShort: "Nad průměry",
        bandBelow: "Pod průměry obou amatérských studií", bandWithin: "Mezi průměry obou amatérských studií", bandAbove: "Nad průměry obou amatérských studií",
        rangeMetres: { "Průměry dvou amatérských studií: \($0) m a \($1) m na 90 minut" },
        rangeKilometres: { "Průměry dvou amatérských studií: \($0) km a \($1) km na 90 minut" },
        spokenBanded: { "\($0) metrů na 90 minut, \($1)" },
        whyBands: "Proč pásma? Metry rychlého běhu a sprintů se mezi hráči hodně liší, takže T-skóre by předstíralo přesnost, kterou data nemají. Karta proto jen říká, kde tvoje metry leží proti průměrům dvou amatérských studií: Miguel et al. 2022 (jeden portugalský regionální tým, 20 hráčů, 23 zápasů) a Tojo et al. 2023 (179 hráčů z 12 portugalských týmů 4. a 5. úrovně, 6 přátelských zápasů; jeho hodnoty za 45 minut jsme zdvojnásobili). Obě měřily vestami s GPS 10 Hz. U sprintů jsou průměry obou týmů asi 148 m a 84 m na 90 minut, tedy skoro dvojnásobný rozdíl. Tojo et al. průměry podle pozice neuvádějí, takže u některých pozic leží obě čísla dál od sebe. Mezi průměry není norma a nad nimi není známka: slova jsou naše volba. Výdrž se jako dřív porovnává s Miguel et al.; její řádek ukazuje tytéž dvě studie.",
        funNote: "„Hraju pro radost“ je zapnuto, takže karta ukazuje tvoje čísla bez srovnání s kýmkoli: bez hodnocení, pásem a celkového hodnocení.",
        noComparableNote: "Žádný zápas této sezóny není 11 na 11 s aspoň 60 odehranými minutami (veteránské zápasy se také nepočítají), takže karta ukazuje tvoje čísla bez srovnání: studie, se kterými srovnává, měřily celé zápasy 11 na 11 dospělých amatérů.",
        developmentTitle: "Tvůj vývoj",
        comparisonTitle: "Srovnání s amatérskými zápasy"
    )

    static let de = CardHonestStrings(
        bandBelowShort: "Unter Mittelwerten", bandWithinShort: "Zwischen Mittelwerten", bandAboveShort: "Über Mittelwerten",
        bandBelow: "Unter den Mittelwerten beider Amateurstudien", bandWithin: "Zwischen den Mittelwerten der zwei Amateurstudien", bandAbove: "Über den Mittelwerten beider Amateurstudien",
        rangeMetres: { "Mittelwerte zweier Amateurstudien: \($0) m und \($1) m pro 90 Minuten" },
        rangeKilometres: { "Mittelwerte zweier Amateurstudien: \($0) km und \($1) km pro 90 Minuten" },
        spokenBanded: { "\($0) Meter pro 90 Minuten, \($1)" },
        whyBands: "Warum Stufen? Die Meter beim schnellen Laufen und bei Sprints unterscheiden sich zwischen Spielern stark, ein T-Wert würde also eine Genauigkeit vortäuschen, die die Daten nicht haben. Die Karte sagt daher nur, wo deine Meter im Vergleich zu den Mittelwerten zweier Amateurstudien liegen: Miguel et al. 2022 (ein portugiesisches Regionalteam, 20 Spieler, 23 Spiele) und Tojo et al. 2023 (179 Spieler aus 12 portugiesischen Teams der 4. und 5. Spielklasse, 6 Freundschaftsspiele; seine Werte pro 45 Minuten haben wir verdoppelt). Beide maßen mit GPS-Westen mit 10 Hz. Bei Sprints liegen die Mittelwerte der beiden Teams bei etwa 148 m und 84 m pro 90 Minuten, also fast um das Doppelte auseinander. Tojo et al. geben keine Mittelwerte nach Position an, daher liegen die beiden Zahlen bei manchen Positionen weiter auseinander. Zwischen den Mittelwerten ist keine Norm und darüber keine Note: Die Wörter sind unsere Wahl. Die Ausdauer wird wie bisher mit Miguel et al. verglichen; ihre Zeile zeigt dieselben zwei Studien.",
        funNote: "„Ich spiele zum Spaß“ ist an, daher zeigt die Karte deine Werte ohne Vergleich mit anderen: ohne Bewertungen, Bereiche und Gesamtwertung.",
        noComparableNote: "Kein Spiel dieser Saison ist ein 11-gegen-11-Spiel mit mindestens 60 gespielten Minuten (Alte-Herren-Spiele zählen auch nicht), daher zeigt die Karte deine Werte ohne Vergleich: Die Studien, mit denen sie vergleicht, haben ganze 11-gegen-11-Spiele erwachsener Amateure gemessen.",
        developmentTitle: "Deine Entwicklung",
        comparisonTitle: "Vergleich mit Amateurspielen"
    )

    static let fr = CardHonestStrings(
        bandBelowShort: "Sous les moyennes", bandWithinShort: "Entre les moyennes", bandAboveShort: "Au-dessus des moyennes",
        bandBelow: "Sous les moyennes des deux études d’amateurs", bandWithin: "Entre les moyennes des deux études d’amateurs", bandAbove: "Au-dessus des moyennes des deux études d’amateurs",
        rangeMetres: { "Moyennes de deux études d’amateurs : \($0) m et \($1) m par 90 minutes" },
        rangeKilometres: { "Moyennes de deux études d’amateurs : \($0) km et \($1) km par 90 minutes" },
        spokenBanded: { "\($0) mètres par 90 minutes, \($1)" },
        whyBands: "Pourquoi des paliers ? Les mètres de course rapide et de sprints varient beaucoup d’un joueur à l’autre ; un score T donnerait une précision que les données n’ont pas. La carte dit donc seulement où se situent tes mètres par rapport aux moyennes de deux études d’amateurs : Miguel et al. 2022 (une équipe régionale portugaise, 20 joueurs, 23 matchs) et Tojo et al. 2023 (179 joueurs de 12 équipes portugaises des 4e et 5e niveaux, 6 matchs amicaux ; nous avons doublé ses valeurs par 45 minutes). Toutes deux mesuraient avec des gilets GPS à 10 Hz. Pour les sprints, les moyennes des deux équipes sont d’environ 148 m et 84 m par 90 minutes, soit presque du simple au double. Tojo et al. ne donnent pas de moyennes par poste, donc pour certains postes les deux chiffres sont plus éloignés. Entre les deux moyennes, ce n’est pas une norme, et au-dessus, ce n’est pas une note : les mots sont notre choix. L’endurance est comparée comme avant à Miguel et al. ; sa ligne montre les deux mêmes études.",
        funNote: "« Je joue pour le plaisir » est activé : la carte affiche tes chiffres sans les comparer à personne, sans notes, plages ni note globale.",
        noComparableNote: "Aucun match de cette saison n’est un match à 11 contre 11 avec au moins 60 minutes jouées (les matchs de vétérans ne comptent pas non plus) ; la carte affiche donc tes chiffres sans comparaison : les études auxquelles elle se compare ont mesuré des matchs entiers à 11 contre 11 d’amateurs adultes.",
        developmentTitle: "Ton évolution",
        comparisonTitle: "Comparaison avec des matchs amateurs"
    )

    static let es = CardHonestStrings(
        bandBelowShort: "Bajo las medias", bandWithinShort: "Entre las medias", bandAboveShort: "Sobre las medias",
        bandBelow: "Por debajo de las medias de los dos estudios amateur", bandWithin: "Entre las medias de los dos estudios amateur", bandAbove: "Por encima de las medias de los dos estudios amateur",
        rangeMetres: { "Medias de dos estudios amateur: \($0) m y \($1) m por 90 minutos" },
        rangeKilometres: { "Medias de dos estudios amateur: \($0) km y \($1) km por 90 minutos" },
        spokenBanded: { "\($0) metros por 90 minutos, \($1)" },
        whyBands: "¿Por qué tramos? Los metros de carrera rápida y de sprints varían mucho entre jugadores, así que una puntuación T aparentaría una precisión que los datos no tienen. Por eso la carta solo dice dónde están tus metros frente a las medias de dos estudios amateur: Miguel et al. 2022 (un equipo regional portugués, 20 jugadores, 23 partidos) y Tojo et al. 2023 (179 jugadores de 12 equipos portugueses de 4.º y 5.º nivel, 6 partidos amistosos; hemos duplicado sus valores por 45 minutos). Ambos midieron con chalecos GPS de 10 Hz. En sprints, las medias de los dos equipos son de unos 148 m y 84 m por 90 minutos, casi el doble de diferencia. Tojo et al. no dan medias por posición, así que en algunas posiciones los dos números quedan más separados. Entre las dos medias no es una norma y por encima no es una nota: las palabras son nuestra elección. La resistencia se compara como antes con Miguel et al.; su línea muestra los mismos dos estudios.",
        funNote: "«Juego por diversión» está activado, así que la carta muestra tus números sin compararlos con nadie: sin puntuaciones, rangos ni valoración global.",
        noComparableNote: "Ningún partido de esta temporada es de 11 contra 11 con al menos 60 minutos jugados (los de veteranos tampoco cuentan), así que la carta muestra tus números sin comparación: los estudios con los que compara midieron partidos completos de 11 contra 11 de amateurs adultos.",
        developmentTitle: "Tu evolución",
        comparisonTitle: "Comparación con partidos amateur"
    )

    static let pl = CardHonestStrings(
        bandBelowShort: "Poniżej średnich", bandWithinShort: "Między średnimi", bandAboveShort: "Powyżej średnich",
        bandBelow: "Poniżej średnich obu badań amatorów", bandWithin: "Między średnimi obu badań amatorów", bandAbove: "Powyżej średnich obu badań amatorów",
        rangeMetres: { "Średnie dwóch badań amatorów: \($0) m i \($1) m na 90 minut" },
        rangeKilometres: { "Średnie dwóch badań amatorów: \($0) km i \($1) km na 90 minut" },
        spokenBanded: { "\($0) metrów na 90 minut, \($1)" },
        whyBands: "Dlaczego pasma? Metry szybkiego biegu i sprintów bardzo różnią się między zawodnikami, więc wynik T udawałby dokładność, której dane nie mają. Karta mówi więc tylko, gdzie leżą twoje metry względem średnich dwóch badań amatorów: Miguel et al. 2022 (jedna portugalska drużyna regionalna, 20 zawodników, 23 mecze) i Tojo et al. 2023 (179 zawodników z 12 portugalskich drużyn 4. i 5. poziomu, 6 meczów towarzyskich; jego wartości na 45 minut podwoiliśmy). Oba badania mierzyły kamizelkami GPS 10 Hz. W sprintach średnie obu drużyn to około 148 m i 84 m na 90 minut, czyli prawie dwukrotna różnica. Tojo et al. nie podają średnich według pozycji, więc dla niektórych pozycji obie liczby leżą dalej od siebie. Między średnimi to nie norma, a powyżej nich to nie ocena: słowa są naszym wyborem. Wytrzymałość porównujemy jak dotąd z Miguel et al.; jej wiersz pokazuje te same dwa badania.",
        funNote: "Włączono „Gram dla przyjemności”, więc karta pokazuje twoje liczby bez porównywania z kimkolwiek: bez ocen, przedziałów i oceny ogólnej.",
        noComparableNote: "Żaden mecz z tego sezonu nie jest meczem 11 na 11 z co najmniej 60 rozegranymi minutami (mecze weteranów też się nie liczą), więc karta pokazuje twoje liczby bez porównania: badania, z którymi się porównuje, mierzyły całe mecze 11 na 11 dorosłych amatorów.",
        developmentTitle: "Twój rozwój",
        comparisonTitle: "Porównanie z meczami amatorów"
    )
}
