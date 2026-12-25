import Foundation

extension GuidedStrings {
    static let fr = GuidedStrings(
        startOnWatch: "Lancer sur la montre",
        startAgainOnWatch: "Relancer sur la montre",
        sentToWatch: "Envoyé à ta montre. Ouvre Football Buddy dessus et touche Commencer.",
        watchAppMissing: "Football Buddy n'est pas sur ton Apple Watch.",
        openingOnWatch: "Ouverture de Football Buddy sur ta montre…",
        openedOnWatch: "Football Buddy est ouvert sur ta montre. Vérifie le plan dessus et touche Commencer.",
        watchNotPaired: "Aucune Apple Watch n'est jumelée avec cet iPhone.",
        watchNotReached: "Ta montre n'a pas ouvert l'app. Réveille-la et garde-la près de l'iPhone : la séance t'attend dans Football Buddy, sous « Séances guidées ».",
        doneAfterWatch: "La montre enregistre la séance quand tu la termines dessus. Touche « Terminé » seulement si tu l'as faite sans la montre.",

        title: "Séances guidées",
        newFromPhone: "Nouveau depuis l'iPhone",
        waitingForPlan: "Réception de la séance depuis l'iPhone…",
        plansOnWatch: "Séances sur la montre",
        updateWatchApp: "Mets à jour Football Buddy sur cette montre pour ouvrir le plan de l'iPhone.",
        emptyList: "Choisis une séance sur l'iPhone et touche « Lancer sur la montre ». Les cinq dernières restent ici, même sans le téléphone.",
        aboutMinutes: { "environ \($0) min" },
        start: "Commencer",
        getReady: "Prépare-toi",

        setOf: { "Série \($0) sur \($1)" },
        repOf: { "Répétition \($0) sur \($1)" },
        roundOf: { "Tour \($0) sur \($1)" },
        sideOf: { "Côté \($0) sur \($1)" },
        rest: "Récupération",
        next: { "Ensuite : \($0)" },
        lastBlock: "Dernier bloc",
        shortExercise: frenchShortExercise,
        repsLabel: "répétitions",
        tapDone: "Touche Terminé quand tu as fini.",
        goWhenReady: "Pars quand tu veux.",
        done: "Terminé",
        skip: "Passer",
        pause: "Pause",
        resume: "Reprendre",
        end: "Arrêter",
        endQuestion: "Arrêter la séance ?",
        endAndSave: "Arrêter et enregistrer",
        discard: "Supprimer",
        paused: "En pause",
        heartBelow: "Sous la cible",
        heartInRange: "Dans la cible",
        heartAbove: "Au-dessus de la cible",
        heartRising: "La FC monte encore",
        target: { "Cible \($0)" },
        lastRep: { "Dernière répétition : \($0) m" },

        paceSection: "Allure",
        paceNone: "Sans objectif",
        paceHint: "Pour les courses de la partie principale. Hors allure, l'écran l'indique et le poignet vibre environ une fois par minute. Plus loin = plus long et plus fort.",
        paceTaps: "Tapotements d'allure",
        paceStyleTaps: "Au poignet : vibration continue = ralentis · double tapotement = accélère",
        paceStyleOff: "Écran seulement",
        restByHeartRate: "Répétition suivante selon la FC",
        restRule: { "Répétition suivante à \($0) ou moins, dans les limites de la récup. Les sprints ne récupèrent jamais moins que prévu." },

        restUntil: { "Récup jusqu'à \($0)" },
        restAtLeast: { "Au moins \($0)" },
        restAtMost: { "Au plus \($0)" },
        restReady: "FC redescendue : prépare-toi",
        restNoHeartRate: "Pas de FC : récup au chrono",
        heartRecovering: "En baisse",

        saved: "Séance enregistrée",
        batterySaved: "Batterie faible : séance enregistrée",
        effortValue: { "Effort \($0)/10" },
        blocksDone: { "Fait : \($0) sur \($1)" },
        countsInLoad: "Sur l'iPhone, elle compte dans la charge et la fatigue comme toute séance en plus.",
        notInLoad: "Sans note d'effort, elle ne compte pas encore dans la charge et la fatigue. Note-la sur ton iPhone.",
        waitsForPhone: "Elle part vers l'iPhone dès qu'il est à proximité.",

        planDone: "Plan terminé",
        freeRunHint: "Continue aussi longtemps que tu veux. Ça compte toujours.",
        summaryAverage: "moy.",
        summaryMaximum: "max",
        summaryFastestKm: "Km le plus rapide",
        summaryOnTarget: { "\($0)/\($1) dans la cible" },
        summaryFreePart: { "Course libre : \($0)" },

        combineTitle: "Combiner des courses",
        addPart: "Ajouter une partie",
        removePart: "Retirer la partie ajoutée",
        partsRule: "Un échauffement, 3 min de marche entre les parties, un retour au calme.",
        speedFirst: "Les sprints à fond passent mieux frais, donc en premier.",
        swapOrder: "Sprints d’abord",
        nothingToAdd: "Rien d’autre ne convient aujourd’hui.",
        moveUp: "Monter",
        moveDown: "Descendre"
    )
}

private let frenchShortExercise: @Sendable (Exercise) -> String = { exercise in
    switch exercise {
    case .easyJogOrBike: "Footing ou vélo"
    case .dynamicDrills: "Gammes dynamiques"
    case .progressiveRuns: "Courses progressives"
    case .buildUps: "Montées en vitesse"
    case .warmUpSets: "Séries légères"
    case .submaxJumps: "Sauts d’essai"
    case .armShoulderWarmUp: "Échauffement bras"
    case .easyCoolDown: "Retour au calme"
    case .walk: "Marche"
    case .easySpin: "Pédalage léger"
    case .easySwim: "Nage facile"
    case .waterWalking: "Marche dans l’eau"
    case .easyRun: "Course facile"
    case .recoveryJog: "Footing léger"
    case .hardRun: "Course dure"
    case .run15: "Course"
    case .shuttle30: "Navette"
    case .flyingSprint: "Sprint lancé"
    case .hillSprint: "Sprint en côte"
    case .freeSprint: "Départs variés"
    case .flatAcceleration: "Accélération"
    case .repeatedSprint: "Sprint"
    case .uphillRun: "Course en côte"
    case .allOutRun: "Course à fond"
    case .smallSidedGame: "Jeu réduit"
    case .strides: "Lignes droites"
    case .squat: "Squat"
    case .splitSquatRearFoot: "Squat bulgare"
    case .nordic: "Nordic hamstring"
    case .standingCalfRaise: "Mollets debout"
    case .splitSquat: "Fente sur place"
    case .countermovementJump: "Saut vertical"
    case .broadJump: "Saut en longueur"
    case .lateralBound: "Bond latéral"
    case .pogoHops: "Rebonds chevilles"
    case .singleLegHop: "Saut sur une jambe"
    case .sideLyingAdduction: "Adduction couché"
    case .copenhagenShort: "Copenhagen, genou"
    case .copenhagenLong: "Copenhagen, cheville"
    case .singleLegDeadlift: "Soulevé une jambe"
    case .stepUp: "Montée sur marche"
    case .singleLegCalfRaise: "Mollet une jambe"
    case .singleLegBridge: "Pont une jambe"
    case .squatJump: "Saut accroupi"
    case .benchPress: "Développé ou pompes"
    case .row: "Tirage"
    case .chinUp: "Tractions"
    case .overheadPress: "Développé militaire"
    case .coreCircuit: "Circuit gainage"
    case .frontPlank: "Planche"
    case .sidePlank: "Planche latérale"
    case .birdDog: "Bird-dog"
    case .deadBug: "Dead bug"
    case .singleLegBalance: "Équilibre une jambe"
    case .pallofPress: "Pallof press"
    case .suitcaseCarry: "Marche chargée"
    case .rollout: "Roulette"
    case .rotationalThrow: "Lancer en rotation"
    case .hardSwim: "Nage intense"
    case .hardBike: "Vélo intense"
    case .bikeSprint: "Sprint à vélo"
    case .hardMinute: "Minute intense"
    case .hipStretches: "Étirements hanches"
    case .thoracicRotation: "Rotations du dos"
    case .ankleMobility: "Mobilité chevilles"
    case .gluteBridge: "Pont fessier"
    case .legSwings: "Balancés de jambes"
    case .oneLegStance: "Appui une jambe"
    case .oneLegStanceEyesClosed: "Appui, yeux fermés"
    case .oneLegStanceCushion: "Appui sur coussin"
    case .calfRaise: "Mollets, deux jambes"
    case .smallHops: "Petits sautillements"
    case .stepCalfRaise: "Mollet sur marche"
    case .slowLowering: "Descente lente"
    case .seatedCalfRaise: "Mollets assis"
    case .reboundCalfRaise: "Mollets en rebond"
    case .wallSit: "Chaise au mur"
    case .stepDown: "Descente de marche"
    case .catCamel: "Chat–chameau"
    case .backSquat: "Squat barre"
    case .gobletSquat: "Goblet squat"
    case .legPress: "Presse à cuisses"
    case .isoSquatPins: "Squat isométrique"
    case .legExtension: "Leg extension"
    case .boxJump: "Saut sur box"
    case .trapBarJump: "Saut trap bar"
    case .trapBarDeadlift: "SDT trap bar"
    case .romanianDeadlift: "SDT roumain"
    case .hipThrust: "Hip thrust"
    case .kettlebellSwing: "Swing kettlebell"
    case .isoMidThighPull: "Tirage isométrique"
    case .reverseLunge: "Fente arrière"
    case .forwardLunge: "Fente avant"
    case .splitSquatHold: "Maintien en fente"
    case .splitSquatJump: "Fentes sautées"
    case .lyingLegCurl: "Leg curl"
    case .copenhagenHold: "Maintien Copenhagen"
    case .calfRaiseHold: "Maintien pointes"
    case .hollowHold: "Hollow hold"
    case .pallofHold: "Maintien Pallof"
    case .cableWoodchop: "Bûcheron"
    case .medBallSlam: "Slam ballon"
    case .barbellBenchPress: "Développé couché"
    case .dumbbellBenchPress: "DC haltères"
    case .inclineDumbbellPress: "Développé incliné"
    case .pushUp: "Pompe"
    case .plyoPushUp: "Pompe pliométrique"
    case .medBallChestPass: "Passe de poitrine"
    case .pushUpHold: "Maintien en pompe"
    case .chestFly: "Écarté"
    case .dips: "Dips"
    case .pullUp: "Traction"
    case .latPulldown: "Tirage vertical"
    case .chinUpHold: "Maintien traction"
    case .barbellRow: "Rowing barre"
    case .dumbbellRow: "Rowing haltère"
    case .seatedCableRow: "Rowing poulie"
    case .invertedRow: "Rowing inversé"
    case .dumbbellShoulderPress: "Développé épaules"
    case .pushPress: "Push press"
    case .lateralRaise: "Élévations latérales"
    case .facePull: "Face pull"
    case .bandPullApart: "Écartement élastique"
    case .underhandChinUp: "Tractions supination"
    case .closeGripPushUp: "Pompes serrées"
    case .bicepsCurl: "Curl biceps"
    case .hammerCurl: "Curl marteau"
    case .tricepsPushdown: "Extension triceps"
    case .overheadTricepsExtension: "Extension nuque"
    case .ankleEversionPress: "Pression du pied"
    case .ankleEversionBand: "Pied avec élastique"
    case .adductorSqueeze: "Serrage des genoux"
    case .bandAdduction: "Ramené élastique"
    case .sideLyingAbduction: "Lever de côté"
    case .bandSideWalk: "Pas latéraux"
    case .bridgeWalkout: "Pas en pont"
    case .slidingLegCurl: "Flexion glissée"
    case .bandLegCurl: "Flexion élastique"
    }
}
