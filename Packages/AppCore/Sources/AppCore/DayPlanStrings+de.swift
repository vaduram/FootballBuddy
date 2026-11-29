import Foundation

private func nights(_ n: Int) -> String { n == 1 ? "1 Nacht" : "\(n) Nächte" }
private func nightsDative(_ n: Int) -> String { n == 1 ? "1 Nacht" : "\(n) Nächten" }
private func sessions(_ n: Int) -> String { n == 1 ? "1 Einheit" : "\(n) Einheiten" }

extension DayPlanStrings {
    static let de = DayPlanStrings(
        clock: { hour, minute in "\(hour):\(minute < 10 ? "0" : "")\(minute)" },

        targetRange: { "Belastung heute \($0)–\($1)" },
        targetRest: { "Pause oder Belastung bis \($0)" },
        targetHint: { "zum Beispiel \($0) Min. mit Anstrengung \($1)–\($2)" },
        targetRestHint: { "oder bis \($0) Min. ganz locker (Anstrengung 1–2)" },
        basisSameDay: { "Nach deiner üblichen Belastung an so einem Tag (\(sessions($0)))." },
        basisUsual: { "Nach deiner üblichen Trainingseinheit (\(sessions($0)) in 6 Wochen)." },
        basisTypical: "Richtwerte, bis du die Anstrengung von 3 Einheiten bewertet hast.",
        targetLowered: "Mehrere Zeichen weichen von deinem Üblichen ab, deshalb nur die untere Hälfte.",
        outcomeOnTarget: { "Belastung heute \($0): im Ziel." },
        outcomeOver: { "Belastung heute \($0): über dem heutigen Ziel." },
        outcomeUnder: { "Belastung heute \($0): unter dem heutigen Ziel." },
        outcomeNeedsEffort: "Bewerte die Anstrengung von heute, um sie mit dem Ziel zu vergleichen.",

        bedtimeHeadline: { "Bis \($0) Uhr im Bett" },
        bedtimeDetail: { "\($0) Schlaf, bevor du um \($1) Uhr aufstehst" },
        bedtimeMatch: { opponent, kickoff in
            "Morgen Spiel" + (kickoff.map { " um \($0) Uhr" } ?? "") + " gegen \(opponent): heute 30 Minuten früher."
        },
        wakeForKickoff: "Aufstehen 3 Stunden vor dem Anpfiff.",
        needGoodNights: { "Dein Schlafbedarf stammt aus \(nightsDative($0)), nach denen du deinen Schlaf mit 4 oder 5 bewertet hast." },
        needAllNights: { "Dein Schlafbedarf stammt aus deinem üblichen Schlaf (\(nights($0))). Die Schlafbewertung im Check-in macht ihn genauer." },
        needTypical: "8 Stunden Schlaf, bis die Uhr eine Woche deiner Nächte aufgezeichnet hat.",
        needFloor: "Nie unter 7 Stunden geplant: Laut Konsens zum Schlaf von Sportlern ist weniger zu wenig.",
        wakeUsual: { "Aufstehzeit aus deinen letzten \($0) gleichartigen Morgen." },
        wakeTypical: "Aufstehen um 7:00 Uhr, bis die Uhr deine Morgen kennt.",
        shortfall: { "In den letzten 3 Nächten fehlten dir \($0) zu deinem Bedarf: Ein früherer Abend hilft beim Aufholen." },
        reminderTitle: "Bald Schlafenszeit",
        reminderBody: { "Bis \($0) Uhr im Bett für \($1) Schlaf." },
        reminderMatchBody: { "Morgen Spiel: bis \($0) Uhr im Bett." },

        statusHeadline: { "Letzte 4 Wochen: \($0)." },
        fragLoadRising: "Belastung steigt",
        fragLoadSteady: "Belastung gleichbleibend",
        fragLoadFalling: "Belastung sinkt",
        fragFitnessLower: { "Puls bei \($0) km/h niedriger" },
        fragFitnessHigher: { "Puls bei \($0) km/h höher" },
        fragFitnessSame: { "Puls bei \($0) km/h unverändert" },
        fragSessions: { "\($0) Einheiten pro Woche" },
        fragLearning: "der Trend erscheint nach 8 Wochen mit Einheiten",
        detailLoad: { "Belastung pro Woche \($0), die 4 Wochen davor \($1)." },
        detailLoadNoHistory: { "Belastung pro Woche \($0)." },
        detailFitness: { "Puls bei \($0) km/h: \($1) → \($2) bpm. Niedriger bei gleichem Tempo heißt meist fitter." },
        statusNote: "Eine Beschreibung deiner letzten Wochen, keine Warnung und keine Vorhersage.",

        habitTitleAlcohol: "Alkohol",
        habitTitleCaffeine: "Koffein nach 14 Uhr",
        habitTitleStress: "Stress außerhalb des Fußballs",
        condAlcohol: "nach Alkohol",
        condNoAlcohol: "ohne",
        condCaffeine: "nach spätem Koffein",
        condNoCaffeine: "ohne",
        condStressHigh: "an stressigen Tagen",
        condStressLow: "an ruhigen Tagen",
        metricSleep: "Schlaf",
        metricSleepQuality: "Schlafqualität",
        habitGroup: { "\($0) \($1) (\(nights($2)))" },
        habitLine: { "\($0): \($1), \($2)." },
        habitSame: "Bisher kein klarer Unterschied in deinen Daten.",
        habitNeedMore: { "Noch zu wenige Nächte: mindestens 4 mit und 4 ohne (jetzt \($0) und \($1))." },
        habitNote: "Muster in deinen eigenen Daten, kein Beweis für eine Ursache. Deine Antworten bleiben auf deinem iPhone und in deinen eigenen Backups und werden nirgendwohin gesendet.",
        ofFive: { "\($0) von 5" }
    )
}
