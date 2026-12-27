import Foundation

private func tage(_ n: Int) -> String { "\(n) \(simplePlural(n, "Tag", "Tage"))" }

extension GymStrings {
    static let de = GymStrings(
        title: "Gym-Einheiten",
        intro: "Stell dir eine Einheit nach Körperpartie zusammen. Die Gewichte richten sich danach, wie sich jeder Satz angefühlt hat.",
        buildSet: "Einheit zusammenstellen",
        historyTitle: "Gym-Verlauf",
        noHistory: "Noch keine Gym-Einheit eingetragen.",

        partTitle: "Körperpartie",
        part: { part in
            switch part {
            case .legs: "Beine"
            case .core: "Rumpf"
            case .chest: "Brust"
            case .back: "Rücken"
            case .shoulders: "Schultern"
            case .arms: "Arme"
            case .fullBody: "Ganzkörper"
            }
        },
        variantTitle: "Art",
        variant: { variant in
            switch variant {
            case .strength: "Kraft"
            case .power: "Schnellkraft"
            case .isometric: "Isometrisch"
            case .hypertrophy: "Volumen"
            }
        },
        variantDetail: { variant in
            switch variant {
            case .strength: "Schwer, wenige Wiederholungen: kontrolliert runter, schnell hoch."
            case .power: "So schnell wie möglich, wenig oder kein Gewicht, nie bis zur Erschöpfung."
            case .isometric: "Ohne Bewegung: kurze maximale Drücke oder Halten."
            case .hypertrophy: "Mittleres Gewicht, 8–12 Wiederholungen, kürzere Pausen."
            }
        },
        mechanicsTitle: "Übungen",
        mechanics: { choice in
            switch choice {
            case .mix: "Beides"
            case .compound: "Mehrgelenkig"
            case .isolation: "Isoliert"
            }
        },
        placeTitle: "Wo",
        place: { place in
            switch place {
            case .gym: "Fitnessstudio"
            case .homeDumbbells: "Zu Hause mit Kurzhanteln"
            case .noEquipment: "Ohne Geräte"
            }
        },
        homeNote: "Zu Hause reichen ein Stuhl, eine Stufe und ein Sofa, unter das du die Füße hakst.",
        partsHint: "Wähle eine oder mehrere.",
        timeTitle: "Wie viel Zeit hast du?",
        noTimeLimit: "Ohne Limit",
        minutesChoice: { "\($0) Min." },
        combinedNote: { "In \($0) Min.: Grundübungen, die jede gewählte Partie abdecken." },
        separateNote: "Jede Partie bekommt eigene Übungen.",
        alsoWorks: { "Arbeitet auch mit: \($0)" },
        exercisesTitle: "Deine Einheit",
        setClass: { kind in
            switch kind {
            case .heavyLegs: "Hart für die Beine"
            case .plyometrics: "Sprünge: hart für die Beine"
            case .isometricLegs: "Bein-Isometrie"
            case .lightLegs: "Leichte Beinarbeit"
            case .upperBody: "Oberkörper"
            case .core: "Rumpf"
            }
        },
        window: { "Mindestens \(tage($0)) vor einem Spiel und \(tage($1)) danach." },
        nothingFits: "Für diese Kombination gibt es hier keine Übung. Probier eine andere Art oder einen anderen Ort.",
        start: "Starten",
        swap: "Tauschen",
        remove: "Entfernen",
        minutes: { "Etwa \($0) Min." },
        contacts: { "\($0) \(simplePlural($0, "Bodenkontakt", "Bodenkontakte"))" },
        limitedBy: { "\($0): \($1)" },
        safety: "Kniebeugen und Bankdrücken nur mit Sicherungsablagen oder Partner. Kniebeuge, Kreuzheben, Bankdrücken und Überkopfdrücken nie bis zum Muskelversagen.",

        setsReps: { "\($0) × \($1)" },
        setsSeconds: { "\($0) × \($1) s" },
        setsMeters: { "\($0) × \($1) m" },
        kg: { "\($0) kg" },
        bodyweight: "Körpergewicht",
        rest: { "Pause \(gymRestTime($0, minutes: "Min."))" },
        tempo: { tempo in
            switch tempo {
            case .controlled: "In etwa 2 s runter, schnell hoch"
            case .slowLowering: "In 3 s absenken"
            case .explosive: "So schnell du kannst"
            case .jump: "So hoch oder weit du kannst, leise landen"
            case .maxPush: "Drück so fest und schnell du kannst, als wolltest du die Stange biegen"
            case .hold: "Schwer, aber in guter Position"
            case .steady: "Aufrecht, gleichmäßiges Tempo"
            }
        },
        perHand: "Kurzhantelgewichte gelten pro Hand.",

        swapTitle: { "Statt \($0)" },
        samePattern: "Gleiche Bewegung, andere Ausführung",
        samePart: "Gleiche Körperpartie, andere Bewegung",
        notAgain: "Diese Übung nicht mehr vorschlagen",
        dislikedTitle: "Nicht mehr vorgeschlagen",
        offerAgain: "Wieder vorschlagen",
        difficulty: { "Schwierigkeit \($0) von 3" },
        tool: { tool in
            switch tool {
            case .barbell: "Langhantel"
            case .trapBar: "Trap-Bar"
            case .dumbbell: "Kurzhanteln"
            case .kettlebell: "Kettlebell"
            case .machine: "Maschine"
            case .cable: "Kabelzug"
            case .band: "Band"
            case .medicineBall: "Medizinball"
            case .bodyweight: "Körpergewicht"
            }
        },
        noSwap: "Hier passt keine andere Übung.",

        setOf: { "Satz \($0) von \($1)" },
        suggested: "Vorschlag",
        weight: "Gewicht",
        reps: "Wiederholungen",
        seconds: "Sekunden",
        howWasIt: "Wie war der Satz?",
        rating: { rating in
            switch rating {
            case .easy: "Leicht"
            case .right: "Passend"
            case .hard: "Schwer"
            }
        },
        ratingHint: { rating in
            switch rating {
            case .easy: "Da ging noch viel"
            case .right: "Ein paar gingen noch"
            case .hard: "Am Limit oder nicht geschafft"
            }
        },
        afterEasy: { "\($0) kg: Der letzte Satz war leicht." },
        afterHard: { "\($0) kg: Der letzte Satz war schwer." },
        afterRight: "Gleiches Gewicht: Der letzte Satz passte.",
        calibration: "Beim ersten Mal: leicht anfangen und jeden Satz bewerten. Du kannst das Gewicht jederzeit ändern.",
        fromEstimate: { "Baut auf dem letzten Mal auf (geschätztes Maximum etwa \($0) kg)." },
        topOfRange: "Letztes Mal alle Sätze am oberen Ende: eine Stufe höher.",
        eased: "Letztes Mal war es schwer: etwas leichter.",
        restart: "Zwei Wochen oder länger nicht gemacht: 10 % leichter.",
        bigJump: "Großer Sprung. Wenn es Kniebeuge oder Kreuzheben ist: Sind die Sicherungsablagen eingestellt?",
        logSet: "Satz eintragen",
        undoSet: "Letzten Satz zurücknehmen",
        finish: "Beenden",
        exerciseDone: "Alle Sätze geschafft",
        exerciseOf: { "Übung \($0) von \($1)" },
        nextUp: "Als Nächstes",
        continueSet: "Weiter",
        restOver: "Pause vorbei",
        techniqueQuestion: "Willst du die richtige Technik sehen?",
        lastTime: { "Letztes Mal: \($0)" },
        discard: "Einheit verwerfen",
        discardQuestion: "Diese Einheit verwerfen? Die eingetragenen Sätze werden nicht gespeichert.",
        discardConfirm: "Verwerfen",

        summaryTitle: "Einheit geschafft",
        setsWord: { simplePlural($0, "Satz", "Sätze") },
        effortWord: "Anstrengung",
        coloursNote: "Grün war passend, Orange schwer, Blass leicht.",
        estimate: { "Geschätztes Maximum \($0)–\($1) kg: eine Schätzung aus deinen Sätzen, kein getestetes Maximum." },
        nextTime: { "Nächstes Mal: \($0) kg" },
        nextTimeReps: { "Nächstes Mal: \($0) \(simplePlural($0, "Wiederholung", "Wiederholungen"))" },
        nextTimeSeconds: { "Nächstes Mal: \($0) s" },
        lastSets: "Letzte Sätze",
        workingWeight: "Arbeitsgewicht",
        lighter: "Leichter",
        heavier: "Schwerer",
        estimateTrend: "Geschätztes Maximum (Bereich)",
        sessionsCount: { "\($0) \(simplePlural($0, "Einheit", "Einheiten"))" }
    )
}
