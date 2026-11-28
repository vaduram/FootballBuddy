import Foundation

/// Sentences the season screen composes, in the six app languages. Kept apart from `Strings`
/// so this work does not touch the shared tables.
public struct SeasonStrings: Sendable {
    /// The season's per-90 numbers come from training because no match has enough minutes yet.
    public let noMatchYet: String
    /// "Only 2 matches so far: …".
    public let fewMatches: @Sendable (Int) -> String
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
        noMatchYet: "No match with enough minutes yet, so the per-90 numbers come from training.",
        fewMatches: { n in "Only \(n) \(n == 1 ? "match" : "matches") so far: the per-90 numbers will settle after a few more." },
        trendPreviousSeason: { d, s in "Per 90 against last season: distance \(d), sprints \(s)." },
        trendFirstHalf: { d, s in "Per 90 against the first half of the season: distance \(d), sprints \(s)." },
        versus: { "vs \($0)" }
    )

    static let cs = SeasonStrings(
        noMatchYet: "Zatím žádný zápas s dost minutami, čísla na 90 minut jsou proto z tréninků.",
        fewMatches: { n in
            let word = slavic(n, one: "zápas", few: "zápasy", many: "zápasů")
            return "Zatím jen \(n) \(word): čísla na 90 minut se po dalších zápasech ustálí."
        },
        trendPreviousSeason: { d, s in "Na 90 minut proti minulé sezóně: vzdálenost \(d), sprinty \(s)." },
        trendFirstHalf: { d, s in "Na 90 minut proti první polovině sezóny: vzdálenost \(d), sprinty \(s)." },
        versus: { "proti \($0)" }
    )

    static let de = SeasonStrings(
        noMatchYet: "Noch kein Spiel mit genug Minuten, die Werte pro 90 Minuten stammen daher aus dem Training.",
        fewMatches: { n in "Erst \(n) \(n == 1 ? "Spiel" : "Spiele"): Die Werte pro 90 Minuten pendeln sich nach ein paar weiteren ein." },
        trendPreviousSeason: { d, s in "Pro 90 Minuten gegenüber der letzten Saison: Distanz \(d), Sprints \(s)." },
        trendFirstHalf: { d, s in "Pro 90 Minuten gegenüber der ersten Saisonhälfte: Distanz \(d), Sprints \(s)." },
        versus: { "gegen \($0)" }
    )

    static let fr = SeasonStrings(
        noMatchYet: "Pas encore de match avec assez de minutes : les valeurs sur 90 minutes viennent donc des entraînements.",
        fewMatches: { n in "Seulement \(n) match\(n == 1 ? "" : "s") pour l’instant : les valeurs sur 90 minutes se stabiliseront après quelques autres." },
        trendPreviousSeason: { d, s in "Sur 90 minutes par rapport à la saison dernière : distance \(d), sprints \(s)." },
        trendFirstHalf: { d, s in "Sur 90 minutes par rapport à la première moitié de saison : distance \(d), sprints \(s)." },
        versus: { "contre \($0)" }
    )

    static let es = SeasonStrings(
        noMatchYet: "Aún no hay un partido con suficientes minutos, así que los valores por 90 minutos salen de los entrenamientos.",
        fewMatches: { n in "Solo \(n) \(n == 1 ? "partido" : "partidos") por ahora: los valores por 90 minutos se estabilizarán con unos cuantos más." },
        trendPreviousSeason: { d, s in "Por 90 minutos frente a la temporada pasada: distancia \(d), sprints \(s)." },
        trendFirstHalf: { d, s in "Por 90 minutos frente a la primera mitad de la temporada: distancia \(d), sprints \(s)." },
        versus: { "contra \($0)" }
    )

    static let pl = SeasonStrings(
        noMatchYet: "Nie ma jeszcze meczu z wystarczającą liczbą minut, więc wartości na 90 minut pochodzą z treningów.",
        fewMatches: { n in
            let word = n == 1 ? "mecz" : slavic(n, one: "mecz", few: "mecze", many: "meczów")
            return "Na razie tylko \(n) \(word): wartości na 90 minut ustabilizują się po kilku kolejnych."
        },
        trendPreviousSeason: { d, s in "Na 90 minut w porównaniu z poprzednim sezonem: dystans \(d), sprinty \(s)." },
        trendFirstHalf: { d, s in "Na 90 minut w porównaniu z pierwszą połową sezonu: dystans \(d), sprinty \(s)." },
        versus: { "z \($0)" }
    )
}
