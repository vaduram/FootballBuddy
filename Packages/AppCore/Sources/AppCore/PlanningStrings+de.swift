import Foundation

extension PlanningStrings {
    static let de = PlanningStrings(
        easeOffMornings: "Deine Bereitschaft lag an \(PlanningNumbers.offLimit) oder mehr der letzten \(PlanningNumbers.offWindow) Morgen unter dem Üblichen: eine leichtere Woche, 3 Tage keine harten Extras.",
        easeRedTwoMornings: "Zwei Morgen in Folge weichen mehrere Bereitschaftszeichen ab: diese Woche nur eine Krafteinheit und Mobilität, und kürzer.",
        easeAddBack: "Zwei Wochen unter deiner üblichen Belastung und deine Zeichen sind normal: Diese Woche kommt eine Einheit zurück.",

        baselineOwn: { "Deine Ausgangswoche: etwa \($0) (Anstrengung × Minuten), die Mitte deiner normalen Wochen vor der Pause (\($1) \(simplePlural($1, "Woche", "Wochen")))." },
        baselineTypical: { "Ausgangswoche: etwa \($0), eine typische Amateurwoche (zwei Trainings und ein Spiel). Nach drei normalen Wochen mit der App wird sie deine eigene." },
        weekGoal: { "Diese Woche: etwa \($0)–\($1)." },
        lastWeek: { "Letzte Woche: \($0)." },
        gateMovesOn: { "Letzte Woche hast du \($0) % des Plans geschafft und deine Bereitschaft hielt, also geht der Plan weiter." },
        gateTooLittle: { "Letzte Woche waren es \($0) % des Plans (ab \(PlanningNumbers.completionPercent) % geht es weiter), daher wiederholt diese Woche die Stufe." },
        gateRedDays: { "Letzte Woche wichen an \($0) Morgen mehrere Bereitschaftszeichen ab, daher wiederholt diese Woche die Stufe." },
        gateEffort: { "Deine Trainings fühlten sich wie eine \($0) statt deiner üblichen \($1) von 10 an, daher wiederholt diese Woche die Stufe." },
        taperWeek: "Schlusswoche: etwa \(PlanningNumbers.taperCutLow)–\(PlanningNumbers.taperCutHigh) % weniger Umfang bei gleicher Intensität, damit du frisch startest.",
        driftStart: { "\($0) \(simplePlural($0, "Tag", "Tage")) vor dem Start nichts eingetragen, daher beginnt Woche 1 bei \(PlanningNumbers.driftPercent) % deiner Ausgangswoche statt \(PlanningNumbers.weekOnePercent) %." },
        compressed: "Nur drei Wochen bis zum ersten Spiel: Der Plan behält die leichtere Schlusswoche und hat eine Aufbauwoche weniger.",
        comebackWeekOne: "Woche 1: keine Intervalle und nichts über Anstrengung 6. Ein ganzes Spiel passt ab Woche 2, sobald du zwei Mannschaftstrainings hinter dir hast.",
        fitnessMarker: { "Puls bei \($0) km/h: \($1) → \($2) Schläge/min seit dem Start (niedriger heißt meist fitter)." },
        rechargeWeek: "Eine Woche Pause ist in Ordnung: lockere Bewegung nur, wenn du Lust hast.",
        keepFitWeek: "Zwei kurze harte Einheiten pro Woche halten den Großteil deiner Laufform; in Studien kosteten zwei Wochen völlige Ruhe messbar Fitness.",
        twoMatchWeek: { "Zwei Spiele diese Woche (\($0)): kein zusätzliches Laufen, die Spiele tragen die Belastung. Kraftraum nur an einem Tag mindestens drei Tage von beiden entfernt." },
        lowExposureWeek: "Diese Woche kein Spiel und zuletzt wenig harter Fußball: Eine harte Einheit (Intervalle oder ein Kleinfeldspiel) hält Tempo und Fitness.",
        repeatedWeek: "wiederholt",
        hardSessions: { "inkl. \($0) \(simplePlural($0, "kurzer harter Einheit", "kurzer harter Einheiten"))" },

        reasonTaper: { "Wichtiges Spiel in \($0) \(simplePlural($0, "Tag", "Tagen"))\($1): Die Woche davor zielt auf etwa \(PlanningNumbers.taperPercent) % deiner üblichen Belastung bei gleicher Intensität, also kürzere Einheiten und weniger Extras." },
        reasonTeamCeiling: { "Mannschaftstraining \($0) \(simplePlural($0, "Tag", "Tage")) vor dem Spiel: Geh hin und halte deine eigene Anstrengung bei etwa \($1) % deines härtesten Trainings der Woche." },
        reasonSoloActivation: "Allein: 15–25 Minuten mit 4–6 kurzen Antritten bei Anstrengung 4–5, oder Ruhe.",
        reasonRedTwoMornings: "Zwei Morgen in Folge weichen mehrere Bereitschaftszeichen ab: Mach einen Erholungstag. Die Extras dieser Woche schrumpfen auf eine Krafteinheit und Mobilität.",
        reasonOffMornings: { "Deine Bereitschaft lag an \($0) der letzten \(PlanningNumbers.offWindow) Morgen unter dem Üblichen: eine leichtere Woche, also kein Haupttag und 3 Tage keine harten Extras." },
        reasonAddBack: "Zwei Wochen unter deiner üblichen Belastung und deine Bereitschaftszeichen sind normal: Heute darf es wieder eine härtere Einheit sein.",

        taperTrimmed: { "Gekürzt für das wichtige Spiel: Die 7 Tage davor kämen auf etwa \($0); das Tapering zielt auf etwa \($1)." },
        budgetOverPlan: { "Niedriger als nach dem Tagestyp allein: Mit den noch anstehenden Mannschaftstrainings käme diese Woche auf etwa \($0), der Wochenplan sieht etwa \($1) vor." },
        teamCeiling: { "Mannschaftstraining so nah am Spiel: bis etwa \($0), \($1) % deines Haupttrainingstags." },

        extrasTrend: "3 Tage kein Kraftraum und keine Intervalle: Deine Bereitschaft liegt unter dem Üblichen.",

        extrasAddBack: "Zwei Wochen unter deiner üblichen Belastung und deine Zeichen sind normal: Eine Intervalleinheit bringt die Intensität zurück.",

        importantMatch: "Wichtiges Spiel",
        importantMatchFooter: "Die 7 Tage vor einem wichtigen Spiel zielen auf etwa \(PlanningNumbers.taperPercent) % deiner üblichen Belastung bei gleicher Intensität.",

        warmUpModeTraining: { "Training · \($0) Min." },
        warmUpModeMatch: { "Vor einem Spiel · \($0) Min." },
        warmUpModeSplit: { "Vor dem Training, geteilt · \($0) Min." },
        warmUpModeAfter: { "Nach dem Training · \($0) Min." },
        warmUpFooter: "FIFA 11+ ist das Fußball-Aufwärmprogramm mit der besten Studienlage für Amateurspieler. Zweimal pro Woche vor dem Training; vor einem Spiel nur die Laufteile. Das FIFA-11+-Handbuch zeigt jede Übung.",
        warmUpAfterNote: "Teil 2 nach dem Training, 10 Minuten. Machst du ihn nach den Teilen 1 und 3 vor demselben Training, zählt er als eine der zwei vollen Einheiten; allein zählt er nicht. Eine Studie mit Halbprofis fand, dass die geteilte Version genauso gut wirkte wie alle drei Teile vor dem Training.",
        teamDidWarmUp: "Die Mannschaft hat heute 11+ gemacht",
        teamWarmUpCounted: "Mannschafts-Aufwärmen für heute gezählt",
        postTrainingThisWeek: { "Teil 2 nach dem Training diese Woche: \($0)" },
        levelSuggestion: { "\($0) \(simplePlural($0, "Einheit", "Einheiten")) seit der Wahl dieser Stufe: Versuch Stufe \($1) in Teil 2, wenn du die Technik sauber hältst." },
        lowAdherence: "Drei Wochen weniger als zweimal pro Woche: Versuch es zu Beginn jedes Mannschaftstrainings, oder bitte deinen Trainer, es mit der Mannschaft zu machen.",
        teamLedNoReminders: { "Keine Erinnerungen (\($0)): Deine Mannschaft macht das Aufwärmen meistens." },

        warmUpSummary: "Ein 20-minütiges Aufwärmprogramm mit der besten Studienlage unter den Fußball-Aufwärmprogrammen für Amateure.",
        warmUpHowItWorks: "Die App zählt die vollen Aufwärmprogramme, die du diese Woche als erledigt markierst, auch die von deiner Mannschaft geleiteten; das Ziel sind \(FIFA11Plus.sessionsPerWeek). Vor einem Spiel werden nur die Teile 1 und 3 gemacht, und sie zählen nicht. Mit eingeschalteter Erinnerung erinnert sie dich an Trainingstagen, bis du das Ziel erreichst, aber nicht an einem Wochentag, an dem deine Mannschaft es bei \(FIFA11Plus.teamLedMinimum) der letzten \(FIFA11Plus.teamLedOccasions) Termine geleitet hat. Ein \(FIFA11Plus.postTrainingMinutes)-minütiger Teil 2 nach dem Training wird extra gezählt. Nach \(FIFA11Plus.sessionsPerLevel) Einheiten auf einer Stufe bietet die App die nächste Stufe von Teil 2 an.",
        dayAdviceAddendum: "Vor einem Spiel, das du als wichtig markierst, zielen die 7 Tage davor auf etwa \(PlanningNumbers.taperPercent) % deiner üblichen Belastung bei gleicher Intensität. Beim Mannschaftstraining zwei Tage vor einem Spiel halte deine Anstrengung bei etwa \(PlanningNumbers.mdMinus2Percent) % deines Haupttrainingstags, am Tag davor bei etwa \(PlanningNumbers.mdMinus1Percent) %. Weichen zwei Morgen in Folge mehrere Bereitschaftszeichen ab, ist ein Erholungstag dran; liegt die Bereitschaft an \(PlanningNumbers.offLimit) der letzten \(PlanningNumbers.offWindow) Morgen unter dem Üblichen, gibt es keinen Haupttag und 3 Tage keine harten Extras. Nach \(PlanningNumbers.underLoadDays) Tagen deutlich unter deiner üblichen Belastung mit allen Zeichen normal darf ein freier Tag wieder härter sein.",
        metrics: { PlanningStrings.germanMetrics() }
    )

    static func germanMetrics() -> [MetricExplanation] {
        let n = PlanningNumbers.self
        return [
            MetricExplanation(
                id: "trainingPlan",
                title: "Trainingspläne",
                summary: "Vorbereitungs- und Comeback-Pläne nach deinen eigenen Wochen vor der Pause; sie gehen nur weiter, wenn eine Woche gut lief.",
                what: "Ein Plan legt die Extras jeder Woche fest (Kraft, Laufen, Mobilität) und in der Vorbereitung und nach einer Pause auch ein Belastungsziel für die Woche: Anstrengung × Minuten aus Mannschaftstraining, Spielen und Extras zusammen. Das Ziel ist ein Anteil deiner Ausgangswoche, der Mitte deiner letzten 3–4 normalen Wochen vor der Pause.",
                why: "Nach zwei bis zwölf Wochen Pause verlieren Spieler aerobe Fitness, Sprunghöhe und wiederholte Sprints, und Programme in der Pause gleichen das nur teilweise aus. Vom eigenen Niveau aufzubauen ist sicherer als eine feste Zahl, und eine Woche, die schlecht lief, wiederholt man besser, als sie durchzudrücken.",
                howItWorks: "Vorbereitung: Woche 1 bei etwa \(n.weekOnePercent) % deiner Ausgangswoche (\(n.driftPercent) % nach zehn oder mehr Tagen ohne Eintrag), dann steigend bis \(n.peakPercent) %, jede Woche höchstens 1,3 × der Schnitt der bisherigen Planwochen; die Schlusswoche senkt den Umfang um \(n.taperCutLow)–\(n.taperCutHigh) % und hält die Intensität. Comeback: etwa 50–60 %, 70–80 % und 90–100 % deiner Ausgangswoche. Der Plan geht nur weiter, wenn die letzte Woche \(n.completionPercent) % des Plans (Extras oder Belastung) erreichte, höchstens einen Morgen mit mehreren abweichenden Bereitschaftszeichen hatte und sich deine Trainings um nicht mehr als \(Format.number(PlanProgress.maximumEffortRise, digits: 1, language: .de)) Punkte härter anfühlten als vor der Pause; sonst wiederholt er die Woche. Eine Winterpause beginnt mit ein oder zwei Wochen frei, dann zwei kurze harte Einheiten und ein oder zwei Krafteinheiten pro Woche.",
                whatToDo: "Trag deine Extras ein und bewerte deine Einheiten: Der Plan kann nur beurteilen, was er sieht. Eine wiederholte Woche ist kein Scheitern, sondern der Plan passt sich deinem Tempo an.",
                limits: "Keine Studie legt wöchentliche Steigerungsraten für Amateurfußballer fest, und eine feste 10-%-Regel war in einer Studie mit Laufanfängern nicht besser als ein Standardprogramm. Die Anteile und Bedingungen sind Standardwerte der App. Nach einer Verletzung oder Krankheit richte dich nach Arzt oder Physiotherapeut: Diese Pläne sind für Pausen ohne Verletzung.",
                evidence: "Stark dafür, dass Pausen Fitness kosten und gehaltene Intensität sie bewahrt; schwach für die genauen Anteile und Schwellen."
            ),
        ]
    }
}
