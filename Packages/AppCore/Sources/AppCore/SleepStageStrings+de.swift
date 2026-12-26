import Foundation

private func nights(_ n: Int) -> String { "\(n) \(simplePlural(n, "Nacht", "Nächte"))" }

extension SleepStageStrings {
    static let de = SleepStageStrings(
        awake: "Wach",
        rem: "REM",
        core: "Kern",
        deep: "Tief",
        awakeInSentence: "Wachzeit",
        remInSentence: "REM-Schlaf",
        coreInSentence: "Kernschlaf",
        deepInSentence: "Tiefschlaf",

        minutes: { "\($0) Min." },
        share: { "\($0) % des Schlafs" },
        usual: { "sonst \($0)–\($1)" },
        firstHalf: { "davon \($0) % in der ersten Nachthälfte" },
        weekAbove: { "Letzte 7 Nächte mehr als sonst (Median \($0))" },
        weekBelow: { "Letzte 7 Nächte weniger als sonst (Median \($0))" },
        shorterNights: { "Diese Nächte waren auch kürzer (Median \($0), sonst \($1)). Eine kürzere Nacht kostet vor allem REM- und Kernschlaf (Brunner 1990, Experiment)." },
        intro: "Letzte Nacht, wie dein Gerät sie geschätzt hat. Tippe auf eine Phase, um zu sehen, wofür sie da ist und was ihr hilft.",
        accuracyNote: "Phasen werden aus der Bewegung geschätzt, viel ungenauer als die Gesamtschlafdauer; Tiefschlaf erscheint oft kürzer als im Schlaflabor. Eine Nacht sagt wenig, deshalb vergleicht die App nur deine eigenen Nächte vom selben Gerät.",
        estimateNote: "Phasen sind nur grob aus der Bewegung geschätzt.",
        gaugeNote: "Band: sonst. Punkt: letzte Nacht.",

        learning: { "Dein üblicher Bereich je Phase erscheint nach \($0) \($0 == 1 ? "weiteren Nacht" : "weiteren Nächten") mit Phasen." },
        noStages: "Die letzte Nacht hat in Apple Health keine Schlafphasen, nur die Gesamtdauer. Phasen kommen von der Apple Watch ab watchOS 9 und von einigen anderen Geräten. Alles andere auf dieser Seite funktioniert auch ohne sie.",
        noStagesSource: { "Deine Nächte von \($0) haben in Apple Health keine Schlafphasen, nur die Gesamtdauer. Phasen kommen von der Apple Watch ab watchOS 9 und von einigen anderen Geräten. Alles andere auf dieser Seite funktioniert auch ohne sie." },
        noStagesLastNight: "Für die letzte Nacht sind keine Schlafphasen erfasst, nur die Gesamtdauer. Die Apple Watch erfasst Phasen nur, wenn du länger als 3 Stunden schläfst.",

        shorter: { "\($0) Min. kürzer" },
        longer: { "\($0) Min. länger" },
        patternHeavyDrinks: { "Nach 3 oder mehr Drinks war dein \($0) \($1) als nach Abenden ohne Alkohol (\($2) vs. \(nights($3)))." },
        patternDrinks: { "Nach Abenden mit Alkohol war dein \($0) \($1) als nach Abenden ohne (\($2) vs. \(nights($3)))." },
        patternEveningMatch: { "Nach Abendspielen war dein \($0) \($1) als in anderen Nächten (\($2) vs. \(nights($3)))." },
        patternMatch: { "Nach Spieltagen war dein \($0) \($1) als in anderen Nächten (\($2) vs. \(nights($3)))." },
        patternCaffeine: { "Nach spätem Koffein war dein \($0) \($1) als ohne (\($2) vs. \(nights($3)))." },

        awakeSummary: "Kurzes Aufwachen nach dem Einschlafen.",
        awakeWhat: "Nachts kurz aufzuwachen ist normal, oft erinnert man sich nicht daran. In Schlaflaboren waren gesunde Erwachsene zwischen 20 und 50 nach dem ersten Einschlafen etwa eine halbe Stunde wach, mit jedem Lebensjahrzehnt etwas länger. Deine Uhr zählt nur die Zeit zwischen Einschlafen und endgültigem Aufwachen und übersieht einen Teil davon.",
        awakeHelps: [
            "Ein Schlafzimmer, das nicht heiß und schwül ist (Okamoto-Mizuno 2012, Übersicht).",
            "Koffein nur früher am Tag (Gardiner 2023, Metaanalyse).",
        ],
        awakeDisrupts: [
            "Koffein am Nachmittag oder Abend: im Schnitt 12 Min. mehr Wachzeit nach dem Einschlafen (Gardiner 2023, Metaanalyse).",
            "Hitze im Schlafzimmer (Okamoto-Mizuno 2012, Übersicht).",
            "Alkohol: Die zweite Nachthälfte wird unruhiger (Ebrahim 2013, Übersicht).",
        ],
        awakeEvidence: "Stark dafür, dass kurzes Aufwachen normal ist und Koffein die Wachzeit verlängert; mittel für Hitze. Quellen: Apple 2025, Robbins 2024 und Boulos 2019 (Schlaflabordaten), Gardiner 2023, Okamoto-Mizuno 2012.",
        remSummary: "Die Traumphase, vor allem in der zweiten Nachthälfte.",
        remWhat: "Im REM-Schlaf sind deine Muskeln entspannt, die Augen bewegen sich schnell und das Gehirn ist fast so aktiv wie im Wachzustand. Die längeren REM-Phasen kommen gegen Morgen, deshalb verliert eine vom frühen Wecker verkürzte Nacht vor allem REM; nach einer kurzen Nacht holt der Körper REM in den nächsten ein bis zwei Nächten nach. Forscher vermuten, dass REM dem Gedächtnis und der Verarbeitung von Gefühlen hilft, das ist aber noch eine Hypothese.",
        remHelps: [
            "Eine ganze Nacht mit deiner üblichen Aufstehzeit: Das meiste REM kommt in den letzten Stunden (Brunner 1990, Experiment).",
            "Abends wenig oder kein Alkohol (Gardiner 2025, Metaanalyse).",
            "Wenn möglich hartes Training mindestens 2 Stunden vor dem Schlafen beenden: In Studien war der Schlaf dann nicht gestört (Frimpong 2021, Metaanalyse).",
        ],
        remDisrupts: [
            "Alkohol: REM kommt später und es gibt weniger davon, ab etwa 2 Drinks und mit jedem weiteren mehr (Gardiner 2025, Metaanalyse).",
            "Eine verkürzte Nacht (Brunner 1990, Experiment).",
            "Hartes Training kurz vor dem Schlafen: im Schnitt etwas weniger REM (Frimpong 2021, Metaanalyse).",
            "Stundenlanges Lesen auf einem leuchtenden Tablet vor dem Schlafen: weniger REM, und später (Chang 2015, kleines Experiment).",
        ],
        remEvidence: "Stark dafür, dass Alkohol und kurze Nächte REM verringern; mittel für spätes hartes Training; schwach für die genaue Rolle von REM bei Gedächtnis und Gefühlen. Quellen: Gardiner 2025, Brunner 1990, Frimpong 2021, Chang 2015, Walker und van der Helm 2009.",
        coreSummary: "Leichter Schlaf, der größte Teil der Nacht.",
        coreWhat: "Kern ist Apples Name für leichten Schlaf (Stadien N1 und N2). Er macht meist mehr als die Hälfte der Nacht aus und ist normaler Schlaf, kein schlechterer. Kurze Ausbrüche von Hirnaktivität darin, Schlafspindeln, gehen in Laborstudien mit dem Lernen von Bewegungen einher, eine Übersicht über 34 Studien fand aber keinen Beleg, dass Schlaf selbst das Bewegungslernen verbessert. Uhren ordnen falsch erkannte Minuten der anderen Phasen hier ein, deshalb wirkt Kernschlaf länger, als er ist.",
        coreHelps: [
            "Eine ganze Nacht: Eine kurze Nacht kostet Kernschlaf zusammen mit REM (Brunner 1990, Experiment).",
        ],
        coreDisrupts: [
            "Eine verkürzte Nacht (Brunner 1990, Experiment).",
            "Spätes Koffein: mehr vom leichtesten Schlaf und mehr Aufwachen (Gardiner 2023, Metaanalyse).",
        ],
        coreEvidence: "Stark dafür, dass Kernschlaf die größte Phase ist und durch kurze Nächte sinkt; schwach dafür, dass mehr davon besseres Techniklernen bedeutet. Quellen: Apple 2025, Brunner 1990, Walker 2002, Pan und Rickard 2015 (Metaanalyse).",
        deepSummary: "Die tiefste Phase, vor allem in der ersten Nachthälfte.",
        deepWhat: "Tiefschlaf (Slow-Wave-Schlaf, Stadium N3) ist die Phase, aus der man am schwersten aufwacht; er kommt vor allem in den ersten Stunden der Nacht. Mit ihm kommt die größte nächtliche Ausschüttung von Wachstumshormon. Dass Tiefschlaf die Muskelregeneration beschleunigt, ist eine Hypothese, die bei Sportlern nicht belegt ist. Nach einer kurzen Nacht bewahrt der Körper zuerst den Tiefschlaf und holt ihn in der nächsten Nacht nach.",
        deepHelps: [
            "Genug Zeit zum Schlafen: Tiefschlaf bleibt nach einer kurzen Nacht erhalten und wird nachgeholt (Brunner 1990, Experiment).",
            "Bewegung, auch abends: im Schnitt etwas mehr Tiefschlaf (Stutz 2019, Metaanalyse).",
            "Ein Schlafzimmer, das nicht heiß und schwül ist (Okamoto-Mizuno 2012, Übersicht).",
        ],
        deepDisrupts: [
            "Koffein spät am Tag: im Schnitt 11 Min. weniger Tiefschlaf und 45 Min. weniger Schlaf insgesamt. Eine Modellschätzung nennt für einen Kaffee (etwa 107 mg) etwa 9 Stunden vor dem Schlafen und für ein Pre-Workout-Getränk (etwa 220 mg) etwa 13 Stunden; eine große Dosis kann den Schlaf noch 12 Stunden vorher stören (Gardiner 2023, Metaanalyse; Gardiner 2025, Studie).",
            "Hitze mit Feuchtigkeit im Schlafzimmer (Okamoto-Mizuno 2012, Übersicht).",
            "Alkohol bringt früh in der Nacht mehr Tiefschlaf, stört aber die zweite Nachthälfte (Ebrahim 2013, Übersicht).",
        ],
        deepEvidence: "Stark dafür, dass Tiefschlaf früh kommt und nach kurzem Schlaf nachgeholt wird, und für den Zusammenhang mit Wachstumshormon; schwach dafür, dass er Muskeln repariert. Quellen: Brunner 1990, Van Cauter 2000, Gardiner 2023, Stutz 2019, Halson 2014.",
        accuracy: "Die Apple Watch schätzt Phasen aus der Bewegung deines Handgelenks und deiner Atmung, nicht aus Hirnströmen. In Laborstudien zeigte sie Tiefschlaf 25–43 Min. kürzer und Kernschlaf 45–59 Min. länger als ein Schlaflabor; für eine einzelne Nacht kann der Fehler eine Stunde oder mehr betragen. Andere Geräte irren in andere Richtungen. Vergleiche Wochen von Nächten vom selben Gerät, nicht einzelne Nächte (Apple 2025, Robbins 2024, Schyvens 2025)."
    )
}
