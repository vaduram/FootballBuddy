import Foundation

extension FitnessStrings {
    static let fr = FitnessStrings(
        title: "Test physique",
        submaxName: "Course sous-maximale",
        submaxSubtitle: "3 × 3 min à 10, 11, 12 km/h",
        iftName: "30-15 IFT",
        iftSubtitle: "Test navette maximal avec bips",

        submaxSteps: [
            "Échauffe-toi d'abord 10 minutes.",
            "Cours sur un parcours plat et dégagé : piste ou tours de terrain.",
            "La montre tapote quand accélérer ou ralentir.",
            "Reste immobile pendant les pauses d'une minute et une minute à la fin.",
        ],
        iftSteps: [
            "Trace trois lignes : 0, 20 et 40 m.",
            "Cours pour atteindre la ligne suivante à chaque bip ; fais demi-tour aux extrémités.",
            "Après 30 s, marche jusqu'à la ligne la plus proche et attends le bip de départ.",
            "Si tu manques la ligne trois fois de suite, arrête et saisis le dernier palier terminé.",
        ],
        iftSafety: "Ce test est maximal. Fais-le seulement en bonne santé, après repos et échauffement.",
        start: "Démarrer",
        stop: "Arrêter le test",
        done: "Terminé",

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

        heartRateAt: { "FC à \($0)" },
        offPace: { "Couru à \($0) – hors rythme, non compté" },
        noHeartRate: "Pas de FC",
        recoveryDrop: { "La FC a baissé de \($0) bpm dans la minute suivante" },
        partial: "Tous les paliers n'ont pas été courus ; seuls ceux terminés comptent.",
        vift: { "VIFT \($0)" },
        viftNote: "La VIFT est la vitesse de ton dernier palier terminé. Les entraîneurs s'en servent pour fixer les vitesses des courses fractionnées.",
        sentToPhone: "Enregistré. Il ira sur ton iPhone dès qu'il sera à proximité.",

        trendLine: { speed, before, after, period in "FC à \(speed) : \(before) → \(after) bpm en \(period)." },
        trendFitter: "Plus basse à la même vitesse : tu es en meilleure forme.",
        trendWithin: "Dans la variation normale d'un jour à l'autre (±3,5 %).",
        trendLessFit: "Plus haute à la même vitesse : fatigue, maladie, chaleur ou moins d'entraînement peuvent l'expliquer.",
        trendConditions: "Les conditions différaient (température ou heure), lis le changement avec prudence.",
        trendNeedsMore: "Refais le test dans 2 à 4 semaines pour voir une tendance.",
        period: { $0 < 14 ? "\($0) \($0 == 1 ? "jour" : "jours")" : "\($0 / 7) semaines" },

        morning: "Matin",
        afternoon: "Après-midi",
        evening: "Soir",
        temperature: "Température",
        notNoted: "Non noté",
        conditionsHint: "Compare ce qui est comparable : même moment de la journée, température proche, après du repos et pas juste après un match.",
        explanation: "Ta fréquence cardiaque à vitesse fixe baisse quand ta forme aérobie progresse. Les écarts de moins de 3,5 % environ sont une variation normale.",
        sources: "Protocole : Shushan et al. 2022 (Sports Med), Buchheit 2014 (Front Physiol) ; 30-15 IFT : Buchheit 2008 (J Strength Cond Res).",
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
            "Ta moyenne sur \(matches) match\(matches == 1 ? "" : "s") : \(yours) m/min. Des \(position) amateurs dans une étude : \(low)–\(high) m/min."
        },
        benchmarkSource: { citation, sample in
            "Pour situer seulement, pas une note : \(citation) ; \(sample). La montre mesure avec un GPS à 1 Hz, les valeurs peuvent donc différer."
        }
    )
}
