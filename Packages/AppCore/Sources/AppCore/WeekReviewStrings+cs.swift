import Foundation

extension WeekReviewStrings {
    static let cs = WeekReviewStrings(
        title: "Tvůj týden",
        note: "Tvoje vlastní čísla proti tvým obvyklým týdnům: popis tréninku, ne verdikt.",
        sectionLoad: "Zátěž",
        sectionSessions: "Zápasy a tréninky",
        sectionRecovery: "Připravenost a spánek",
        sectionFitness: "Kondice",
        sectionPlan: "Tréninkový plán",
        sectionNextWeek: "Příští týden",
        sectionHighlights: "Co se povedlo",

        hardDays: { czechPlural($0, one: "1 těžký den", few: "\($0) těžké dny", many: "\($0) těžkých dnů") + " tento týden" },
        fatigueTitle: "Pondělní ráno",

        matches: "Zápasy",
        trainings: "Tréninky",
        minutes: "Minuty",
        distance: "Vzdálenost",
        sprints: "Sprinty",
        topSpeed: "Maximální rychlost",
        accelerations: "Zrychlení",
        extrasDone: { czechPlural($0, one: "1 hotový doplněk", few: "\($0) hotové doplňky", many: "\($0) hotových doplňků") },
        noSessions: "Tento týden žádný záznam.",

        readinessMornings: "Ranní připravenost",
        levelGreen: "Připraven",
        levelOrange: "Ubrat",
        levelRed: "Lehký den",
        levelUnknown: "Bez údajů",
        sleepAverage: { "\($0) za noc v průměru (\(czechPlural($1, one: "1 noc", few: "\($1) noci", many: "\($1) nocí")))" },
        sleepUsual: { "obvykle \($0)" },
        sleepNone: "Tento týden žádná data o spánku.",

        gateMovesOn: { "Splnil jsi \($0) % týdne plánu a připravenost vydržela: příští týden plán pokračuje." },
        gateTooLittle: { "Týden plánu dosáhl \($0) % (dál se jde od \(PlanningNumbers.completionPercent) %): příští týden zopakuje stejnou úroveň." },
        gateRedDays: { czechPlural($0, one: "1 ráno", few: "\($0) rána", many: "\($0) rán") + " s několika signály připravenosti mimo normál: příští týden zopakuje stejnou úroveň." },
        gateEffort: { "Tréninky ti připadaly na \($0) místo obvyklých \($1) z 10: příští týden zopakuje stejnou úroveň." },

        nextWeekEmpty: "Na příští týden není nastavený žádný zápas ani týmový trénink.",
        matchNoOpponent: "Zápas",
        openWeekPlan: "Návrhy na jednotlivé dny",

        highlightTopSpeed: { "Nová maximální rychlost: \($0)" },
        highlightLongestSprint: { "Zatím nejdelší sprint: \($0)" },
        highlightPlan: "Týden plánu splněn: příští týden plán pokračuje",
        highlightActiveWeeks: { czechPlural($0, one: "1 týden", few: "\($0) týdny", many: "\($0) týdnů") + " v řadě s fotbalem" },
        highlightCheckIns: "Ranní dotazník každý den",
        highlightWarmUps: { czechPlural($0, one: "1 rozcvička", few: "\($0) rozcvičky", many: "\($0) rozcviček") + " FIFA 11+" },
        highlightSleep: {
            czechPlural($0, one: "1 noc s aspoň 7 hodinami spánku", few: "\($0) noci, všechny s aspoň 7 hodinami spánku",
                        many: "\($0) nocí, všechny s aspoň 7 hodinami spánku")
        },

        loadValue: { "zátěž \($0)" },
        usual: { "obvykle \($0)" },

        notificationBody: "Pondělí až neděle v kostce a co přinese příští týden.",
        reminderToggle: "Shrnutí týdne",
        reminderFollows: { "Tuto neděli v \($0): po tvém posledním tréninku týdne. Změnou času si ho nastavíš sám." },
        reminderAutomatic: "Po mém posledním tréninku",
        reminderFooter: "V neděli večer: tvůj týden v číslech a co přinese příští týden."
    )
}
