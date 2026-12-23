import Foundation

/// Sentences the season screen composes, in the six app languages. Kept apart from `Strings`
/// so this work does not touch the shared tables.
public struct SeasonStrings: Sendable {
    /// No per-90 numbers yet: they need 90 minutes of matches of at least 30 minutes with GPS.
    public let noMatchYet: String
    /// "Only 2 matches so far: …" (shown as a range until 5).
    public let fewMatches: @Sendable (Int) -> String
    /// Matches under 30 minutes that the per-90 numbers leave out.
    public let shortAppearances: @Sendable (Int) -> String
    /// Matches with GPS for less than `SeasonCalculator.minimumGPSShare` of the time, left out (decision O8).
    public let partialGPSMatches: @Sendable (Int) -> String
    /// Matches imported from another watch: in the season totals only (decision O9).
    public let importedMatches: @Sendable (Int) -> String
    /// How the per-90 numbers are made.
    public let per90Note: String
    /// Under the card while it shows the season before ("2026/27") because this one has no per-90 numbers yet (O10).
    public let cardShowsSeason: @Sendable (String) -> String
    /// "+6 %" style change of distance and sprints per 90 against the basis.
    public let trendPreviousSeason: @Sendable (_ distance: String, _ sprints: String) -> String
    public let trendFirstHalf: @Sendable (_ distance: String, _ sprints: String) -> String
    /// "vs FK Dubina".
    public let versus: @Sendable (String) -> String

    public static var current: SeasonStrings { strings(.current) }

    /// `SeasonCalculator.minimumGPSShare` as a whole percent, for the texts.
    static let gpsPercent = Int((SeasonCalculator.minimumGPSShare * 100).rounded())

    public static func strings(_ language: AppLanguage) -> SeasonStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }

    /// A signed whole-percent change: "+6 %", "−4 %", "±0 %".
    public static func percent(_ change: Double) -> String {
        let rounded = Int(change.rounded())
        if rounded > 0 { return "+\(rounded) %" }
        if rounded < 0 { return "−\(-rounded) %" }
        return "±0 %"
    }

    /// How the per-90 numbers are made; with women's values the entries are the women's standard ones.
    public func per90Note(for values: ReferenceValues, language: AppLanguage = .current) -> String {
        guard values == .women else { return per90Note }
        return ValuesStrings.strings(language).per90NoteWomen(String(Self.gpsPercent),
                                                              MetricStrings.wholeOrTenth(values.standardHighSpeedKmh, language),
                                                              MetricStrings.wholeOrTenth(values.standardSprintKmh, language))
    }

    public func trend(_ trend: SeasonTrend) -> String {
        let distance = Self.percent(trend.kilometresChange), sprints = Self.percent(trend.sprintsChange)
        switch trend.basis {
        case .previousSeason: return trendPreviousSeason(distance, sprints)
        case .firstHalf: return trendFirstHalf(distance, sprints)
        }
    }

    static let en = SeasonStrings(
        noMatchYet: "No per-90 numbers yet: they need 90 minutes of matches of at least 30 minutes each, recorded with GPS. Training does not count.",
        fewMatches: { n in "Only \(n) \(n == 1 ? "match" : "matches") so far: each per-90 number shows its likely range (±) until 5 matches." },
        shortAppearances: { n in "\(n) \(n == 1 ? "match" : "matches") under 30 minutes left out: short spells inflate per-minute numbers." },
        partialGPSMatches: { n in "\(n) \(n == 1 ? "match" : "matches") with GPS for less than \(gpsPercent) % of the time left out: part of the distance is missing." },
        importedMatches: { n in "\(n) \(n == 1 ? "match" : "matches") imported from another watch: in the season totals, but not in the per-90 numbers, the card or the trends, because other devices record differently." },
        per90Note: "Matches of at least 30 minutes recorded with this app on the watch, with GPS for at least \(gpsPercent) % of the time: their totals divided by the minutes played, times 90. High-speed running counts from 19.8 km/h, sprints from 25.2 km/h held for 2 s, so the numbers compare with other players and with studies.",
        cardShowsSeason: { "Until this season has per-90 numbers, the card shows season \($0)." },
        trendPreviousSeason: { d, s in "Per 90 against last season: distance \(d), sprints \(s)." },
        trendFirstHalf: { d, s in "Per 90 against the first half of the season: distance \(d), sprints \(s)." },
        versus: { "vs \($0)" }
    )

    static let cs = SeasonStrings(
        noMatchYet: "Zatím žádná čísla na 90 minut: potřebují 90 minut zápasů, každý aspoň 30 minut a nahraný s GPS. Tréninky se nepočítají.",
        fewMatches: { n in
            let word = czechPlural(n, one: "zápas", few: "zápasy", many: "zápasů")
            return "Zatím jen \(n) \(word): do 5 zápasů ukazuje každé číslo na 90 minut i pravděpodobné rozpětí (±)."
        },
        shortAppearances: { n in
            let word = czechPlural(n, one: "zápas kratší", few: "zápasy kratší", many: "zápasů kratších")
            return "Vynecháno: \(n) \(word) než 30 minut. Krátké starty nafukují čísla na minutu."
        },
        partialGPSMatches: { n in "Vynecháno: \(n) \(czechPlural(n, one: "zápas", few: "zápasy", many: "zápasů")) s GPS méně než \(gpsPercent) % času. Část vzdálenosti chybí." },
        importedMatches: { n in "\(n) \(czechPlural(n, one: "zápas importovaný", few: "zápasy importované", many: "zápasů importovaných")) z jiných hodinek se \(czechPlural(n, one: "počítá", few: "počítají", many: "počítá")) jen do součtů sezóny, ne do čísel na 90 minut, karty ani trendů: jiná zařízení nahrávají jinak." },
        per90Note: "Zápasy od 30 minut nahrané touto aplikací na hodinkách, s GPS aspoň \(gpsPercent) % času: jejich součty vydělené odehranými minutami, krát 90. Rychlý běh se počítá od 19,8 km/h, sprinty od 25,2 km/h držených 2 s, takže čísla jdou porovnat s ostatními hráči i se studiemi.",
        cardShowsSeason: { "Dokud tahle sezóna nemá čísla na 90 minut, karta ukazuje sezónu \($0)." },
        trendPreviousSeason: { d, s in "Na 90 minut proti minulé sezóně: vzdálenost \(d), sprinty \(s)." },
        trendFirstHalf: { d, s in "Na 90 minut proti první polovině sezóny: vzdálenost \(d), sprinty \(s)." },
        versus: { "proti \($0)" }
    )

    static let de = SeasonStrings(
        noMatchYet: "Noch keine Werte pro 90 Minuten: Sie brauchen 90 Minuten aus Spielen von jeweils mindestens 30 Minuten, mit GPS aufgezeichnet. Training zählt nicht.",
        fewMatches: { n in "Erst \(n) \(n == 1 ? "Spiel" : "Spiele"): Bis 5 Spiele zeigt jeder Wert pro 90 Minuten seine wahrscheinliche Spanne (±)." },
        shortAppearances: { n in "\(n) \(n == 1 ? "Spiel" : "Spiele") unter 30 Minuten nicht gezählt: Kurze Einsätze treiben die Werte pro Minute hoch." },
        partialGPSMatches: { n in "\(n) \(n == 1 ? "Spiel" : "Spiele") mit GPS in weniger als \(gpsPercent) % der Zeit nicht gezählt: Ein Teil der Distanz fehlt." },
        importedMatches: { n in "\(n) \(n == 1 ? "Spiel" : "Spiele") von einer anderen Uhr \(n == 1 ? "zählt" : "zählen") nur in den Saisonsummen, nicht in den Werten pro 90 Minuten, auf der Karte oder in den Trends: Andere Geräte zeichnen anders auf." },
        per90Note: "Spiele ab 30 Minuten, mit dieser App auf der Uhr aufgezeichnet und mindestens \(gpsPercent) % der Zeit mit GPS: ihre Summen geteilt durch die gespielten Minuten, mal 90. Schnelles Laufen zählt ab 19,8 km/h, Sprints ab 25,2 km/h für 2 s, so lassen sich die Werte mit anderen Spielern und mit Studien vergleichen.",
        cardShowsSeason: { "Bis diese Saison Werte pro 90 Minuten hat, zeigt die Karte die Saison \($0)." },
        trendPreviousSeason: { d, s in "Pro 90 Minuten gegenüber der letzten Saison: Distanz \(d), Sprints \(s)." },
        trendFirstHalf: { d, s in "Pro 90 Minuten gegenüber der ersten Saisonhälfte: Distanz \(d), Sprints \(s)." },
        versus: { "gegen \($0)" }
    )

    static let fr = SeasonStrings(
        noMatchYet: "Pas encore de valeurs sur 90 minutes : il faut 90 minutes de matchs d’au moins 30 minutes chacun, enregistrés avec le GPS. Les entraînements ne comptent pas.",
        fewMatches: { n in "Seulement \(n) match\(n == 1 ? "" : "s") pour l’instant : jusqu’à 5 matchs, chaque valeur sur 90 minutes affiche sa fourchette probable (±)." },
        shortAppearances: { n in "\(n) match\(n == 1 ? "" : "s") de moins de 30 minutes non compté\(n == 1 ? "" : "s") : les entrées courtes gonflent les valeurs par minute." },
        partialGPSMatches: { n in "\(n) match\(n == 1 ? "" : "s") avec le GPS moins de \(gpsPercent) % du temps non compté\(n == 1 ? "" : "s") : une partie de la distance manque." },
        importedMatches: { n in "\(n) match\(n == 1 ? "" : "s") importé\(n == 1 ? "" : "s") d’une autre montre : compté\(n == 1 ? "" : "s") dans les totaux de la saison, mais pas dans les valeurs sur 90 minutes, la carte et les tendances, car les autres appareils enregistrent autrement." },
        per90Note: "Matchs d’au moins 30 minutes enregistrés avec cette app sur la montre, avec le GPS au moins \(gpsPercent) % du temps : leurs totaux divisés par les minutes jouées, fois 90. La course rapide compte dès 19,8 km/h, les sprints dès 25,2 km/h tenus 2 s, pour comparer avec les autres joueurs et avec les études.",
        cardShowsSeason: { "Tant que cette saison n’a pas de valeurs sur 90 minutes, la carte montre la saison \($0)." },
        trendPreviousSeason: { d, s in "Sur 90 minutes par rapport à la saison dernière : distance \(d), sprints \(s)." },
        trendFirstHalf: { d, s in "Sur 90 minutes par rapport à la première moitié de saison : distance \(d), sprints \(s)." },
        versus: { "contre \($0)" }
    )

    static let es = SeasonStrings(
        noMatchYet: "Aún no hay valores por 90 minutos: hacen falta 90 minutos de partidos de al menos 30 minutos cada uno, grabados con GPS. Los entrenamientos no cuentan.",
        fewMatches: { n in "Solo \(n) \(n == 1 ? "partido" : "partidos") por ahora: hasta 5 partidos, cada valor por 90 minutos muestra su rango probable (±)." },
        shortAppearances: { n in "\(n) \(n == 1 ? "partido" : "partidos") de menos de 30 minutos sin contar: las participaciones cortas inflan los valores por minuto." },
        partialGPSMatches: { n in "\(n) \(n == 1 ? "partido" : "partidos") con GPS menos del \(gpsPercent) % del tiempo sin contar: falta parte de la distancia." },
        importedMatches: { n in "\(n) \(n == 1 ? "partido importado" : "partidos importados") de otro reloj: \(n == 1 ? "cuenta" : "cuentan") en los totales de la temporada, pero no en los valores por 90 minutos, la tarjeta ni las tendencias, porque otros dispositivos graban de otra forma." },
        per90Note: "Partidos de al menos 30 minutos grabados con esta app en el reloj, con GPS al menos el \(gpsPercent) % del tiempo: sus totales divididos por los minutos jugados, por 90. La carrera rápida cuenta desde 19,8 km/h y los sprints desde 25,2 km/h mantenidos 2 s, así los números se comparan con otros jugadores y con los estudios.",
        cardShowsSeason: { "Hasta que esta temporada tenga valores por 90 minutos, la tarjeta muestra la temporada \($0)." },
        trendPreviousSeason: { d, s in "Por 90 minutos frente a la temporada pasada: distancia \(d), sprints \(s)." },
        trendFirstHalf: { d, s in "Por 90 minutos frente a la primera mitad de la temporada: distancia \(d), sprints \(s)." },
        versus: { "contra \($0)" }
    )

    static let pl = SeasonStrings(
        noMatchYet: "Brak jeszcze wartości na 90 minut: potrzeba 90 minut meczów, każdy co najmniej 30-minutowy i nagrany z GPS. Treningi się nie liczą.",
        fewMatches: { n in
            let word = n == 1 ? "mecz" : slavicPlural(n, one: "mecz", few: "mecze", many: "meczów")
            return "Na razie tylko \(n) \(word): do 5 meczów każda wartość na 90 minut pokazuje prawdopodobny zakres (±)."
        },
        shortAppearances: { n in
            let word = slavicPlural(n, one: "mecz krótszy", few: "mecze krótsze", many: "meczów krótszych")
            return "Pominięto \(n) \(word) niż 30 minut: krótkie wejścia zawyżają wartości na minutę."
        },
        partialGPSMatches: { n in "Pominięto \(n) \(slavicPlural(n, one: "mecz", few: "mecze", many: "meczów")) z GPS przez mniej niż \(gpsPercent) % czasu: brakuje części dystansu." },
        importedMatches: { n in "\(n) \(slavicPlural(n, one: "mecz zaimportowany", few: "mecze zaimportowane", many: "meczów zaimportowanych")) z innego zegarka \(slavicPlural(n, one: "liczy", few: "liczą", many: "liczy")) się tylko do sum sezonu, nie do wartości na 90 minut, karty ani trendów: inne urządzenia nagrywają inaczej." },
        per90Note: "Mecze od 30 minut nagrane tą aplikacją na zegarku, z GPS przez co najmniej \(gpsPercent) % czasu: ich sumy podzielone przez rozegrane minuty, razy 90. Szybki bieg liczy się od 19,8 km/h, sprinty od 25,2 km/h utrzymane 2 s, więc liczby można porównać z innymi zawodnikami i z badaniami.",
        cardShowsSeason: { "Dopóki ten sezon nie ma wartości na 90 minut, karta pokazuje sezon \($0)." },
        trendPreviousSeason: { d, s in "Na 90 minut w porównaniu z poprzednim sezonem: dystans \(d), sprinty \(s)." },
        trendFirstHalf: { d, s in "Na 90 minut w porównaniu z pierwszą połową sezonu: dystans \(d), sprinty \(s)." },
        versus: { "z \($0)" }
    )
}
