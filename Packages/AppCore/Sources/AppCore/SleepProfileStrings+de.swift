import Foundation

extension SleepProfileStrings {
    static let de = SleepProfileStrings(
        sleepSettingsTitle: "Schlaf",
        needQuestion: "Wie viele Stunden Schlaf brauchst du, um dich erholt zu fühlen?",
        needQuestionNote: "Deine Antwort ist der Startwert für deinen Schlafplan, bis die App genug von deinen Nächten hat. Danach steht sie neben dem Wert aus deinen Nächten, wenn beide eine Stunde oder mehr auseinanderliegen. Der Plan geht nie unter 7 oder über 10 Stunden. Sie bleibt auf diesem iPhone und in deinem eigenen Backup.",
        needNotSure: "Nicht sicher",
        needAnswered: "Dein Schlafbedarf ist deine eigene Antwort, bis die Uhr eine Woche deiner Nächte aufgezeichnet hat.",
        needCheck: { answer, computed in "Deine Antwort: etwa \(answer). Deine Nächte ergeben etwa \(computed). Der Plan richtet sich nach deinen Nächten." },
        worksShifts: "Ich arbeite im Schichtdienst",
        worksShiftsNote: "Die Regelmäßigkeit wird dann nur als Information gezeigt, nie als Ziel. Markiere die Nächte nach einer Nachtschicht in der Schlafübersicht: Sie zählen nicht zu deinem üblichen Bereich.",
        markNightTitle: "Nacht markieren",
        markNightNote: "Eine markierte Nacht zählt nicht zu deinem üblichen Bereich, deinem Schlafbedarf, deiner üblichen Aufstehzeit und der Regelmäßigkeit. Nachschlafen ist in Ordnung und wird nie gegen dich gezählt. Eine markierte Nacht von 6 Stunden oder weniger wird weiterhin als kurze Nacht angezeigt.",
        labelNightShift: "Nachtschicht",
        labelUnusual: "Ungewöhnliche Nacht",
        labelNone: "Ohne Markierung",
        markedNight: "Diese Nacht hast du markiert: Sie wird nicht mit deinen üblichen Nächten verglichen und zählt nicht zum üblichen Bereich.",
        regularityTitle: "Regelmäßigkeit",
        regularityLearning: "Die durchschnittlichen Zeiten erscheinen nach einer Woche aufgezeichneter Nächte.",
        regularityAverages: { fall, wake in "In den letzten vier Wochen bist du meist gegen \(fall) eingeschlafen und gegen \(wake) aufgewacht." },
        regularityVariation: { "In den letzten zwölf Wochen schwankte deine Einschlafzeit von Nacht zu Nacht um etwa \($0) Min. (Standardabweichung)." },
        regularityVariationLater: "Wie stark deine Einschlafzeit von Nacht zu Nacht schwankt, siehst du nach etwa sechs Wochen Nächten.",
        regularityLeftOut: "Von dir markierte Nächte zählen nicht mit.",
        regularityNote: "Das ist eine Information über deine eigenen Nächte, kein Ziel.",
        regularityShiftNote: "Deine Zeiten richten sich nach deinen Schichten und können von Nacht zu Nacht stark abweichen. Das ist eine Information, kein Ziel.",
        departureLabel: "Abfahrtszeit",
        departureNone: "Nicht angegeben",
        departureNote: "Bei einem Auswärtsspiel weckt dich der Schlafplan spätestens eine Stunde vor der Abfahrt, wenn das früher ist als 3 Stunden vor dem Anstoß. Die Stunde ist eine Schätzung der App, keine geprüfte Regel. Es kommt keine Erinnerung dazu.",
        planDeparture: { "Abfahrt um \($0): Der Plan rechnet mit dem Aufstehen eine Stunde davor. Die Stunde zum Fertigmachen ist eine Schätzung; plane mehr ein, wenn du länger brauchst." },
        stagesNewAlgorithm: { major, date in "Seit \(date) läuft deine Uhr mit watchOS \(major), dessen Schlafalgorithmus wahrscheinlich vom vorherigen abweicht; deshalb beginnt der übliche Bereich der Phasen neu." },
        stagesShow: "Schlafphasen anzeigen",
        stagesHide: "Schlafphasen ausblenden",
        matchDayOff: { list, line in capitalisedSentence("\(list) außerhalb deines Üblichen, deshalb unter \(line).") }
    )
}
