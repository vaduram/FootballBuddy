import Foundation

extension WeekReviewStrings {
    static let fr = WeekReviewStrings(
        title: "Ta semaine",
        note: "Tes propres chiffres comparés à tes semaines habituelles : une description de ton entraînement, pas un verdict.",
        sectionLoad: "Charge",
        sectionSessions: "Matchs et entraînements",
        sectionRecovery: "Forme du jour et sommeil",
        sectionFitness: "Condition physique",
        sectionPlan: "Plan d’entraînement",
        sectionNextWeek: "Semaine prochaine",
        sectionHighlights: "Temps forts",

        hardDays: { "\($0) \(simplePlural($0, "jour dur", "jours durs")) cette semaine" },
        fatigueTitle: "Lundi matin",

        matches: "Matchs",
        trainings: "Entraînements",
        minutes: "Minutes",
        distance: "Distance",
        sprints: "Sprints",
        topSpeed: "Vitesse max",
        accelerations: "Accélérations",
        extrasDone: { "\($0) \(simplePlural($0, "extra fait", "extras faits"))" },
        noSessions: "Aucune séance enregistrée cette semaine.",

        readinessMornings: "Forme du jour le matin",
        levelGreen: "Prêt",
        levelOrange: "Allez-y doucement",
        levelRed: "Journée facile",
        levelUnknown: "Pas de données",
        sleepAverage: { "\($0) par nuit en moyenne (\($1) \(simplePlural($1, "nuit", "nuits")))" },
        sleepUsual: { "habituellement \($0)" },
        sleepNone: "Pas de données de sommeil cette semaine.",

        gateMovesOn: { "Tu as fait \($0) % de la semaine du plan et ta forme a tenu : la semaine prochaine, le plan avance." },
        gateTooLittle: { "La semaine du plan a atteint \($0) % (il avance à partir de \(PlanningNumbers.completionPercent) %) : la semaine prochaine reprend le même niveau." },
        gateRedDays: { "\($0) \(simplePlural($0, "matin", "matins")) avec plusieurs signes de forme hors de l’habitude : la semaine prochaine reprend le même niveau." },
        gateEffort: { "Tes entraînements t’ont paru à \($0) au lieu de ton \($1) habituel sur 10 : la semaine prochaine reprend le même niveau." },

        nextWeekEmpty: "Aucun match ni entraînement d’équipe prévu la semaine prochaine.",
        matchNoOpponent: "Match",
        openWeekPlan: "Suggestions jour par jour",

        highlightTopSpeed: { "Nouvelle vitesse max : \($0)" },
        highlightLongestSprint: { "Plus long sprint jusqu’ici : \($0)" },
        highlightPlan: "Semaine du plan réussie : le plan avance",
        highlightActiveWeeks: { "\($0) \(simplePlural($0, "semaine", "semaines")) de suite avec du foot" },
        highlightCheckIns: "Check-in du matin chaque jour",
        highlightWarmUps: { "\($0 == 1 ? "Un échauffement" : "\($0) échauffements") FIFA 11+" },
        highlightSleep: { $0 == 1 ? "7 heures ou plus sur 1 nuit" : "7 heures ou plus sur les \($0) nuits" },

        loadValue: { "charge \($0)" },
        usual: { "habituellement \($0)" },

        notificationBody: "Du lundi au dimanche en un coup d’œil, et ce que réserve la semaine prochaine.",
        reminderToggle: "Bilan de la semaine",
        reminderFollows: { "Ce dimanche à \($0) : après ta dernière séance de la semaine. Change l’heure pour la fixer toi-même." },
        reminderAutomatic: "Après ma dernière séance",
        reminderFooter: "Dimanche soir : ta semaine en chiffres et ce que réserve la semaine prochaine."
    )
}
