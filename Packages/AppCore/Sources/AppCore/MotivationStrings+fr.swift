import Foundation

private func unit(_ n: Int, _ unit: AchievementUnit) -> String {
    let plural = n > 1
    switch unit {
    case .days: return plural ? "jours" : "jour"
    case .weeks: return plural ? "semaines" : "semaine"
    case .nights: return plural ? "nuits" : "nuit"
    case .sessions: return plural ? "séances" : "séance"
    case .kilometres: return "km"
    case .mornings: return plural ? "matins" : "matin"
    case .matches: return plural ? "matchs" : "match"
    case .pitches: return plural ? "terrains" : "terrain"
    case .seasons: return plural ? "saisons" : "saison"
    case .tests: return plural ? "tests" : "test"
    case .friends: return plural ? "amis" : "ami"
    case .challenges: return plural ? "défis" : "défi"
    }
}

private func quantity(_ n: Int, _ u: AchievementUnit) -> String { "\(n) \(unit(n, u))" }

extension MotivationStrings {
    static let fr = MotivationStrings(
        title: { kind in
            switch kind {
            case .checkIn7: "Semaine de check-ins"
            case .checkIn4Weeks: "Mois de check-ins"
            case .warmUp4: "Habitude FIFA 11+"
            case .activeWeeks4: "Chaque semaine"
            case .activeWeeks12: "Rythme de saison"
            case .sleep7: "Semaine de sommeil"
            case .firstMatch: "Premier match"
            case .firstCheckIn: "Premier check-in"
            case .firstWarmUp: "Premier FIFA 11+"
            case .firstPitch: "Terrain à domicile"
            case .firstHRV: "Première VFC du matin"
            case .wholePitch: "Tout le terrain"
            case .fullMonth: "Mois complet"
            case .returns: "Retours"
            case .communityJoined: "Membre de la communauté"
            case .firstFriend: "Premier ami"
            case .competitionComparison: "Dans ta compétition"
            case .topSpeed: "Record de vitesse"
            case .longestSprint: "Record de sprint"
            }
        },
        rule: { kind in
            switch kind {
            case .checkIn7: "Fais ton check-in 7 jours de suite."
            case .checkIn4Weeks: "Fais ton check-in au moins 5 jours par semaine, 4 semaines de suite."
            case .warmUp4: "Fais l’échauffement FIFA 11+ deux fois par semaine, 4 semaines de suite."
            case .activeWeeks4: "Enregistre au moins une séance chaque semaine, 4 semaines de suite."
            case .activeWeeks12: "Enregistre au moins une séance chaque semaine, 12 semaines de suite."
            case .sleep7: "Dors 7 heures ou plus, 7 nuits de suite."
            case .firstMatch: "Enregistre ton premier match."
            case .firstCheckIn: "Fais ton premier check-in du matin."
            case .firstWarmUp: "Fais l’échauffement FIFA 11+ pour la première fois."
            case .firstPitch: "Laisse l’app trouver ton premier terrain, ou marque-le toi-même."
            case .firstHRV: "Mesure ta VFC du matin pour la première fois."
            case .wholePitch: "Passe au moins 30 s dans chacune des neuf zones du terrain en une séance (sur un terrain enregistré)."
            case .fullMonth: "Réussis tous les défis d’un mois."
            case .returns: "Compte chaque séance que tu enregistres après 14 jours ou plus sans séance. Il n’y a rien à atteindre : on compte, c’est tout."
            case .communityJoined: "Tu partages avec d’autres joueurs dans la communauté."
            case .firstFriend: "Suis un ami ou laisse-le te suivre."
            case .competitionComparison: "Apparais dans la comparaison de ta compétition."
            case .topSpeed: "Arrive tout seul quand une séance bat ta vitesse maximale d’environ 1 km/h (après 5 séances). Jamais un objectif."
            case .longestSprint: "Arrive tout seul quand une séance bat ton plus long sprint de 5 m (après 5 séances). Jamais un objectif."
            }
        },
        category: { category in
            switch category {
            case .streak: "Séries"
            case .milestone: "Étapes"
            case .community: "Communauté"
            case .personalBest: "Records personnels"
            }
        },
        progress: { done, target, u in "\(done) sur \(target) \(unit(target, u))" },
        streakNow: { n, u in "Série en cours : \(n) \(unit(n, u))" },
        bestSoFar: { "Meilleur jusqu’ici : \($0)" },
        unlocked: "Succès débloqué",
        newBest: "Nouveau record personnel",

        third: { third in
            switch third {
            case .defensive: "Tiers défensif"
            case .middle: "Tiers central"
            case .attacking: "Tiers offensif"
            }
        },
        channel: { channel in
            switch channel {
            case .left: "Gauche"
            case .centre: "Centre"
            case .right: "Droite"
            }
        },
        zoneSentence: { percent, third, side, distance in
            let zone = switch third {
            case .defensive: "le tiers défensif"
            case .middle: "le tiers central"
            case .attacking: "le tiers offensif"
            }
            let lean = switch side {
            case .left: "plutôt à gauche"
            case .right: "plutôt à droite"
            case .even: "de façon équilibrée sur la largeur"
            }
            return distance
                ? "Tu as parcouru \(percent) % de ta distance dans \(zone), \(lean)."
                : "Tu as passé \(percent) % de ton temps dans \(zone), \(lean)."
        },
        zonesEstimated: "Le terrain est estimé à partir de ta trace : les zones sont approximatives.",
        zonesOutside: { "\($0) min hors du terrain non comptées." },

        ladderTitle: { kind in
            switch kind {
            case .sessions: "Séances"
            case .matches: "Matchs"
            case .distance: "Distance"
            case .activeWeeks: "Semaines actives"
            case .seasons: "Saisons"
            case .pitches: "Terrains"
            case .checkIns: "Check-ins"
            case .warmUps: "FIFA 11+"
            case .ratedSessions: "Séances notées"
            case .matchNotes: "Journal de match"
            case .hrvMornings: "VFC du matin"
            case .challenges: "Défis du mois"
            case .goodNights: "Sommeil 7 h+"
            case .mobility: "Mobilité"
            case .recoveryAfterMatches: "Récup après match"
            case .guidedWeeks: "Séances guidées"
            case .fitnessTests: "Tests physiques"
            case .friends: "Amis"
            }
        },
        ladderRule: { kind in
            switch kind {
            case .sessions: "Chaque entraînement et match enregistré compte."
            case .matches: "Chaque match enregistré compte."
            case .distance: "La distance de toutes tes séances enregistrées, additionnée pour toujours."
            case .activeWeeks: "Chaque semaine avec au moins une séance enregistrée. Une semaine manquée n’enlève rien."
            case .seasons: "Chaque saison (juillet à juin) avec des séances dans 8 semaines différentes."
            case .pitches: "Chaque terrain enregistré où tu as une séance."
            case .checkIns: "Chaque matin avec un check-in."
            case .warmUps: "Chaque jour avec l’échauffement FIFA 11+."
            case .ratedSessions: "Chaque séance dont tu as noté l’effort."
            case .matchNotes: "Chaque match avec une entrée dans le journal."
            case .hrvMornings: "Chaque mesure de VFC du matin."
            case .challenges: "Chaque défi du mois réussi."
            case .goodNights: "Chaque nuit de 7 heures ou plus."
            case .mobility: "Chaque jour avec de la mobilité."
            case .recoveryAfterMatches: "Chaque match suivi dans les 2 jours de quelque chose de léger : mobilité, footing tranquille, natation ou vélo."
            case .guidedWeeks: "Chaque semaine avec une séance guidée terminée ou une série de mobilité ou de yoga de plus de 10 minutes. Une par semaine suffit."
            case .fitnessTests: "Chaque test physique ou vidéo au moins 3 semaines après le précédent. Ce sont les tests qui comptent, pas les résultats."
            case .friends: "Chaque ami que tu suis ou qui te suit."
            }
        },
        ladderGroup: { group in
            switch group {
            case .football: "Football"
            case .habits: "Habitudes"
            case .recovery: "Récupération"
            case .extras: "En plus"
            case .community: "Communauté"
            }
        },
        tier: { level in
            switch level {
            case ...1: "Bronze"
            case 2: "Argent"
            case 3: "Or"
            case 4: "Platine"
            default: "Niveau \(level)"
            }
        },
        amount: quantity,
        nextTier: { "Ensuite : \($0)" },
        newLevel: "Nouveau niveau",
        levelsHeading: "Niveaux",
        levelsNote: "Les niveaux ne s’arrêtent jamais et ne repartent jamais à zéro : chaque séance, matin et nuit compte.",

        challengeTitle: { kind in
            switch kind {
            case .checkIns: "Check-ins du matin"
            case .hrvMornings: "VFC du matin"
            case .goodNights: "Nuits de 7 heures"
            case .mobility: "Mobilité"
            case .recoveryAfterMatches: "Récup après les matchs"
            case .restWeeks: "Un jour de repos par semaine"
            case .warmUpWeeks: "FIFA 11+ deux fois par semaine"
            case .ratedSessions: "Note tes séances"
            case .matchNotes: "Journal de match"
            }
        },
        challengeRule: { kind, n in
            switch kind {
            case .checkIns: "Fais ton check-in \(quantity(n, .mornings)) ce mois-ci."
            case .hrvMornings: "Mesure ta VFC du matin \(quantity(n, .mornings)) ce mois-ci."
            case .goodNights: "Dors 7 heures ou plus pendant \(quantity(n, .nights)) ce mois-ci."
            case .mobility: "Fais de la mobilité \(quantity(n, .days)) ce mois-ci."
            case .recoveryAfterMatches: "Après \(quantity(n, .matches)), fais quelque chose de léger dans les 2 jours : mobilité, footing tranquille, natation ou vélo."
            case .restWeeks: "Garde au moins un jour sans entraînement pendant \(quantity(n, .weeks)) du mois. La mobilité, ça va."
            case .warmUpWeeks: "Fais l’échauffement FIFA 11+ deux fois par semaine pendant \(quantity(n, .weeks)) du mois."
            case .ratedSessions: "Note l’effort de \(quantity(n, .sessions))."
            case .matchNotes: "Remplis le journal de match après \(quantity(n, .matches))."
            }
        },
        challengesHeading: "Défis du mois",
        daysLeft: { "Encore \(quantity($0, .days))" },
        pausedNote: { "Ajusté : \(quantity($0, .days)) malade, avec une douleur ou en pause." },
        challengeComplete: "Défi réussi",
        challengeDone: "Réussi",
        monthResult: { done, total in "\(done) sur \(total) réussis" },
        pastMonths: "Mois précédents",
        noPastMonths: "Les mois terminés apparaîtront ici.",

        earnedTotal: { "Obtenus : \($0)" },
        principle: "Succès, niveaux sans fin et défis du mois récompensent l’essentiel : être là, le sommeil, les check-ins, l’échauffement et la récupération. Aucun ne te demande de t’entraîner plus dur.",
        streakPauseNote: "Les jours où tu es malade, notes une douleur ou es en pause ne cassent jamais une série : ils sont sautés."
    )
}
