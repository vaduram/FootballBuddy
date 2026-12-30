import Foundation

extension PainStrings {
    static let de = PainStrings(
        logTitle: "Schmerztagebuch",
        anythingHurting: "Tut dir etwas weh?",
        anythingHurtingDetail: "Trag ein, wo und wie stark. Der heutige Vorschlag berücksichtigt es.",
        logPain: "Schmerz eintragen",
        update: "Aktualisieren",
        gone: "Ist weg",
        cardNothing: "Nichts eingetragen. Wenn dir etwas wehtut, trag es hier ein.",
        cardRow: { "\($0) · \($1)/10" },
        cardStale: { "\($0): vor zwei Wochen oder früher eingetragen. Wie ist es jetzt?" },
        footer: "Keine medizinische Beratung. Geh zu einer Fachperson, wenn der Schmerz anhält oder schlimmer wird.",
        historyTitle: "Frühere Einträge",

        whereQuestion: "Wo tut es weh?",
        figureFront: "Von vorne",
        figureBack: "Von hinten",
        levelQuestion: "Wie stark war es in den letzten 24 Stunden höchstens?",
        level: { "\($0)/10" },
        levelNone: "0 kein Schmerz",
        levelWorst: "10 schlimmster vorstellbarer",
        onsetQuestion: "Wie hat es angefangen?",
        onsetSudden: "Plötzlich",
        onsetGradual: "Allmählich",
        onsetHint: "Plötzlich heißt in einem Moment: bei einem Sprint, einem Zweikampf, einer Landung oder einer Drehung.",
        sinceQuestion: "Seit wann?",
        noteTitle: "Notiz (optional)",
        notePlaceholder: "Nur du siehst sie. Lass Angaben über andere Personen weg.",
        questionsTitle: "Sicherheitsfragen",
        questionsIntro: "Ja oder nein. Diese Fragen sagen nicht, was los ist; sie zeigen, wann ein Arzt oder Physiotherapeut es sich ansehen sollte.",
        yes: "Ja",
        no: "Nein",
        answerAll: "Beantworte alle Fragen, um zu speichern.",
        question: { question, region in
            switch question {
            case .cannotWalk: "Kannst du seitdem keine 4 Schritte gehen?"
            case .bonyTenderness:
                region == .knee
                    ? "Tut es weh, wenn du auf den Knochenvorsprung außen direkt unter dem Knie oder auf die Kniescheibe selbst drückst?"
                    : "Tut es weh, wenn du auf den Knochenvorsprung innen oder außen am Sprunggelenk, auf den Knochen am Außenrand des Fußes oder oben auf die Fußmitte drückst?"
            case .kneeBend: "Kannst du das Knie nicht bis zum rechten Winkel (90°) beugen?"
            case .popSwelling: "Hast du ein Knacken gehört oder gespürt, und ist es innerhalb weniger Stunden angeschwollen?"
            case .lockingGivingWay: region == .hip ? "Blockiert oder hakt die Hüfte?" : "Blockiert, hakt oder knickt das Knie weg?"
            case .numbness: "Taubheit, Kribbeln oder neue Schwäche in einem Bein oder Fuß?"
            case .saddleNumbness: "Taubheit im Genital- oder Gesäßbereich oder neue Probleme, Blase oder Darm zu kontrollieren oder zu spüren?"
            case .systemic: "Fieber oder allgemeines Krankheitsgefühl, ungeklärter Gewichtsverlust oder Schmerzen, die dich nachts wecken und bei einem Lagewechsel nicht nachlassen?"
            case .hardImpact: "Hat es mit einem harten Sturz oder Zusammenprall angefangen?"
            case .headKnock: "Hast du dir den Kopf angeschlagen?"
            case .chestPain: "Beim Sport Brustschmerzen, Ohnmacht, Herzrasen oder ungewöhnliche Atemnot?"
            case .calfKick: "Fühlte es sich wie ein plötzlicher Tritt gegen Wade oder Ferse an, oder ist die Wade ohne Schlag geschwollen, warm und gerötet?"
            }
        },
        flagLabel: { question in
            switch question {
            case .cannotWalk: "keine 4 Schritte möglich"
            case .bonyTenderness: "Knochen schmerzt auf Druck"
            case .kneeBend: "Knie nicht bis 90° beugbar"
            case .popSwelling: "Knacken mit Schwellung"
            case .lockingGivingWay: "Blockieren oder Wegknicken"
            case .numbness: "Taubheit, Kribbeln oder Schwäche"
            case .saddleNumbness: "Taubheit am Gesäß oder Probleme mit Blase oder Darm"
            case .systemic: "Fieber, Gewichtsverlust oder nächtliche Schmerzen"
            case .hardImpact: "ein harter Sturz oder Zusammenprall"
            case .headKnock: "ein Schlag auf den Kopf"
            case .chestPain: "Brustschmerzen oder Ohnmacht beim Sport"
            case .calfKick: "ein plötzlicher Tritt in der Wade oder eine geschwollene, warme Wade"
            }
        },
        flagSevere: "Schmerz 7/10 oder mehr",
        flagRising: "Schmerz steigt von Eintrag zu Eintrag",
        list: { joinedList($0, and: "und") },

        emergencyTitle: "Hol dir sofort ärztliche Hilfe",
        emergencyBack: { "Rückenschmerzen zusammen mit Taubheit am Gesäß oder neuen Problemen mit Blase oder Darm brauchen dringend ärztliche Hilfe. Ruf sofort \($0) an oder geh in die Notaufnahme." },
        emergencyChest: { "Brustschmerzen, Ohnmacht, Herzrasen oder ungewöhnliche Atemnot beim Sport brauchen dringend ärztliche Hilfe. Hör mit dem Sport auf und ruf sofort \($0) an oder geh in die Notaufnahme." },
        referralTitle: "Lass es ansehen",
        referralBody: { "Etwas aus deinen Antworten (\($0)) ist ein Grund, es von einem Arzt oder Physiotherapeuten ansehen zu lassen, bevor du diesen Bereich trainierst. Football Buddy plant bis dahin kein Training dafür." },
        referralToday: "Lass es noch heute ansehen.",
        headKnockTitle: "Schlag auf den Kopf",
        headKnockBody: "Nach einem Schlag auf den Kopf sollte dich ein Arzt oder Physiotherapeut ansehen, bevor du wieder trainierst oder spielst, und dir sagen, wann du zurückkehren darfst. Football Buddy schlägt bis dahin kein Training vor.",
        headKnockTimeline: "Britische Leitlinien für den Amateursport (Concussion Guidelines for Non-Elite (Grassroots) Sport, Aktualisierung 2024): lass dich innerhalb von 24 Stunden von medizinischem Fachpersonal untersuchen; mindestens 24 Stunden kein Sport und kein Training. Training, bei dem der Kopf getroffen werden kann, erst nach 14 Tagen ohne Beschwerden, ein Spiel frühestens am Tag 21 (der Tag des Schlags ist Tag 0). Beschwerden länger als 28 Tage: geh zum Arzt. Ein Arzt oder Physiotherapeut entscheidet; Football Buddy kann das nicht.",
        headKnockSigns: "Warnzeichen, die sofort ärztliche Hilfe brauchen, bei Bedarf einen Krankenwagen (dieselben Leitlinien): Bewusstlosigkeit, sich verschlechterndes Bewusstsein, Gedächtnisverlust, zunehmende Verwirrung oder Gereiztheit, verändertes Verhalten, neue Probleme mit Sprache, Gefühl, Gleichgewicht, Kraft oder Doppelbilder, ein Krampfanfall, starke oder zunehmende Kopfschmerzen, wiederholtes Erbrechen, starke Nackenschmerzen, Verdacht auf einen Schädelbruch, eine frühere Hirnoperation, eine Gerinnungsstörung, Blutverdünner, Rausch oder Drogen.",
        callNumber: { "\($0) anrufen" },
        chestWarningTitle: "Brustschmerzen oder Ohnmacht",
        emergencyNumberLine: { "Notrufnummer: \($0)." },
        recordWarning: "Eintragen und keine Trainingsvorschläge mehr",
        clearButton: "Ein Arzt oder Physiotherapeut hat es angesehen und ich darf trainieren",
        clearNote: "Gespeichert wird nur deine Angabe, nichts über den Termin.",
        restTitle: "Heute nur Regeneration",
        restLevel: { "\($0): \($1)/10. Der heutige Vorschlag ist nur Regeneration, und Extras, die diesen Bereich belasten, fallen weg." },
        restWorse: { "\($0): deutlich schlimmer als beim letzten Eintrag. Der heutige Vorschlag ist nur Regeneration, und Extras, die diesen Bereich belasten, fallen weg." },
        restNotSettled: { "\($0): am Morgen nach dem Training war es nicht abgeklungen. Der heutige Vorschlag ist nur Regeneration, und Extras, die diesen Bereich belasten, fallen weg." },
        restSudden: "Es fing in den letzten Tagen plötzlich an: Aktualisiere den Eintrag in zwei Tagen.",
        restCommon: "Regeneration heißt kein hartes Fußballtraining und keine Extras für diesen Bereich, nicht im Bett liegen. Wenn es nicht innerhalb einer Woche deutlich besser oder sogar schlimmer wird, geh zu einem Arzt oder Physiotherapeuten.",
        mildTitle: "Ein leichterer Tag",
        mildBody: { "\($0): \($1)/10. Der heutige Vorschlag ist eine Stufe leichter, und Extras, die diesen Bereich belasten, fallen weg." },
        mildKeptTitle: "Keine Extras, die diesen Bereich belasten",
        mildCoachTitle: "Sprich mit deinem Trainer",
        mildKeptBody: { "\($0): \($1)/10. Der heutige Vorschlag bleibt gleich, und Extras, die diesen Bereich belasten, fallen weg." },
        guardLine: "Wenn du trainierst, hör mit allem auf, was es über 3/10 bringt. Morgen früh fragt der Check-in, ob es abgeklungen ist.",
        painFreeTitle: "Kein Schmerz",
        painFreeBody: "Als weg markiert. Es gilt wieder der übliche Plan.",
        clearedLine: "Laut deiner Angabe hat ein Arzt oder Physiotherapeut es angesehen.",
        negativeScreen: "Nichts auf der Sicherheitsliste trifft zu, also bleibt die App bei ihrem Plan mit den Änderungen oben. Sie kann nicht sagen, was los ist.",
        persistentLine: { "\($0): seit zwei Wochen oder länger oder immer wieder schmerzhaft. Ein Physiotherapeut kann es sich ansehen." },

        dayEmergency: "Schmerztagebuch: zuerst ärztliche Hilfe. Heute kein Training.",
        dayHeadKnock: "Schmerztagebuch: Schlag auf den Kopf. Kein Training, bis ein Arzt oder Physiotherapeut es erlaubt.",
        dayReferral: { "Schmerztagebuch, \($0): Lass es von einem Arzt oder Physiotherapeuten ansehen, bevor du es trainierst. Bis dahin nur Regeneration." },
        dayRest: { "Schmerztagebuch, \($0) \($1)/10: heute nur Regeneration. Geh zu einer Fachperson, wenn es anhält." },
        dayMild: { "Schmerztagebuch, \($0) \($1)/10: eine Stufe leichter, keine Extras, die es belasten. Hör mit allem auf, was es über 3/10 bringt." },
        dayMildKept: { "Schmerztagebuch, \($0) \($1)/10: keine Extras, die es belasten. Hör mit allem auf, was es über 3/10 bringt." },
        dayMatch: "Heute Spiel: Sprich vor dem Spiel mit deinem Trainer.",
        dayMatchTomorrow: "Morgen Spiel: Sprich vor dem Spiel mit deinem Trainer.",

        statusEmergency: "Sofort ärztliche Hilfe",
        statusReferral: "Ansehen lassen",
        statusHeadKnock: "Kein Training bis zur Kontrolle",
        statusRest: "Heute nur Regeneration",
        statusMild: "Leichterer Tag, Stopp über 3/10",
        statusMildKept: "Keine belastenden Extras, Stopp über 3/10",
        statusMildCoach: "Sprich mit deinem Trainer, Stopp über 3/10",

        morningQuestion: { "\($0) nach dem gestrigen Training: wieder wie vorher?" },
        morningSettled: "Ja, wie vorher",
        morningWorse: "Nein, schlimmer",
        routineGuard: "Du hast Schmerzen eingetragen. Hör auf, sobald sie über 3/10 gehen; morgen früh fragt der Check-in, wie es sich anfühlt.",
        routineStop: "Stopp: Schmerz über 3/10",

        consentIntro: "Vor deinem ersten Eintrag: was das Schmerztagebuch speichert und warum. Es sind Gesundheitsdaten, deshalb bleibt es aus, bis du zustimmst.",
        consentRestoreIntro: "Dieses Backup enthält ein Schmerztagebuch. Es sind Gesundheitsdaten, deshalb kommt es nur zurück, wenn du erneut zustimmst. Ohne deine Zustimmung wird der Rest des Backups ohne das Schmerztagebuch wiederhergestellt.",
        consentWhat: "Was: der Bereich, wie stark es ist, wie und wann es anfing, deine Ja/Nein-Antworten und deine Notiz.",
        consentWhy: "Wozu: um dir zu sagen, wann du zu einer Fachperson gehen solltest, und um die Vorschläge der App leichter zu machen. Sonst nichts.",
        consentWhere: "Wo: nur auf diesem iPhone und im Backup deines iPhones. Nie mit der Community oder der Liga geteilt, nie an Analysedienste gesendet.",
        consentBackup: "Backups: Die Backup-Datei, die du in den Einstellungen erstellst, enthält es. Die Datei hat kein Passwort, bewahre sie also privat auf.",
        consentDelete: "Jederzeit in den Einstellungen löschbar. Ziehst du deine Zustimmung zurück, wird das ganze Tagebuch gelöscht.",
        consentNotMedical: "Football Buddy ist eine Fitness-App, kein Medizinprodukt. Sie kann nicht sagen, was los ist.",
        consentAgree: "Ich stimme zu",
        consentDecline: "Nicht jetzt",
        settingsOn: { "An seit \($0)" },
        settingsOff: "Aus",
        settingsStart: "Schmerztagebuch einschalten",
        settingsEntries: { simplePlural($0, "1 Eintrag", "\($0) Einträge") },
        settingsExport: "Schmerztagebuch exportieren (CSV)",
        settingsDelete: "Schmerztagebuch löschen",
        settingsWithdraw: "Zustimmung zurückziehen und löschen",
        settingsFooter: "Bleibt auf diesem iPhone, im Backup deines iPhones und in Backups, die du erstellst. Nie mit der Community, der Liga oder Analysediensten geteilt.",
        settingsDeleteConfirm: "Alle Schmerzeinträge werden von diesem iPhone gelöscht. Gespeicherte Backups sind nicht betroffen."
    )
}
