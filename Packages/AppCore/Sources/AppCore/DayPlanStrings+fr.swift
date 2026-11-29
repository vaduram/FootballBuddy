import Foundation

private func nights(_ n: Int) -> String { n == 1 ? "1 nuit" : "\(n) nuits" }
private func sessions(_ n: Int) -> String { n == 1 ? "1 séance" : "\(n) séances" }

extension DayPlanStrings {
    static let fr = DayPlanStrings(
        clock: { hour, minute in "\(hour) h \(minute < 10 ? "0" : "")\(minute)" },

        targetRange: { "Charge du jour \($0)–\($1)" },
        targetRest: { "Repos, ou charge jusqu’à \($0)" },
        targetHint: { "par exemple \($0) min à un effort de \($1)–\($2)" },
        targetRestHint: { "ou jusqu’à \($0) min très tranquille (effort 1–2)" },
        basisSameDay: { "D’après ta charge habituelle ce type de jour (\(sessions($0)))." },
        basisUsual: { "D’après ta séance d’entraînement habituelle (\(sessions($0)) en 6 semaines)." },
        basisTypical: "Valeurs indicatives tant que tu n’as pas noté l’effort de 3 séances.",
        targetLowered: "Plusieurs signes s’écartent de ton habitude, donc seulement la moitié basse.",
        outcomeOnTarget: { "Charge du jour \($0) : dans l’objectif." },
        outcomeOver: { "Charge du jour \($0) : au-dessus de l’objectif du jour." },
        outcomeUnder: { "Charge du jour \($0) : en dessous de l’objectif du jour." },
        outcomeNeedsEffort: "Note l’effort d’aujourd’hui pour le comparer à l’objectif.",

        bedtimeHeadline: { "Au lit avant \($0)" },
        bedtimeDetail: { "\($0) de sommeil avant ton réveil à \($1)" },
        bedtimeMatch: { opponent, kickoff in
            "Match demain" + (kickoff.map { " à \($0)" } ?? "") + " contre \(opponent) : ce soir 30 minutes plus tôt."
        },
        wakeForKickoff: "Réveil 3 heures avant le coup d’envoi.",
        needGoodNights: { "Ton besoin de sommeil vient de \(nights($0)) après lesquelles tu as noté ton sommeil 4 ou 5." },
        needAllNights: { "Ton besoin de sommeil vient de ton sommeil habituel (\(nights($0))). Noter ton sommeil dans le check-in l’affine." },
        needTypical: "8 heures de sommeil tant que la montre n’a pas enregistré une semaine de tes nuits.",
        needFloor: "Jamais moins de 7 heures : selon le consensus sur le sommeil des sportifs, moins est insuffisant.",
        wakeUsual: { "Réveil d’après tes \($0) derniers matins du même type." },
        wakeTypical: "Réveil à 7 h 00 tant que la montre ne connaît pas tes matins.",
        shortfall: { "Les 3 dernières nuits, il t’a manqué \($0) par rapport à ton besoin : te coucher plus tôt aide à rattraper." },
        reminderTitle: "Bientôt l’heure de dormir",
        reminderBody: { "Au lit avant \($0) pour \($1) de sommeil." },
        reminderMatchBody: { "Match demain : au lit avant \($0)." },

        statusHeadline: { "4 dernières semaines : \($0)." },
        fragLoadRising: "charge en hausse",
        fragLoadSteady: "charge stable",
        fragLoadFalling: "charge en baisse",
        fragFitnessLower: { "fréquence cardiaque à \($0) km/h plus basse" },
        fragFitnessHigher: { "fréquence cardiaque à \($0) km/h plus haute" },
        fragFitnessSame: { "fréquence cardiaque à \($0) km/h inchangée" },
        fragSessions: { "\($0) séances par semaine" },
        fragLearning: "la tendance apparaît après 8 semaines de séances",
        detailLoad: { "Charge par semaine \($0), les 4 semaines d’avant \($1)." },
        detailLoadNoHistory: { "Charge par semaine \($0)." },
        detailFitness: { "Fréquence cardiaque à \($0) km/h : \($1) → \($2) bpm. Plus basse à la même vitesse signifie en général plus en forme." },
        statusNote: "Une description de tes dernières semaines, ni un avertissement ni une prévision.",

        habitTitleAlcohol: "Alcool",
        habitTitleCaffeine: "Caféine après 14 h",
        habitTitleStress: "Stress hors football",
        condAlcohol: "après de l’alcool",
        condNoAlcohol: "sans",
        condCaffeine: "après de la caféine tardive",
        condNoCaffeine: "sans",
        condStressHigh: "les jours stressants",
        condStressLow: "les jours calmes",
        metricSleep: "Sommeil",
        metricSleepQuality: "Qualité du sommeil",
        habitGroup: { "\($0) \($1) (\(nights($2)))" },
        habitLine: { "\($0) : \($1), \($2)." },
        habitSame: "Pas de différence nette dans tes données pour l’instant.",
        habitNeedMore: { "Pas encore assez de nuits : au moins 4 avec et 4 sans (pour l’instant \($0) et \($1))." },
        habitNote: "Des tendances dans tes propres données, pas une preuve de cause. Tes réponses restent sur ton iPhone et dans tes propres sauvegardes ; elles ne sont envoyées nulle part.",
        ofFive: { "\($0) sur 5" }
    )
}
