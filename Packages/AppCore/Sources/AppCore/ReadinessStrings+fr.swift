import Foundation

private func days(_ n: Int) -> String { frenchPlural(n, "\(n) jour", "\(n) jours") }
private func matches(_ n: Int) -> String { frenchPlural(n, "\(n) match", "\(n) matchs") }
private func mornings(_ n: Int) -> String { frenchPlural(n, "\(n) matin", "\(n) matins") }
private func measurements(_ n: Int) -> String { frenchPlural(n, "\(n) mesure", "\(n) mesures") }
private func cap(_ text: String) -> String { text.prefix(1).uppercased() + text.dropFirst() }
private func afterMatch(_ offset: Int) -> String { offset == 1 ? "le lendemain d’un match" : "deux jours après un match" }

extension ReadinessStrings {
    static let fr = ReadinessStrings(
        checkInLearningSpan: { "Aujourd’hui \($0)/25. J’apprends ta valeur habituelle : questionnaires sur \($1) jours sur \($2)." },
        checkInExpectedAfterMatch: { "Aujourd’hui \($0)/25. \(cap(afterMatch($3))), tu es d’habitude à \($1)–\($2) : comme prévu." },
        checkInBelowPostMatch: { "Aujourd’hui \($0)/25, plus bas que d’habitude \(afterMatch($3)) (\($1)–\($2))." },
        checkInLowestItem: { "Le plus bas : \($0) \($1)/5." },
        checkInFocal: { "\(cap($0)) \($1)/5, d’habitude \($2)." },
        playedDaysAgo: { $0 == 1 ? "Tu as joué hier." : "Tu as joué avant-hier." },

        sleepShortNight: { last, usual in
            "Nuit dernière : \(last)" + (usual.map { " (d’habitude \($0))" } ?? "")
                + ". Les nuits de 6 heures ou moins réduisent la performance de quelques pour cent en moyenne, surtout l’après-midi et le soir."
        },
        sleepDebt: { "Nuit dernière : \($0). Sur les 3 dernières nuits, il t’a manqué \($1) par rapport à ton besoin d’environ \($2)." },
        sleepExpectedAfterEveningMatch: { "Nuit dernière : \($0). Après les matchs du soir, tes nuits font d’habitude \($1)–\($2), donc c’est attendu." },
        sleepDebtAfterEveningMatch: { "Sur les 3 dernières nuits, il t’a quand même manqué \($0) par rapport à ton besoin d’environ \($1)." },

        restingAcute: { "\($0) bpm, au-dessus de ta zone habituelle \($2)–\($3) sur \($1) des 3 derniers jours." },
        restingAcuteCause: "Une telle hausse accompagne plus souvent une maladie, l’alcool, un sommeil insuffisant, la chaleur ou le stress que l’entraînement.",
        restingSustained: { "Moyenne sur 7 jours \($0) bpm, au-dessus de ta zone habituelle \($1)–\($2)." },
        restingNormal: { "Moyenne sur 7 jours \($0) bpm, zone habituelle \($1)–\($2)." },
        restingFromStrap: "D’après ta mesure du matin à la ceinture.",

        hrvLearningSpan: { "J’apprends ta VFC habituelle : mesures sur \($0) jours sur \($1)." },
        hrvNotEnoughThisWeek: { n, needed, last in
            "Pas assez de mesures cette semaine (\(n) sur \(needed))" + (last.map { " ; dernière \($0) ms" } ?? "") + "."
        },
        hrvLow: { "Moyenne sur 7 jours \($0) ms, sous ta zone habituelle \($1)–\($2) ms." },
        hrvAlsoSharpDrop: "Aujourd’hui et hier, toutes deux nettement en dessous.",
        hrvSharpDrop: { "Aujourd’hui \($0) ms et hier \($1) ms, toutes deux nettement sous ta zone habituelle \($2)–\($3) ms." },
        hrvHigh: { "Moyenne sur 7 jours \($0) ms, au-dessus de ta zone habituelle \($1)–\($2) ms. Pas compté comme un écart." },
        hrvNormal: { "Moyenne sur 7 jours \($0) ms, zone habituelle \($1)–\($2) ms." },
        hrvFewThisWeek: { "\(measurements($0)) cette semaine ; fiable à partir de \($1)." },

        illRest: "Tu te sens malade : repose-toi et regarde à nouveau demain. Aujourd’hui ne compte pas dans tes valeurs habituelles.",
        reasonIll: "Tu as indiqué dans le questionnaire te sentir malade : repos aujourd’hui, et regarde à nouveau demain.",
        signNames: [.wellness: "questionnaire", .sleep: "sommeil", .restingHR: "FC au repos", .hrv: "VFC"],
        causes: [
            "alcohol": "3 verres ou plus hier",
            "eveningMatch": "le match d’hier soir",
            "match": "le match d’hier",
            "shortNight": "une nuit courte",
        ],
        sharedCause: { signs, cause in cap("\(signs) sortent de l’habituel, très probablement pour une même raison : \(cause).") },
        joinAnd: { names in
            names.count <= 1 ? names.first ?? "" : names.dropLast().joined(separator: ", ") + " et " + (names.last ?? "")
        },
        offForDays: { "\(cap($0)) hors de l’habituel depuis \(days($1)) d’affilée." },
        provisional: "Provisoire : remplis ton questionnaire, le signe le plus sensible.",
        basedOn: { "Basé sur \($0) sur \($1) signes." },

        needGoodRange: { "Tes bonnes nuits : \($0)–\($1)." },
        planBanking: { "Match dans deux jours : \($0) minutes plus tôt ce soir et demain pour mettre un peu de sommeil en réserve." },
        planEveningMatchTonight: "Match ce soir : une nuit plus tardive ensuite est normale, le plan de demain compensera.",
        planAfterEveningMatch: { "Après le match d’hier soir : \($0) minutes plus tôt ce soir, et une sieste de 20–45 minutes en début d’après-midi aide si ta journée le permet." },
        planWeekDebt: { "Sur les 7 dernières nuits, il t’a manqué \($0) par rapport à ton besoin. Des études suggèrent qu’environ quatre jours de nuits un peu plus longues rattrapent 1 heure." },
        planEarlyKickoff: "Couche-toi plus tôt plutôt que de raccourcir la fin de la nuit : se lever tôt coûte plus de performance qu’un coucher tardif.",

        recoveryNeed: { "besoin \($0)" },
        recoveryExpectedDays: { "\($0) attendus après un match" },

        lateMeasurement: { "Mesuré \($0) minutes après ton réveil. Juste après le réveil, encore allongé, ta tendance reste comparable." },

        patternClear: "Net dans tes données.",
        patternHint: "Une piste, pas encore nette.",
        habitualShortSleep: { "Ta moyenne sur les \($1) dernières nuits est de \($0). Le consensus sur le sommeil des sportifs juge moins de 7 heures insuffisant comme habitude ; ce n’est pas une nuit courte qui compte, mais l’habitude." },
        hrvAfterMatch: { percent, back, n in
            "Le lendemain des matchs, ta VFC est \(percent) % sous ton habituel"
                + (back <= 4 ? ", de retour dans ta zone au jour \(back)" : " et encore en dessous au jour 4") + " (\(matches(n)))."
        },
        restingAfterMatch: { bpm, back, n in
            "Le lendemain des matchs, ta FC au repos est \(bpm) bpm au-dessus de ton habituel"
                + (back <= 4 ? ", de retour dans ta zone au jour \(back)" : " et encore au-dessus au jour 4") + " (\(matches(n)))."
        },
        loadNextMorning: { "Après ton tiers de journées le plus dur, ton questionnaire du lendemain est \($0) points plus bas qu’après le tiers le plus facile (\($1) et \($2) journées)." },

        caffeineTitle: "Caféine tardive",
        condOneOrTwo: "après 1–2 verres",
        condThreeOrMore: "après 3 verres ou plus",
        metricCheckInWithoutStress: "Questionnaire sans la question sur le stress",
        habitHRV: { cond, percent, with, without in
            "VFC le lendemain matin \(cond) : \(abs(percent)) % plus \(percent >= 0 ? "basse" : "haute") que sans (\(mornings(with)) et \(mornings(without)))."
        },
        habitHeartRate: { cond, bpm, with, without in
            "FC le lendemain matin \(cond) : \(abs(bpm)) bpm plus \(bpm >= 0 ? "haute" : "basse") que sans (\(mornings(with)) et \(mornings(without)))."
        },
        habitGroupMornings: { "\($0) \($1) (\(mornings($2)))" },
        habitWeekendOnly: "La plupart de ces matins tombaient le week-end, ils sont donc comparés uniquement aux matins du week-end.",
        habitContextAlcohol: "Dans de grandes études, plus d’alcool était suivi d’une VFC nocturne plus basse et d’une fréquence cardiaque plus haute, même à faible dose.",
        habitNeedMore: { "Pas encore assez de matins : au moins \($2) avec et \($2) sans (actuellement \($0) et \($1))." },
        habitExcluded: "Les jours de maladie sont exclus des deux groupes. Les matins après un match aussi, sauf si la plupart des soirs avec alcool suivent un match et qu’il y a assez de ces matins avec et sans alcool.",
        condAlcoholAfterMatch: "après un match avec alcool",
        condNoAlcoholAfterMatch: "après un match sans",
        habitAfterMatchOnly: "La plupart des soirs avec alcool ont suivi un match, donc les matins après un match sont comparés entre eux.",
        habitNeedMoreAfterMatch: { "Pas encore assez de matins après un match : au moins \($2) avec alcool et \($2) sans (actuellement \($0) et \($1))." },
        habitAlcoholSleepWeak: "La durée du sommeil montre mal l’alcool : une revue de 27 études chez des adultes en bonne santé a jugé son effet sur la durée du sommeil incertain, donc l’absence de différence claire ne veut pas dire absence d’effet.",
        eveningMatchExpected: "Après un match du soir, la nuit est en général plus courte, la fréquence cardiaque plus haute et la VFC plus basse. C’est attendu.",
        eveningMatchWithAlcohol: "Hier, il y avait un match du soir, et de l’alcool est noté pour hier. Après un match du soir, la nuit tend à être plus courte, la fréquence cardiaque plus haute et la VFC plus basse ; après l’alcool, la fréquence cardiaque tend à être plus haute et la VFC plus basse. Les chiffres de la nuit dernière ne disent pas lequel des deux c’était.",
        hrvExpectedAfterEveningMatch: "Après un match du soir, c’est attendu, et cela ne compte pas comme un deuxième signe hors norme à côté de la fréquence cardiaque.",

        recoveryCheckInAbove: "Dernière valeur au-dessus de ta zone habituelle",
        recoveryCheckInFocal: "Dernière valeur : une réponse nettement sous son niveau habituel",
        recoverySleepDebt: "Sous ton besoin de sommeil sur les 3 dernières nuits",
        recoverySleepExpected: "Nuit dernière comme prévu après un match en soirée",
        recoverySleepLonger: "Nuit dernière plus longue que d’habitude",
        recoveryRestingAcute: { "Au-dessus de ta zone habituelle sur \($0) des 3 derniers jours" },
        recoveryRestingBelow: "Moyenne sur 7 jours sous ta zone habituelle (pas compté comme un écart)",
        recoveryHRVSharpDrop: "Aujourd’hui et hier nettement sous ta zone habituelle",
        recoveryHRVAbove: "Moyenne sur 7 jours au-dessus de ta zone habituelle (pas compté comme un écart)",

        recoveryDayInside: "Dans ta zone habituelle",
        recoveryDayAbove: "Au-dessus de ta zone habituelle",
        recoveryDayBelow: "Sous ta zone habituelle",
        recoveryDayBelowNotOff: "Sous ta zone habituelle (pas compté comme un écart)",
        recoveryDayFocal: "Une réponse nettement sous son niveau habituel",
        recoveryDayBelowPostMatch: "Plus bas que d’habitude après un match",
        recoveryDayExpectedAfterMatch: "Plus bas, comme d’habitude après un match",
        recoveryDayShortNight: { "Nuit courte : \($0) ou moins" },
        recoveryDaySleepBelowUsual: { "Moins de \($0) et plus de \($1) sous ta nuit habituelle" },
        recoveryDaySleepExpected: "Comme prévu après un match en soirée",
        recoveryDaySleepLonger: "Plus longue que d’habitude",
        recoveryDayHRVSharpDrop: "Ce matin-là et la veille, nettement sous ta zone habituelle",
        recoveryDayLearning: "J’apprends encore tes valeurs",
        recoveryDayNotJudged: "Non évalué : trop peu de valeurs sur les 7 derniers jours"
    )
}
