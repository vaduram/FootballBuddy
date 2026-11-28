import Foundation

private func unit(_ n: Int, _ unit: AchievementUnit) -> String {
    let plural = n > 1
    switch unit {
    case .days: return plural ? "jours" : "jour"
    case .weeks: return plural ? "semaines" : "semaine"
    case .nights: return plural ? "nuits" : "nuit"
    case .sessions: return plural ? "séances" : "séance"
    case .kilometres: return "km"
    }
}

extension MotivationStrings {
    static let fr = MotivationStrings(
        title: { kind in
            switch kind {
            case .checkIn7: "Semaine de check-ins"
            case .checkIn30: "Mois de check-ins"
            case .warmUp4: "Habitude FIFA 11+"
            case .activeWeeks4: "Chaque semaine"
            case .activeWeeks12: "Rythme de saison"
            case .sleep7: "Semaine de sommeil"
            case .firstMatch: "Premier match"
            case .sessions10: "10 séances"
            case .sessions50: "50 séances"
            case .sessions100: "100 séances"
            case .distance100: "100 km"
            case .distance500: "500 km"
            case .firstPitch: "Terrain à domicile"
            case .firstHRV: "Première VFC du matin"
            case .topSpeed: "Record de vitesse"
            case .longestSprint: "Record de sprint"
            }
        },
        rule: { kind in
            switch kind {
            case .checkIn7: "Faites votre check-in 7 jours de suite."
            case .checkIn30: "Faites votre check-in 30 jours de suite."
            case .warmUp4: "Faites l’échauffement FIFA 11+ deux fois par semaine, 4 semaines de suite."
            case .activeWeeks4: "Enregistrez au moins une séance chaque semaine, 4 semaines de suite."
            case .activeWeeks12: "Enregistrez au moins une séance chaque semaine, 12 semaines de suite."
            case .sleep7: "Dormez 7 heures ou plus, 7 nuits de suite."
            case .firstMatch: "Enregistrez votre premier match."
            case .sessions10: "Enregistrez 10 séances."
            case .sessions50: "Enregistrez 50 séances."
            case .sessions100: "Enregistrez 100 séances."
            case .distance100: "Parcourez 100 km dans vos séances enregistrées."
            case .distance500: "Parcourez 500 km dans vos séances enregistrées."
            case .firstPitch: "Laissez l’app trouver votre premier terrain, ou marquez-le vous-même."
            case .firstHRV: "Mesurez votre VFC du matin pour la première fois."
            case .topSpeed: "Battez votre vitesse maximale d’environ 1 km/h, dès que vous avez 5 séances."
            case .longestSprint: "Battez votre plus long sprint de 5 m, dès que vous avez 5 séances."
            }
        },
        category: { category in
            switch category {
            case .streak: "Séries"
            case .milestone: "Étapes"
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
                ? "Vous avez parcouru \(percent) % de votre distance dans \(zone), \(lean)."
                : "Vous avez passé \(percent) % de votre temps dans \(zone), \(lean)."
        },
        zonesEstimated: "Le terrain est estimé à partir de votre trace : les zones sont approximatives.",
        zonesOutside: { "\($0) min hors du terrain non comptées." }
    )
}
