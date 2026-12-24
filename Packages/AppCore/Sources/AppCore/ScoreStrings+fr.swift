import Foundation

private typealias N = ScoreNumbers

extension ScoreStrings {
    static let fr = ScoreStrings(
        name: "Forme pour le foot",
        outOf100: { "\($0)/100" },
        usualDay: { "Journée habituelle : \($0)" },
        withLevel: { "\($0) · \($1)" },
        accessibility: { "Forme pour le foot \($0) sur 100, \($1), d’après \($2) signes sur \($3)." },

        todayAbove: { "Aujourd’hui \($0), au-dessus de ta journée habituelle (\($1))." },
        todayNear: { "Aujourd’hui \($0), proche de ta journée habituelle (\($1))." },
        todayBelow: { "Aujourd’hui \($0), sous ta journée habituelle (\($1))." },
        off: { "Aujourd’hui \($1) : \($0) hors de ta norme, donc sous \($2)." },
        expectedAfterMatch: { "Habituel pour toi après un match : \($0) \($1)." },
        adding: { "Points en plus : \($0)." },
        taking: { "Points en moins : \($0)." },
        allNearUsual: "Tous les signes sont proches de tes valeurs habituelles.",
        restNearUsual: "Les autres signes sont proches de tes valeurs habituelles.",
        provisional: "Provisoire : il manque ton questionnaire du jour, qui peut encore beaucoup changer le nombre.",
        learning: { "Le nombre apparaît dès qu’au moins \($0) signes ont un résultat (pour l’instant \($1) sur \($2))." },
        affectedInside: { "Marqué comme influencé aujourd’hui, donc ne fait bouger le nombre que dans sa couleur : \($0)." },
        ill: "Tu ne te sens pas bien : pas de nombre aujourd’hui. Repose-toi.",
        changeUp: { "\($0) de plus qu’hier. Plus gros changement : \($1)." },
        changeDown: { "\($0) de moins qu’hier. Plus gros changement : \($1)." },

        barsTitle: { "Points par rapport à ta journée habituelle (\($0))" },
        notCounted: "non compté",
        offTag: "hors de ta norme",
        afterMatchTag: "habituel après un match",
        illName: "malade",

        trendNote: "Les mêmes signes que les graphiques ci-dessous, en un seul nombre.",
        trendCaption: { "Jours avec un nombre : \($0). Vert \($1), orange \($2), rouge \($3)." },
        trendEmpty: "Pas encore de jour avec un nombre. Il apparaît dès qu’assez de signes ont un résultat.",
        trendLines: { "Lignes pointillées à \($0) et \($1) : là où la couleur change." },
        legendNumber: "Nombre",
        legendProvisional: "Sans questionnaire",

        metrics: { [french] }
    )

    static var french: MetricExplanation {
        MetricExplanation(
            id: "readinessScore",
            title: "Forme pour le foot (0–100)",
            summary: "Les quatre signes du feu tricolore en un nombre : \(N.usual) est ta journée habituelle.",
            what: "Un nombre de 0 à 100 tiré de ton questionnaire du matin, de ton sommeil de la nuit, de ta fréquence cardiaque au repos et, avec une ceinture, de ta VFC du matin. Chaque signe ajoute ou retire des points par rapport à tes propres valeurs habituelles, et la carte les affiche : \(N.usual) plus ces points donne le nombre. Ce n’est pas un pourcentage de récupération, et ce n’est pas la Readiness d’Apple (0–10).",
            why: "Un nombre se lit vite, mais il peut cacher le signe qui sort de la norme. C’est pourquoi les points de chaque signe sont toujours affichés, et pourquoi le nombre garde exactement les couleurs du feu tricolore.",
            howItWorks: "Chaque signe est placé dans la bande que tu vois sur les graphiques Récupération : 0 est ta valeur habituelle, −1 la ligne sous laquelle le signe sort de la norme, +1 le haut de la bande. Au-delà, rien de plus ne s’ajoute. Le questionnaire compte pour 1/3, le sommeil pour 1/3 et le cœur pour 1/3 (FC au repos et VFC 1/6 chacune ; sans ceinture, la FC au repos prend tout le tiers). Un signe sans résultat est laissé de côté et les autres se partagent son poids. Le nombre vaut \(N.usual) + \(N.spread) × la moyenne pondérée − \(N.penalty) pour chaque signe hors norme (deux au maximum). Une journée verte est donc toujours entre \(N.low(.green)) et \(N.high(.green)), orange entre \(N.low(.orange)) et \(N.high(.orange)), rouge entre \(N.low(.red)) et \(N.high(.red)) : le nombre ne dit jamais autre chose que la couleur. Le lendemain d’un match, le questionnaire est placé par rapport à ta journée habituelle : le nombre montre que tu es moins frais, même si la couleur reste verte. Le nombre apparaît dès qu’au moins \(N.minimum) signes ont un résultat ; sans questionnaire du jour, il est provisoire ; un jour où tu te dis malade, il n’y a pas de nombre. La suggestion du jour et tes plans suivent la couleur, pas le nombre.",
            whatToDo: "Lis d’abord la couleur, puis les points : ils montrent quel signe a bougé. D’un jour à l’autre, les changements de moins de \(N.change) points environ sont surtout du bruit, donc l’app ne commente que les plus grands. \(N.usual) est ta journée normale et 100 une journée rare, pas un objectif.",
            limits: "Il décrit ta récupération par rapport à ta propre norme. Il n’est pas validé, ne prédit ni la performance, ni les blessures, ni la maladie, et ne se compare ni avec d’autres joueurs ni avec les scores de forme d’Oura, WHOOP, Garmin ou Apple. Il reste sur tes appareils et n’est jamais partagé.",
            evidence: "Aucun score composite de forme n’a été validé, et les fabricants ne publient pas leurs formules. Les éléments suivent la recherche : le questionnaire est le signe le plus sensible, et les essais guidés par la VFC ont retenu l’entraînement intense quand un signe sortait de la norme, au lieu de le noyer dans une moyenne. Les nombres \(N.usual), \(N.spread) et \(N.penalty), les poids et le minimum sont des choix de l’app."
        )
    }
}
