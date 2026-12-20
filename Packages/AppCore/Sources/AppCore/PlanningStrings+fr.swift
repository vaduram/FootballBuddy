import Foundation

extension PlanningStrings {
    static let fr = PlanningStrings(
        easeOffMornings: "Ta forme a été sous ta normale \(PlanningNumbers.offLimit) matins ou plus sur les \(PlanningNumbers.offWindow) derniers : une semaine plus légère, pas d’extras durs pendant 3 jours.",
        easeRedTwoMornings: "Plusieurs signes de forme hors norme deux matins de suite : cette semaine, une seule séance de force et de la mobilité, en plus court.",
        easeAddBack: "Deux semaines sous ta charge habituelle et tes signes sont normaux : une séance revient cette semaine.",

        baselineOwn: { "Ta semaine de référence : environ \($0) (effort × minutes), le milieu de tes semaines normales avant la pause (\($1) \(frenchPlural($1, "semaine", "semaines")))." },
        baselineTypical: { "Semaine de référence : environ \($0), une semaine amateur type (deux entraînements et un match). Après trois semaines normales avec l’app, elle devient la tienne." },
        weekGoal: { "Cette semaine : environ \($0)–\($1)." },
        lastWeek: { "La semaine dernière : \($0)." },
        gateMovesOn: { "La semaine dernière, tu as fait \($0) % du plan et ta forme a tenu, donc le plan avance." },
        gateTooLittle: { "La semaine dernière a atteint \($0) % du plan (le plan avance à partir de \(PlanningNumbers.completionPercent) %), donc cette semaine reprend le même niveau." },
        gateRedDays: { "La semaine dernière a compté \($0) \(frenchPlural($0, "matin", "matins")) avec plusieurs signes de forme hors norme, donc cette semaine reprend le même niveau." },
        gateEffort: { "Tes entraînements t’ont paru à \($0) au lieu de ton \($1) sur 10 habituel, donc cette semaine reprend le même niveau." },
        taperWeek: "Dernière semaine : environ \(PlanningNumbers.taperCutLow)–\(PlanningNumbers.taperCutHigh) % de volume en moins à la même intensité, pour démarrer frais.",
        driftStart: { "Rien d’enregistré pendant \($0) \(frenchPlural($0, "jour", "jours")) avant le début : la semaine 1 commence à \(PlanningNumbers.driftPercent) % de ta semaine de référence au lieu de \(PlanningNumbers.weekOnePercent) %." },
        compressed: "Seulement trois semaines avant le premier match : le plan garde la dernière semaine plus légère et compte une semaine de montée en charge de moins.",
        comebackWeekOne: "Semaine 1 : pas de fractionné et rien au-dessus de l’effort 6. Un match complet est possible dès la semaine 2, une fois deux entraînements d’équipe faits.",
        fitnessMarker: { "Fréquence cardiaque à \($0) km/h : \($1) → \($2) bpm depuis le début (plus bas veut souvent dire en meilleure forme)." },
        rechargeWeek: "Une semaine de pause, c’est bien : bouger tranquillement seulement si tu en as envie.",
        keepFitWeek: "Deux séances courtes et intenses par semaine gardent l’essentiel de ta condition en course ; dans les études, deux semaines de repos complet ont coûté une perte de condition mesurable.",
        twoMatchWeek: { "Deux matchs cette semaine (\($0)) : pas de course en plus, les matchs portent la charge. Musculation seulement un jour à au moins trois jours des deux." },
        lowExposureWeek: "Pas de match cette semaine et peu de football intense ces derniers temps : une séance dure (fractionné ou petit jeu) entretient ta vitesse et ta condition.",
        repeatedWeek: "refaite",
        hardSessions: { "dont \($0) \(frenchPlural($0, "séance courte et intense", "séances courtes et intenses"))" },

        reasonTaper: { "Match important dans \($0) \(frenchPlural($0, "jour", "jours"))\($1) : la semaine qui le précède vise environ \(PlanningNumbers.taperPercent) % de ta charge habituelle à intensité égale, donc séances plus courtes et moins d’extras." },
        reasonTeamCeiling: { "Entraînement d’équipe \($0) \(frenchPlural($0, "jour", "jours")) avant le match : vas-y et garde ton propre effort à environ \($1) % de ton entraînement le plus dur de la semaine." },
        reasonSoloActivation: "Seul : 15 à 25 minutes avec 4 à 6 accélérations courtes à l’effort 4–5, ou repos.",
        reasonRedTwoMornings: "Plusieurs signes de forme hors norme deux matins de suite : prends une journée de récupération. Les extras de la semaine se limitent à une séance de force et à la mobilité.",
        reasonOffMornings: { "Ta forme était sous ta normale \($0) matins sur les \(PlanningNumbers.offWindow) derniers : une semaine plus légère, donc pas de jour principal et pas d’extras durs pendant les 3 prochains jours." },
        reasonAddBack: "Deux semaines sous ta charge habituelle et tes signes de forme sont normaux : aujourd’hui, une séance plus dure est de nouveau possible.",

        taperTrimmed: { "Réduit pour le match important : les 7 jours qui le précèdent atteindraient environ \($0) ; l’affûtage vise environ \($1)." },
        budgetOverPlan: { "Plus bas que ce type de journée seul : avec les entraînements d’équipe encore à venir, cette semaine atteindrait environ \($0) face au plan de la semaine d’environ \($1)." },
        teamCeiling: { "Entraînement d’équipe si près du match : jusqu’à environ \($0), soit \($1) % de ton jour d’entraînement principal." },

        extrasTrend: "Pas de musculation ni de fractionné pendant 3 jours : ta forme est sous ta normale.",

        extrasAddBack: "Deux semaines sous ta charge habituelle et tes signes sont normaux : une séance de fractionné ramène de l’intensité.",

        importantMatch: "Match important",
        importantMatchFooter: "Les 7 jours avant un match important visent environ \(PlanningNumbers.taperPercent) % de ta charge habituelle à intensité égale.",

        warmUpModeTraining: { "Entraînement · \($0) min" },
        warmUpModeMatch: { "Avant un match · \($0) min" },
        warmUpModeSplit: { "Avant l’entraînement, scindé · \($0) min" },
        warmUpModeAfter: { "Après l’entraînement · \($0) min" },
        warmUpFooter: "Le FIFA 11+ est l’échauffement de football le mieux étayé par les études chez les joueurs amateurs. Deux fois par semaine avant l’entraînement ; avant un match, seulement les parties de course. Le manuel FIFA 11+ montre chaque exercice.",
        warmUpAfterNote: "Partie 2 après l’entraînement, 10 minutes. Faite après les parties 1 et 3 avant le même entraînement, elle compte comme l’une des deux séances complètes ; seule, elle ne compte pas. Une étude avec des joueurs semi-professionnels a trouvé que la version scindée marchait aussi bien que les trois parties avant l’entraînement.",
        teamDidWarmUp: "L’équipe a fait le 11+ aujourd’hui",
        teamWarmUpCounted: "Échauffement d’équipe compté pour aujourd’hui",
        postTrainingThisWeek: { "Partie 2 après l’entraînement cette semaine : \($0)" },
        levelSuggestion: { "\($0) \(frenchPlural($0, "séance", "séances")) depuis le choix de ce niveau : essaie le niveau \($1) de la partie 2 si tu gardes une bonne technique." },
        lowAdherence: "Moins de deux fois par semaine pendant trois semaines : essaie-le au début de chaque entraînement d’équipe, ou demande à ton entraîneur de le faire avec l’équipe.",
        teamLedNoReminders: { "Pas de rappel (\($0)) : ton équipe fait généralement l’échauffement." },

        warmUpSummary: "Un échauffement de 20 minutes, le mieux étayé par les études parmi les échauffements de football pour amateurs.",
        warmUpHowItWorks: "L’app compte les échauffements complets que tu marques comme faits cette semaine, y compris ceux menés par ton équipe ; l’objectif est de \(FIFA11Plus.sessionsPerWeek). Avant un match, seules les parties 1 et 3 se font, et elles ne comptent pas. Avec le rappel activé, elle te le rappelle les jours d’entraînement jusqu’à l’objectif, mais pas un jour où ton équipe l’a mené \(FIFA11Plus.teamLedMinimum) fois sur les \(FIFA11Plus.teamLedOccasions) dernières. Une partie 2 de \(FIFA11Plus.postTrainingMinutes) minutes après l’entraînement est comptée à part. Après \(FIFA11Plus.sessionsPerLevel) séances à un niveau, l’app propose le niveau suivant de la partie 2.",
        dayAdviceAddendum: "Avant un match que tu marques comme important, les 7 jours qui le précèdent visent environ \(PlanningNumbers.taperPercent) % de ta charge habituelle à intensité égale. À l’entraînement d’équipe deux jours avant un match, garde ton propre effort à environ \(PlanningNumbers.mdMinus2Percent) % de ton jour d’entraînement principal, la veille à environ \(PlanningNumbers.mdMinus1Percent) %. Plusieurs signes hors norme deux matins de suite donnent une journée de récupération ; une forme sous la normale \(PlanningNumbers.offLimit) matins sur les \(PlanningNumbers.offWindow) derniers exclut le jour principal et écarte les extras durs pendant 3 jours. Après \(PlanningNumbers.underLoadDays) jours nettement sous ta charge habituelle avec tous les signes normaux, un jour libre peut redevenir plus dur.",
        metrics: { PlanningStrings.frenchMetrics() }
    )

    static func frenchMetrics() -> [MetricExplanation] {
        let n = PlanningNumbers.self
        return [
            MetricExplanation(
                id: "trainingPlan",
                title: "Plans d’entraînement",
                summary: "Des plans de préparation et de reprise calés sur tes propres semaines avant la pause, qui n’avancent que si la semaine s’est bien passée.",
                what: "Un plan fixe les extras de chaque semaine (force, course, mobilité) et, en préparation et après une pause, un objectif de charge pour la semaine : effort × minutes des entraînements d’équipe, des matchs et des extras réunis. L’objectif est une part de ta semaine de référence, le milieu de tes 3–4 dernières semaines normales avant la pause.",
                why: "Après deux à douze semaines d’arrêt, les joueurs perdent de l’endurance aérobie, de la détente et des sprints répétés, et les programmes d’intersaison ne compensent qu’en partie. Repartir de ton propre niveau est plus sûr qu’un chiffre fixe, et une semaine ratée se refait plutôt que de la forcer.",
                howItWorks: "Préparation : semaine 1 à environ \(n.weekOnePercent) % de ta semaine de référence (\(n.driftPercent) % après dix jours ou plus sans rien enregistrer), puis montée vers \(n.peakPercent) %, chaque semaine au plus 1,3 × la moyenne des semaines précédentes du plan ; la dernière semaine réduit le volume de \(n.taperCutLow) à \(n.taperCutHigh) % et garde l’intensité. Reprise : environ 50–60 %, 70–80 % et 90–100 % de ta semaine de référence. Le plan n’avance que si la semaine dernière a atteint \(n.completionPercent) % du plan (extras ou charge), a eu au plus un matin avec plusieurs signes de forme hors norme, et si tes entraînements ne t’ont pas paru plus durs de plus de \(Format.number(PlanProgress.maximumEffortRise, digits: 1, language: .fr)) point qu’avant la pause ; sinon il refait la semaine. Une trêve hivernale commence par une ou deux semaines de pause, puis deux séances courtes et intenses et une ou deux séances de force par semaine.",
                whatToDo: "Note tes extras et évalue tes séances : le plan ne juge que ce qu’il voit. Une semaine refaite n’est pas un échec, c’est le plan qui s’adapte à ton rythme.",
                limits: "Aucune étude ne fixe de rythme de progression hebdomadaire pour les footballeurs amateurs, et une règle fixe de 10 % n’a pas fait mieux qu’un programme standard dans un essai avec des coureurs débutants. Les parts et les conditions sont des valeurs par défaut de l’app. Après une blessure ou une maladie, suis ton médecin ou ton kiné : ces plans sont pour une pause sans blessure.",
                evidence: "Solide sur le fait qu’un arrêt coûte de la condition et que garder l’intensité la préserve ; faible pour les parts et seuils exacts."
            ),
        ]
    }
}
