import Foundation

extension WeekReviewStrings {
    static let de = WeekReviewStrings(
        title: "Deine Woche",
        note: "Deine eigenen Zahlen im Vergleich zu deinen üblichen Wochen: eine Beschreibung deines Trainings, kein Urteil.",
        sectionLoad: "Belastung",
        sectionSessions: "Spiele und Trainings",
        sectionRecovery: "Bereitschaft und Schlaf",
        sectionFitness: "Fitness",
        sectionPlan: "Trainingsplan",
        sectionNextWeek: "Nächste Woche",
        sectionHighlights: "Highlights",

        hardDays: { "\($0) \(simplePlural($0, "harter Tag", "harte Tage")) diese Woche" },
        fatigueTitle: "Montagmorgen",

        matches: "Spiele",
        trainings: "Trainings",
        minutes: "Minuten",
        distance: "Distanz",
        sprints: "Sprints",
        topSpeed: "Höchsttempo",
        accelerations: "Beschleunigungen",
        extrasDone: { "\($0) \(simplePlural($0, "Extra", "Extras")) erledigt" },
        noSessions: "Diese Woche keine Einheit aufgezeichnet.",

        readinessMornings: "Bereitschaft am Morgen",
        levelGreen: "Bereit",
        levelOrange: "Etwas ruhiger",
        levelRed: "Lockerer Tag",
        levelUnknown: "Keine Daten",
        sleepAverage: { "\($0) pro Nacht im Schnitt (\($1) \(simplePlural($1, "Nacht", "Nächte")))" },
        sleepUsual: { "sonst \($0)" },
        sleepNone: "Diese Woche keine Schlafdaten.",

        gateMovesOn: { "Du hast \($0) % der Planwoche geschafft und deine Bereitschaft hat gehalten: Nächste Woche geht der Plan weiter." },
        gateTooLittle: { "Die Planwoche kam auf \($0) % (ab \(PlanningNumbers.completionPercent) % geht es weiter): Nächste Woche wiederholt ihre Stufe." },
        gateRedDays: { "\($0 == 1 ? "Ein Morgen" : "\($0) Morgen") mit mehreren auffälligen Bereitschaftszeichen: Nächste Woche wiederholt ihre Stufe." },
        gateEffort: { "Deine Trainings fühlten sich wie eine \($0) statt deiner üblichen \($1) von 10 an: Nächste Woche wiederholt ihre Stufe." },

        nextWeekEmpty: "Für nächste Woche ist kein Spiel und kein Mannschaftstraining eingetragen.",
        matchNoOpponent: "Spiel",
        openWeekPlan: "Vorschläge für jeden Tag",

        highlightTopSpeed: { "Neues Höchsttempo: \($0)" },
        highlightLongestSprint: { "Längster Sprint bisher: \($0)" },
        highlightPlan: "Planwoche geschafft: Nächste Woche geht es weiter",
        highlightActiveWeeks: { "\($0) \(simplePlural($0, "Woche", "Wochen")) in Folge mit Fußball" },
        highlightCheckIns: "Morgen-Check-in an jedem Tag",
        highlightWarmUps: { "FIFA 11+ \($0 == 1 ? "einmal" : "\($0)-mal") gemacht" },
        highlightSleep: { $0 == 1 ? "1 Nacht mit 7 Stunden Schlaf oder mehr" : "\($0) Nächte, alle mit 7 Stunden Schlaf oder mehr" },

        loadValue: { "Belastung \($0)" },
        usual: { "sonst \($0)" },

        notificationBody: "Montag bis Sonntag auf einen Blick, und was die nächste Woche bringt.",
        reminderToggle: "Wochenrückblick",
        reminderFollows: { "Diesen Sonntag um \($0): nach deiner letzten Einheit der Woche. Ändere die Uhrzeit, um sie selbst festzulegen." },
        reminderAutomatic: "Nach meiner letzten Einheit",
        reminderFooter: "Sonntagabend: deine Woche in Zahlen und was die nächste Woche bringt."
    )
}
