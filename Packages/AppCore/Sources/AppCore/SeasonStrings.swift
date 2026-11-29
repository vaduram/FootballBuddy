import Foundation

/// Sentences the season screen composes, in the six app languages. Kept apart from `Strings`
/// so this work does not touch the shared tables.
public struct SeasonStrings: Sendable {
    /// No per-90 numbers yet: they come from matches of at least 30 minutes only.
    public let noMatchYet: String
    /// "Only 2 matches so far: …" (shown as a range until 5).
    public let fewMatches: @Sendable (Int) -> String
    /// Matches under 30 minutes that the per-90 numbers leave out.
    public let shortAppearances: @Sendable (Int) -> String
    /// "+6 %" style change of distance and sprints per 90 against the basis.
    public let trendPreviousSeason: @Sendable (_ distance: String, _ sprints: String) -> String
    public let trendFirstHalf: @Sendable (_ distance: String, _ sprints: String) -> String
    /// "vs FK Dubina".
    public let versus: @Sendable (String) -> String

    public static var current: SeasonStrings { strings(.current) }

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

    public func trend(_ trend: SeasonTrend) -> String {
        let distance = Self.percent(trend.kilometresChange), sprints = Self.percent(trend.sprintsChange)
        switch trend.basis {
        case .previousSeason: return trendPreviousSeason(distance, sprints)
        case .firstHalf: return trendFirstHalf(distance, sprints)
        }
    }

    /// Czech and Slovak-style forms: 1, 2–4, 5+.
    static func slavic(_ n: Int, one: String, few: String, many: String) -> String {
        let mod10 = n % 10, mod100 = n % 100
        if n == 1 { return one }
        if (2...4).contains(mod10) && !(12...14).contains(mod100) { return few }
        return many
    }

    static let en = SeasonStrings(
        noMatchYet: "No match data yet: per-90 numbers come from matches of at least 30 minutes, not from training.",
        fewMatches: { n in "Only \(n) \(n == 1 ? "match" : "matches") so far: each per-90 number shows its likely range (±) until 5 matches." },
        shortAppearances: { n in "\(n) \(n == 1 ? "match" : "matches") under 30 minutes left out: short spells inflate per-minute numbers." },
        trendPreviousSeason: { d, s in "Per 90 against last season: distance \(d), sprints \(s)." },
        trendFirstHalf: { d, s in "Per 90 against the first half of the season: distance \(d), sprints \(s)." },
        versus: { "vs \($0)" }
    )

    static let cs = SeasonStrings(
        noMatchYet: "Zatím žádná data ze zápasů: čísla na 90 minut se počítají jen ze zápasů od 30 minut, ne z tréninků.",
        fewMatches: { n in
            let word = slavic(n, one: "zápas", few: "zápasy", many: "zápasů")
            return "Zatím jen \(n) \(word): do 5 zápasů ukazuje každé číslo na 90 minut i pravděpodobné rozpětí (±)."
        },
        shortAppearances: { n in
            let word = slavic(n, one: "zápas kratší", few: "zápasy kratší", many: "zápasů kratších")
            return "Vynecháno: \(n) \(word) než 30 minut. Krátké starty nafukují čísla na minutu."
        },
        trendPreviousSeason: { d, s in "Na 90 minut proti minulé sezóně: vzdálenost \(d), sprinty \(s)." },
        trendFirstHalf: { d, s in "Na 90 minut proti první polovině sezóny: vzdálenost \(d), sprinty \(s)." },
        versus: { "proti \($0)" }
    )

    static let de = SeasonStrings(
        noMatchYet: "Noch keine Spieldaten: Die Werte pro 90 Minuten stammen nur aus Spielen ab 30 Minuten, nicht aus dem Training.",
        fewMatches: { n in "Erst \(n) \(n == 1 ? "Spiel" : "Spiele"): Bis 5 Spiele zeigt jeder Wert pro 90 Minuten seine wahrscheinliche Spanne (±)." },
        shortAppearances: { n in "\(n) \(n == 1 ? "Spiel" : "Spiele") unter 30 Minuten nicht gezählt: Kurze Einsätze treiben die Werte pro Minute hoch." },
        trendPreviousSeason: { d, s in "Pro 90 Minuten gegenüber der letzten Saison: Distanz \(d), Sprints \(s)." },
        trendFirstHalf: { d, s in "Pro 90 Minuten gegenüber der ersten Saisonhälfte: Distanz \(d), Sprints \(s)." },
        versus: { "gegen \($0)" }
    )

    static let fr = SeasonStrings(
        noMatchYet: "Pas encore de données de match : les valeurs sur 90 minutes viennent uniquement des matchs d’au moins 30 minutes, pas des entraînements.",
        fewMatches: { n in "Seulement \(n) match\(n == 1 ? "" : "s") pour l’instant : jusqu’à 5 matchs, chaque valeur sur 90 minutes affiche sa fourchette probable (±)." },
        shortAppearances: { n in "\(n) match\(n == 1 ? "" : "s") de moins de 30 minutes non compté\(n == 1 ? "" : "s") : les entrées courtes gonflent les valeurs par minute." },
        trendPreviousSeason: { d, s in "Sur 90 minutes par rapport à la saison dernière : distance \(d), sprints \(s)." },
        trendFirstHalf: { d, s in "Sur 90 minutes par rapport à la première moitié de saison : distance \(d), sprints \(s)." },
        versus: { "contre \($0)" }
    )

    static let es = SeasonStrings(
        noMatchYet: "Aún no hay datos de partidos: los valores por 90 minutos salen solo de partidos de al menos 30 minutos, no de los entrenamientos.",
        fewMatches: { n in "Solo \(n) \(n == 1 ? "partido" : "partidos") por ahora: hasta 5 partidos, cada valor por 90 minutos muestra su rango probable (±)." },
        shortAppearances: { n in "\(n) \(n == 1 ? "partido" : "partidos") de menos de 30 minutos sin contar: las participaciones cortas inflan los valores por minuto." },
        trendPreviousSeason: { d, s in "Por 90 minutos frente a la temporada pasada: distancia \(d), sprints \(s)." },
        trendFirstHalf: { d, s in "Por 90 minutos frente a la primera mitad de la temporada: distancia \(d), sprints \(s)." },
        versus: { "contra \($0)" }
    )

    static let pl = SeasonStrings(
        noMatchYet: "Brak jeszcze danych z meczów: wartości na 90 minut liczą się tylko z meczów od 30 minut, nie z treningów.",
        fewMatches: { n in
            let word = n == 1 ? "mecz" : slavic(n, one: "mecz", few: "mecze", many: "meczów")
            return "Na razie tylko \(n) \(word): do 5 meczów każda wartość na 90 minut pokazuje prawdopodobny zakres (±)."
        },
        shortAppearances: { n in
            let word = slavic(n, one: "mecz krótszy", few: "mecze krótsze", many: "meczów krótszych")
            return "Pominięto \(n) \(word) niż 30 minut: krótkie wejścia zawyżają wartości na minutę."
        },
        trendPreviousSeason: { d, s in "Na 90 minut w porównaniu z poprzednim sezonem: dystans \(d), sprinty \(s)." },
        trendFirstHalf: { d, s in "Na 90 minut w porównaniu z pierwszą połową sezonu: dystans \(d), sprinty \(s)." },
        versus: { "z \($0)" }
    )
}
