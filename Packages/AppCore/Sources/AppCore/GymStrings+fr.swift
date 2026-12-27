import Foundation

/// French uses the singular for 0 and 1.
private func jours(_ n: Int) -> String { "\(n) \(n <= 1 ? "jour" : "jours")" }
private func french(_ n: Int, _ one: String, _ other: String) -> String { n <= 1 ? one : other }

extension GymStrings {
    static let fr = GymStrings(
        title: "Séances de muscu",
        intro: "Compose une séance par partie du corps. Les charges suivent ton ressenti à chaque série.",
        buildSet: "Composer une séance",
        historyTitle: "Historique muscu",
        noHistory: "Aucune séance de muscu notée pour l’instant.",

        partTitle: "Partie du corps",
        part: { part in
            switch part {
            case .legs: "Jambes"
            case .core: "Gainage"
            case .chest: "Pectoraux"
            case .back: "Dos"
            case .shoulders: "Épaules"
            case .arms: "Bras"
            case .fullBody: "Corps entier"
            }
        },
        variantTitle: "Type",
        variant: { variant in
            switch variant {
            case .strength: "Force"
            case .power: "Puissance"
            case .isometric: "Isométrie"
            case .hypertrophy: "Volume"
            }
        },
        variantDetail: { variant in
            switch variant {
            case .strength: "Lourd, peu de répétitions : descente contrôlée, montée rapide."
            case .power: "Le plus vite possible, charge légère ou nulle, jamais jusqu’à l’épuisement."
            case .isometric: "Sans mouvement : poussées maximales courtes ou maintiens."
            case .hypertrophy: "Charge moyenne, 8–12 répétitions, pauses plus courtes."
            }
        },
        mechanicsTitle: "Exercices",
        mechanics: { choice in
            switch choice {
            case .mix: "Les deux"
            case .compound: "Polyarticulaires"
            case .isolation: "Isolation"
            }
        },
        placeTitle: "Où",
        place: { place in
            switch place {
            case .gym: "Salle de sport"
            case .homeDumbbells: "À la maison avec haltères"
            case .noEquipment: "Sans matériel"
            }
        },
        homeNote: "À la maison, une chaise, une marche et un canapé pour bloquer tes pieds suffisent.",
        partsHint: "Choisis-en une ou plusieurs.",
        timeTitle: "Combien de temps as-tu ?",
        noTimeLimit: "Sans limite",
        minutesChoice: { "\($0) min" },
        combinedNote: { "En \($0) min : des exercices polyarticulaires qui couvrent toutes les parties choisies." },
        separateNote: "Chaque partie a ses propres exercices.",
        alsoWorks: { "Sollicite aussi : \($0)" },
        exercisesTitle: "Ta séance",
        setClass: { kind in
            switch kind {
            case .heavyLegs: "Dur pour les jambes"
            case .plyometrics: "Sauts : dur pour les jambes"
            case .isometricLegs: "Isométrie des jambes"
            case .lightLegs: "Travail léger des jambes"
            case .upperBody: "Haut du corps"
            case .core: "Gainage"
            }
        },
        window: { "Au moins \(jours($0)) avant un match et \(jours($1)) après." },
        nothingFits: "Rien dans le catalogue ne correspond à cette combinaison ici. Essaie un autre type ou un autre lieu.",
        start: "Commencer",
        swap: "Remplacer",
        remove: "Retirer",
        minutes: { "Environ \($0) min" },
        contacts: { "\($0) \(french($0, "contact au sol", "contacts au sol"))" },
        limitedBy: { "\($0) : \($1)" },
        safety: "Squat et développé couché seulement avec barres de sécurité ou un partenaire. Jamais jusqu’à l’échec au squat, au soulevé de terre, au développé couché ni au développé militaire.",

        setsReps: { "\($0) × \($1)" },
        setsSeconds: { "\($0) × \($1) s" },
        setsMeters: { "\($0) × \($1) m" },
        kg: { "\($0) kg" },
        bodyweight: "Poids du corps",
        rest: { "Pause \(gymRestTime($0))" },
        tempo: { tempo in
            switch tempo {
            case .controlled: "Descends en 2 s environ, remonte vite"
            case .slowLowering: "Descends en 3 s"
            case .explosive: "Le plus vite possible"
            case .jump: "Le plus haut ou le plus loin possible, réception souple"
            case .maxPush: "Pousse le plus fort et le plus vite possible, comme pour plier la barre"
            case .hold: "Dur, mais en bonne position"
            case .steady: "Bien droit, allure régulière"
            }
        },
        perHand: "La charge des haltères est par main.",

        swapTitle: { "À la place de \($0)" },
        samePattern: "Même mouvement, autre exécution",
        samePart: "Même partie du corps, autre mouvement",
        notAgain: "Ne plus proposer cet exercice",
        dislikedTitle: "Plus proposés",
        offerAgain: "Proposer à nouveau",
        difficulty: { "Difficulté \($0) sur 3" },
        tool: { tool in
            switch tool {
            case .barbell: "Barre"
            case .trapBar: "Trap bar"
            case .dumbbell: "Haltères"
            case .kettlebell: "Kettlebell"
            case .machine: "Machine"
            case .cable: "Poulie"
            case .band: "Élastique"
            case .medicineBall: "Médecine-ball"
            case .bodyweight: "Poids du corps"
            }
        },
        noSwap: "Aucun autre exercice ne convient ici.",

        setOf: { "Série \($0) sur \($1)" },
        suggested: "Proposition",
        weight: "Charge",
        reps: "Répétitions",
        seconds: "Secondes",
        howWasIt: "Comment était la série ?",
        rating: { rating in
            switch rating {
            case .easy: "Facile"
            case .right: "Bien"
            case .hard: "Dur"
            }
        },
        ratingHint: { rating in
            switch rating {
            case .easy: "Il en restait beaucoup"
            case .right: "Il en restait deux ou trois"
            case .hard: "À la limite, ou répétitions manquées"
            }
        },
        afterEasy: { "\($0) kg : la dernière série était facile." },
        afterHard: { "\($0) kg : la dernière série était dure." },
        afterRight: "Même charge : la dernière série était bien dosée.",
        calibration: "Première fois : commence léger et note chaque série. Tu peux changer la charge quand tu veux.",
        fromEstimate: { "D’après la dernière fois (maximum estimé : environ \($0) kg)." },
        topOfRange: "La dernière fois, toutes les séries en haut de la fourchette : un cran au-dessus.",
        eased: "C’était dur la dernière fois : un peu plus léger.",
        restart: "Deux semaines ou plus sans cet exercice : 10 % plus léger.",
        bigJump: "Gros saut de charge. Si c’est un squat ou un soulevé de terre, les barres de sécurité sont en place ?",
        logSet: "Noter la série",
        undoSet: "Annuler la dernière série",
        finish: "Terminer",
        exerciseDone: "Toutes les séries faites",
        exerciseOf: { "Exercice \($0) sur \($1)" },
        nextUp: "Ensuite",
        continueSet: "Continuer",
        restOver: "Pause terminée",
        techniqueQuestion: "Tu veux voir la bonne technique ?",
        lastTime: { "La dernière fois : \($0)" },
        discard: "Abandonner la séance",
        discardQuestion: "Abandonner cette séance ? Les séries que tu as notées ne seront pas enregistrées.",
        discardConfirm: "Abandonner",

        summaryTitle: "Séance terminée",
        setsWord: { french($0, "série", "séries") },
        effortWord: "effort",
        coloursNote: "Vert : juste bien, orange : dur, pâle : facile.",
        estimate: { "Maximum estimé \($0)–\($1) kg : une estimation d’après tes séries, pas un maximum testé." },
        nextTime: { "La prochaine fois : \($0) kg" },
        nextTimeReps: { "La prochaine fois : \($0) \(french($0, "répétition", "répétitions"))" },
        nextTimeSeconds: { "La prochaine fois : \($0) s" },
        lastSets: "Dernières séries",
        workingWeight: "Charge de travail",
        lighter: "Plus léger",
        heavier: "Plus lourd",
        estimateTrend: "Maximum estimé (fourchette)",
        sessionsCount: { "\($0) \(french($0, "séance", "séances"))" }
    )
}
