import Foundation

extension HomeStrengthStrings {
    static let de = HomeStrengthStrings(
        title: "Kraft zu Hause",
        intro: "Wähle die Bereiche, die du stärker machen willst.",
        sameForEveryone: "Allgemeine Kraft und Gleichgewicht, für alle gleich.",
        withWhat: "Mit Band, mit Dingen von zu Hause oder ganz ohne.",
        ownWeight: "Eigengewicht",
        equipment: { item in
            switch item {
            case .longBand: "Langes Band"
            case .miniBand: "Miniband"
            case .household: "Dinge zu Hause (Wand, Stufe, Stuhl, Rucksack, Handtuch)"
            }
        },
        load: { load in
            switch load {
            case .ownWeight: "Eigengewicht"
            case .band: "Mit Band"
            case .backpack: "Mit Rucksack"
            case .heelsOnChair: "Fersen auf einem Stuhl"
            }
        },
        bandUnderFoot: "Lange Schlaufe unter den vorderen Fuß und über die Schultern.",
        bandInHands: "Lange Schlaufe unter den Standfuß, das andere Ende in die Hände.",
        bandOnKnees: "Miniband direkt über den Knien.",
        backpackOnBack: "Rucksack auf dem Rücken.",
        backpackOnHips: "Rucksack auf der Hüfte, mit den Händen festhalten.",
        heelsOnChair: "Fersen auf einem stabilen Stuhl oder Sofa, das an der Wand steht.",
        exercise: { exercise in
            switch exercise {
            case .ankleEversionPress: HomeExerciseText(
                "Setz dich und drück die Außenkante des Fußes gegen eine Wand oder den anderen Fuß, ohne ihn zu bewegen.",
                "Nur der Fuß arbeitet, das Knie bleibt ruhig.")
            case .ankleEversionBand: HomeExerciseText(
                "Setz dich mit einer Schlaufe um beide Vorfüße, dreh einen Fuß nach außen und führe ihn langsam zurück.",
                "Die Ferse bleibt am Boden.")
            case .adductorSqueeze: HomeExerciseText(
                "Leg dich auf den Rücken und drück ein Kissen oder deine Fäuste zwischen den Knien zusammen.",
                "Steigere den Druck über 2 Sekunden und atme weiter.")
            case .bandAdduction: HomeExerciseText(
                "Stell dich seitlich zu einem tiefen Ankerpunkt, die Schlaufe am näheren Knöchel, und zieh das Bein vor dem anderen vorbei.",
                "Steh aufrecht und führe das Bein langsam zurück.")
            case .sideLyingAbduction: HomeExerciseText(
                "Leg dich auf die Seite und heb das obere Bein.",
                "Zehen nach vorn, Bein leicht nach hinten.")
            case .bandSideWalk: HomeExerciseText(
                "Mit einer Schlaufe über den Knien machst du in der halben Kniebeuge kleine Schritte zur Seite.",
                "Knie nach außen, die Füße berühren sich nie.")
            case .bridgeWalkout: HomeExerciseText(
                "Aus der Brücke wanderst du mit den Fersen in kleinen Schritten weg und wieder zurück.",
                "Die Hüfte bleibt oben.")
            case .slidingLegCurl: HomeExerciseText(
                "In der Brücke mit den Fersen auf einem Handtuch auf glattem Boden schiebst du die Füße weg und ziehst sie zurück.",
                "Hüfte oben, langsam hinausgleiten.")
            case .bandLegCurl: HomeExerciseText(
                "Leg dich auf den Bauch, die Schlaufe um beide Knöchel, halte einen Fuß ruhig und zieh die andere Ferse Richtung Gesäß.",
                "Die Hüfte bleibt am Boden.")
            default: nil
            }
        },
        noSwap: "Hier gibt es keine andere Wahl.",
        warmUpNote: "Beginne mit 2 Min Marschieren auf der Stelle.",
        effortNote: "Auch leicht muss wirken: Beende jeden Satz mit 2–3 Wiederholungen Reserve.",
        secondsEach: { "je etwa \($0) s" },
        stopNote: "Hör auf bei Schmerzen über 3 von 10, plötzlichem stechendem Schmerz, Schwindel, Brustschmerz oder ungewöhnlicher Atemnot oder wenn die Technik zerfällt. Bei Schwellung, Hinken oder Krankheit lass die Einheit aus.",
        bandSafety: "Prüf das Band vor jeder Einheit, auch am Ankerpunkt, auf Kerben, Risse und Löcher; ein beschädigtes wirf weg. Dehne es nie über die dreifache Länge, häng nie dein Körpergewicht daran, lass es nie unter Zug los und halte es vom Gesicht fern; Hersteller raten auch zu Augenschutz. Beweg dich langsam und lagere es kühl, trocken und ohne Sonne. Viele Bänder enthalten Latex: Bei einer Latexallergie nimm ein latexfreies oder keines.",
        anchorSafety: "Befestige das Band an einem festen, schweren Gegenstand, der nicht kippt, rutscht oder das Band durchschneidet, oder nutze einen Türanker an einer geschlossenen, abgeschlossenen Tür. Nie an Türklinke, Stuhl oder Heizkörper. Prüf ihn mit langsamem Zug und behalte ihn während des Satzes im Blick.",
        householdSafety: "Stell Stuhl oder Sofa an die Wand, nimm eine trockene Stufe mit Geländer, gleite mit dem Handtuch nur auf glattem Boden und übe das Gleichgewicht neben einer Wand. Verschließ den Rucksack und beginne mit 3–5 kg.",
        askFirst: "Frag vor dem Start eine Ärztin, einen Arzt oder die Physiotherapie, wenn du eine Herzerkrankung, hohen Blutdruck, Brustschmerzen, Schwindel oder Ohnmacht hast; eine andere chronische Krankheit oder regelmäßig Medikamente dagegen nimmst; Beschwerden an Knochen, Gelenken, Muskeln oder Sehnen jetzt oder in den letzten 12 Monaten hast, die sich durch Bewegung verschlimmern könnten, oder kürzlich operiert wurdest; oder wenn du schwanger bist, nur unter Aufsicht trainieren sollst oder lange keinen Sport gemacht hast.",
        blockAreaRecently: "Diesen Bereich hast du heute oder gestern trainiert.",
        blockWeekDone: "Die Krafteinheiten zu Hause sind für diese Woche erledigt.",
        blockNordic: "Nordic heute oder gestern, deshalb wartet diese Einheit.",
        blockGymLegs: "Zu nah an einem Beintraining im Kraftraum.",
        blockCopenhagen: "Die Kopenhagen-Übung ist heute schon gemacht.")
}
