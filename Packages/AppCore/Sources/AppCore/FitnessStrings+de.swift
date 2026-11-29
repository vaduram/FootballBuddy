import Foundation

extension FitnessStrings {
    static let de = FitnessStrings(
        title: "Fitnesstest",
        submaxName: "Submaximaler Lauf",
        submaxSubtitle: "3 × 3 min bei 10, 11, 12 km/h",
        iftName: "30-15 IFT",
        iftSubtitle: "Maximaler Pendeltest mit Signaltönen",

        submaxSteps: [
            "Wärm dich zuerst 10 Minuten auf.",
            "Lauf auf einer flachen, offenen Strecke: Bahn oder Runden um den Platz.",
            "Die Uhr tippt, wann du schneller oder langsamer laufen sollst.",
            "In den 1-Minuten-Pausen und 1 Minute am Ende stillstehen.",
        ],
        iftSteps: [
            "Markiere drei Linien: 0, 20 und 40 m.",
            "Lauf so, dass du bei jedem Ton die nächste Linie erreichst; an den Enden wenden.",
            "Nach 30 s zur nächsten Linie gehen und auf den Startton warten.",
            "Verpasst du die Linie dreimal hintereinander, hör auf und gib die letzte geschaffte Stufe ein.",
        ],
        iftSafety: "Der Test ist maximal. Mach ihn nur gesund, ausgeruht und aufgewärmt.",
        start: "Starten",
        stop: "Test beenden",
        done: "Fertig",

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

        heartRateAt: { "Puls bei \($0)" },
        offPace: { "Gelaufen \($0) – Tempo verfehlt, zählt nicht" },
        noHeartRate: "Kein Puls",
        recoveryDrop: { "Puls in der Minute danach um \($0) bpm gefallen" },
        partial: "Nicht alle Stufen gelaufen; nur die beendeten zählen.",
        vift: { "VIFT \($0)" },
        viftNote: "VIFT ist das Tempo deiner letzten geschafften Stufe. Trainer legen damit Tempi für Intervallläufe fest.",
        sentToPhone: "Gespeichert. Geht ans iPhone, sobald es in der Nähe ist.",

        trendLine: { speed, before, after, period in "Puls bei \(speed): \(before) → \(after) bpm in \(period)." },
        trendFitter: "Niedriger beim gleichen Tempo: du bist fitter.",
        trendWithin: "Innerhalb der normalen Tagesschwankung (±3,5 %).",
        trendLessFit: "Höher beim gleichen Tempo: Müdigkeit, Krankheit, Hitze oder weniger Training können das bewirken.",
        trendConditions: "Die Bedingungen waren anders (Temperatur oder Tageszeit); die Änderung mit Vorsicht lesen.",
        trendNeedsMore: "Wiederhole den Test in 2–4 Wochen, dann siehst du einen Trend.",
        period: { $0 < 14 ? "\($0) \($0 == 1 ? "Tag" : "Tagen")" : "\($0 / 7) Wochen" },

        morning: "Morgens",
        afternoon: "Nachmittags",
        evening: "Abends",
        temperature: "Temperatur",
        notNoted: "Nicht eingetragen",
        conditionsHint: "Vergleiche Gleiches mit Gleichem: gleiche Tageszeit, ähnliche Temperatur, ausgeruht und nicht direkt nach einem Spiel.",
        explanation: "Dein Puls bei festem Lauftempo sinkt, wenn deine aerobe Fitness steigt. Änderungen unter etwa 3,5 % sind normale Tagesschwankung.",
        sources: "Protokoll: Shushan et al. 2022 (Sports Med), Buchheit 2014 (Front Physiol); 30-15 IFT: Buchheit 2008 (J Strength Cond Res).",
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
