import Foundation

extension FitnessStrings {
    static let fr = FitnessStrings(
        title: "Test physique",
        submaxName: "Course sous-maximale",
        submaxSubtitle: "3 × 3 min à 10, 11, 12 km/h",
        iftName: "30-15 IFT",
        iftSubtitle: "Test navette maximal avec bips",

        submaxSteps: [
            "Échauffe-toi de la même façon 10 minutes avant chaque test et pars quand tu as repris ton souffle : ta FC est le résultat.",
            "Cours sur un parcours plat et dégagé : piste ou tours de terrain.",
            "La montre tapote quand accélérer ou ralentir.",
            "Reste immobile pendant les pauses d'une minute et une minute à la fin.",
        ],
        iftSteps: [
            "Trace trois lignes : 0, 20 et 40 m.",
            "Cours pour atteindre la ligne suivante à chaque bip ; fais demi-tour aux extrémités.",
            "Après 30 s, marche jusqu'à la ligne la plus proche et attends le bip de départ.",
            "Quand tu ne tiens plus le rythme, arrête de courir : la montre termine le test et te demande de confirmer le palier.",
        ],
        iftSafety: "Ce test est maximal. Fais-le seulement en bonne santé, après repos et échauffement.",
        start: "Démarrer",
        stop: "Arrêter le test",
        done: "Terminé",
        endQuestion: "Arrêter le test ?",
        endAndSave: "Arrêter et enregistrer",
        discard: "Supprimer",

        stageOf: { "Palier \($0) sur \($1)" },
        target: { "Objectif \($0)" },
        paceSlow: "Plus vite",
        paceFast: "Plus lent",
        paceOK: "Bon rythme",
        paceNoGPS: "En attente du GPS",
        measuring: "Mesure de la fréquence cardiaque",
        restStill: "Pause – reste immobile",
        next: { "Ensuite : \($0)" },
        recoveryStill: "Reste immobile – mesure de la récupération",

        iftStage: { "Palier \($0) · \($1)" },
        iftRun: "Cours",
        iftWalk: "Marche jusqu'à la ligne",
        iftEnterStage: "Dernier palier terminé",

        courseTitle: "Parcours : 40 m",
        coursePenaltyArea: "Utilise la grande ligne de la surface de réparation : 40,32 m d'un coin à l'autre. Place le plot du milieu au niveau du point de penalty.",
        courseTape: "Pas de terrain à 11 ? Mesure 40 m avec un décamètre.",
        courseZones: "Marque une zone de 3 m devant chaque ligne : sois dedans à chaque bip.",
        autoEndRule: "La montre arrête le test quand tu cesses de courir. Manquer la zone de 3 m trois bips de suite l'arrête aussi, mais le GPS se trompe de quelques mètres, autant que la zone : c'est donc à toi ou à un partenaire d'en juger.",
        courseCheck: "Vérifier les plots par GPS",
        courseAtFirst: "Reste quelques secondes au premier plot, puis touche.",
        courseAtFar: "Marche jusqu'au plot éloigné, attends un instant, puis touche.",
        courseHere: "Je suis au plot",
        courseMeasured: { "GPS : environ \($0) m ± \($1) m" },
        courseOK: "Ça semble correct. Le GPS ne mesure pas 40 m exactement : la ligne ou le décamètre fait foi.",
        courseTooShort: "Bien plus court que 40 m. Vérifie les plots.",
        courseTooLong: "Bien plus long que 40 m. Vérifie les plots.",
        courseWeakGPS: "Le GPS est trop imprécis ici pour vérifier le parcours.",
        autoEndQuestion: { "Test terminé au palier \($0) (\($1)) ?" },
        autoEndReason: "Tu as cessé de courir.",
        save: "Enregistrer",
        change: "Modifier",
        stillRunning: "Je cours encore",
        doubleTapHint: "Apple Watch Series 9, Ultra 2 et plus récentes : touche deux fois avec les doigts pour enregistrer.",
        sourceStrap: "Fréquence cardiaque de la ceinture",
        sourceWatch: "Fréquence cardiaque du capteur de la montre",
        trendSources: "Les tests faits avec l'autre capteur de FC sont écartés : ceinture cardio et capteur de la montre ne sont jamais comparés.",

        heartRateAt: { "FC à \($0)" },
        offPace: { "Couru à \($0) – hors rythme, non compté" },
        noHeartRate: "Pas de FC",
        recoveryDrop: { "La FC a baissé de \($0) bpm dans la minute suivante" },
        recoveryInfo: "La récupération est donnée à titre indicatif : elle varie trop d'un jour à l'autre pour juger un test isolé.",
        partial: "Tous les paliers n'ont pas été courus ; seuls ceux terminés comptent.",
        vift: { "VIFT \($0)" },
        viftNote: "La VIFT est la vitesse de ton dernier palier terminé. Les entraîneurs s'en servent pour fixer les vitesses des courses fractionnées.",
        sentToPhone: "Enregistré. Il ira sur ton iPhone dès qu'il sera à proximité.",
        correctedAt: { "À \($0), corrigée de l'allure" },
        lessPreciseShort: "Un seul palier a compté, cette valeur est donc moins précise.",

        trendLine: { speed, before, after, period in "FC à \(speed) : \(before) → \(after) bpm en \(period)." },
        trendFitter: { "\($0) plus basse à la même vitesse : tu es plus en forme." },
        trendProbablyFitter: { "\($0) plus basse : probablement plus en forme, mais proche de la variation normale du test. Le prochain test le dira." },
        trendWithin: { "Un écart de \($0) reste dans la variation normale d'un jour à l'autre : pas de changement net." },
        trendProbablyLessFit: { "\($0) plus haute : peut-être moins en forme, mais proche de la variation normale du test. La chaleur, la fatigue ou une nuit courte font aussi cela." },
        trendLessFit: { "\($0) plus haute à la même vitesse. Cela ne veut pas toujours dire moins de forme : fatigue, maladie, chaleur ou moins d'entraînement peuvent l'augmenter." },
        trendBasisStrap: { "Base : \($0) \($0 <= 1 ? "test" : "tests") avec la ceinture cardio." },
        trendBasisWatch: { "Base : \($0) \($0 <= 1 ? "test" : "tests") avec le capteur de la montre." },
        trendLessPrecise: "Un test n'avait qu'un palier utilisable, sa valeur est donc moins précise.",
        trendConditions: "Les conditions différaient (température, humidité ou heure), lis le changement avec prudence.",
        trendNeedsMore: "Refais le test dans 3 à 6 semaines, à la même heure, pour voir une tendance.",
        period: { $0 < 14 ? "\($0) \(frenchPlural($0, "jour", "jours"))" : "\($0 / 7) semaines" },

        capacityTitle: "Capacité de course (30-15 IFT)",
        viftFaster: { stages, speed, period in "\(stages) \(stages <= 1 ? "palier" : "paliers") de plus qu'au test précédent, il y a \(period) : \(speed) plus vite." },
        viftSlower: { stages, speed, period in "\(stages) \(stages <= 1 ? "palier" : "paliers") de moins qu'au test précédent, il y a \(period) : \(speed) moins vite." },
        viftSame: { "Le même palier qu'au test précédent, il y a \($0)." },
        viftNeedsMore: "Refais le 30-15 IFT dans quelques semaines pour voir l'évolution de ta capacité.",
        viftEmpty: "Pas encore de 30-15 IFT. Il mesure ta capacité de course : sur la montre, Test physique → 30-15 IFT.",
        viftChangeNote: "Un palier (0,5 km/h) est l'erreur habituelle du test. Un changement de 1 à 1,5 km/h (2 à 3 paliers) compte comme réel pour un seul joueur. Ces seuils viennent de joueurs pros et semi-pros ; aucune étude ne les donne pour les amateurs.",
        viftWithinError: "Dans l'erreur habituelle du test : pas encore un vrai changement.",
        viftLikelyChange: "Probablement un vrai changement (1 km/h, 2 paliers).",
        viftClearChange: "Un changement net (1,5 km/h, 3 paliers ou plus).",
        viftFamiliarisation: "Ton premier test était un test de découverte et ne juge rien : ce changement n'est donc pas évalué.",
        viftFirstTest: "C'est ton premier test, un test de découverte : il ne juge rien. Refais-le dans quelques semaines.",

        steadyTitle: "FC à vitesse de course",
        steadyExplain: "À partir de courses régulières d'au moins 3 minutes entre 7 et 13 km/h dans tes séances, comme un footing d'échauffement : la FC de la dernière minute de chaque course, ramenée à une même vitesse. Plus basse signifie en général plus en forme.",
        steadyNeedsMore: "Pas encore assez de course régulière : la tendance demande 3 courses régulières dans chacune des deux dernières périodes de 4 semaines. Un footing régulier d'au moins 3 minutes à l'échauffement aide.",
        steadyTrend: { speed, recent, earlier, runs in "Sur tes courses régulières à \(speed), ta FC moyenne était de \(recent) bpm ces 4 dernières semaines, contre \(earlier) bpm les 4 semaines d'avant (\(runs) \(runs <= 1 ? "course" : "courses"))." },
        steadyLower: "La baisse dépasse ta variation habituelle : ta forme aérobie s'est probablement améliorée.",
        steadyHigher: "La hausse dépasse ta variation habituelle. Chaleur, fatigue, maladie ou moins d'entraînement peuvent en être la cause.",
        steadySame: { "Le changement reste dans ta variation habituelle (±\($0) bpm) : pas de changement net." },
        steadyWatchSensor: "Mesuré avec le capteur de la montre. Les courses avec ceinture cardio forment leur propre ligne ; les deux ne sont jamais mélangées.",

        morning: "Matin",
        afternoon: "Après-midi",
        evening: "Soir",
        temperature: "Température",
        notNoted: "Non noté",
        conditionsHint: "Compare ce qui est comparable : même moment de la journée, température proche, après du repos et pas juste après un match.",
        explanation: "Ta fréquence cardiaque à vitesse fixe baisse quand ta forme aérobie progresse. Chaque test est corrigé de l'allure réellement courue et lu à 11 km/h. Un test varie d'environ 3 % : un changement compte à partir de 4,5 % ; entre 3 et 4,5 %, il est probable.",
        sources: "Protocole : Shushan et al. 2022 (Sports Med), Buchheit 2014 (Front Physiol) ; seuils de changement : Altmann et al. 2021 (Int J Sports Physiol Perform) ; 30-15 IFT : Buchheit 2008 (J Strength Cond Res).",
        empty: "Aucun test physique pour l'instant. Lance-le sur ta montre : Test physique → Course sous-maximale.",
        latest: "Dernier test",
        history: "Tous les tests",

        benchmarkTitle: "Selon la littérature",
        positionPlural: { position in
            switch position {
            case .goalkeeper: "gardiens"
            case .defender: "défenseurs"
            case .midfielder: "milieux"
            case .forward: "attaquants"
            }
        },
        benchmarkMatchLine: { yours, position, low, high in
            "Tu as couru \(yours) m/min. Des \(position) amateurs dans une étude : \(low)–\(high) m/min."
        },
        benchmarkSeasonLine: { yours, matches, position, low, high in
            "Ta moyenne sur \(matches) match\(frenchPlural(matches, "", "s")) : \(yours) m/min. Des \(position) amateurs dans une étude : \(low)–\(high) m/min."
        },
        benchmarkSource: { citation, sample in
            "Pour situer seulement, pas une note : \(citation) ; \(sample). La montre mesure avec un GPS à 1 Hz, les valeurs peuvent donc différer."
        }
    )
}
