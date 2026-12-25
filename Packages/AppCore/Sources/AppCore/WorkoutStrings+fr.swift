import Foundation

/// French uses the singular for 0 and 1.
private func jours(_ n: Int) -> String { "\(n) \(n <= 1 ? "jour" : "jours")" }

extension WorkoutStrings {
    static let fr = WorkoutStrings(
        addTraining: "Ajouter un entraînement",
        whatToDo: "Que veux-tu faire ?",
        whatToImprove: "Que veux-tu améliorer ?",
        bodyAreasTitle: "Force et équilibre par zone",
        bodyAreasIntro: "Programmes généraux de force et d’équilibre pour footballeurs, les mêmes pour tous. Choisis ce qui te plaît.",
        fitsToday: "Possible aujourd’hui",
        anywayNote: "Ce n’est qu’un conseil : tu peux quand même la faire aujourd’hui.",
        startAnywayOnWatch: "Lancer quand même sur la montre",
        notToday: "Pas aujourd’hui",
        insteadToday: "À la place, tu peux faire",
        todaySection: "Aujourd’hui",
        warmUp: "Échauffement",
        mainSet: "Partie principale",
        coolDown: "Retour au calme",
        howItShouldFeel: "Ce que tu dois ressentir",
        whyItWorks: "Pourquoi ça marche",
        yourLevel: "Ton niveau",
        safety: "Sécurité",
        youNeed: "Il te faut",
        coolDownNote: "Facultatif. Le retour au calme n’accélère pas la récupération et ne réduit pas les courbatures.",
        safetyNote: "Si quelque chose fait mal, saute la séance qui sollicite cette zone. Douleur vive, gonflement ou boiterie : consulte un kiné ou un médecin.",
        painStopMessage: "Journal des douleurs : seulement de la récupération légère aujourd’hui. Si ça persiste, consulte un professionnel.",
        recoveryOptional: "Facultatif. Les études ne montrent pas que bouger doucement vaut mieux que le repos.",
        swimmingNote: "Bien pour bouger doucement et pour la forme générale, mais ça développe peu la forme en course.",

        matchIn: { "Match \($0), dans \(jours($1))." },
        matchTodayHeadline: "Jour de match : rien de plus aujourd’hui.",
        matchTomorrowHeadline: "Match demain : 15 minutes de mobilité au maximum.",
        dayAfterMatchHeadline: "Lendemain de match : récupération seulement, et facultative.",
        dayAfterShortMatchHeadline: "Lendemain de match : récupération, ou un complément puisque tu as peu joué.",
        noMatchHeadline: "Pas de match dans les prochains jours.",
        hardFitsToday: "Séances faciles et dures possibles aujourd’hui.",
        easyOnlyToday: { "Seulement des séances faciles aujourd’hui. \($0)" },
        activityOpen: "Facile et dur",
        activityEasyOnly: "Facile seulement",
        activityClosed: "Pas aujourd’hui",

        activity: { activity in
            switch activity {
            case .running: "Course"
            case .gym: "Force (salle ou maison)"
            case .core: "Gainage"
            case .swimming: "Natation"
            case .cycling: "Vélo"
            case .mobility: "Mobilité"
            }
        },
        goal: { goal in
            switch goal {
            case .aerobicBase: "Base aérobie"
            case .vo2max: "VO2max (ton moteur)"
            case .topSpeed: "Vitesse maximale"
            case .acceleration: "Accélération"
            case .repeatedSprints: "Sprints répétés"
            case .runRecovery: "Récupération"
            case .legStrength: "Force des jambes"
            case .power: "Explosivité et sauts"
            case .hamstrings: "Arrière de la cuisse"
            case .groin: "Aine (adducteurs)"
            case .singleLeg: "Force et équilibre sur une jambe"
            case .homeLegs: "Sans salle (à la maison)"
            case .upperBody: "Haut du corps"
            case .trunkControl: "Contrôle du tronc"
            case .swimRecovery: "Récupération"
            case .swimFitness: "Forme générale"
            case .bikeRecovery: "Récupération"
            case .bikeIntervals: "Intervalles sans impacts"
            case .bikeShortHard: "Court et intense"
            case .bikeTopUp: "Complément après peu de temps de jeu"
            case .mobility: "Mobilité"
            }
        },
        goalDetail: { goal in
            switch goal {
            case .aerobicBase: "Une endurance qui tient tout le match."
            case .vo2max: "Des intervalles durs qui relèvent ton plafond aérobie."
            case .topSpeed: "Sprints lancés ; associe-les à de la force ou des sauts la même semaine."
            case .acceleration: "Les premiers pas : sprints en côte plus force ou sauts. Les sprints à plat seuls ne suffisent pas."
            case .repeatedSprints: "Sprinter encore et encore après de courtes pauses."
            case .runRecovery: "Un footing léger. Pour épargner les chocs aux jambes, du vélo ou de la natation légers conviennent aussi."
            case .legStrength: "Squats lourds et fentes ; la version courte maintient la force en saison."
            case .power: "Sauts et bonds, plus des jambes lourdes."
            case .hamstrings: "Nordic curls ; les sprints rapides sont l’autre moitié."
            case .groin: "L’exercice des adducteurs Copenhagen."
            case .singleLeg: "Squats bulgares, soulevés de terre sur une jambe et montées sur marche."
            case .homeLegs: "Force des jambes au poids du corps, à la maison."
            case .upperBody: "Développés, tirages et tractions."
            case .trunkControl: "Un gainage court. Les preuves pour la performance sont faibles."
            case .swimRecovery: "Natation légère, sans impacts."
            case .swimFitness: "Intervalles de natation : sans impacts, peu de transfert à la course."
            case .bikeRecovery: "Pédalage léger."
            case .bikeIntervals: "4 × 4 min à vélo."
            case .bikeShortHard: "Sprints de 30 secondes à vélo quand le temps manque."
            case .bikeTopUp: "Quand tu as joué moins de 45 minutes au dernier match."
            case .mobility: "Amplitude de mouvement et sensation de souplesse."
            }
        },
        workout: frenchWorkout,
        exercise: frenchExercise,
        workoutClass: { cls in
            switch cls {
            case .recovery: "Récupération"
            case .easy: "Facile"
            case .lowLeg: "Ménage les jambes"
            case .hardMetabolic: "Dur : endurance"
            case .hardNeuromuscular: "Dur : jambes et vitesse"
            case .topUp: "Complément modéré"
            }
        },
        equipment: { item in
            switch item {
            case .gym: "Une salle de sport"
            case .bike: "Un vélo ou un home-trainer"
            case .pool: "Une piscine"
            case .partnerOrAnchor: "Un partenaire, ou un appui sous lequel bloquer les talons"
            case .hillOrSled: "Une côte (5–10 %), ou un traîneau ou un élastique"
            case .bench: "Un banc, un canapé ou un partenaire"
            case .group: "Un groupe pour jouer"
            }
        },
        evidence: { level in
            switch level {
            case .a: "Preuves : solides (essais contrôlés ou méta-analyses)."
            case .b: "Preuves : moyennes (études comparatives ou observationnelles)."
            case .c: "Preuves : limitées (revues ou pratique d’experts)."
            case .d: "Preuves : choix propre de l’app (déduit)."
            }
        },
        population: { population in
            switch population {
            case .pro: "Étude chez des joueurs professionnels."
            case .semiPro: "Étude chez des joueurs semi-professionnels."
            case .youth: "Étude chez de jeunes joueurs."
            case .nonFootball: "Étude hors football."
            }
        },
        restKind: { kind in
            switch kind {
            case .passive: "sur place"
            case .walk: "marche"
            case .walkBack: "retour en marchant"
            case .easyJog: "footing léger"
            case .easySpin: "pédalage léger"
            }
        },
        source: { "Source : \($0)" },
        duration: { "\($0) min" },
        perWeek: { "Jusqu’à \($0)× par semaine" },
        onWeekday: { ["dimanche", "lundi", "mardi", "mercredi", "jeudi", "vendredi", "samedi"][(($0 - 1) % 7 + 7) % 7] },
        inDays: { "dans \(jours($0))" },
        nextPossible: { "Prochaine possibilité : \($0)." },
        notSoon: "Pas dans les deux prochaines semaines.",

        unitMinutes: "min",
        perSide: "par côté",
        perLeg: "par jambe",
        rest: { "Pause \($0)" },
        betweenSets: { "Entre les séries : \($0)" },
        percentMaxHR: { "\($0) % de la FC max" },
        belowPercentMaxHR: { "sous \($0) % de la FC max" },
        bpm: { "\($0) bpm" },
        percentVIFT: { "\($0) % de la VIFT" },
        metersIn: { "\($0) m en \($1) s" },
        shuttleNote: "(navette de 40 m, demi-tours compris)",
        effort: { "effort \($0)/10" },
        repsInReserve: { "\($0) répétitions en réserve" },
        percentEffort: { "à environ \($0) % de ton effort" },
        maxIntent: "intention maximale",
        talkTest: "tu peux encore parler en phrases complètes",
        lowering: { "descends en \($0) s" },
        hold: { "tiens \($0) s" },
        cadence: { "\($0) tr/min" },
        fastNotSprint: "vite mais relâché, pas un sprint",
        contactsTotal: { "Environ \($0) appuis au sol au total." },

        noVIFT: "Pas encore de résultat au 30-15 IFT : règle-toi sur l’effort. Après le test, l’app calcule tes distances.",
        viftBasis: { "Distances d’après ta VIFT de \($0) (30-15 IFT)." },
        viftOld: { "Ton 30-15 IFT du \($0) date de plus de 12 semaines : refais le test." },
        maxHREstimated: { "Zones cardiaques d’après une FC max de \($0) bpm estimée selon ton âge ; l’écart peut atteindre environ 10 bpm." },
        maxHRMeasured: { "Zones cardiaques d’après ta FC max de \($0) bpm." },
        maxHRFallback: { "Zones cardiaques d’après une FC max supposée de \($0) bpm : sans ton année de naissance, ce n’est qu’un repère approximatif." },
        bikeHeartRate: "À vélo, la FC max est souvent plus basse qu’en course : si tu n’atteins pas la zone, règle-toi sur un effort de 8.",
        fitnessTestLink: "Test de forme 30-15 IFT",

        level: { "Niveau \($0) sur \($1)" },
        levelStart: "Première fois : commence au niveau 1.",
        levelAdvance: "Tes deux dernières séances se sont bien passées : un niveau de plus.",
        levelRepeat: "Répète ce niveau jusqu’à ce que deux séances de suite se passent bien.",
        levelRestart: "Deux semaines ou plus depuis la dernière fois : un niveau en dessous.",
        levelRestartFirst: "Deux semaines ou plus depuis la dernière fois : retour au niveau 1.",
        levelTop: "Niveau maximal : garde la dose, l’allure ou la charge peuvent monter.",
        deloadWeek: "Semaine allégée (une sur quatre) : environ un tiers de volume en moins, même intensité.",
        maintenance: "Entretien : 2 × 5 une fois par semaine maintient la force.",
        speedLite: "Deux jours avant un match, seulement une version courte : quelques accélérations à plat avec récupération complète. Ce moment est un choix de l’app, non testé dans les études (déduit).",
        flyingLite: "Deux jours avant un match, seulement une version courte : 2 ou 3 sprints lancés, 20 m d’élan puis 10 à 20 m à fond, avec récupération complète. Certains clubs de haut niveau incluent un court sprint à vitesse maximale si près d’un match ; l’appli le propose comme choix à côté des accélérations, pas comme une protection. Ce moment est un choix de l’appli, non testé dans des études (estimé).",

        timingAfterTeam: "Après l’entraînement d’équipe.",
        timingAfterTeamOrApart: "Après l’entraînement d’équipe, ou avec au moins 3 heures d’écart (6 heures, c’est mieux).",
        timingAfterTeamWithoutSprints: "Après l’entraînement d’équipe, et seulement s’il n’y avait pas de sprints.",
        noteConsiderBike: "Force des jambes dans les dernières 24 heures : la version à vélo ménage les jambes. Pour la condition physique du foot, la course est préférable ; le vélo la remplace.",
        noteFirstSessions: "Nouvel exercice : les deux premières séances restent au niveau 1.",
        noteKeepUpWeek: "Ton plan ne prévoit cette semaine ni fractionné ni sprints, car tu veux tenir le rythme de ton championnat. Tu peux quand même faire cette séance.",
        minutesToday: { "Aujourd’hui \($0) min." },

        blockPainStop: "Journal des douleurs : seulement de la récupération légère aujourd’hui. Si ça persiste, consulte un professionnel.",
        blockSore: { "\($0) : marqué comme douloureux, et cette séance sollicite cette zone, donc pas maintenant." },
        blockMatchDay: "Jour de match : rien de plus.",
        blockMatchTomorrow: "Match demain : seulement jusqu’à 15 minutes de mobilité.",
        blockCongested: "Deux matchs en 4 jours : entre les deux, seulement du travail léger qui ménage les jambes.",
        blockTeamAfterMatch: "Entraînement d’équipe deux jours après le match : aujourd’hui seulement mobilité, équilibre de la cheville ou dos et tronc.",
        blockDayAfterMatch: "Lendemain de match : récupération seulement.",
        blockBeforeMatch: { "Demande \(jours($0)) avant le match." },
        blockAfterMatch: { "Demande \(jours($0)) après le match." },
        blockNotReadyAfterMatch: "Trois jours après un match, du dur seulement avec une disponibilité normale et des jambes sans courbatures.",
        blockSpeedLite: "Deux jours avant un match, une courte séance de vitesse seulement avec une disponibilité verte et 3 jours depuis le dernier match.",
        blockNotShortAppearance: "Seulement après un match où tu as joué moins de 45 minutes.",
        blockTeamDay: "Pas un jour d’entraînement d’équipe : la séance d’équipe s’en charge.",
        blockTeamCarries: { "Avec \($0) \($0 <= 1 ? "entraînement" : "entraînements") d’équipe par semaine, l’équipe assure la course intense." },
        blockJumpsAfterStrength: { "Tu as déjà fait de la force des jambes cette semaine : avec \($0) \($0 <= 1 ? "entraînement" : "entraînements") d’équipe par semaine, pas de sauts en plus." },
        blockReadinessRed: "Plusieurs signes de disponibilité sont décalés : récupération seulement aujourd’hui.",
        blockReadinessOrange: "Un signe de disponibilité est décalé : rien de dur aujourd’hui.",
        blockShortNight: "Nuit courte : rien de dur aujourd’hui.",
        blockSoreLegs: "Courbatures dans le check-in du jour : rien de dur aujourd’hui.",
        blockRestRecovery: "Un jour de repos s’impose : récupération seulement.",
        blockRestLight: "La charge récente se fait encore sentir : rien de dur aujourd’hui ni demain.",
        blockHardStreak: { "\($0) \($0 <= 1 ? "jour dur" : "jours durs") d’affilée : pas un de plus." },
        blockLoadHigh: "Cette semaine est bien au-dessus de ta charge habituelle : pas de séance dure en plus.",
        blockOneHardPerDay: "Trois jours avant le match, un seul complément dur par jour suffit.",
        blockWeeklyLimit: { "Déjà \($0) fois cette semaine : ça suffit pour l’instant." },
        blockPreparationOnly: "Seulement dans un plan de préparation : ces courses à fond sont dures pour l’arrière de la cuisse.",
        blockWeeklyLimitElevenPlus: { "Déjà \($0) fois cette semaine, avec le Nordic du FIFA 11+ : ça suffit pour l’instant." },
        blockNewExercise: "Nouvel exercice : les deux premières séances demandent 4 jours avant un match.",
        blockAlreadyDone: "Déjà fait aujourd’hui.",
        blockPlanComeback: "Ton plan ne prévoit cette semaine ni fractionné ni sprints : tu reprends progressivement.",
        blockPlanRestWeek: "Ton plan prévoit du repos cette semaine : rien d’intense.",

        done: "Terminé",
        howDidItGo: "Comment ça s’est passé ?",
        minutesLabel: "Minutes",
        effortLabel: "Effort (0–10)",
        targetEffort: { "Effort visé \($0)" },
        save: "Enregistrer",
        logged: "Enregistré comme séance en plus : elle compte dans ta charge et ta fatigue."
    )
}

private let frenchWorkout: @Sendable (WorkoutID) -> WorkoutText = { id in
    switch id {
    case .easyRun: WorkoutText(
        "Footing facile", "Base aérobie à moindre coût.",
        "Confortable : tu peux parler en phrases complètes tout du long. Sinon, ralentis.",
        "Courir facile ajoute du volume aérobie avec peu de fatigue. Pour le pic de forme, une étude a trouvé le 4 × 4 plus efficace que la course à 70 % de la FC max : celui-ci sert donc à la base et au volume.")
    case .recoveryJog: WorkoutText(
        "Footing de récupération", "Bouger doucement après un match ou une journée dure.",
        "Très facile, plus lent que naturellement, sur un sol souple et plat.",
        "Pour ceux qui préfèrent bouger plutôt que se reposer. Les études ne montrent pas que bouger doucement rend plus frais le lendemain que le repos.")
    case .fourByFour: WorkoutText(
        "Intervalles 4 × 4 min", "VO2max et capacité de course en match.",
        "La FC monte pendant les 1–2 premières minutes de chaque bloc ; les 2 dernières sont à 90–95 % de la FC max. Tu finis chaque bloc presque vidé.",
        "Chez des juniors d’élite, 4 × 4 min à 90–95 % de la FC max deux fois par semaine ont augmenté la VO2max d’environ 6 ml/kg/min et la distance en match de 20 %. Chez des hommes modérément entraînés, ils ont battu la course plus facile.")
    case .fifteenFifteen: WorkoutText(
        "Courses 15/15", "Puissance aérobie et course intermittente comme en match.",
        "Dur mais contrôlé : vite et relâché, pas un sprint. Effort 8–9 à la fin d’une série. La FC est en retard, fie-toi aux plots.",
        "En saison, des courses de 15 s avec 15 s de pause, deux fois par semaine, ont augmenté la vitesse aérobie de 8 % et amélioré le sprint sur 40 m. Des distances tirées de ton 30-15 IFT égalisent l’effort entre joueurs.")
    case .thirtyThirty: WorkoutText(
        "Navettes 30/30", "Puissance aérobie avec changements de direction, plus proche du football.",
        "Régulier et dur, effort d’environ 8. Freine et tourne sous contrôle : les demi-tours sollicitent l’aine et l’arrière de la cuisse.",
        "Les courses de 30 s ne tiennent pas à la VIFT pleine, d’où environ 90–93 % de celle-ci. Ces chiffres viennent de recommandations d’experts, avec une faible certitude.")
    case .maxSpeed: WorkoutText(
        "Sprints à vitesse maximale", "Vitesse maximale et course rapide pour l’arrière de la cuisse.",
        "Vite mais relâché : visage et épaules détendus, récupération complète entre les courses. Arrête si une course paraît plus lente ou si l’arrière de la cuisse se tend.",
        "L’entraînement de sprint améliore les temps, et dans une étude le sprint a allongé les fibres de l’arrière de la cuisse plus que les nordic curls. La dose est un choix de l’app (déduit).")
    case .acceleration: WorkoutText(
        "Accélération : sprints en côte", "Les 5 à 20 premiers mètres.",
        "Court et explosif, chaque répétition à fond, récupération complète entre. En côte ou contre une légère résistance qui ne te ralentit qu’un peu.",
        "Chez des footballeurs, le sprint à plat seul n’a pas amélioré les 20 premiers mètres ; les sprints résistés, la force et les sauts, oui. Le nombre de sprints est un choix de l’app (déduit).")
    case .repeatedSprints: WorkoutText(
        "Sprints répétés", "Resprinter après de courtes pauses.",
        "À fond à chaque répétition, effort 9 à la fin d’une série. Arrête la série si tu ralentis nettement.",
        "Des programmes de sprints courts avec récupérations courtes ont amélioré la capacité à répéter les sprints et la course intermittente. Les autres semaines, ajoute des sprints isolés et des intervalles.")
    case .sprintEndurance: WorkoutText(
        "Courses à fond de 20 s", "Endurance de sprint : courses à fond répétées avec de longues pauses.",
        "À fond, effort 10, avec 2 minutes de pause. Seulement sans gêne à l’arrière de la cuisse. Arrête la séance si une course est plus lente ou si l’arrière de la cuisse se tend.",
        "Dans une petite étude avec 13 jeunes pros, 6 à 8 courses à fond de 20 s avec 2 minutes de pause ont davantage amélioré les sprints répétés et la course intermittente que les mêmes courses avec 40 s de pause. Une deuxième petite étude, avec des courses de 30 s chez des joueurs universitaires, a aussi amélioré les deux. Dur pour les ischio-jambiers, donc seulement en préparation. Les études comptaient deux à trois séances par semaine ; une fois par semaine est un choix de l’appli (estimé).")
    case .sprintIntervals: WorkoutText(
        "Intervalles de 30 s en côte", "Séance aérobie et anaérobie dure en peu de temps.",
        "Presque à fond, effort 9–10, avec une longue marche entre. Exigeant pour l’arrière de la cuisse : la version à vélo est plus douce.",
        "Des efforts répétés de 30 s à fond ont augmenté la VO2max à peu près autant qu’un entraînement modéré plus long, en moins de temps. Répétitions et pauses sont des valeurs courantes (déduit).")
    case .smallSidedGame: WorkoutText(
        "Jeu réduit", "Puissance aérobie avec ballon, et du plaisir.",
        "Blocs de 4 minutes à rythme élevé, effort 7–8. Petit terrain pour que tout le monde bouge.",
        "Les jeux réduits à 90–95 % de la FC max ont amélioré la forme et la course en match autant que les intervalles en course.")
    case .heavyLegs: WorkoutText(
        "Force lourde des jambes", "Force maximale des jambes pour le sprint et le saut.",
        "Lourd mais propre : finis chaque série avec 1–2 bonnes répétitions en réserve. Monte aussi vite que possible, descends sous contrôle. Les deux premières semaines, garde 3 répétitions en réserve.",
        "Des demi-squats lourds deux fois par semaine pendant 8 semaines ont augmenté la force maximale de 52 % et amélioré le sprint sur 10 m et la détente. Ajoute 2,5–5 kg quand toutes les séries passent avec 2 répétitions en réserve.")
    case .minimalLegs: WorkoutText(
        "Force des jambes courte (20 min)", "Garder la force en saison avec peu de fatigue.",
        "La même charge lourde qu’avant, juste moins de séries. Garde 2 répétitions en réserve.",
        "Une séance par semaine a maintenu force, sprint et détente pendant 12 semaines ; une toutes les deux semaines, non. Une série par exercice peut suffire tant que la charge reste lourde.")
    case .plyometrics: WorkoutText(
        "Sauts et bonds", "Détente, sprints courts et explosivité.",
        "Chaque saut avec intention maximale, réceptions silencieuses. Arrête quand les sauts baissent nettement. Sur herbe ou synthétique, et frais.",
        "Chez des footballeurs adultes, la pliométrie a amélioré la détente et le sprint sur 20 m (études de faible qualité). Environ 80 sauts par séance, une ou deux fois par semaine, ont fonctionné dans les études de football.")
    case .nordic: WorkoutText(
        "Nordic hamstring", "Force de l’arrière de la cuisse.",
        "À genoux, chevilles tenues, hanches légèrement fléchies et fixes. Descends le plus lentement possible, rattrape-toi avec les mains et repousse-toi. Des courbatures les jours suivants sont normales au début.",
        "Peut réduire le risque de blessure à l’arrière de la cuisse : dans un essai chez des amateurs, les équipes qui le pratiquaient en avaient moins, mais l’ensemble des preuves est mitigé. Un petit volume développe la force à peu près autant qu’un grand.")
    case .copenhagen: WorkoutText(
        "Adducteurs Copenhagen", "Force de l’intérieur de la cuisse (aine).",
        "Descends lentement, environ 3 secondes. Arrête avant que ça fasse mal. Passe au niveau suivant quand 2 × 10 par côté sont contrôlés.",
        "Moins de problèmes d’aine dans un essai chez des semi-professionnels : les joueurs des équipes qui le pratiquaient en signalaient moins souvent (13,5 % contre 21,3 %). Ce n’est pas une garantie pour toi.")
    case .singleLeg: WorkoutText(
        "Force sur une jambe", "Force et équilibre sur une jambe ; une alternative aux squats.",
        "Finis chaque série 1–2 répétitions avant l’échec. Genou au-dessus des orteils.",
        "Les squats bulgares ont apporté les mêmes gains de force, de sprint et de changement de direction que le squat avec barre.")
    case .homeLegs: WorkoutText(
        "Force des jambes à la maison", "Une séance de jambes sans matériel.",
        "Finis chaque série 1–3 répétitions avant l’échec, en descendant lentement. Plus dur : plus de répétitions, plus lent, puis un sac à dos.",
        "Dans les études sur les blessures, les programmes de force ont montré les plus grands effets de tous les types d’exercice, et le FIFA 11+, fait d’exercices similaires, est allé de pair avec moins de blessures en football loisir. Ce circuit précis n’a pas été testé.")
    case .upperBody: WorkoutText(
        "Haut du corps et tronc", "Force générale, protection du ballon et duels.",
        "Garde 1–3 répétitions en réserve. Peu coûteux pour les jambes.",
        "Les adultes devraient renforcer leurs muscles au moins deux fois par semaine (OMS). Rien ne montre que le haut du corps seul améliore la performance en football.")
    case .coreCircuit: WorkoutText(
        "Circuit de gainage football", "Contrôle du tronc et des hanches.",
        "Une bonne technique plutôt que de longs maintiens, effort 4–5. Laisse de côté tout exercice qui ne te convient pas.",
        "Honnêtement : dans les revues, le gainage n’apporte que de petits gains de performance, et les études en football sont de faible qualité. C’est un complément peu coûteux et peu risqué ; la planche fait partie du FIFA 11+.")
    case .loadedTrunk: WorkoutText(
        "Tronc avec charge", "Force du tronc sous charge.",
        "Assez lourd pour travailler, jamais au détriment de la technique ; effort 6–7.",
        "Le football demande au tronc de la force sous charge, que le gainage léger n’entraîne pas. Chez de jeunes joueurs d’élite, le renforcement du tronc a légèrement amélioré la force du tronc et les sprints courts (sans groupe de comparaison).")
    case .easySwim: WorkoutText(
        "Natation facile", "Bouger doucement sans impacts.",
        "Respiration détendue, effort 2–3, toutes nages.",
        "Proposé pour le confort et le faible impact. Aucune étude n’a testé la natation comme récupération pour le football.")
    case .easySpin: WorkoutText(
        "Vélo facile", "Bouger doucement sans impacts.",
        "Résistance légère, pédalage rapide, effort 2–3.",
        "Contrairement à la course, le vélo n’a pas réduit les gains de force pendant un entraînement de force. Rien ne montre que bouger doucement rende plus frais.")
    case .bikeFourByFour: WorkoutText(
        "Vélo 4 × 4 min", "VO2max sans les impacts de la course.",
        "Les 2 dernières minutes de chaque bloc à 90–95 % de la FC max, ou la plus haute puissance que tu tiens 4 minutes.",
        "Le stimulus 4 × 4 augmente la VO2max, et le vélo gêne moins la force que la course. La forme acquise à vélo ne se transfère qu’en partie à la course.")
    case .bikeSprints: WorkoutText(
        "Sprints à vélo", "Une séance dure en peu de temps.",
        "30 s à fond, puis 4 minutes de pédalage très léger. Débutant : commence par 3 sprints.",
        "Des efforts répétés de 30 s à fond ont augmenté la VO2max à peu près autant qu’un entraînement modéré plus long, en moins de temps.")
    case .topUp: WorkoutText(
        "Complément après peu de temps de jeu", "Rattraper une partie de la charge de match manquée.",
        "Minutes dures à un effort de 7, minutes faciles entre : modérément dur dans l’ensemble, pas épuisant.",
        "Les équipes professionnelles donnent aux remplaçants une séance en plus le lendemain du match. Le protocole est un choix de l’app (déduit).")
    case .swimIntervals: WorkoutText(
        "Intervalles de natation", "Forme générale sans impacts.",
        "50 m dur à un effort de 7–8, puis 30 s de pause.",
        "Dans un essai, les intervalles de natation ont amélioré la forme en natation mais pas en course. Ils entretiennent la forme générale sans remplacer les intervalles en course.")
    case .mobility: WorkoutText(
        "Mobilité", "Amplitude de mouvement et sensation de souplesse.",
        "Facile et agréable, effort 1–2. La veille d’un match : court et dynamique, sans longs maintiens.",
        "Pour le confort et la routine. Les étirements n’ont pas réduit les blessures dans les essais, donc l’app ne le prétend pas.")
    case .ankleBalance: WorkoutText(
        "Équilibre de la cheville", "Équilibre et contrôle de la cheville.",
        "Tiens-toi droit sur une jambe, genou légèrement fléchi. Passe à la version plus dure quand tu es stable.",
        "Dans un essai avec des joueurs qui s’étaient déjà tordu la cheville, ceux qui suivaient un programme d’équilibre de 8 semaines à la maison se la sont tordue de nouveau moins souvent (22 % contre 33 %). Ce n’est pas une garantie pour toi.")
    case .calfStrength: WorkoutText(
        "Force des mollets et du tendon d’Achille", "Force des mollets et du tendon d’Achille.",
        "Lentement et sur toute l’amplitude. Ajoute un sac à dos quand 3 × 15 devient facile.",
        "Les exercices et les doses viennent de programmes publiés de mise en charge des mollets. Pour les joueurs sans souci, c’est du renforcement général ; aucun essai ne les a testés pour réduire les blessures.")
    case .kneeStrength: WorkoutText(
        "Force autour du genou", "Force des jambes autour du genou.",
        "Lentement, 3 s pour descendre et 3 s pour monter, genou au-dessus des orteils. Ajoute un sac à dos quand 3 × 10 devient facile.",
        "Force générale des jambes pour footballeurs. Le FIFA 11+, qui contient des exercices proches, est allé de pair avec moins de blessures en football loisir ; cette version maison n’a pas été testée.")
    case .backTrunk: WorkoutText(
        "Dos et tronc", "Force et mobilité du tronc et des hanches.",
        "Lent et contrôlé, effort 2–4. Augmente maintiens et répétitions d’environ 20 % toutes les 2 semaines.",
        "Les revues sur les exercices pour le dos n’ont trouvé aucun type nettement meilleur qu’un autre ; ce programme reste donc court et simple.")
    case .homeRoutine: WorkoutText(
        "Force à la maison",
        "Force et équilibre en général pour les zones que tu choisis.",
        "Termine chaque série avec 2–3 répétitions en réserve, effort 3–5.",
        "Des études chez des adultes en bonne santé montrent que l’élastique et l’entraînement à la maison développent la force. Ce mélange précis n’a pas été testé.")
    case .ownRun: WorkoutText(
        "Course perso", "Une course que tu règles toi-même.",
        "Comme tu l’as prévue.",
        "C’est ton choix : elle compte comme toute course et n’est jamais bloquée.")
    }
}

private let frenchExercise: @Sendable (Exercise) -> String = { exercise in
    switch exercise {
    case .easyJogOrBike: "Footing ou vélo facile"
    case .dynamicDrills: "Gammes dynamiques : skippings, fentes avec rotation, balancés de jambes, montées de genoux"
    case .progressiveRuns: "Accélérations progressives à environ 60, 75 et 90 % de ton effort"
    case .buildUps: "Montées en vitesse"
    case .warmUpSets: "Séries d’échauffement avec une charge plus légère"
    case .submaxJumps: "Sauts d’essai faciles"
    case .armShoulderWarmUp: "Échauffement des bras et des épaules"
    case .easyCoolDown: "Footing, marche ou vélo facile"
    case .walk: "Marche"
    case .easySpin: "Pédalage léger"
    case .easySwim: "Natation facile, nages variées"
    case .waterWalking: "Marche dans l’eau ou mobilité"
    case .easyRun: "Course continue facile"
    case .recoveryJog: "Footing très léger"
    case .hardRun: "Course dure (en côte ou à plat)"
    case .run15: "Séries de courses de 15 s avec 15 s de pause"
    case .shuttle30: "Séries de navettes de 30 s (40 m) avec 30 s de pause"
    case .flyingSprint: "Sprint : 20 m d’élan, puis à fond"
    case .hillSprint: "Sprint en côte ou résisté"
    case .freeSprint: "Sprint depuis des départs variés (debout, de côté, depuis un footing)"
    case .flatAcceleration: "Accélération à plat"
    case .repeatedSprint: "Sprint à fond, départ toutes les 20–25 s"
    case .uphillRun: "Course en côte presque à fond"
    case .allOutRun: "Course à fond, 20 s"
    case .smallSidedGame: "Jeu réduit, de 3 contre 3 à 5 contre 5"
    case .strides: "Lignes droites progressives"
    case .squat: "Demi-squat ou squat arrière, ou soulevé de terre à la trap bar"
    case .splitSquatRearFoot: "Squat bulgare (pied arrière surélevé)"
    case .nordic: "Nordic hamstring"
    case .standingCalfRaise: "Extensions des mollets debout"
    case .splitSquat: "Fente sur place"
    case .countermovementJump: "Saut avec contre-mouvement"
    case .broadJump: "Saut en longueur sans élan"
    case .lateralBound: "Bond latéral"
    case .pogoHops: "Rebonds de chevilles"
    case .singleLegHop: "Saut vers l’avant sur une jambe"
    case .sideLyingAdduction: "Adduction de hanche couché sur le côté (lève la jambe du dessous)"
    case .copenhagenShort: "Planche latérale Copenhagen, genou sur le banc"
    case .copenhagenLong: "Planche latérale Copenhagen, cheville sur le banc"
    case .singleLegDeadlift: "Soulevé de terre roumain sur une jambe"
    case .stepUp: "Montée sur marche"
    case .singleLegCalfRaise: "Extension des mollets sur une jambe"
    case .singleLegBridge: "Pont fessier sur une jambe"
    case .squatJump: "Saut accroupi"
    case .benchPress: "Développé couché ou pompes"
    case .row: "Tirage (haltère, poulie ou rowing inversé)"
    case .chinUp: "Tractions ou tirage vertical"
    case .overheadPress: "Développé militaire"
    case .coreCircuit: "Circuit de gainage football"
    case .frontPlank: "Planche sur les avant-bras"
    case .sidePlank: "Planche latérale"
    case .birdDog: "Bird-dog (à quatre pattes, bras et jambe opposés)"
    case .deadBug: "Dead bug (sur le dos, bras et jambe opposés)"
    case .singleLegBalance: "Équilibre sur une jambe"
    case .pallofPress: "Pallof press"
    case .suitcaseCarry: "Marche avec charge d’un seul côté (lourde)"
    case .rollout: "Roulette abdominale ou ballon"
    case .rotationalThrow: "Lancer en rotation (poulie ou médecine-ball)"
    case .hardSwim: "Nage intense"
    case .hardBike: "Effort intense à vélo"
    case .bikeSprint: "Sprint à fond à vélo"
    case .hardMinute: "Minute intense (vélo ou course)"
    case .hipStretches: "Étirements des fléchisseurs de hanche et des adducteurs"
    case .thoracicRotation: "Rotations du haut du dos"
    case .ankleMobility: "Mobilité des chevilles"
    case .gluteBridge: "Pont fessier"
    case .legSwings: "Balancés de jambes"
    case .oneLegStance: "Appui sur une jambe, genou légèrement fléchi"
    case .oneLegStanceEyesClosed: "Appui sur une jambe, yeux fermés"
    case .oneLegStanceCushion: "Appui sur une jambe sur un coussin ou une planche d’équilibre"
    case .calfRaise: "Extensions des mollets sur deux jambes"
    case .smallHops: "Petits sautillements sur une jambe, sur place"
    case .stepCalfRaise: "Extension des mollets sur une jambe au bord d’une marche"
    case .slowLowering: "Monter sur deux jambes, descendre lentement sur une"
    case .seatedCalfRaise: "Extension des mollets assis, sac à dos sur les genoux"
    case .reboundCalfRaise: "Extensions des mollets avec rebond rapide"
    case .wallSit: "Chaise contre le mur, genoux à environ 60°"
    case .stepDown: "Descente contrôlée d’une petite marche"
    case .catCamel: "Chat–chameau"
    case .backSquat: "Squat barre sur le dos"
    case .gobletSquat: "Goblet squat (haltère contre la poitrine)"
    case .legPress: "Presse à cuisses"
    case .isoSquatPins: "Squat isométrique contre les sécurités"
    case .legExtension: "Leg extension (machine)"
    case .boxJump: "Saut sur box"
    case .trapBarJump: "Saut avec trap bar"
    case .trapBarDeadlift: "Soulevé de terre à la trap bar"
    case .romanianDeadlift: "Soulevé de terre roumain"
    case .hipThrust: "Hip thrust (dos sur un banc)"
    case .kettlebellSwing: "Swing kettlebell"
    case .isoMidThighPull: "Tirage isométrique mi-cuisse"
    case .reverseLunge: "Fente arrière"
    case .forwardLunge: "Fente avant"
    case .splitSquatHold: "Maintien en fente"
    case .splitSquatJump: "Fentes sautées"
    case .lyingLegCurl: "Leg curl allongé (machine)"
    case .copenhagenHold: "Maintien Copenhagen"
    case .calfRaiseHold: "Maintien sur pointes"
    case .hollowHold: "Hollow hold (position creuse)"
    case .pallofHold: "Maintien Pallof"
    case .cableWoodchop: "Bûcheron à la poulie"
    case .medBallSlam: "Slam au médecine-ball"
    case .barbellBenchPress: "Développé couché (barre)"
    case .dumbbellBenchPress: "Développé couché haltères"
    case .inclineDumbbellPress: "Développé incliné haltères"
    case .pushUp: "Pompe"
    case .plyoPushUp: "Pompe pliométrique"
    case .medBallChestPass: "Passe de poitrine au médecine-ball"
    case .pushUpHold: "Maintien en pompe"
    case .chestFly: "Écarté (haltères ou poulie)"
    case .dips: "Dips aux barres parallèles"
    case .pullUp: "Traction (pronation ou supination)"
    case .latPulldown: "Tirage vertical à la poulie"
    case .chinUpHold: "Maintien en traction"
    case .barbellRow: "Rowing barre buste penché"
    case .dumbbellRow: "Rowing haltère à un bras"
    case .seatedCableRow: "Rowing assis à la poulie"
    case .invertedRow: "Rowing inversé (sous une barre)"
    case .dumbbellShoulderPress: "Développé épaules haltères"
    case .pushPress: "Push press (poussée avec les jambes)"
    case .lateralRaise: "Élévations latérales"
    case .facePull: "Face pull (corde vers le visage)"
    case .bandPullApart: "Écartement d’élastique"
    case .underhandChinUp: "Traction en supination"
    case .closeGripPushUp: "Pompe mains serrées"
    case .bicepsCurl: "Curl biceps aux haltères"
    case .hammerCurl: "Curl marteau"
    case .tricepsPushdown: "Extension triceps à la poulie ou à l’élastique"
    case .overheadTricepsExtension: "Extension triceps au-dessus de la tête"
    case .ankleEversionPress: "Pression du pied vers l’extérieur sans bouger"
    case .ankleEversionBand: "Rotation du pied vers l’extérieur avec élastique"
    case .adductorSqueeze: "Serrage des genoux allongé sur le dos"
    case .bandAdduction: "Ramener la jambe debout avec élastique"
    case .sideLyingAbduction: "Lever de la jambe du dessus, allongé sur le côté"
    case .bandSideWalk: "Pas latéraux avec mini-élastique"
    case .bridgeWalkout: "Pont avec petits pas sur les talons"
    case .slidingLegCurl: "Flexion de jambes glissée sur une serviette"
    case .bandLegCurl: "Flexion de jambe allongé avec mini-élastique"
    }
}
