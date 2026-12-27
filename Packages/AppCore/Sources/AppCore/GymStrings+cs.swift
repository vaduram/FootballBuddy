import Foundation

private func dny(_ n: Int) -> String { "\(n) \(czechPlural(n, one: "den", few: "dny", many: "dní"))" }

extension GymStrings {
    static let cs = GymStrings(
        title: "Tréninky v posilovně",
        intro: "Sestav si trénink podle partie. Váhy se řídí tím, jak ti šla každá série.",
        buildSet: "Sestavit trénink",
        historyTitle: "Historie posilovny",
        noHistory: "Zatím žádný zapsaný trénink v posilovně.",

        partTitle: "Partie",
        part: { part in
            switch part {
            case .legs: "Nohy"
            case .core: "Střed těla"
            case .chest: "Prsa"
            case .back: "Záda"
            case .shoulders: "Ramena"
            case .arms: "Ruce"
            case .fullBody: "Celé tělo"
            }
        },
        variantTitle: "Varianta",
        variant: { variant in
            switch variant {
            case .strength: "Silově"
            case .power: "Dynamicky"
            case .isometric: "Izometricky"
            case .hypertrophy: "Objemově"
            }
        },
        variantDetail: { variant in
            switch variant {
            case .strength: "Těžká váha, málo opakování: dolů kontrolovaně, nahoru rychle."
            case .power: "Co nejrychleji, malá nebo žádná zátěž, nikdy do vyčerpání."
            case .isometric: "Bez pohybu: krátké maximální zatlačení nebo výdrže."
            case .hypertrophy: "Střední váha, 8–12 opakování, kratší pauzy."
            }
        },
        mechanicsTitle: "Cviky",
        mechanics: { choice in
            switch choice {
            case .mix: "Obojí"
            case .compound: "Vícekloubové"
            case .isolation: "Izolované"
            }
        },
        placeTitle: "Kde",
        place: { place in
            switch place {
            case .gym: "Posilovna"
            case .homeDumbbells: "Doma s jednoručkami"
            case .noEquipment: "Bez vybavení"
            }
        },
        homeNote: "Doma poslouží židle, schod a gauč, pod který zaklesneš nohy.",
        partsHint: "Vyber jednu nebo víc.",
        timeTitle: "Kolik máš času?",
        noTimeLimit: "Bez limitu",
        minutesChoice: { "\($0) min" },
        combinedNote: { "Na \($0) min: složené cviky, které pokryjí všechny vybrané partie." },
        separateNote: "Každá partie má své cviky.",
        alsoWorks: { "Zapojí se i: \($0)" },
        exercisesTitle: "Tvůj trénink",
        setClass: { kind in
            switch kind {
            case .heavyLegs: "Těžké na nohy"
            case .plyometrics: "Skoky: těžké na nohy"
            case .isometricLegs: "Izometrie nohou"
            case .lightLegs: "Lehčí práce nohou"
            case .upperBody: "Horní polovina těla"
            case .core: "Střed těla"
            }
        },
        window: { "Nejméně \(dny($0)) před zápasem a \(dny($1)) po zápase." },
        nothingFits: "Na tuhle kombinaci tu v katalogu nic není. Zkus jinou variantu nebo místo.",
        start: "Začít",
        swap: "Vyměnit",
        remove: "Odebrat",
        minutes: { "Asi \($0) min" },
        contacts: { "\($0) \(czechPlural($0, one: "dopad", few: "dopady", many: "dopadů"))" },
        limitedBy: { "\($0): \($1)" },
        safety: "Dřep a bench jen se zarážkami nebo s jistícím. U dřepu, mrtvého tahu, benche a tlaku nad hlavu nikdy do selhání.",

        setsReps: { "\($0) × \($1)" },
        setsSeconds: { "\($0) × \($1) s" },
        setsMeters: { "\($0) × \($1) m" },
        kg: { "\($0) kg" },
        bodyweight: "Vlastní váha",
        rest: { "Pauza \(gymRestTime($0))" },
        tempo: { tempo in
            switch tempo {
            case .controlled: "Dolů asi 2 s, nahoru rychle"
            case .slowLowering: "Spouštěj 3 s"
            case .explosive: "Co nejrychleji"
            case .jump: "Co nejvýš nebo nejdál, měkký dopad"
            case .maxPush: "Zatlač naplno a co nejrychleji, jako bys chtěl tyč ohnout"
            case .hold: "Těžké, ale v dobré poloze"
            case .steady: "Vzpřímeně, klidným krokem"
            }
        },
        perHand: "Váha jednoruček je na jednu ruku.",

        swapTitle: { "Místo: \($0)" },
        samePattern: "Stejný pohyb, jiné provedení",
        samePart: "Stejná partie, jiný pohyb",
        notAgain: "Tenhle cvik už nenabízet",
        dislikedTitle: "Už nenabízené",
        offerAgain: "Zase nabízet",
        difficulty: { "Obtížnost \($0) ze 3" },
        tool: { tool in
            switch tool {
            case .barbell: "Velká činka"
            case .trapBar: "Trap bar"
            case .dumbbell: "Jednoručky"
            case .kettlebell: "Kettlebell"
            case .machine: "Stroj"
            case .cable: "Kladka"
            case .band: "Guma"
            case .medicineBall: "Medicinbal"
            case .bodyweight: "Vlastní váha"
            }
        },
        noSwap: "Jiný cvik se sem nehodí.",

        setOf: { "Série \($0) z \($1)" },
        suggested: "Návrh",
        weight: "Váha",
        reps: "Opakování",
        seconds: "Sekundy",
        howWasIt: "Jak šla série?",
        rating: { rating in
            switch rating {
            case .easy: "Lehké"
            case .right: "Akorát"
            case .hard: "Těžké"
            }
        },
        ratingHint: { rating in
            switch rating {
            case .easy: "Ještě dost by šlo"
            case .right: "Pár by ještě šlo"
            case .hard: "Na hraně, nebo jsem to nedal"
            }
        },
        afterEasy: { "\($0) kg: minulá série byla lehká." },
        afterHard: { "\($0) kg: minulá série byla těžká." },
        afterRight: "Stejná váha: minulá série byla akorát.",
        calibration: "Poprvé: začni lehce a ohodnoť každou sérii. Váhu můžeš kdykoli změnit.",
        fromEstimate: { "Navazuje na minulý trénink (odhad maxima asi \($0) kg)." },
        topOfRange: "Minule všechny série na horní hranici: o krok výš.",
        eased: "Minule to bylo těžké: o něco lehčí.",
        restart: "Dva týdny a déle bez cviku: o 10 % lehčí.",
        bigJump: "Velký skok. Pokud je to dřep nebo mrtvý tah, máš nastavené zarážky?",
        logSet: "Zapsat sérii",
        undoSet: "Vrátit poslední sérii",
        finish: "Dokončit",
        exerciseDone: "Všechny série hotové",
        exerciseOf: { "Cvik \($0) z \($1)" },
        nextUp: "Další",
        continueSet: "Pokračovat",
        restOver: "Pauza skončila",
        techniqueQuestion: "Chceš se podívat na správnou techniku?",
        lastTime: { "Minule: \($0)" },
        discard: "Zahodit trénink",
        discardQuestion: "Zahodit tento trénink? Zapsané série se neuloží.",
        discardConfirm: "Zahodit",

        summaryTitle: "Trénink hotový",
        setsWord: { czechPlural($0, one: "série", few: "série", many: "sérií") },
        effortWord: "námaha",
        coloursNote: "Zelená tak akorát, oranžová těžká, světlá lehká.",
        estimate: { "Odhad maxima \($0)–\($1) kg: odhad z tvých sérií, ne změřené maximum." },
        nextTime: { "Příště: \($0) kg" },
        nextTimeReps: { "Příště: \($0) opakování" },
        nextTimeSeconds: { "Příště: \($0) s" },
        lastSets: "Poslední série",
        workingWeight: "Pracovní váha",
        lighter: "Lehčí",
        heavier: "Těžší",
        estimateTrend: "Odhad maxima (rozsah)",
        sessionsCount: { "\($0) \(czechPlural($0, one: "trénink", few: "tréninky", many: "tréninků"))" }
    )
}
