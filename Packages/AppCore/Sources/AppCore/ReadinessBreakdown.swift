import Foundation

/// The readiness card's picture of the number: what took points, what is as usual and what was not judged. It only
/// sorts `ReadinessScore.contributions` and the card's signs; nothing is computed again.
public struct ReadinessBreakdown: Sendable, Equatable {
    /// Signs that took points away, in the score's order. Without a number: the signs that are off, with 0 points.
    public var took: [ScoreContribution]
    /// Signs with a result that took nothing.
    public var usual: [String]
    /// Signs without a result (still learning, or affected) that took nothing.
    public var notJudged: [String]

    public init(score: ReadinessScore?, components: [ReadinessComponent]) {
        let off = components.filter { $0.status == .deviation && !$0.affected }
        let took = score.map { $0.contributions.filter { $0.points < 0 || $0.off } }
            ?? off.map { ScoreContribution(id: $0.id, points: 0, off: true) }
        let taken = Set(took.map(\.id))
        let rest = components.filter { !taken.contains($0.id) }
        self.took = took
        usual = rest.filter(\.hasVerdict).map(\.id)
        notJudged = rest.filter { !$0.hasVerdict }.map(\.id)
    }

    /// The sign that took the most points; `nil` when none took any.
    public var largest: String? {
        took.filter { $0.points < 0 }.min { $0.points < $1.points }?.id
    }

    /// The one line beside the ring.
    public func headline(language: AppLanguage = .current) -> String {
        let t = ReadinessBreakdownStrings.strings(language)
        guard let largest else { return t.nothingTook }
        return t.tookMost(ReadinessScoring.signName(largest, language: language))
    }

    /// The folded line of everything that took nothing: the usual signs, then those not judged.
    public func foldedLines(language: AppLanguage = .current) -> [String] {
        let t = ReadinessBreakdownStrings.strings(language)
        func list(_ ids: [String]) -> String {
            L10n.readiness(language).joinAnd(ids.map { ReadinessScoring.signName($0, language: language) })
        }
        return (usual.isEmpty ? [] : [t.asUsual(list(usual))]) + (notJudged.isEmpty ? [] : [t.notJudged(list(notJudged))])
    }
}

public struct ReadinessBreakdownStrings: Sendable {
    /// The sign that took the most points.
    public let tookMost: @Sendable (String) -> String
    public let nothingTook: String
    public let asUsual: @Sendable (String) -> String
    public let notJudged: @Sendable (String) -> String
    public let provisional: String

    public static func strings(_ language: AppLanguage) -> ReadinessBreakdownStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }

    static let en = ReadinessBreakdownStrings(
        tookMost: { "Took the most: \($0)" },
        nothingTook: "Nothing took points away",
        asUsual: { "As usual: \($0)" },
        notJudged: { "Not judged today: \($0)" },
        provisional: "No check-in yet: provisional"
    )

    static let cs = ReadinessBreakdownStrings(
        tookMost: { "Nejvíc bodů vzal: \($0)" },
        nothingTook: "Nic body neubralo",
        asUsual: { "Jako obvykle: \($0)" },
        notJudged: { "Dnes bez hodnocení: \($0)" },
        provisional: "Bez dotazníku: předběžné"
    )

    static let de = ReadinessBreakdownStrings(
        tookMost: { "Am meisten abgezogen: \($0)" },
        nothingTook: "Nichts hat Punkte gekostet",
        asUsual: { "Wie üblich: \($0)" },
        notJudged: { "Heute nicht bewertet: \($0)" },
        provisional: "Noch kein Check-in: vorläufig"
    )

    static let fr = ReadinessBreakdownStrings(
        tookMost: { "Le plus de points en moins : \($0)" },
        nothingTook: "Rien n’a retiré de points",
        asUsual: { "Comme d’habitude : \($0)" },
        notJudged: { "Non évalué aujourd’hui : \($0)" },
        provisional: "Pas encore de questionnaire : provisoire"
    )

    static let es = ReadinessBreakdownStrings(
        tookMost: { "Lo que más resta: \($0)" },
        nothingTook: "Nada ha restado puntos",
        asUsual: { "Como siempre: \($0)" },
        notJudged: { "Hoy sin valorar: \($0)" },
        provisional: "Aún sin cuestionario: provisional"
    )

    static let pl = ReadinessBreakdownStrings(
        tookMost: { "Najwięcej punktów mniej: \($0)" },
        nothingTook: "Nic nie odjęło punktów",
        asUsual: { "Jak zwykle: \($0)" },
        notJudged: { "Dziś bez oceny: \($0)" },
        provisional: "Brak ankiety: wynik wstępny"
    )
}
