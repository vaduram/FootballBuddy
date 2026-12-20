import Foundation

private func hardDays(_ n: Int) -> String { "\(n) \(frenchPlural(n, "jour dur", "jours durs"))" }

extension LoadStrings {
    static let fr = LoadStrings(
        reasonStreakLight: { "\(hardDays($0)) d’affilée (\($1)) : aujourd’hui, reste léger." },
        reasonStreakRecovery: { "Un jour de repos s’impose : \(hardDays($0)) d’affilée (\($1)). Bouger tranquillement reste possible." },
        reasonFatigueLight: { "Tes dernières séances laissent encore environ \($0) % de la fatigue du lendemain matin d’un match type : aujourd’hui, reste léger." },
        reasonFatigueRecovery: { "Un jour de repos s’impose : après tes dernières séances, tu es aussi fatigué qu’au lendemain d’un match, voire plus (\($0) %)." },
        reasonLegsLight: { "Tes jambes portent encore environ \($0) % des courses rapides et accélérations du lendemain matin d’un match type : aujourd’hui, reste léger." },
        reasonLegsRecovery: { "Un jour de repos s’impose : tes jambes portent autant de courses rapides qu’au lendemain d’un match, voire plus (\($0) %)." },
        reasonCoping: "Tous tes signes de forme sont normaux, donc une séance légère suffit à la place du repos.",
        reasonSignOff: "Avec en plus un signe de forme hors normale, prends une journée de récupération.",
        reasonMatchAfterStreak: { "\(hardDays($0)) d’affilée avant le match d’aujourd’hui : demain, repos." },

        reasonTopUp: { "Tu as joué \($0) \($0 <= 1 ? "minute" : "minutes") hier : une séance complémentaire facultative, à effort modéré, convient aujourd’hui." },
        reasonTeamAfterMatch: "Entraînement d’équipe deux jours après le match : vas-y, avec un effort personnel modéré.",
        reasonTeamHardDay: "L’entraînement d’équipe d’aujourd’hui est la séance la plus dure de ta semaine.",
        reasonTeamNormalDay: "L’entraînement d’équipe d’aujourd’hui est une séance normale, pas la plus dure de la semaine.",
        reasonFreeDay: "Pas d’entraînement d’équipe aujourd’hui : une séance facultative à effort modéré, ou du repos.",
        reasonNoPlanKnown: "Aucun match ni planning d’entraînement connu, donc aujourd’hui est une journée modérée. Ajoute-les pour un plan plus précis.",
        reasonUsualHardWeekday: "Ce jour de la semaine est d’habitude ton entraînement le plus dur.",
        reasonMatchInDaysPlain: { "Match dans \($0) \(frenchPlural($0, "jour", "jours"))\($1)." },
        reasonTeamOwnEffort: { "À l’entraînement d’équipe, garde ton effort autour de \($0)–\($1) sur 10 : saute l’exercice ou le jeu le plus dur, pas de séance en plus aujourd’hui, et préviens ton entraîneur." },
        reasonTeamRecovery: "Si tu vas à l’entraînement d’équipe, fais l’échauffement et le reste très tranquillement ; pas de séance en plus aujourd’hui.",
        weekdays: ["dim", "lun", "mar", "mer", "jeu", "ven", "sam"],
        dayWithMatch: { "\($0) match" },

        hardMinutesRange: { "dont \($0)–\($1) minutes dures" },
        hardMinutesMax: { "au plus \($0) minutes dures" },
        hardMinutesBursts: { "au plus \($0) minutes dures, par courtes séquences" },
        hardMinutesNone: "aucune minute dure",
        highSpeedRange: { "courses rapides \($0)–\($1) d’un match type" },
        highSpeedMax: { "courses rapides jusqu’à \($0) d’un match type" },
        budgetLowered: { "Plus bas que ce type de journée seul : avec les entraînements d’équipe encore à venir, cette semaine atteindrait environ \($0) contre \($1) d’habitude." },
        fatigueLowered: "Abaissé à cause des jours durs derrière toi.",

        hardDaysTitle: "Jours durs",
        hardDaysWeek: { "\(hardDays($0)) sur les 7 derniers jours" },
        hardDaysUsual: { "d’habitude \($0)" },
        hardDaysStreak: { "\($0) d’affilée jusqu’à hier" },
        ledgerNote: "La charge compte combien tu t’es entraîné, les jours durs à quelle intensité. Quatre séances faciles peuvent faire la charge de deux dures, mais elles ne te fatiguent pas pareil et n’entretiennent pas ta vitesse pareil.",
        noHardDays: "Rien de dur sur les 7 derniers jours : une séance dure entretient ta vitesse et ta condition.",
        manyHardDays: { "Plus de jours durs que d’habitude (\($0), d’habitude \($1)), même si la charge semble normale." },
        manyHardDaysLoadHigh: { "Plus de jours durs que d’habitude (\($0), d’habitude \($1)), et la charge est elle aussi bien au-dessus de l’habitude." },
        manyHardDaysPlain: { "Plus de jours durs que d’habitude (\($0), d’habitude \($1))." },
        freshnessLine: { "Fatigue restante : environ \($0) % du lendemain matin de ton match type." },
        freshnessLow: "Fatigue restante : faible, tu es frais.",
        freshnessTypical: "Selon des temps de récupération types, jusqu’à ce que l’appli apprenne les tiens grâce aux check-ins du matin.",
        freshnessPersonal: { "Temps de récupération ajustés à tes \($0) check-ins après un jour d’entraînement." },

        sessionRated: { "Charge \($0) : effort \($1) × \($2) min." },
        sessionFromHeartRate: { "Charge d’environ \($0), estimée d’après la fréquence cardiaque : note l’effort pour plus de précision." },
        sessionFromHeartRateApprox: { "Charge d’environ \($0), approximative, estimée d’après la fréquence cardiaque au poignet : note l’effort pour plus de précision." },
        sessionFromDuration: { "Charge d’environ \($0), estimée d’après la durée : note l’effort pour plus de précision." },
        sessionHardMinutes: { "\($0) minutes dures ont fait \($1) % de la charge cardiaque." },
        sessionNoHardMinutes: "Aucune minute dure selon la fréquence cardiaque.",
        sessionHighSpeed: { "Courses rapides : \($0) de ton match type." },
        sessionHighSpeedTypical: { "Courses rapides : \($0) d’un match amateur type (le tien après trois matchs)." },
        sensorOptical: "La charge cardiaque mesurée au poignet est approximative : le capteur est moins précis à haute intensité.",
        sensorOpticalWhy: "Les erreurs de fréquence cardiaque grossissent dans la charge : avec le même capteur ECG dans un gilet au lieu d’une ceinture cardio, une erreur de 3,3 % sur la fréquence cardiaque est devenue 9,0 % sur la charge cardiaque, le TRIMP (Parak 2021, une étude du fabricant du capteur). La note d’effort reste le chiffre principal de la charge.",
        restingAssumed: "La fréquence cardiaque au repos est prise à 60 bpm jusqu’à ce que Santé en ait deux semaines.",

        metrics: { LoadStrings.frenchMetrics($0) },
        dayAdviceAddendum: { "Jours durs d’affilée : à partir de \($0), ou avec une fatigue restante proche du lendemain d’un match, la journée est légère au plus ; à partir de \($1), ou avec plus de fatigue qu’après un match, elle devient une journée de récupération. Sans match proche, l’entraînement d’équipe le plus dur est le jour principal, les autres sont des séances normales et les jours libres sont facultatifs. Les jours d’équipe, la suggestion dit avec quelle intensité y aller ; elle ne remplace jamais la séance de l’entraîneur." },
        extrasRestDay: "Un jour de repos s’impose après tes jours durs : au plus de la mobilité aujourd’hui.",
        extrasNoHard: "Ni musculation ni fractionné aujourd’hui et demain : laisse d’abord passer les jours durs."
    )

    static func frenchMetrics(_ limits: StreakLimits = .typical) -> [MetricExplanation] {
        let n = LoadGuideNumbers.self
        return [
            MetricExplanation(
                id: "heartRateLoad",
                title: "Charge cardiaque et minutes dures",
                summary: "Toutes les minutes ne se valent pas : la fréquence cardiaque montre quelles minutes d’une séance étaient dures.",
                what: "À partir de ta fréquence cardiaque, l’appli pondère chaque seconde d’une séance : plus elle est haute entre ta fréquence de repos et ta maximale, plus cette minute compte. Les minutes dures sont au-dessus de \(n.hardReservePercent) % de cet écart. Avec le GPS, les courses rapides (19,8 km/h et plus) et les accélérations sont comparées à ton match type.",
                why: "Effort × minutes est une moyenne sur toute la séance, donc 30 minutes de tactique et 20 minutes de course de condition se confondent. Dans la pondération cardiaque, une minute à 90 % de l’écart compte presque quatre fois plus qu’une minute à 50 %. Les courses rapides fatiguent le plus les jambes, et la note d’effort ne les saisit qu’en partie.",
                howItWorks: "Effort × minutes reste la charge principale. Une séance sans note d’effort reçoit une estimation d’après la fréquence cardiaque, avec ton propre rapport entre effort × minutes et charge cardiaque (la valeur médiane de tes séances notées avec fréquence cardiaque, dès qu’il y en a \(LoadCalibration.minimumRatioSessions) ; une valeur type avant), et elle est marquée comme estimée. Sans fréquence cardiaque, l’estimation vient de la durée. La fréquence cardiaque ne compte qu’avec peu de trous et sans pics invraisemblables. La fréquence de repos vient d’Apple Santé (60 bpm tant qu’il n’a pas \(LoadCalibration.restingMinimumDays) jours).",
                whatToDo: "Continue à noter ton effort : c’est toujours le chiffre le plus fiable. Si tu t’entraînes avec des zones ou des intervalles ou si tu fais le test de forme, une ceinture thoracique ou un capteur optique de bras rend les minutes dures plus exactes qu’au poignet ; pour tout le reste, la montre suffit.",
                limits: "Le capteur au poignet est moins précis à haute intensité, justement les minutes qui comptent le plus, et la chaleur fait monter la fréquence cardiaque. Le GPS de la montre sous-estime les sprints courts et les accélérations, compare-toi donc seulement à toi-même, avec le même appareil. La pondération est une formule générale, pas ta propre courbe mesurée en laboratoire.",
                evidence: "Solide pour effort × minutes. La pondération cardiaque est une formule publiée, et l’addition mesure par mesure suit une méthode publiée. Les seuils et la comparaison au match sont des valeurs par défaut de l’appli."
            ),
            MetricExplanation(
                id: "freshness",
                title: "Fatigue restante",
                summary: "Ce que tu portes encore de tes dernières séances, comparé au lendemain matin d’un match type.",
                what: "Chaque séance laisse une fatigue qui s’estompe les jours suivants. L’appli additionne ce qu’il en reste ce matin et le compare au lendemain matin de ton match type : 100 % veut dire à peu près aussi fatigué qu’après un match.",
                why: "La récupération prend environ un jour après un entraînement facile, au moins deux après un entraînement dur et trois ou plus après un match. Deux ou trois jours durs d’affilée s’additionnent donc, même si chacun seul allait bien.",
                howItWorks: "Le reste diminue de moitié en environ \(n.halfLife(.easy)) heures après une séance facile, \(n.halfLife(.moderate)) heures après une modérée et \(n.halfLife(.hard)) heures après une dure ; les courses rapides et les accélérations s’estompent plus lentement (\(n.mechanicalHalfLife) heures). À partir de \(n.lightPercent) %, la suggestion du jour est légère au plus, à partir de \(n.recoveryPercent) % une journée de récupération, sauf si tous tes signes de forme sont normaux. Après \(FatigueCalibration.minimumCheckIns) check-ins le matin après un entraînement, l’appli ajuste ta vitesse de récupération à tes réponses.",
                whatToDo: "Sers-t’en pour placer tes séances dures : après deux jours durs, un jour facile laisse la fatigue s’estomper. Remplis le check-in du matin pour que l’appli apprenne à quelle vitesse tu récupères.",
                limits: "Les temps de récupération viennent d’études, surtout sur des joueurs entraînés et professionnels, pas de ton corps, tant que l’appli n’a pas appris de tes check-ins. S’entraîner sans la montre et les séances sans note te font paraître plus frais que tu ne l’es. Elle décrit la fatigue ; elle ne prédit pas les blessures.",
                evidence: "Moyenne pour la durée de la récupération ; faible pour les temps et seuils exacts, qui sont des valeurs par défaut de l’appli."
            ),
            MetricExplanation(
                id: "hardDays",
                title: "Jours durs",
                summary: "À quel point ta semaine était dure, compté à part de la quantité d’entraînement.",
                what: "Un jour est dur avec un match de \(Int(HardDays.matchMinutes)) minutes ou plus, une séance à effort \(HardDays.hardEffort) ou plus d’au moins \(Int(HardDays.hardEffortMinutes)) minutes, ou une charge du jour d’au moins \(n.matchSharePercent) % de ton match type. \(Int(HardDays.heartRateHardMinutes)) minutes dures ou plus selon la fréquence cardiaque comptent aussi, avec ou sans note d’effort.",
                why: "Quatre séances faciles peuvent faire la même charge que deux dures, mais elles ne te fatiguent pas pareil et n’entretiennent pas ta vitesse et ta condition pareil. L’appli tient donc deux comptes : la charge pour combien, les jours durs pour à quelle intensité.",
                howItWorks: "Jours durs d’affilée : à partir de \(limits.light), la suggestion du jour est légère au plus ; à partir de \(limits.recovery), un jour de repos s’impose. Ces limites découlent du modèle de fatigue restante, donc les deux ne se contredisent jamais, et elles bougent d’un jour quand l’appli a appris à quelle vitesse tu récupères. Un jour d’entraînement d’équipe, l’appli ne te dit jamais de le sauter : elle dit avec quelle intensité y aller et s’il faut ajouter quelque chose.",
                whatToDo: "Garde les jours durs durs et les jours faciles faciles. Si l’entraîneur fait une séance dure un jour où l’appli propose facile, entraîne-toi, mais saute l’exercice le plus dur et les séances en plus.",
                limits: "Aucune étude n’a testé une règle comme « repos après trois jours durs » dans le football amateur ; c’est une valeur prudente tirée de la recherche sur la récupération. Les matchs et séances non enregistrés ne comptent pas.",
                evidence: "Moyenne sur le fait que l’intensité compte plus que le volume pour la fatigue et la condition ; faible pour la définition et les limites exactes, qui sont des valeurs par défaut de l’appli."
            ),
        ]
    }
}
