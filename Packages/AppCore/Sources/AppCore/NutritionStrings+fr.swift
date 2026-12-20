import Foundation

private func listFR(_ items: [String], _ word: String) -> String {
    guard items.count > 1, let last = items.last else { return items.first ?? "" }
    return items.dropLast().joined(separator: ", ") + " \(word) " + last
}

extension NutritionStrings {
    static let fr = NutritionStrings(
        titleAfterTraining: "Après l'entraînement",
        titleAfterMatch: "Après le match",
        nextInHours: { "Prochaine séance dans environ \($0) \(frenchPlural($0, "heure", "heures"))" },
        nextTomorrowMorning: "Prochaine séance demain matin",
        nextTomorrow: "Prochaine séance demain",
        nextInDays: { "Prochaine séance dans \($0) \(frenchPlural($0, "jour", "jours"))" },
        carbsLabel: "Glucides",
        proteinLabel: "Protéines",
        mealLabel: "Dans les 2 heures",
        breakfastLabel: "Demain matin",
        examplesLabel: "Par exemple",
        fluidLabel: "Hydratation",
        saltLabel: "Sel",
        alcoholLabel: "Alcool",
        sleepLabel: "Sommeil",
        hourlyUntilNext: { "Environ \($0)–\($1) g toutes les heures jusqu'à ta prochaine séance, en petites collations." },
        hourlyForHours: { "Environ \($0)–\($1) g toutes les heures pendant les \($2) prochaines heures, en petites collations ; ensuite, tes repas habituels." },
        hourlyAlternative: { "Trop à manger ? \($0) g de glucides avec \($1)–\($2) g de protéines par heure, ça marche aussi." },
        hourlySnacks: "Une petite collation riche en glucides toutes les heures jusqu'à ta prochaine séance : une banane, du pain ou un verre de lait.",
        meal: { "Un repas avec environ \($0) g de glucides et \($1)–\($2) g de protéines." },
        mealPlate: { "Un repas avec des protéines, et des féculents (riz, pâtes, pommes de terre ou pain) sur \($0)." },
        usualMeals: { "Pas d'urgence avant ta prochaine séance : tes repas habituels rechargent tes réserves. Des féculents (riz, pâtes, pommes de terre ou pain) sur \($0) à chaque repas." },
        plate: { share in
            switch share {
            case .quarter: "environ un quart de l'assiette"
            case .third: "environ un tiers de l'assiette"
            case .half: "environ la moitié de l'assiette"
            }
        },
        dailyGrams: { days, low, high in
            switch days {
            case .today: "Aujourd'hui, environ \(low)–\(high) g au total."
            case .tomorrow: "Demain, environ \(low)–\(high) g au total."
            case .todayAndTomorrow: "Aujourd'hui et demain, environ \(low)–\(high) g par jour."
            }
        },
        firstMeal: { "Commence dans les 2 heures par un repas d'environ \($0) g." },
        dailyPlate: { days, plate in
            switch days {
            case .today: "Aujourd'hui : des féculents (riz, pâtes, pommes de terre ou pain) sur \(plate) à chaque repas."
            case .tomorrow: "Demain : des féculents (riz, pâtes, pommes de terre ou pain) sur \(plate) à chaque repas."
            case .todayAndTomorrow: "Aujourd'hui et demain : des féculents (riz, pâtes, pommes de terre ou pain) sur \(plate) à chaque repas."
            }
        },
        proteinGrams: { "\($0)–\($1) g par repas, 3–4 repas par jour, environ \($2)–\($3) g au total. L'un des repas peu avant le coucher." },
        proteinPlain: { "\($0)–\($1) g par repas, 3–4 repas par jour, l'un d'eux peu avant le coucher. Environ \($2) g, c'est \($3)." },
        proteinEveryMeal: "Un peu de protéines à chaque repas, dont un repas peu avant le coucher : viande, poisson, œufs, yaourt ou lait.",
        breakfast: { "1 à 2 heures avant l'entraînement, un petit-déjeuner léger avec environ \($0) g de glucides." },
        breakfastPlain: "1 à 2 heures avant l'entraînement, un petit-déjeuner léger, par exemple des flocons d'avoine avec du lait et une banane.",
        typicalSweat: { "En \($0) \(frenchPlural($0, "minute", "minutes")), les joueurs transpirent en général \($1)." },
        hotNote: "Par forte chaleur, c'est souvent plus.",
        coolNote: "C'est vrai même par temps frais.",
        drinkWithMeals: "Bois pendant et entre les repas jusqu'à ce que ton urine soit claire ; inutile de boire de grandes quantités par précaution.",
        learnOwnLoss: "Pour savoir combien tu perds, pèse-toi avant et après une séance.",
        learnOwnLossTurnOn: "Pour savoir combien tu perds, pèse-toi avant et après une séance (Réglages → Mesures corporelles).",
        ownLoss: { "D'après tes pesées précédentes, tu as sans doute perdu environ \($0) de liquide pendant cette séance." },
        noRushDrink: "Ta prochaine séance est dans plus d'un jour : tes repas et boissons habituels suffisent.",
        unknownNextDrink: "Aucune prochaine séance n'est encore prévue : tes repas et boissons habituels suffisent.",
        smallLossDrink: "C'est trop peu pour qu'un supplément de boisson soit utile : bois pendant tes repas, comme d'habitude.",
        weighInDrinksNote: "Ce que tu bois pendant la séance ou avant la deuxième pesée fait paraître la perte plus faible.",
        saltNote: "Un repas salé aide ton corps à garder ce que tu bois.",
        alcoholNote: "De grandes quantités d'alcool ralentissent la récupération des muscles et la réhydratation. Si tu bois, mange et bois de l'eau d'abord.",
        caffeineNote: "Plus de café ni de boissons énergisantes aujourd'hui : la caféine si près du coucher peut raccourcir le sommeil.",
        portion: { food, n in
            switch food {
            case .rice: "\(n) g de riz cuit"
            case .pasta: "\(n) g de pâtes cuites"
            case .potatoes: "\(n) g de pommes de terre cuites à l'eau"
            case .bread: "\(n) g de pain"
            case .oats: "\(n) g de flocons d'avoine"
            case .banana: "\(n) \(frenchPlural(n, "banane", "bananes"))"
            case .milk: "\(n) ml de lait"
            case .chicken: "\(n) g de blanc de poulet"
            case .eggs: "\(n) \(frenchPlural(n, "œuf", "œufs"))"
            case .greekYogurt: "\(n) g de yaourt grec"
            }
        },
        and: { listFR($0, "et") },
        or: { listFR($0, "ou") },
        mealTotals: { "\($0) (\($1) g de glucides, \($2) g de protéines)" },
        orExample: { "Ou \($0)" },
        notHungry: { "Pas faim ? \($0)" },
        breakfastExample: { "Petit-déjeuner : \($0)" },
        hourlyExample: { "Chaque heure : \($0)" },
        massCheck: "Ton poids approximatif dans les Réglages est-il toujours à peu près juste ? Il date de plus de 3 mois.",
        footerMass: "D'après les recommandations de l'UEFA (2021) et de l'ACSM (2016), pour ton poids approximatif. Conseil général pour sportifs sans problème de santé, pas un avis médical.",
        footerPlain: "D'après les recommandations de l'UEFA (2021) et de l'ACSM (2016). Conseil général pour sportifs sans problème de santé, pas un avis médical.",
        whyLink: "Pourquoi ces quantités ?",
        whyTitle: "Pourquoi ces quantités",
        whyRulesTitle: "Comment les quantités sont calculées",
        whyRules: [
            "Les recommandations pour sportifs donnent les glucides et les protéines en grammes par kilo de poids. Football Buddy utilise ton poids approximatif arrondi à 5 kg, de ta balance ou des Réglages, et n'affiche que les grammes.",
            "Prochaine séance dans moins de 8 heures : 1–1,2 g de glucides par kg toutes les heures pendant 4 heures au plus, ou 0,8 g/kg avec 0,2–0,4 g/kg de protéines (ACSM 2016 ; ISSN 2017).",
            "De 8 à 24 heures : le repas suivant dans les 2 heures avec environ 1 g/kg de glucides et 0,3–0,4 g/kg de protéines ; avant une séance le matin, un petit-déjeuner avec environ 1 g/kg 1 à 2 heures avant (notre choix dans les 1–4 g/kg de l'ACSM 2016).",
            "Plus d'un jour : tes repas habituels rechargent les réserves ; le total de la journée compte plus que le moment (ACSM 2016).",
            "Glucides par jour : 3–5 g/kg un jour léger (ACSM 2016), 3–6 g/kg avec environ une heure d'entraînement quand tu joues un match par semaine (UEFA 2021 : peut suffire, données de joueurs d'élite), 6–8 g/kg le jour de match, la veille, les jours à deux séances et le lendemain d'au moins 60 minutes jouées seulement si ton prochain match a lieu dans les 72 heures (UEFA 2021 ; les 72 heures sont notre choix). La carte n'affiche le total de la journée que ces jours-là.",
            "Protéines : 0,3–0,4 g/kg par repas, 3–4 repas par jour, le premier dans les 2 heures et un avant le coucher ; 1,2–2,0 g/kg par jour suffisent à la plupart des sportifs (ACSM 2016 ; ISSN 2017 ; UEFA 2021). Sans poids : 20–30 g par repas.",
            "Hydratation : 1,25–1,5 L pour chaque kilo perdu entre deux pesées (ACSM 2016). Sans pesée : les footballeurs transpirent en moyenne 0,94 ± 0,38 L par heure (Barnes 2019), et les joueurs d'une même équipe différaient du simple au 2,5 lors de la même séance (Maughan 2005), d'où une fourchette large. Après 3 séances avec pesée, Football Buddy utilise ta propre perte par heure.",
            "La sueur contient environ 1 g de sodium par litre ; un repas salé aide à garder l'eau (ACSM 2016).",
            "Pas de chiffres d'énergie : les montres estiment la dépense d'énergie avec des erreurs de plus de 20 % (Shcherbina 2017).",
        ],
        whyAlcohol: "Alcool : environ 1–1,5 g par kg (4 à 6 bières de 0,5 L pour 75 kg) a ralenti la récupération musculaire dans de petites études en laboratoire ; environ 0,5 g/kg n'a pas eu d'effet (Barnes 2010, 2011 ; Parr 2014). UEFA 2021 : 2 unités au plus, de temps en temps.",
        whyCaffeine: "Dans un essai, une tasse de café (environ 100 mg de caféine) n’a pas changé le sommeil, même 4 heures avant le coucher. Une forte dose (400 mg) a retardé l’endormissement même 12 heures avant, et les participants ne l’ont pas remarqué (Gardiner 2025, hommes uniquement).",
        whyMinor: [
            "Avant 18 ans, Football Buddy n'affiche aucune quantité par kilo et rien sur l'alcool ou la caféine : à la place, l'assiette et des aliments simples.",
            "Des féculents sur une partie de chaque assiette, plus les jours de match ; des protéines à chaque repas, le premier dans les 2 heures après l'entraînement (Sports Dietitians Australia 2014 ; IOC 2010).",
            "Hydratation : bois pendant les repas jusqu'à ce que ton urine soit claire. Te peser avant et après une séance montre ta propre perte en pourcentage.",
        ],
        whyFoodsTitle: "À quoi ressemblent les grammes",
        foods100Carbs: { "100 g de glucides : \($0)." },
        foods25Protein: { "25 g de protéines : \($0)." },
        whyFoodSource: "Valeurs nutritionnelles : USDA FoodData Central (SR Legacy). Aliments simples uniquement ; ajoute légumes et fruits selon ton envie.",
        whySpecialTitle: "À savoir",
        whySpecial: [
            "Végétarien : les exemples avec lait, yaourt et œufs conviennent. Il faut un peu plus de protéines végétales, et elles fonctionnent le plus efficacement combinées (UEFA 2021) ; si tu exclus des groupes d'aliments entiers, un diététicien du sport peut t'aider (ACSM 2016).",
            "Peu d'appétit après un match : des boissons et de petites portions comme du lait, un yaourt, une banane ou du pain ; le lait réhydrate bien aussi (Shirreffs 2007). En cas d'intolérance au lactose, une autre source de protéines.",
            "Femmes : les mêmes quantités par kilo ; en moyenne un peu moins de sueur et un risque plus élevé de trop boire (ACSM 2016).",
        ],
        disclaimerTitle: "Pas un avis médical",
        disclaimer: "Conseil général pour sportifs sans problème de santé, pas un avis médical ni diététique. Si tu as du diabète, une maladie des reins, de l'hypertension ou une allergie alimentaire, ou si tu reçois un traitement pour un trouble du comportement alimentaire, suis l'avis de ton médecin ou de ton diététicien.",
        sourcesTitle: "Sources",
        hide: "Masquer",
        showAll: "Tout afficher",
        settingsTitle: "Nutrition",
        settingsToggle: "Carte Après l'entraînement",
        settingsFooter: "Hydratation, glucides et protéines après chaque séance, selon le temps jusqu'à la suivante. Rien à compter, aucune note sur ce que tu manges ; visible uniquement par toi.",
        massTitle: "Poids approximatif",
        massNotSet: "Non renseigné",
        massValue: { "environ \($0) kg" },
        massFooter: "Facultatif, par pas de 5 kg, uniquement pour les grammes de la carte. Jamais affiché ailleurs ni partagé. Avec les mesures corporelles activées, ta balance est utilisée à la place. « Supprimer toutes les données » l'efface.",
        massSetOn: { "Renseigné le \($0)." },
        massBackupToggle: "Inclure le poids dans les sauvegardes",
        alcoholToggle: "Remarque sur l'alcool après les matchs",
        vegetarianToggle: "Exemples végétariens",
        vegetarianFooter: "Exemples végétariens : les repas sur la carte laissent la viande de côté. Seuls les exemples changent ; les quantités et les conseils restent les mêmes.",
        minorSettingsNote: "Avant 18 ans, la carte n'affiche aucune quantité par kilo et rien sur l'alcool ou la caféine.",
        ownLossRate: { "Ta perte habituelle : environ \($0) par heure de jeu, d'après tes \($1) dernières pesées." }
    )
}
