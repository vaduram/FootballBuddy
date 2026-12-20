import Foundation

extension FitnessStrings {
    static let de = FitnessStrings(
        title: "Fitnesstest",
        submaxName: "Submaximaler Lauf",
        submaxSubtitle: "3 × 3 Min. bei 10, 11, 12 km/h",
        iftName: "30-15 IFT",
        iftSubtitle: "Maximaler Pendeltest mit Signaltönen",

        submaxSteps: [
            "Wärm dich vor jedem Test gleich 10 Minuten auf und starte, wenn du wieder Luft hast: Dein Puls ist das Ergebnis.",
            "Lauf auf einer flachen, offenen Strecke: Bahn oder Runden um den Platz.",
            "Die Uhr tippt, wann du schneller oder langsamer laufen sollst.",
            "In den 1-Minuten-Pausen und 1 Minute am Ende stillstehen.",
        ],
        iftSteps: [
            "Markiere drei Linien: 0, 20 und 40 m.",
            "Lauf so, dass du bei jedem Ton die nächste Linie erreichst; an den Enden wenden.",
            "Nach 30 s zur nächsten Linie gehen und auf den Startton warten.",
            "Wenn du nicht mehr mithalten kannst, hör auf zu laufen: Die Uhr beendet den Test und lässt dich die Stufe bestätigen.",
        ],
        iftSafety: "Der Test ist maximal. Mach ihn nur gesund, ausgeruht und aufgewärmt.",
        start: "Starten",
        stop: "Test beenden",
        done: "Fertig",
        endQuestion: "Test beenden?",
        endAndSave: "Beenden und sichern",
        discard: "Verwerfen",

        stageOf: { "Stufe \($0) von \($1)" },
        target: { "Ziel \($0)" },
        paceSlow: "Schneller",
        paceFast: "Langsamer",
        paceOK: "Tempo passt",
        paceNoGPS: "Warte auf GPS",
        measuring: "Puls wird gemessen",
        restStill: "Pause – stillstehen",
        next: { "Als Nächstes: \($0)" },
        recoveryStill: "Stillstehen – Erholung wird gemessen",

        iftStage: { "Stufe \($0) · \($1)" },
        iftRun: "Laufen",
        iftWalk: "Zur Linie gehen",
        iftEnterStage: "Letzte geschaffte Stufe",

        courseTitle: "Strecke: 40 m",
        coursePenaltyArea: "Nimm die lange Linie des Strafraums: 40,32 m von Ecke zu Ecke. Das mittlere Hütchen kommt auf Höhe des Elfmeterpunkts.",
        courseTape: "Kein Großfeld? Miss 40 m mit einem Maßband ab.",
        courseZones: "Markiere vor jeder Linie eine 3-m-Zone: Bei jedem Ton musst du darin sein.",
        autoEndRule: "Die Uhr beendet den Test, wenn du aufhörst zu laufen. Drei verpasste 3-m-Zonen in Folge beenden ihn auch, aber GPS liegt einige Meter daneben, so viel wie die Zone, deshalb entscheidest du oder ein Partner.",
        courseCheck: "Hütchen per GPS prüfen",
        courseAtFirst: "Stell dich ein paar Sekunden an das erste Hütchen und tippe.",
        courseAtFar: "Geh zum entfernten Hütchen, warte kurz und tippe.",
        courseHere: "Ich bin am Hütchen",
        courseMeasured: { "GPS: etwa \($0) m ± \($1) m" },
        courseOK: "Sieht gut aus. GPS misst 40 m nicht genau, die Linie oder das Maßband entscheidet.",
        courseTooShort: "Deutlich kürzer als 40 m. Prüf die Hütchen.",
        courseTooLong: "Deutlich länger als 40 m. Prüf die Hütchen.",
        courseWeakGPS: "GPS ist hier zu ungenau, um die Strecke zu prüfen.",
        autoEndQuestion: { "Test bei Stufe \($0) (\($1)) beendet?" },
        autoEndReason: "Du hast aufgehört zu laufen.",
        save: "Sichern",
        change: "Ändern",
        stillRunning: "Ich laufe noch",
        doubleTapHint: "Apple Watch Series 9, Ultra 2 und neuer: zum Sichern doppeltippen.",
        sourceStrap: "Puls vom Brustgurt",
        sourceWatch: "Puls vom Sensor der Uhr",
        trendSources: "Tests mit dem anderen Pulssensor bleiben außen vor: Brustgurt und Uhrsensor werden nie verglichen.",

        heartRateAt: { "Puls bei \($0)" },
        offPace: { "Gelaufen \($0) – Tempo verfehlt, zählt nicht" },
        noHeartRate: "Kein Puls",
        recoveryDrop: { "Puls in der Minute danach um \($0) bpm gefallen" },
        recoveryInfo: "Die Erholung dient nur zur Information: Sie schwankt von Tag zu Tag zu stark, um einzelne Tests zu bewerten.",
        partial: "Nicht alle Stufen gelaufen; nur die beendeten zählen.",
        vift: { "VIFT \($0)" },
        viftNote: "VIFT ist das Tempo deiner letzten geschafften Stufe. Trainer legen damit Tempi für Intervallläufe fest.",
        sentToPhone: "Gespeichert. Geht ans iPhone, sobald es in der Nähe ist.",
        correctedAt: { "Bei \($0), auf das Tempo korrigiert" },
        lessPreciseShort: "Nur eine Stufe zählte, daher ist der Wert weniger genau.",

        trendLine: { speed, before, after, period in "Puls bei \(speed): \(before) → \(after) bpm in \(period)." },
        trendFitter: { "\($0) niedriger bei gleichem Tempo: Du bist fitter." },
        trendProbablyFitter: { "\($0) niedriger: wahrscheinlich fitter, aber nah an der normalen Schwankung des Tests. Der nächste Test zeigt es." },
        trendWithin: { "Eine Änderung von \($0) liegt in der normalen Schwankung von Tag zu Tag: keine klare Änderung." },
        trendProbablyLessFit: { "\($0) höher: vielleicht weniger fit, aber nah an der normalen Schwankung des Tests. Hitze, Müdigkeit oder eine kurze Nacht können das auch." },
        trendLessFit: { "\($0) höher bei gleichem Tempo. Das heißt nicht immer weniger Fitness: Müdigkeit, Krankheit, Hitze oder weniger Training heben den Puls auch." },
        trendBasisStrap: { "Grundlage: \($0) \($0 == 1 ? "Test" : "Tests") mit Brustgurt." },
        trendBasisWatch: { "Grundlage: \($0) \($0 == 1 ? "Test" : "Tests") mit dem Uhrsensor." },
        trendLessPrecise: "Ein Test hatte nur eine verwertbare Stufe, sein Wert ist daher weniger genau.",
        trendConditions: "Die Bedingungen waren anders (Temperatur, Luftfeuchte oder Tageszeit); die Änderung mit Vorsicht lesen.",
        trendNeedsMore: "Wiederhole den Test in 3–6 Wochen zur gleichen Tageszeit, um einen Trend zu sehen.",
        period: { $0 < 14 ? "\($0) \($0 == 1 ? "Tag" : "Tagen")" : "\($0 / 7) Wochen" },

        capacityTitle: "Laufkapazität (30-15 IFT)",
        viftFaster: { stages, speed, period in "\(stages) \(stages == 1 ? "Stufe" : "Stufen") höher als beim vorigen Test vor \(period): \(speed) schneller." },
        viftSlower: { stages, speed, period in "\(stages) \(stages == 1 ? "Stufe" : "Stufen") niedriger als beim vorigen Test vor \(period): \(speed) langsamer." },
        viftSame: { "Dieselbe Stufe wie beim vorigen Test vor \($0)." },
        viftNeedsMore: "Wiederhole den 30-15 IFT in ein paar Wochen, um zu sehen, wie sich deine Kapazität ändert.",
        viftEmpty: "Noch kein 30-15 IFT. Er misst deine Laufkapazität: auf der Uhr Fitnesstest → 30-15 IFT.",
        viftChangeNote: "Eine Stufe (0,5 km/h) ist der übliche Fehler des Tests. Eine Änderung von 1 bis 1,5 km/h (2 bis 3 Stufen) gilt bei einem einzelnen Spieler als echt. Die Grenzen stammen von Profis und Halbprofis; für Amateure nennt sie keine Studie.",
        viftWithinError: "Im üblichen Fehlerbereich des Tests: noch keine echte Änderung.",
        viftLikelyChange: "Wahrscheinlich eine echte Änderung (1 km/h, 2 Stufen).",
        viftClearChange: "Eine klare Änderung (1,5 km/h, 3 Stufen oder mehr).",
        viftFamiliarisation: "Dein erster Test war ein Kennenlerntest und bewertet nichts, deshalb wird diese Änderung nicht beurteilt.",
        viftFirstTest: "Das ist dein erster Test, ein Kennenlerntest: Er bewertet nichts. Wiederhole ihn in ein paar Wochen.",

        steadyTitle: "Puls bei Lauftempo",
        steadyExplain: "Aus gleichmäßigen Läufen von 3 Minuten oder mehr bei 7–13 km/h in deinen Einheiten, etwa beim Einlaufen: der Puls in der letzten Minute jedes Laufs, auf ein Tempo umgerechnet. Niedriger heißt meist fitter.",
        steadyNeedsMore: "Noch zu wenig gleichmäßiges Laufen: Der Trend braucht 3 gleichmäßige Läufe in jedem der letzten zwei 4-Wochen-Zeiträume. Ein gleichmäßiges Einlaufen von 3 Minuten oder mehr hilft.",
        steadyTrend: { speed, recent, earlier, runs in "In gleichmäßigen Läufen bei \(speed) lag dein Puls in den letzten 4 Wochen im Schnitt bei \(recent) bpm, in den 4 Wochen davor bei \(earlier) bpm (\(runs) \(runs == 1 ? "Lauf" : "Läufe"))." },
        steadyLower: "Der Rückgang ist größer als deine übliche Schwankung, deine Ausdauer hat sich also wahrscheinlich verbessert.",
        steadyHigher: "Der Anstieg ist größer als deine übliche Schwankung. Hitze, Müdigkeit, Krankheit oder weniger Training können das bewirken.",
        steadySame: { "Die Änderung liegt in deiner üblichen Schwankung (±\($0) bpm): keine klare Änderung." },
        steadyWatchSensor: "Mit dem Uhrsensor gemessen. Läufe mit Brustgurt bilden eine eigene Linie; beides wird nie gemischt.",

        morning: "Morgens",
        afternoon: "Nachmittags",
        evening: "Abends",
        temperature: "Temperatur",
        notNoted: "Nicht eingetragen",
        conditionsHint: "Vergleiche Gleiches mit Gleichem: gleiche Tageszeit, ähnliche Temperatur, ausgeruht und nicht direkt nach einem Spiel.",
        explanation: "Dein Puls bei festem Lauftempo sinkt, wenn deine aerobe Fitness steigt. Jeder Test wird auf das tatsächlich gelaufene Tempo korrigiert und bei 11 km/h abgelesen. Ein Test schwankt um etwa 3 %, daher zählt eine Änderung ab 4,5 %; 3–4,5 % ist eine wahrscheinliche Änderung.",
        sources: "Protokoll: Shushan et al. 2022 (Sports Med), Buchheit 2014 (Front Physiol); Schwellen für eine Änderung: Altmann et al. 2021 (Int J Sports Physiol Perform); 30-15 IFT: Buchheit 2008 (J Strength Cond Res).",
        empty: "Noch kein Fitnesstest. Starte ihn auf der Uhr: Fitnesstest → Submaximaler Lauf.",
        latest: "Letzter Test",
        history: "Alle Tests",

        benchmarkTitle: "Aus der Literatur",
        positionPlural: { position in
            switch position {
            case .goalkeeper: "Torhüter"
            case .defender: "Abwehrspieler"
            case .midfielder: "Mittelfeldspieler"
            case .forward: "Stürmer"
            }
        },
        benchmarkMatchLine: { yours, position, low, high in
            "Du bist \(yours) m/min gelaufen. Amateur-\(position) in einer Studie: \(low)–\(high) m/min."
        },
        benchmarkSeasonLine: { yours, matches, position, low, high in
            "Dein Schnitt aus \(matches) \(matches == 1 ? "Spiel" : "Spielen"): \(yours) m/min. Amateur-\(position) in einer Studie: \(low)–\(high) m/min."
        },
        benchmarkSource: { citation, sample in
            "Nur zur Einordnung, keine Bewertung: \(citation); \(sample). Die Uhr misst mit 1-Hz-GPS, die Werte können daher abweichen."
        }
    )
}
