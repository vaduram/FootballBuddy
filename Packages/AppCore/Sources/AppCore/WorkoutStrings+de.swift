import Foundation

private func tage(_ n: Int) -> String { "\(n) \(n == 1 ? "Tag" : "Tage")" }
private func tagen(_ n: Int) -> String { "\(n) \(n == 1 ? "Tag" : "Tagen")" }

extension WorkoutStrings {
    static let de = WorkoutStrings(
        addTraining: "Training hinzufügen",
        whatToDo: "Was möchtest du machen?",
        whatToImprove: "Was möchtest du verbessern?",
        bodyAreasTitle: "Kraft und Gleichgewicht nach Bereich",
        bodyAreasIntro: "Allgemeine Kraft- und Gleichgewichtsprogramme für Fußballer, für alle gleich. Wähl aus, was dir gefällt.",
        fitsToday: "Passt heute",
        anywayNote: "Nur ein Rat: Du kannst es auch heute machen.",
        startAnywayOnWatch: "Trotzdem auf der Watch starten",
        notToday: "Heute nicht",
        insteadToday: "Stattdessen möglich",
        todaySection: "Heute",
        warmUp: "Aufwärmen",
        mainSet: "Hauptteil",
        coolDown: "Auslaufen",
        howItShouldFeel: "Wie es sich anfühlen soll",
        whyItWorks: "Warum es wirkt",
        yourLevel: "Deine Stufe",
        safety: "Sicherheit",
        youNeed: "Du brauchst",
        coolDownNote: "Freiwillig. Auslaufen beschleunigt die Erholung nicht und mindert keinen Muskelkater.",
        safetyNote: "Wenn etwas wehtut, lass die Einheit aus, die diese Stelle belastet. Stechender Schmerz, Schwellung oder Hinken: geh zu Physio oder Arzt.",
        painStopMessage: "Schmerztagebuch: heute nur leichte Erholung. Wenn es anhält, lass es von Fachleuten ansehen.",
        recoveryOptional: "Freiwillig. Studien zeigen nicht, dass leichte Bewegung besser ist als Ruhe.",
        swimmingNote: "Gut für leichte Bewegung und allgemeine Fitness, für die Laufform bringt es aber wenig.",

        matchIn: { "Spiel \($0), in \(tagen($1))." },
        matchTodayHeadline: "Spieltag: heute nichts zusätzlich.",
        matchTomorrowHeadline: "Morgen Spiel: höchstens 15 Minuten Mobilität.",
        dayAfterMatchHeadline: "Tag nach dem Spiel: nur Erholung, und die ist freiwillig.",
        dayAfterShortMatchHeadline: "Tag nach dem Spiel: Erholung oder ein Ausgleich, weil du wenig gespielt hast.",
        noMatchHeadline: "In den nächsten Tagen kein Spiel.",
        hardFitsToday: "Heute passen leichte und harte Einheiten.",
        easyOnlyToday: { "Heute nur leichte Einheiten. \($0)" },
        activityOpen: "Leicht und hart",
        activityEasyOnly: "Nur leicht",
        activityClosed: "Heute nicht",

        activity: { activity in
            switch activity {
            case .running: "Laufen"
            case .gym: "Kraft (Studio oder zu Hause)"
            case .core: "Rumpf"
            case .swimming: "Schwimmen"
            case .cycling: "Radfahren"
            case .mobility: "Mobilität"
            }
        },
        goal: { goal in
            switch goal {
            case .aerobicBase: "Aerobe Grundlage"
            case .vo2max: "VO2max (dein Motor)"
            case .topSpeed: "Höchstgeschwindigkeit"
            case .acceleration: "Antritt"
            case .repeatedSprints: "Wiederholte Sprints"
            case .runRecovery: "Erholung"
            case .legStrength: "Beinkraft"
            case .power: "Schnellkraft und Sprünge"
            case .hamstrings: "Oberschenkelrückseite"
            case .groin: "Leiste (Adduktoren)"
            case .singleLeg: "Einbeinige Kraft und Balance"
            case .homeLegs: "Ohne Studio (zu Hause)"
            case .upperBody: "Oberkörper"
            case .trunkControl: "Rumpfkontrolle"
            case .swimRecovery: "Erholung"
            case .swimFitness: "Allgemeine Fitness"
            case .bikeRecovery: "Erholung"
            case .bikeIntervals: "Intervalle ohne Stoßbelastung"
            case .bikeShortHard: "Kurz und hart"
            case .bikeTopUp: "Ausgleich nach wenig Spielzeit"
            case .mobility: "Mobilität"
            }
        },
        goalDetail: { goal in
            switch goal {
            case .aerobicBase: "Ausdauer, die das ganze Spiel hält."
            case .vo2max: "Harte Intervalle, die deine aerobe Obergrenze anheben."
            case .topSpeed: "Fliegende Sprints; kombiniere sie in derselben Woche mit Beinkraft oder Sprüngen."
            case .acceleration: "Die ersten Schritte: Bergsprints plus Kraft oder Sprünge. Flache Sprints allein reichen nicht."
            case .repeatedSprints: "Immer wieder sprinten nach kurzen Pausen."
            case .runRecovery: "Lockeres Joggen. Um den Beinen die Stöße zu ersparen, gehen auch lockeres Radfahren oder Schwimmen."
            case .legStrength: "Schwere Kniebeugen und Ausfallschritte; die Kurzversion hält die Kraft in der Saison."
            case .power: "Sprünge und Sprungläufe, dazu schwere Beine."
            case .hamstrings: "Nordic Curls; schnelle Sprints sind die andere Hälfte."
            case .groin: "Die Copenhagen-Adduktorenübung."
            case .singleLeg: "Bulgarische Kniebeugen, einbeiniges Kreuzheben und Step-ups."
            case .homeLegs: "Beinkraft mit dem eigenen Körpergewicht zu Hause."
            case .upperBody: "Drücken, Rudern und Klimmzüge."
            case .trunkControl: "Kurzes Rumpftraining. Die Belege für Leistung sind schwach."
            case .swimRecovery: "Lockeres Schwimmen ohne Stöße."
            case .swimFitness: "Schwimmintervalle: ohne Stöße, wenig Übertrag aufs Laufen."
            case .bikeRecovery: "Lockeres Radeln."
            case .bikeIntervals: "4 × 4 Min. auf dem Rad."
            case .bikeShortHard: "30-Sekunden-Sprints auf dem Rad, wenn die Zeit knapp ist."
            case .bikeTopUp: "Wenn du im letzten Spiel unter 45 Minuten gespielt hast."
            case .mobility: "Beweglichkeit und ein lockeres Gefühl."
            }
        },
        workout: germanWorkout,
        exercise: germanExercise,
        workoutClass: { cls in
            switch cls {
            case .recovery: "Erholung"
            case .easy: "Leicht"
            case .lowLeg: "Schont die Beine"
            case .hardMetabolic: "Hart: Ausdauer"
            case .hardNeuromuscular: "Hart: Beine und Tempo"
            case .topUp: "Mittlerer Ausgleich"
            }
        },
        equipment: { item in
            switch item {
            case .gym: "Ein Fitnessstudio"
            case .bike: "Ein Rad oder Rollentrainer"
            case .pool: "Ein Schwimmbad"
            case .partnerOrAnchor: "Ein Partner oder etwas, unter das du die Fersen hakst"
            case .hillOrSled: "Ein Hügel (5–10 %) oder ein Schlitten oder Band"
            case .bench: "Eine Bank, ein Sofa oder ein Partner"
            case .group: "Eine Gruppe für ein Spiel"
            }
        },
        evidence: { level in
            switch level {
            case .a: "Belege: stark (kontrollierte Studien oder Metaanalysen)."
            case .b: "Belege: mittel (Vergleichs- oder Beobachtungsstudien)."
            case .c: "Belege: begrenzt (Übersichten oder Expertenpraxis)."
            case .d: "Belege: eigene Wahl der App (abgeleitet)."
            }
        },
        population: { population in
            switch population {
            case .pro: "Studie mit Profispielern."
            case .semiPro: "Studie mit Halbprofis."
            case .youth: "Studie mit jungen Spielern."
            case .nonFootball: "Studie außerhalb des Fußballs."
            }
        },
        restKind: { kind in
            switch kind {
            case .passive: "im Stehen"
            case .walk: "Gehen"
            case .walkBack: "zurückgehen"
            case .easyJog: "lockeres Traben"
            case .easySpin: "lockeres Treten"
            }
        },
        source: { "Quelle: \($0)" },
        duration: { "\($0) Min." },
        perWeek: { "Bis zu \($0)× pro Woche" },
        onWeekday: { ["am Sonntag", "am Montag", "am Dienstag", "am Mittwoch", "am Donnerstag", "am Freitag", "am Samstag"][(($0 - 1) % 7 + 7) % 7] },
        inDays: { "in \(tagen($0))" },
        nextPossible: { "Frühestens \($0)." },
        notSoon: "Nicht in den nächsten zwei Wochen.",

        unitMinutes: "Min.",
        perSide: "pro Seite",
        perLeg: "pro Bein",
        rest: { "Pause \($0)" },
        betweenSets: { "Zwischen den Sätzen: \($0)" },
        percentMaxHR: { "\($0) % der max. HF" },
        belowPercentMaxHR: { "unter \($0) % der max. HF" },
        bpm: { "\($0) bpm" },
        percentVIFT: { "\($0) % der VIFT" },
        metersIn: { "\($0) m in \($1) s" },
        shuttleNote: "(40-m-Pendel, Wenden eingerechnet)",
        effort: { "Anstrengung \($0)/10" },
        repsInReserve: { "\($0) Wiederholungen in Reserve" },
        percentEffort: { "etwa \($0) % Einsatz" },
        maxIntent: "mit voller Absicht",
        talkTest: "du kannst noch in ganzen Sätzen sprechen",
        lowering: { "in \($0) s absenken" },
        hold: { "\($0) s halten" },
        cadence: { "\($0) U/min" },
        fastNotSprint: "schnell, aber locker, kein Sprint",
        contactsTotal: { "Insgesamt etwa \($0) Bodenkontakte." },

        noVIFT: "Noch kein Ergebnis im 30-15 IFT: richte dich nach der Anstrengung. Nach dem Test berechnet die App deine Strecken.",
        viftBasis: { "Strecken nach deiner VIFT von \($0) (30-15 IFT)." },
        viftOld: { "Dein 30-15 IFT vom \($0) ist älter als 12 Wochen: wiederhole den Test." },
        maxHREstimated: { "Herzfrequenzbereiche aus einer altersbasiert geschätzten max. HF von \($0) bpm; sie kann um etwa 10 bpm abweichen." },
        maxHRMeasured: { "Herzfrequenzbereiche aus deiner max. HF von \($0) bpm." },
        maxHRFallback: { "Herzfrequenzbereiche aus einer angenommenen max. HF von \($0) bpm: Ohne dein Geburtsjahr sind sie nur eine grobe Orientierung." },
        bikeHeartRate: "Auf dem Rad liegt die max. HF oft niedriger als beim Laufen: Erreichst du den Bereich nicht, richte dich nach Anstrengung 8.",
        fitnessTestLink: "Fitnesstest 30-15 IFT",

        level: { "Stufe \($0) von \($1)" },
        levelStart: "Zum ersten Mal: Beginn auf Stufe 1.",
        levelAdvance: "Deine letzten zwei Einheiten liefen gut: eine Stufe höher.",
        levelRepeat: "Wiederhole diese Stufe, bis zwei Einheiten hintereinander passen.",
        levelRestart: "Zwei Wochen oder mehr seit dem letzten Mal: eine Stufe tiefer.",
        levelRestartFirst: "Zwei Wochen oder mehr seit dem letzten Mal: zurück auf Stufe 1.",
        levelTop: "Höchste Stufe: Umfang halten, Tempo oder Last dürfen steigen.",
        deloadWeek: "Leichtere Woche (jede vierte): etwa ein Drittel weniger Umfang, gleiche Intensität.",
        maintenance: "Erhalt: 2 × 5 einmal pro Woche hält die Kraft.",
        speedLite: "Zwei Tage vor dem Spiel nur eine Kurzversion: ein paar flache Antritte mit voller Pause. Dieser Zeitpunkt ist eine Wahl der App, in Studien nicht getestet (abgeleitet).",
        flyingLite: "Zwei Tage vor einem Spiel nur eine kurze Version: 2 oder 3 fliegende Sprints, 20 m Anlauf und dann 10 bis 20 m voll, mit voller Pause. Manche Spitzenvereine laufen so kurz vor dem Spiel einen kurzen Sprint auf Topspeed; die App bietet das als Wahl neben den Antritten an, nicht als Schutz. Dieser Zeitpunkt ist die Wahl der App, in Studien nicht getestet (geschätzt).",

        timingAfterTeam: "Nach dem Mannschaftstraining.",
        timingAfterTeamOrApart: "Nach dem Mannschaftstraining oder mit mindestens 3 Stunden Abstand (besser 6 Stunden).",
        timingAfterTeamWithoutSprints: "Nach dem Mannschaftstraining, und nur wenn es keine Sprints hatte.",
        noteConsiderBike: "Beinkraft in den letzten 24 Stunden: die Radversion schont die Beine. Für die Fußballfitness ist Laufen besser, das Rad ist der Ersatz.",
        noteFirstSessions: "Neue Übung: die ersten zwei Einheiten bleiben auf Stufe 1.",
        noteKeepUpWeek: "Dein Plan hat diese Woche keine Intervalle oder Sprints, weil du mit deiner Liga mithalten willst. Diese Einheit kannst du trotzdem machen.",
        minutesToday: { "Heute \($0) Min." },

        blockPainStop: "Schmerztagebuch: heute nur leichte Erholung. Wenn es anhält, lass es von Fachleuten ansehen.",
        blockSore: { "\($0) ist als schmerzend markiert und diese Einheit belastet die Stelle, also jetzt nicht." },
        blockMatchDay: "Spieltag: nichts zusätzlich.",
        blockMatchTomorrow: "Morgen Spiel: nur bis zu 15 Minuten Mobilität.",
        blockCongested: "Zwei Spiele innerhalb von 4 Tagen: dazwischen nur leichte Arbeit, die die Beine schont.",
        blockTeamAfterMatch: "Mannschaftstraining zwei Tage nach dem Spiel: heute nur Mobilität, Sprunggelenk-Balance oder Rücken und Rumpf.",
        blockDayAfterMatch: "Tag nach dem Spiel: nur Erholung.",
        blockBeforeMatch: { "Braucht \(tage($0)) vor dem Spiel." },
        blockAfterMatch: { "Braucht \(tage($0)) nach dem Spiel." },
        blockNotReadyAfterMatch: "Drei Tage nach einem Spiel nur mit normaler Bereitschaft und Beinen ohne Muskelkater.",
        blockSpeedLite: "Zwei Tage vor dem Spiel eine kurze Tempoeinheit nur bei grüner Bereitschaft und 3 Tagen seit dem letzten Spiel.",
        blockNotShortAppearance: "Nur nach einem Spiel, in dem du unter 45 Minuten gespielt hast.",
        blockTeamDay: "Nicht an einem Tag mit Mannschaftstraining: das deckt es ab.",
        blockTeamCarries: { "Bei \($0) \($0 == 1 ? "Mannschaftstraining" : "Mannschaftstrainings") pro Woche trägt die Mannschaft das harte Laufen." },
        blockJumpsAfterStrength: { "Beinkraft hast du diese Woche schon gemacht: Bei \($0) \($0 == 1 ? "Mannschaftstraining" : "Mannschaftstrainings") pro Woche keine Sprünge zusätzlich." },
        blockReadinessRed: "Mehrere Bereitschaftszeichen sind auffällig: heute nur Erholung.",
        blockReadinessOrange: "Ein Bereitschaftszeichen ist auffällig: heute nichts Hartes.",
        blockShortNight: "Kurze Nacht: heute nichts Hartes.",
        blockSoreLegs: "Muskelkater im heutigen Check-in: heute nichts Hartes.",
        blockRestRecovery: "Ein Ruhetag ist fällig: nur Erholung.",
        blockRestLight: "Die letzte Belastung wirkt noch: heute und morgen nichts Hartes.",
        blockHardStreak: { "\($0) \($0 == 1 ? "harter Tag" : "harte Tage") in Folge: kein weiterer." },
        blockLoadHigh: "Diese Woche liegt deutlich über deiner üblichen Belastung: keine zusätzliche harte Einheit.",
        blockOneHardPerDay: "Drei Tage vor dem Spiel reicht eine harte Zusatzeinheit pro Tag.",
        blockWeeklyLimit: { "Diese Woche schon \($0)-mal: das reicht fürs Erste." },
        blockPreparationOnly: "Nur in einem Vorbereitungsplan: diese vollen Läufe sind hart für die Oberschenkelrückseite.",
        blockWeeklyLimitElevenPlus: { "Diese Woche schon \($0)-mal Nordic, mit dem Nordic aus dem FIFA 11+: das reicht fürs Erste." },
        blockNewExercise: "Neue Übung: die ersten zwei Einheiten brauchen 4 Tage bis zum Spiel.",
        blockAlreadyDone: "Heute schon erledigt.",
        blockPlanComeback: "Dein Plan hat diese Woche keine Intervalle oder Sprints: du steigst schrittweise wieder ein.",
        blockPlanRestWeek: "Dein Plan sieht diese Woche Erholung vor: nichts Hartes.",

        done: "Erledigt",
        howDidItGo: "Wie lief es?",
        minutesLabel: "Minuten",
        effortLabel: "Anstrengung (0–10)",
        targetEffort: { "Ziel-Anstrengung \($0)" },
        save: "Sichern",
        logged: "Als Zusatzeinheit eingetragen: sie zählt zu deiner Belastung und Ermüdung."
    )
}

private let germanWorkout: @Sendable (WorkoutID) -> WorkoutText = { id in
    switch id {
    case .easyRun: WorkoutText(
        "Lockerer Lauf", "Aerobe Grundlage mit wenig Aufwand.",
        "Angenehm: Du kannst die ganze Zeit in ganzen Sätzen sprechen. Wenn nicht, werde langsamer.",
        "Lockeres Laufen bringt aeroben Umfang bei wenig Ermüdung. Für die Spitzenform waren 4 × 4 Intervalle in einer Studie besser als Laufen bei 70 % der max. HF, dieser Lauf ist also für Grundlage und Umfang.")
    case .recoveryJog: WorkoutText(
        "Regenerationslauf", "Leichte Bewegung nach einem Spiel oder harten Tag.",
        "Sehr locker, langsamer als es sich natürlich anfühlt, auf weichem, flachem Boden.",
        "Für alle, die sich lieber bewegen als ruhen. Dass leichte Bewegung dich am nächsten Tag frischer macht als Ruhe, zeigen Studien nicht.")
    case .fourByFour: WorkoutText(
        "Intervalle 4 × 4 Min.", "VO2max und Laufkapazität fürs Spiel.",
        "Der Puls steigt in den ersten 1–2 Minuten jedes Abschnitts; die letzten 2 Minuten liegen bei 90–95 % der max. HF. Am Ende jedes Abschnitts bist du fast leer.",
        "Bei Elite-Junioren hoben 4 × 4 Min. bei 90–95 % der max. HF zweimal pro Woche die VO2max um etwa 6 ml/kg/min und die Laufstrecke im Spiel um 20 %. Bei mäßig trainierten Männern schlugen sie lockeres Laufen.")
    case .fifteenFifteen: WorkoutText(
        "15/15-Läufe", "Aerobe Leistung und Laufen im Wechsel wie im Spiel.",
        "Hart, aber kontrolliert: schnell und locker, kein Sprint. Anstrengung 8–9 am Ende einer Serie. Der Puls hinkt hinterher, richte dich nach den Hütchen.",
        "Läufe von 15 s mit 15 s Pause, zweimal pro Woche in der Saison, steigerten die aerobe Geschwindigkeit um 8 % und verbesserten den 40-m-Sprint. Strecken nach deinem 30-15-IFT-Ergebnis gleichen die Belastung zwischen Spielern an.")
    case .thirtyThirty: WorkoutText(
        "30/30-Pendelläufe", "Aerobe Leistung mit Wenden, näher am Fußball.",
        "Gleichmäßig und hart, Anstrengung etwa 8. Kontrolliert abstoppen und wenden: Die Wenden belasten Leiste und Oberschenkelrückseite.",
        "30-s-Läufe lassen sich nicht bei voller VIFT halten, daher etwa 90–93 % davon. Die Zahlen stammen aus Expertenempfehlungen mit geringer Sicherheit.")
    case .maxSpeed: WorkoutText(
        "Sprints mit Höchsttempo", "Höchstgeschwindigkeit und schnelles Laufen für die Oberschenkelrückseite.",
        "Schnell, aber locker: entspanntes Gesicht und Schultern, volle Pause zwischen den Läufen. Hör auf, wenn ein Lauf langsamer wird oder die Oberschenkelrückseite zieht.",
        "Sprinttraining verbessert die Sprintzeiten, und in einer Studie verlängerten Sprints die Muskelfasern der Oberschenkelrückseite stärker als Nordic Curls. Die Dosis ist eine Wahl der App (abgeleitet).")
    case .acceleration: WorkoutText(
        "Antritt: Bergsprints", "Die ersten 5–20 Meter.",
        "Kurz und explosiv, jede Wiederholung mit voller Absicht, dazwischen volle Erholung. Bergauf oder gegen leichten Widerstand, der dich nur wenig bremst.",
        "Bei Fußballern verbesserten flache Sprints allein die ersten 20 m nicht; Sprints mit Widerstand, Kraft und Sprünge schon. Die Zahl der Sprints ist eine Wahl der App (abgeleitet).")
    case .repeatedSprints: WorkoutText(
        "Wiederholte Sprints", "Nach kurzen Pausen wieder sprinten.",
        "Jede Wiederholung voll, Anstrengung 9 am Ende einer Serie. Brich die Serie ab, wenn du deutlich langsamer wirst.",
        "Programme mit kurzen Sprints und kurzen Pausen verbesserten die Wiederholungssprintfähigkeit und das intermittierende Laufen. Kombiniere in anderen Wochen Einzelsprints und Intervalle.")
    case .sprintEndurance: WorkoutText(
        "Volle 20-s-Läufe", "Sprintausdauer: wiederholte volle Läufe mit langer Pause.",
        "Voll, Anstrengung 10, mit 2 Minuten Pause. Nur ohne Beschwerden an der Oberschenkelrückseite. Brich die Einheit ab, wenn ein Lauf langsamer wird oder die Oberschenkelrückseite spannt.",
        "In einer kleinen Studie mit 13 jungen Profis verbesserten 6 bis 8 volle Läufe über 20 s mit 2 Minuten Pause das wiederholte Sprinten und das intermittierende Laufen mehr als dieselben Läufe mit 40 s Pause. Eine zweite kleine Studie, mit 30-s-Läufen bei Universitätsspielern, verbesserte beides ebenfalls. Hart für die Hamstrings, deshalb nur in der Vorbereitung. In den Studien waren es zwei bis drei Einheiten pro Woche; einmal pro Woche ist die Wahl der App (geschätzt).")
    case .sprintIntervals: WorkoutText(
        "30-s-Bergintervalle", "Harte aerobe und anaerobe Einheit in wenig Zeit.",
        "Fast maximal, Anstrengung 9–10, dazwischen langes Gehen. Belastet die Oberschenkelrückseite: die Radversion ist schonender.",
        "Wiederholte 30-s-Maximalbelastungen hoben die VO2max etwa so stark wie längeres mittleres Training, in weniger Zeit. Wiederholungen und Pausen sind übliche Werte (abgeleitet).")
    case .smallSidedGame: WorkoutText(
        "Spiel in Kleingruppen", "Aerobe Leistung mit Ball, und Spaß.",
        "Abschnitte von 4 Minuten in hohem Tempo, Anstrengung 7–8. Kleines Feld, damit alle in Bewegung bleiben.",
        "Kleinfeldspiele bei 90–95 % der max. HF verbesserten Ausdauer und Laufleistung im Spiel so stark wie Laufintervalle.")
    case .heavyLegs: WorkoutText(
        "Schwere Beinkraft", "Maximalkraft der Beine für Sprint und Sprung.",
        "Schwer, aber sauber: beende jeden Satz mit 1–2 guten Wiederholungen in Reserve. Hoch so schnell wie möglich, kontrolliert absenken. In den ersten zwei Wochen 3 Wiederholungen in Reserve.",
        "Schwere halbe Kniebeugen zweimal pro Woche über 8 Wochen steigerten die Maximalkraft um 52 % und verbesserten 10-m-Sprint und Sprunghöhe. Leg 2,5–5 kg drauf, wenn alle Sätze mit 2 Wiederholungen in Reserve gehen.")
    case .minimalLegs: WorkoutText(
        "Kurze Beinkraft (20 Min.)", "Kraft in der Saison halten, mit wenig Ermüdung.",
        "Dieselbe schwere Last wie vorher, nur weniger Sätze. 2 Wiederholungen in Reserve.",
        "Eine Einheit pro Woche hielt Kraft, Sprint und Sprung 12 Wochen lang, eine alle zwei Wochen nicht. Ein Satz pro Übung kann reichen, solange die Last schwer bleibt.")
    case .plyometrics: WorkoutText(
        "Sprünge und Sprungläufe", "Sprunghöhe, kurze Sprints und Explosivität.",
        "Jeder Sprung mit voller Absicht, leise landen. Hör auf, wenn die Sprünge sichtbar niedriger werden. Auf Rasen oder Kunstrasen und ausgeruht.",
        "Bei erwachsenen Fußballern verbesserte Sprungtraining Sprunghöhe und 20-m-Sprint (Studien geringer Qualität). Etwa 80 Sprünge pro Einheit, ein- bis zweimal pro Woche, wirkten in Fußballstudien.")
    case .nordic: WorkoutText(
        "Nordic Hamstring", "Kraft in der Oberschenkelrückseite.",
        "Knie dich hin, die Knöchel werden gehalten, Hüfte leicht gebeugt und fest. Lass dich so langsam wie möglich nach vorn sinken, fang dich mit den Händen ab und drück dich zurück. Muskelkater in den Tagen danach ist am Anfang normal.",
        "Kann das Risiko von Verletzungen der Oberschenkelrückseite senken: In einer Studie mit Amateuren hatten Teams, die die Übung machten, weniger davon; die Gesamtlage ist aber gemischt. Wenig Umfang baut etwa so viel Kraft auf wie viel.")
    case .copenhagen: WorkoutText(
        "Copenhagen-Adduktoren", "Kraft an der Innenseite des Oberschenkels (Leiste).",
        "Langsam absenken, etwa 3 Sekunden. Hör auf, bevor es wehtut. Geh zur nächsten Stufe, wenn 2 × 10 pro Seite kontrolliert gehen.",
        "Weniger Leistenprobleme in einer Studie mit Halbprofis: Spieler aus Teams mit der Übung meldeten sie seltener (13,5 % gegenüber 21,3 %). Eine Garantie für dich ist das nicht.")
    case .singleLeg: WorkoutText(
        "Einbeinige Kraft", "Kraft und Balance auf einem Bein; eine Alternative zu Kniebeugen.",
        "Beende jeden Satz 1–2 Wiederholungen vor dem Versagen. Knie über den Zehen.",
        "Bulgarische Kniebeugen brachten dieselben Zuwächse bei Kraft, Sprint und Richtungswechsel wie Kniebeugen mit der Langhantel.")
    case .homeLegs: WorkoutText(
        "Beinkraft zu Hause", "Eine Beineinheit ohne Geräte.",
        "Beende jeden Satz 1–3 Wiederholungen vor dem Versagen, langsam absenken. Schwerer: mehr Wiederholungen, langsamer, dann ein Rucksack.",
        "In Verletzungsstudien zeigten Kraftprogramme die größten Effekte aller Übungsarten, und mit dem FIFA 11+, das aus ähnlichen Übungen besteht, gab es im Freizeitfußball weniger Verletzungen. Genau dieser Zirkel ist nicht getestet.")
    case .upperBody: WorkoutText(
        "Oberkörper und Rumpf", "Allgemeine Kraft, Ball abschirmen und Zweikämpfe.",
        "1–3 Wiederholungen in Reserve. Kostet die Beine kaum etwas.",
        "Erwachsene sollen mindestens zweimal pro Woche ihre Muskeln kräftigen (WHO). Dass Oberkörpertraining allein die Fußballleistung verbessert, ist nicht belegt.")
    case .coreCircuit: WorkoutText(
        "Fußball-Rumpfzirkel", "Rumpf- und Hüftkontrolle.",
        "Saubere Technik statt langer Haltezeiten, Anstrengung 4–5. Lass jede Übung weg, die sich nicht gut anfühlt.",
        "Ehrlich gesagt: In Übersichten bringt Rumpftraining nur kleine Leistungsgewinne, und die Fußballstudien sind von geringer Qualität. Es ist eine günstige Ergänzung mit wenig Risiko; Planks gehören zum FIFA 11+.")
    case .loadedTrunk: WorkoutText(
        "Rumpf mit Last", "Rumpfkraft unter Last.",
        "Schwer genug, dass es arbeitet, aber nie auf Kosten der Technik; Anstrengung 6–7.",
        "Fußball verlangt vom Rumpf Kraft unter Last, die leichtes Rumpftraining nicht trainiert. Bei jungen Elitespielern verbesserte Rumpfkrafttraining Rumpfkraft und kurze Sprints leicht (ohne Vergleichsgruppe).")
    case .easySwim: WorkoutText(
        "Lockeres Schwimmen", "Leichte Bewegung ohne Stöße.",
        "Ruhige Atmung, Anstrengung 2–3, beliebige Lagen.",
        "Für das Wohlgefühl und wenig Belastung. Keine Studie hat Schwimmen als Erholung für Fußballer getestet.")
    case .easySpin: WorkoutText(
        "Lockeres Radeln", "Leichte Bewegung ohne Stöße.",
        "Wenig Widerstand, schnelle Trittfrequenz, Anstrengung 2–3.",
        "Radfahren minderte, anders als Laufen, die Kraftzuwächse bei gleichzeitigem Krafttraining nicht. Dass leichte Bewegung frischer macht, ist nicht belegt.")
    case .bikeFourByFour: WorkoutText(
        "Rad 4 × 4 Min.", "VO2max ohne die Stöße des Laufens.",
        "Die letzten 2 Minuten jedes Abschnitts bei 90–95 % der max. HF, oder die höchste Leistung, die du 4 Minuten hältst.",
        "Der 4 × 4-Reiz hebt die VO2max, und Radfahren stört die Kraft weniger als Laufen. Die Ausdauer vom Rad überträgt sich nur teilweise aufs Laufen.")
    case .bikeSprints: WorkoutText(
        "Radsprints", "Eine harte Einheit in wenig Zeit.",
        "30 s voll, dann 4 Minuten ganz locker treten. Neu dabei: beginn mit 3 Sprints.",
        "Wiederholte 30-s-Maximalbelastungen hoben die VO2max etwa so stark wie längeres mittleres Training, in weniger Zeit.")
    case .topUp: WorkoutText(
        "Ausgleich nach wenig Spielzeit", "Einen Teil der verpassten Spielbelastung nachholen.",
        "Harte Minuten mit Anstrengung 7, dazwischen leichte: insgesamt mittelhart, nicht erschöpfend.",
        "Profiteams geben Einwechselspielern am Tag nach dem Spiel eine Zusatzeinheit. Das Protokoll ist eine Wahl der App (abgeleitet).")
    case .swimIntervals: WorkoutText(
        "Schwimmintervalle", "Allgemeine Fitness ohne Stöße.",
        "50 m hart mit Anstrengung 7–8, dann 30 s Pause.",
        "In einer Studie hoben Schwimmintervalle die Schwimm-, aber nicht die Laufausdauer. Sie halten die allgemeine Fitness, ersetzen aber keine Laufintervalle.")
    case .mobility: WorkoutText(
        "Mobilität", "Beweglichkeit und ein lockeres Gefühl.",
        "Leicht und angenehm, Anstrengung 1–2. Am Tag vor dem Spiel kurz und dynamisch, ohne lange Haltezeiten.",
        "Für das Wohlgefühl und die Routine. Dehnen senkte in Studien die Verletzungen nicht, deshalb behauptet die App das auch nicht.")
    case .ankleBalance: WorkoutText(
        "Sprunggelenk-Balance", "Gleichgewicht und Kontrolle im Sprunggelenk.",
        "Steh aufrecht auf einem Bein, Knie leicht gebeugt. Geh zur schwereren Version, wenn du sicher stehst.",
        "In einer Studie mit Spielern, die schon einmal umgeknickt waren, knickten die mit einem 8-wöchigen Balanceprogramm zu Hause seltener erneut um (22 % gegenüber 33 %). Eine Garantie für dich ist das nicht.")
    case .calfStrength: WorkoutText(
        "Waden- und Achillessehnenkraft", "Kraft in Waden und Achillessehne.",
        "Langsam und über den vollen Bewegungsumfang. Nimm einen Rucksack dazu, wenn 3 × 15 leicht gehen.",
        "Übungen und Dosis stammen aus veröffentlichten Wadenbelastungsprogrammen. Für Spieler ohne Beschwerden sind sie allgemeines Krafttraining; keine Studie hat sie auf weniger Verletzungen getestet.")
    case .kneeStrength: WorkoutText(
        "Kraft rund ums Knie", "Beinkraft rund ums Knie.",
        "Langsam, 3 s runter und 3 s hoch, Knie über den Zehen. Nimm einen Rucksack dazu, wenn 3 × 10 leicht gehen.",
        "Allgemeine Beinkraft für Fußballer. Mit dem FIFA 11+, das ähnliche Übungen enthält, gab es im Freizeitfußball weniger Verletzungen; diese Heimversion ist nicht getestet.")
    case .backTrunk: WorkoutText(
        "Rücken und Rumpf", "Kraft und Beweglichkeit von Rumpf und Hüfte.",
        "Langsam und kontrolliert, Anstrengung 2–4. Haltezeiten und Wiederholungen alle 2 Wochen um etwa 20 % steigern.",
        "Übersichten zu Rückenübungen fanden keine Art klar besser als eine andere, deshalb ist dieses Programm kurz und einfach.")
    case .homeRoutine: WorkoutText(
        "Kraft zu Hause",
        "Allgemeine Kraft und Gleichgewicht für die Bereiche, die du wählst.",
        "Beende jeden Satz mit 2–3 Wiederholungen Reserve, Anstrengung 3–5.",
        "Studien mit gesunden Erwachsenen zeigen, dass Training mit Band und zu Hause Kraft aufbaut. Genau diese Mischung ist nicht geprüft.")
    case .ownRun: WorkoutText(
        "Eigener Lauf", "Ein Lauf, den du selbst einstellst.",
        "So, wie du ihn geplant hast.",
        "Deine Wahl: Er zählt wie jeder Lauf und wird nie gesperrt.")
    }
}

private let germanExercise: @Sendable (Exercise) -> String = { exercise in
    switch exercise {
    case .easyJogOrBike: "Lockeres Traben oder Radeln"
    case .dynamicDrills: "Lauf-ABC: Skippings, Ausfallschritte mit Drehung, Beinschwingen, Kniehebelauf"
    case .progressiveRuns: "Steigerungsläufe mit etwa 60, 75 und 90 % Einsatz"
    case .buildUps: "Anläufe"
    case .warmUpSets: "Aufwärmsätze mit weniger Gewicht"
    case .submaxJumps: "Lockere Probesprünge"
    case .armShoulderWarmUp: "Arme und Schultern aufwärmen"
    case .easyCoolDown: "Lockeres Traben, Gehen oder Radeln"
    case .walk: "Gehen"
    case .easySpin: "Lockeres Radeln"
    case .easySwim: "Lockeres Schwimmen, Lagen wechseln"
    case .waterWalking: "Gehen im Wasser oder Mobilität"
    case .easyRun: "Lockerer Dauerlauf"
    case .recoveryJog: "Sehr lockeres Traben"
    case .hardRun: "Harter Lauf (bergauf oder flach)"
    case .run15: "Serien aus 15-s-Läufen mit 15 s Pause"
    case .shuttle30: "Serien aus 30-s-Pendelläufen (40 m) mit 30 s Pause"
    case .flyingSprint: "Sprint: 20 m Anlauf, dann voll"
    case .hillSprint: "Bergsprint oder Sprint mit Widerstand"
    case .freeSprint: "Sprint aus verschiedenen Starts (stehend, seitlich, aus dem Traben)"
    case .flatAcceleration: "Flacher Antritt"
    case .repeatedSprint: "Voller Sprint, Start alle 20–25 s"
    case .uphillRun: "Fast maximaler Lauf bergauf"
    case .allOutRun: "Voller Lauf, 20 s"
    case .smallSidedGame: "Kleinfeldspiel, 3 gegen 3 bis 5 gegen 5"
    case .strides: "Steigerungen"
    case .squat: "Halbe oder tiefe Kniebeuge, oder Trap-Bar-Kreuzheben"
    case .splitSquatRearFoot: "Bulgarische Kniebeuge (hinterer Fuß erhöht)"
    case .nordic: "Nordic Hamstring"
    case .standingCalfRaise: "Wadenheben im Stand"
    case .splitSquat: "Ausfallschritt-Kniebeuge"
    case .countermovementJump: "Strecksprung mit Ausholbewegung"
    case .broadJump: "Standweitsprung"
    case .lateralBound: "Seitlicher Sprung"
    case .pogoHops: "Fußgelenksprünge"
    case .singleLegHop: "Einbeiniger Sprung nach vorn"
    case .sideLyingAdduction: "Adduktion in Seitenlage (unteres Bein heben)"
    case .copenhagenShort: "Copenhagen-Seitstütz, Knie auf der Bank"
    case .copenhagenLong: "Copenhagen-Seitstütz, Knöchel auf der Bank"
    case .singleLegDeadlift: "Einbeiniges rumänisches Kreuzheben"
    case .stepUp: "Step-up"
    case .singleLegCalfRaise: "Einbeiniges Wadenheben"
    case .singleLegBridge: "Einbeinige Hüftbrücke"
    case .squatJump: "Hocksprung"
    case .benchPress: "Bankdrücken oder Liegestütze"
    case .row: "Rudern (Kurzhantel, Kabel oder unter der Stange)"
    case .chinUp: "Klimmzüge oder Latziehen"
    case .overheadPress: "Schulterdrücken"
    case .coreCircuit: "Fußball-Rumpfzirkel"
    case .frontPlank: "Unterarmstütz"
    case .sidePlank: "Seitstütz"
    case .birdDog: "Bird-Dog (Vierfüßlerstand, Arm und Bein diagonal)"
    case .deadBug: "Dead Bug (Rückenlage, Arm und Bein diagonal)"
    case .singleLegBalance: "Einbeinstand"
    case .pallofPress: "Pallof Press"
    case .suitcaseCarry: "Einarmiges Tragen (schwer)"
    case .rollout: "Rollout mit Bauchroller oder Ball"
    case .rotationalThrow: "Rotationswurf (Kabel oder Medizinball)"
    case .hardSwim: "Hartes Schwimmen"
    case .hardBike: "Harter Abschnitt auf dem Rad"
    case .bikeSprint: "Voller Radsprint"
    case .hardMinute: "Harte Minute (Rad oder Lauf)"
    case .hipStretches: "Dehnen von Hüftbeugern und Adduktoren"
    case .thoracicRotation: "Rotation der Brustwirbelsäule"
    case .ankleMobility: "Mobilität der Sprunggelenke"
    case .gluteBridge: "Hüftbrücke"
    case .legSwings: "Beinschwingen"
    case .oneLegStance: "Einbeinstand, Knie leicht gebeugt"
    case .oneLegStanceEyesClosed: "Einbeinstand mit geschlossenen Augen"
    case .oneLegStanceCushion: "Einbeinstand auf Kissen oder Balancebrett"
    case .calfRaise: "Wadenheben beidbeinig"
    case .smallHops: "Kleine einbeinige Hüpfer auf der Stelle"
    case .stepCalfRaise: "Einbeiniges Wadenheben an der Stufenkante"
    case .slowLowering: "Auf zwei Beinen hoch, auf einem langsam ab"
    case .seatedCalfRaise: "Wadenheben im Sitzen, Rucksack auf den Knien"
    case .reboundCalfRaise: "Schnelle federnde Wadenheber"
    case .wallSit: "Wandsitzen, Knie etwa 60°"
    case .stepDown: "Step-down von einer niedrigen Stufe"
    case .catCamel: "Katze–Kuh"
    case .backSquat: "Kniebeuge mit Langhantel"
    case .gobletSquat: "Goblet Squat (Kurzhantel vor der Brust)"
    case .legPress: "Beinpresse"
    case .isoSquatPins: "Isometrische Kniebeuge gegen die Ablagen"
    case .legExtension: "Beinstrecker (Maschine)"
    case .boxJump: "Box Jump (Sprung auf die Box)"
    case .trapBarJump: "Trap-Bar-Sprung"
    case .trapBarDeadlift: "Kreuzheben mit Trap-Bar"
    case .romanianDeadlift: "Rumänisches Kreuzheben"
    case .hipThrust: "Hip Thrust (Rücken auf der Bank)"
    case .kettlebellSwing: "Kettlebell-Swing"
    case .isoMidThighPull: "Isometrischer Zug auf Oberschenkelhöhe"
    case .reverseLunge: "Ausfallschritt rückwärts"
    case .forwardLunge: "Ausfallschritt vorwärts"
    case .splitSquatHold: "Halten im Ausfallschritt"
    case .splitSquatJump: "Ausfallschrittsprünge"
    case .lyingLegCurl: "Beinbeuger liegend (Maschine)"
    case .copenhagenHold: "Copenhagen halten"
    case .calfRaiseHold: "Wadenheben halten"
    case .hollowHold: "Hollow Hold"
    case .pallofHold: "Pallof halten"
    case .cableWoodchop: "Holzhacker am Kabelzug"
    case .medBallSlam: "Medizinball-Slam"
    case .barbellBenchPress: "Bankdrücken (Langhantel)"
    case .dumbbellBenchPress: "Kurzhantel-Bankdrücken"
    case .inclineDumbbellPress: "Schrägbankdrücken mit Kurzhanteln"
    case .pushUp: "Liegestütz"
    case .plyoPushUp: "Plyometrischer Liegestütz"
    case .medBallChestPass: "Medizinball-Brustpass"
    case .pushUpHold: "Liegestütz halten"
    case .chestFly: "Fliegende (Kurzhanteln oder Kabelzug)"
    case .dips: "Dips am Barren"
    case .pullUp: "Klimmzug (Ober- oder Untergriff)"
    case .latPulldown: "Latziehen"
    case .chinUpHold: "Klimmzug halten"
    case .barbellRow: "Langhantelrudern vorgebeugt"
    case .dumbbellRow: "Einarmiges Kurzhantelrudern"
    case .seatedCableRow: "Rudern am Kabelzug sitzend"
    case .invertedRow: "Umgekehrtes Rudern (unter einer Stange)"
    case .dumbbellShoulderPress: "Schulterdrücken mit Kurzhanteln"
    case .pushPress: "Push Press (Drücken mit Beinschwung)"
    case .lateralRaise: "Seitheben mit Kurzhanteln"
    case .facePull: "Face Pull (Seil zum Gesicht)"
    case .bandPullApart: "Band auseinanderziehen"
    case .underhandChinUp: "Klimmzug im Untergriff"
    case .closeGripPushUp: "Enge Liegestütze"
    case .bicepsCurl: "Bizepscurl mit Kurzhanteln"
    case .hammerCurl: "Hammercurl"
    case .tricepsPushdown: "Trizepsdrücken am Kabel oder Band"
    case .overheadTricepsExtension: "Trizepsstrecken über Kopf"
    case .ankleEversionPress: "Fuß nach außen drücken, ohne Bewegung"
    case .ankleEversionBand: "Fuß mit Band nach außen drehen"
    case .adductorSqueeze: "Knie zusammendrücken in Rückenlage"
    case .bandAdduction: "Bein mit Band im Stand heranziehen"
    case .sideLyingAbduction: "Oberes Bein in Seitlage anheben"
    case .bandSideWalk: "Seitschritte mit Miniband"
    case .bridgeWalkout: "Brücke mit kleinen Fersenschritten"
    case .slidingLegCurl: "Beinbeugen gleitend auf einem Handtuch"
    case .bandLegCurl: "Beinbeugen in Bauchlage mit Miniband"
    }
}
