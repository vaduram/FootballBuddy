import Foundation

extension MobilityStrings {
    static let de = MobilityStrings(
        sectionTitle: "Mobilität und Yoga",
        sectionFooter: "Programme, die du selbst auswählst, jedes mit seiner genauen Dauer. Vor dem Training und am Tag vor dem Spiel nur Übungen in Bewegung.",
        byArea: "Nach Körperbereich",
        byAreaDetail: "Ein kurzes und ein langes Programm für jeden der 9 Bereiche",
        wholeSets: "Ganze Programme",
        wholeSetsDetail: "Vor dem Training, nach dem Spiel, abends, morgens, Yoga, Atmung",
        areasFooter: "Kurz: eine Runde, um in Bewegung zu kommen. Lang: zwei Runden oder Anspannen–Entspannen. Die Beweglichkeit wächst, wenn du die lange Version an mindestens 5 Tagen pro Woche 2–4 Wochen lang machst; danach reicht 2–3-mal pro Woche, um sie zu halten.",
        wholeSetsFooter: "Die Dauer zählt jedes Halten, jeden Seitenwechsel (5 s) und jeden Wechsel zur nächsten Übung (15 s), genau wie die Uhr es abspielt.",
        shortFitsToday: "Heute: die kurze Version",
        length: { length in
            switch length {
            case .short: "Kurz"
            case .long: "Lang"
            case .extended: "Am längsten"
            }
        },

        exercisesTitle: "Übungen",
        dynamicOnly: "Immer in Bewegung, kein statisches Halten: passt auch vor dem Training.",
        breakdownWork: { "\($0) s Übungen" },
        breakdownSwitches: { "\($0) × \($1) s Seitenwechsel" },
        breakdownMoves: { "\($0) × \($1) s zur nächsten Übung" },
        breakdownCountdown: { "\($0) s Countdown" },
        omitted: { "Ohne Übungen für Bereiche aus dem Schmerztagebuch: \($0)." },

        howTitle: "So geht’s",
        mistakeTitle: "Häufiger Fehler",
        takeCareTitle: "Achtung",

        alternating: "abwechselnd",
        pnfDose: { "\($0) \(simplePlural($0, "Runde", "Runden")): \($1) s drücken, \($2) s lösen, \($3) s dehnen" },
        breaths: { "\($0) \(simplePlural($0, "Atemzug", "Atemzüge"))" },
        breathPattern: { "\($0) s ein, \($1) s aus" },
        boxPattern: { "\($0) s ein, halten, aus, halten" },

        area: germanArea,
        setTitle: { id in
            switch id {
            case .preTraining: "Vor dem Training (dynamisch)"
            case .recovery: "Nach Spiel oder Training"
            case .morning: "Morgens"
            case .evening: "Abends zur Ruhe kommen"
            case .yoga: "Yoga"
            case .breathing: "Atmung"
            case .roller: "Faszienrolle"
            default: id.area.map(germanArea) ?? ""
            }
        },
        setPurpose: { id in
            switch id {
            case .hips: "Hüftbeuger, Gesäß und Hüftrotation."
            case .groin: "Innenseite der Oberschenkel, Schritt für Schritt in einen breiteren Stand."
            case .hamstrings: "Die Oberschenkelrückseite, von Bewegung zum Halten."
            case .calvesAnkles: "Beugung im Sprunggelenk und beide Wadenmuskeln."
            case .quads: "Oberschenkelvorderseite und Hüftbeuger."
            case .lowerBack: "Bewegung im unteren Rücken und ruhige Positionen."
            case .thoracic: "Drehen und Öffnen des oberen Rückens."
            case .shoulders: "Schulterkreisen, Arme über den Kopf, Brust."
            case .neck: "Sanfte Nackenbewegung und Schulterkreisen."
            case .preTraining: "Aufwärmen in Bewegung für dein eigenes Training, das Fitnessstudio oder bevor du zum Training aufbrichst."
            case .recovery: "Ruhiges Halten nach Spiel oder Training, für Körpergefühl und Bewegung."
            case .morning: "Ein kurzer Flow, um morgens in Bewegung zu kommen."
            case .evening: "Positionen am Boden und langsames Atmen vor dem Schlafen."
            case .yoga: "Yoga für einen freien Tag: Flow, Positionen im Stehen und am Boden, Entspannung."
            case .breathing: "Langsames Atmen, etwa 6 Atemzüge pro Minute."
            case .roller: "Waden, Oberschenkel und oberen Rücken rollen, für das Gefühl."
            }
        },
        setWhy: { id in
            switch id {
            case .preTraining:
                "Dehnen in Bewegung kurz vor der Belastung senkt die Leistung nicht und kann ein wenig helfen. Statisches Halten von 60 s oder mehr pro Muskel senkt Kraft und Schnellkraft um einige Prozent, deshalb gibt es hier keins. Vor dem Mannschaftstraining bleibt FIFA 11+ das Aufwärmen."
            case .recovery:
                "Für Körpergefühl und Bewegung. In Studien brachte Dehnen nach der Belastung die Kraft nicht schneller zurück und verringerte den Muskelkater in den 3 Tagen danach nicht."
            case .morning:
                "Bewegung durch den ganzen Bewegungsumfang erhält ihn. Laut Empfehlungen ist tägliches Dehnen am besten, und auch Halten von 10–30 s zählt. Kurze tägliche Programme summieren sich über die Woche."
            case .evening:
                "Ruhige Positionen am Boden und langes Ausatmen helfen, zur Ruhe zu kommen. In einer kleinen Studie verbesserten 15 Min. langsames Atmen vor dem Schlafen über 30 Tage, wie die Leute ihren Schlaf bewerteten. Es hilft beim Runterkommen, manchen auch beim Einschlafen, garantiert aber keinen Schlaf."
            case .yoga:
                "In einer kleinen Studie mit College-Sportlern verbesserten 10 Wochen Yoga 2-mal pro Woche Beweglichkeit und Gleichgewicht. Bei Profifußballern machten 12 Wochen zusätzliches Yoga Sprints und Richtungswechsel nicht langsamer (Kongress-Abstract). In Studien war Yoga so sicher wie übliches Training."
            case .breathing:
                "Atmen mit etwa 6 Atemzügen pro Minute erhöht die Herzfrequenzvariabilität währenddessen und kurz danach. In einer Studie verbesserten 15 Min. vor dem Schlafen über 30 Tage den bewerteten Schlaf. Nach harten Intervallen beschleunigte es die Erholung nicht, deshalb bietet die App es zum Runterkommen an, nicht zur Erholung."
            case .roller:
                "Eine Faszienrolle vergrößerte den Bewegungsumfang etwa so wie Dehnen und senkte vor dem Training die Kraft nicht. Dieses Set ist nur für das Gefühl: Die Studien zeigen weder Vorbeugung noch schnellere Erholung."
            default:
                "Jedes Dehnen bringt direkt danach mehr Bewegungsumfang. Über Wochen wächst er, wenn du mindestens 2 Wochen regelmäßig dehnst; statisches Halten und Anspannen–Entspannen mehr als Schwingen. In Studien wirkten etwa 5 Min. pro Woche und Muskel an mindestens 5 Tagen. Mehr zeigen Studien nicht, also verspricht die App nicht mehr."
            }
        },
        kind: { kind in
            switch kind {
            case .dynamic: "Dynamisch"
            case .staticHold: "Statisches Halten"
            case .pnf: "Anspannen–Entspannen"
            case .yoga: "Yoga"
            case .breathing: "Atmung"
            case .roller: "Faszienrolle"
            }
        },
        equipment: { equipment in
            switch equipment {
            case .mat: "Matte"
            case .band: "Band oder Handtuch"
            case .roller: "Faszienrolle"
            case .wall: "Wand"
            case .wallOrChair: "Wand oder Stuhl"
            case .support: "Etwas zum Festhalten"
            case .sofaOrWall: "Sofa oder Wand"
            case .doorway: "Türrahmen"
            }
        },
        caution: { caution in
            switch caution {
            case .kneePad: "Leg ein Polster unter die Knie. Wenn der Druck aufs Knie stört, lass die Übung weg."
            case .deepKnee: "Tiefe Kniebeugung: Wenn das Knie unangenehm drückt, nimm die leichtere Variante."
            case .headDown: "Kopf unten: Steh langsam auf, dir kann schwindlig werden."
            case .neckGently: "Den Nacken nur sanft bewegen. Nicht mit der Hand ziehen, den Kopf nicht nach hinten kreisen."
            case .breath: "Den Atem nicht mit Kraft anhalten. Wenn dir schwindlig wird, atme normal."
            case .roller: "Nicht über Knochen, Gelenke und die Kniekehle rollen. Nur Druck, den du gut aushältst."
            }
        },
        cautionStop: "Nur bis zu einem leichten Ziehen. Stechender Schmerz, Kribbeln, Taubheit oder Schwindel: hör auf.",
        cautionProfessional: "Wenn dir ein Arzt oder Physiotherapeut gesagt hat, eine Position zu meiden, gilt sein Wort.",
        exercise: germanMobilityExercise,

        blockNothingToday: "Schmerztagebuch: heute keine Trainingsvorschläge.",
        blockMatchDay: "Spieltag: nur Atmung oder das kurze Abendprogramm.",
        blockDynamicOnly: "Morgen Spiel: heute nur Programme in Bewegung und Atmung, kein statisches Halten.",
        blockDayLimit: { "Morgen Spiel: heute höchstens \($0) Min. Mobilität." },
        blockTooSoon: "Für diese Version ist es nach dem Spiel zu früh: Die kurze passt.",
        blockGentleOnly: "Heute nur Erholung: nur sanfte Programme (nach dem Spiel, abends, Atmung, kurze Bereichsprogramme).",
        noteAfterTeam: "Tag mit Mannschaftstraining: Mach es nach dem Training. Vor dem Training bleibt die App bei Übungen in Bewegung.",
        noteTeamWarmUp: "Vor dem Mannschaftstraining bleibt FIFA 11+ dein Aufwärmen. Dieses Programm ist für dein eigenes Training oder bevor du von zu Hause losgehst.",
        noteNotTraining: "Zur Ruhe kommen, kein Training: am Spieltag in Ordnung.",
        noteDayLimit: { "Morgen Spiel: heute insgesamt höchstens \($0) Min. Mobilität." },

        sideLeft: "Linke Seite",
        sideRight: "Rechte Seite",
        otherSide: "Andere Seite",
        breatheIn: "Einatmen",
        holdBreath: "Halten",
        breatheOut: "Ausatmen",
        pnfPress: "Leicht drücken",
        pnfLetGo: "Lösen",
        pnfStretch: "Etwas weiter dehnen"
    )
}

private func germanArea(_ area: MobilityArea) -> String {
    switch area {
    case .hips: "Hüften"
    case .groin: "Leiste"
    case .hamstrings: "Oberschenkelrückseite"
    case .calvesAnkles: "Waden und Sprunggelenke"
    case .quads: "Oberschenkelvorderseite"
    case .lowerBack: "Unterer Rücken"
    case .thoracic: "Oberer Rücken"
    case .shoulders: "Schultern"
    case .neck: "Nacken"
    }
}

// swiftlint:disable:next cyclomatic_complexity function_body_length
private func germanMobilityExercise(_ id: MobilityExerciseID) -> MobilityExerciseText {
    typealias T = MobilityExerciseText
    switch id {
    case .legSwings:
        return T("Beinschwingen vor und zurück",
                 "Stell dich seitlich an eine Wand, eine Hand an der Wand. Schwing das gestreckte Bein vor und zurück, jedes Mal etwas weiter.",
                 "Oberkörper schaukelt mit, Hohlkreuz beim Rückschwung.")
    case .hipOpener:
        return T("Tor öffnen",
                 "Heb das Knie auf Hüfthöhe, dreh es zur Seite auf und stell den Fuß ab. Steh aufrecht.",
                 "Zur Standbeinseite lehnen.")
    case .hipSwitch9090:
        return T("90/90-Hüftwechsel",
                 "Setz dich mit beiden Knien im rechten Winkel, eines vorn, eines zur Seite. Kipp beide Knie auf die andere Seite. Rücken gerade, die Hände dürfen hinter dir stützen.",
                 "Runder Rücken, Knie schnell umfallen lassen.")
    case .kneelingHipFlexor:
        return T("Hüftbeuger im Kniestand",
                 "Knie dich auf ein Knie, der andere Fuß vorn. Kipp das Becken nach hinten und spann den Po des hinteren Beins an. Du spürst es vorn an der Hüfte.",
                 "Hohlkreuz und Vorlehnen statt Becken kippen.")
    case .figureFour:
        return T("Vierer im Liegen",
                 "Leg dich auf den Rücken. Leg einen Knöchel auf das andere Knie und zieh den unteren Oberschenkel zur Brust. Wenn das obere Knie drückt, lass das untere Bein weiter weg.",
                 "Kopf und Schultern anheben, mit der Hand aufs Knie drücken.")
    case .pigeon:
        return T("Taube",
                 "Aus dem Vierfüßlerstand ein Knie zur Hand derselben Seite bringen, Schienbein schräg. Hinteres Bein lang. Stütz dich auf Hände oder Unterarme. Leichtere Variante: Vierer im Liegen.",
                 "Becken kippt zur Seite des vorderen Beins, Druck ins Knie.")
    case .worldsGreatestStretch:
        return T("Ausfallschritt mit Drehung",
                 "Großer Ausfallschritt. Die Hand auf der Seite des vorderen Beins auf den Boden, den Ellbogen zum Fuß. Dann den Arm zur Decke drehen und ihm nachschauen. Zurück und wieder.",
                 "Hinteres Knie sackt ab, runder Rücken.")
    case .gluteBridge:
        return T("Hüftbrücke",
                 "Leg dich auf den Rücken, Knie gebeugt. Heb das Becken, spann den Po an, halte kurz, senk langsam ab.",
                 "Hohlkreuz statt Heben mit dem Po.")
    case .sideLungeShift:
        return T("Gewicht seitlich verlagern",
                 "Breiter Stand. Verlagere das Gewicht auf ein Bein und beug es, das andere bleibt gestreckt. Beide Füße flach. Geh Schritt für Schritt tiefer.",
                 "Ferse des gebeugten Beins hebt ab, Knie fällt nach innen.")
    case .rockingAdductor:
        return T("Adduktoren-Schaukel",
                 "Im Vierfüßlerstand ein Bein zur Seite strecken, Fuß flach. Schieb das Becken langsam nach hinten zur Ferse und wieder vor.",
                 "Runder Rücken, weiter schaukeln als angenehm.")
    case .butterfly:
        return T("Schmetterling",
                 "Setz dich hin, Fußsohlen zusammen, Knie zur Seite. Rücken gerade, leicht aus der Hüfte nach vorn lehnen.",
                 "Knie mit den Händen nach unten drücken, runde Brust.")
    case .butterflyContractRelax:
        return T("Schmetterling, Anspannen–Entspannen",
                 "Schmetterlingsposition, Hände an der Innenseite der Knie. Drück 6 s die Knie leicht gegen die Hände, mit etwa einem Viertel deiner Kraft. 3 s lösen. Dann 20 s etwas weiter dehnen. Drei Runden.",
                 "Mit voller Kraft drücken, beim Drücken die Luft anhalten.")
    case .seatedStraddle:
        return T("Grätsche im Sitzen",
                 "Setz dich mit weit gegrätschten Beinen hin, Zehen nach oben. Lehn dich mit geradem Rücken aus der Hüfte vor, Hände nach vorn. Die Knie dürfen leicht gebeugt sein.",
                 "Runder Rücken statt Vorlehnen aus der Hüfte.")
    case .frog:
        return T("Frosch",
                 "Auf Unterarmen und Knien, Knie weit auseinander, Schienbeine parallel. Schieb das Becken langsam nach hinten. Eine intensive Position: nie die erste Übung eines Programms.",
                 "Becken sackt ins Hohlkreuz.")
    case .inchworm:
        return T("Raupe",
                 "Aus dem Stand vorbeugen und die Hände auf den Boden setzen (die Knie dürfen gebeugt sein). Mit den Händen in den Liegestütz laufen. Dann mit kleinen Schritten mit den Füßen zurück zu den Händen.",
                 "Hohlkreuz im Liegestütz.")
    case .straightLegKicks:
        return T("Kicks mit gestrecktem Bein",
                 "Heb beim Gehen das gestreckte Bein vor dich und greif mit der Gegenhand danach. Geh Schritt für Schritt höher.",
                 "Runder Rücken, mit Schwung bis zum Anschlag.")
    case .lyingHamstring:
        return T("Oberschenkelrückseite im Liegen",
                 "Leg dich auf den Rücken, Band über einen Fuß. Heb das gestreckte Bein, bis du ein leichtes Ziehen spürst; das andere bleibt liegen. Kribbeln in Wade oder Fuß: nachlassen und aufhören.",
                 "Becken hebt ab; Knie stark gebeugt (etwas ist in Ordnung).")
    case .hamstringContractRelax:
        return T("Oberschenkelrückseite, Anspannen–Entspannen",
                 "Position wie im Liegen mit Band. Drück 6 s die Ferse gegen das Band nach unten, mit etwa einem Viertel deiner Kraft. 3 s lösen. 20 s das Bein etwas höher ziehen. Drei Runden pro Bein.",
                 "Mit voller Kraft drücken.")
    case .downwardDog:
        return T("Herabschauender Hund",
                 "Aus dem Vierfüßlerstand das Becken nach oben und hinten schieben. Langer Rücken, Fersen nur so weit Richtung Boden, wie es geht; die Knie dürfen gebeugt sein.",
                 "Runder Rücken wegen durchgestreckter Knie, Schultern an den Ohren.")
    case .forwardFold:
        return T("Vorbeuge im Stehen",
                 "Steh mit lockeren Knien. Beug dich aus der Hüfte vor, Kopf und Arme hängen locker.",
                 "Mit Schwung nachwippen.")
    case .ankleCircles:
        return T("Fußkreisen",
                 "Steh auf einem Bein; festhalten ist erlaubt. Mal mit den Zehen des anderen Fußes große Kreise in beide Richtungen.",
                 "Kleine, schnelle Kreise.")
    case .kneeToWall:
        return T("Knie zur Wand",
                 "Ausfallschritt mit Blick zur Wand, vorderer Fuß etwas von ihr weg. Schieb das Knie über die Zehen zur Wand; die Ferse bleibt unten.",
                 "Ferse hebt ab, Knie wandert nach innen.")
    case .wallCalfStraight:
        return T("Wade an der Wand, gestrecktes Knie",
                 "Hände an der Wand, hinteres Bein gestreckt, Ferse am Boden, Zehen nach vorn. Schieb das Becken zur Wand.",
                 "Zehen nach außen gedreht, Ferse hebt ab.")
    case .wallCalfBent:
        return T("Wade an der Wand, gebeugtes Knie",
                 "Wie mit gestrecktem Knie, aber das hintere Knie beugen und tiefer gehen. Du spürst es weiter unten in der Wade.",
                 "Ferse hebt ab.")
    case .downDogPedal:
        return T("Herabschauender Hund, Treten",
                 "Im herabschauenden Hund abwechselnd ein Knie beugen und die andere Ferse Richtung Boden drücken.",
                 "Wippen.")
    case .calfRoll:
        return T("Faszienrolle, Waden",
                 "Setz dich mit einer Wade auf die Rolle und heb das Becken. Roll langsam von der Ferse bis unter das Knie.",
                 "Schnelles Rollen, über die Kniekehle rollen.")
    case .walkingQuadPull:
        return T("Ferse zum Po im Gehen",
                 "Greif beim Gehen den Fußrücken und zieh die Ferse zum Po. Knie zusammen, auf dem Standbein auf die Zehen.",
                 "Vorlehnen, Hohlkreuz.")
    case .standingQuad:
        return T("Oberschenkelvorderseite im Stehen",
                 "Steh auf einem Bein, greif den Fußrücken des anderen und zieh die Ferse zum Po. Becken nach hinten kippen, Knie zusammen.",
                 "Knie wandert nach vorn oder zur Seite, Hohlkreuz.")
    case .couchStretch:
        return T("Couch-Dehnung",
                 "Knie dich hin, den Fußrücken des hinteren Beins an Sofa oder Wand, vorderes Bein im Ausfallschritt. Becken nach hinten kippen und den Oberkörper nach und nach aufrichten. Leichtere Variante: Oberschenkelvorderseite im Stehen.",
                 "Hohlkreuz.")
    case .lowLunge:
        return T("Tiefer Ausfallschritt",
                 "Ausfallschritt, hinteres Knie am Boden. Schieb das Becken nach vorn und unten. Hände aufs vordere Knie oder nach oben.",
                 "Hohlkreuz, vorderes Knie weicht nach außen aus.")
    case .quadRoll:
        return T("Faszienrolle, Oberschenkel",
                 "Stütz dich auf die Unterarme, ein Oberschenkel auf der Rolle. Roll langsam von der Hüfte bis über das Knie.",
                 "Hohlkreuz, über das Knie rollen.")
    case .catCow:
        return T("Katze–Kuh",
                 "Vierfüßlerstand. Beim Ausatmen den Rücken rund machen und den Kopf senken. Beim Einatmen den Rücken langsam durchhängen lassen und den Kopf heben. Die Bewegung beginnt im Becken.",
                 "Nur den Kopf bewegen, zu schnell.")
    case .pelvicTilt:
        return T("Beckenkippen",
                 "Leg dich auf den Rücken, Knie gebeugt. Drück den unteren Rücken leicht in den Boden und lass ihn dann leicht ins Hohlkreuz gehen.",
                 "Becken vom Boden heben.")
    case .kneesToChest:
        return T("Knie zur Brust",
                 "Leg dich auf den Rücken, umarm deine Knie und zieh sie zur Brust. Sanftes Schaukeln ist in Ordnung.",
                 "Kopf anheben.")
    case .lyingTwist:
        return T("Drehung im Liegen",
                 "Leg dich auf den Rücken, leg die gebeugten Knie zu einer Seite, Arme seitlich ausgestreckt, Kopf zur anderen Seite gedreht. Die Schultern bleiben am Boden.",
                 "Knie mit Kraft zum Boden drücken.")
    case .childsPose:
        return T("Stellung des Kindes",
                 "Knie dich hin, setz dich auf die Fersen, leg den Oberkörper auf die Oberschenkel, Arme nach vorn oder neben den Körper. Atme in den Rücken. Leichtere Variante: Knie auseinander, ein Kissen zwischen Po und Fersen.",
                 "Luft anhalten, angespannte Schultern.")
    case .sphinx:
        return T("Sphinx",
                 "Leg dich auf den Bauch, stütz dich auf die Unterarme, Ellbogen unter den Schultern. Brust nach vorn, Schultern weg von den Ohren, Po locker. Wenn das Hohlkreuz im unteren Rücken stört, lass die Übung weg.",
                 "Po anspannen.")
    case .openBook:
        return T("Offenes Buch",
                 "Leg dich auf die Seite, Knie gebeugt vor dir. Führ den oberen Arm im Bogen auf die andere Seite; die Augen folgen der Hand. Die Knie bleiben zusammen.",
                 "Knie rutschen auseinander und das Becken dreht mit.")
    case .threadTheNeedle:
        return T("Faden einfädeln",
                 "Vierfüßlerstand. Schieb einen Arm unter dem anderen durch, bis die Schulter am Boden liegt. Dann dreh ihn nach oben zur Decke.",
                 "Becken weicht zur Seite aus.")
    case .quadrupedRotation:
        return T("Drehung im Vierfüßlerstand",
                 "Im Vierfüßlerstand oder mit dem Po auf den Fersen, eine Hand hinter dem Kopf. Führ den Ellbogen nach unten zur anderen Hand, dann nach oben zur Decke.",
                 "Drehung im unteren Rücken statt im Brustkorb.")
    case .thoracicRoll:
        return T("Faszienrolle, oberer Rücken",
                 "Leg dich auf den Rücken, die Rolle quer unter den Schulterblättern, Hände hinter dem Kopf. Lehn dich sanft über die Rolle zurück. Dann die Rolle etwas höher oder tiefer legen.",
                 "Rolle unter dem unteren Rücken, Kopf in den Nacken.")
    case .armCircles:
        return T("Armkreisen",
                 "Steh und mach große Kreise mit gestreckten Armen, Schultern unten: 10 nach vorn, 10 nach hinten.",
                 "Schultern zu den Ohren hochziehen.")
    case .wallSlides:
        return T("Wandgleiten",
                 "Rücken an der Wand, Unterarme in W-Form an der Wand. Schieb sie langsam nach oben in ein Y und zurück, Schulterblätter nach unten.",
                 "Unterer Rücken löst sich von der Wand.")
    case .bandPassThrough:
        return T("Band über den Kopf führen",
                 "Halt das Band breit. Führ die gestreckten Arme über den Kopf hinter den Rücken und zurück. Den Griff nur so weit enger machen, wie es angenehm bleibt.",
                 "Ellbogen beugen, Hohlkreuz.")
    case .crossBodyShoulder:
        return T("Arm vor der Brust",
                 "Zieh den gestreckten Arm mit der anderen Hand vor der Brust zur Gegenseite. Schulter unten.",
                 "Oberkörper dreht mit dem Arm mit.")
    case .doorwayChest:
        return T("Brustdehnung im Türrahmen",
                 "Unterarm an den Türrahmen, Ellbogen auf Schulterhöhe. Mach einen kleinen Schritt nach vorn und dreh die Brust vom Arm weg. Kribbeln in der Hand: hör auf.",
                 "Schulter rutscht nach vorn zum Ohr.")
    case .puppyPose:
        return T("Welpe",
                 "Vierfüßlerstand. Lauf mit den Händen nach vorn; das Becken bleibt über den Knien, die Brust Richtung Boden.",
                 "Hohlkreuz, Kopf hängt.")
    case .chinTuck:
        return T("Kinn zurückschieben",
                 "Sitz oder steh aufrecht. Schieb das Kinn gerade nach hinten (Doppelkinn), 2 s halten, lösen.",
                 "Kopf nach unten kippen statt zurückschieben.")
    case .headTurns:
        return T("Langsames Kopfdrehen",
                 "Dreh den Kopf langsam nach rechts, zurück zur Mitte, nach links. Nur so weit, wie es angenehm ist.",
                 "Schnell drehen, den Kopf nach hinten kreisen.")
    case .neckSideBend:
        return T("Kopf zur Seite neigen",
                 "Ohr zur Schulter, die andere Schulter nach unten ziehen. Die Hand nur auf den Kopf legen, nicht ziehen. Kribbeln im Arm: hör auf.",
                 "Mit der Hand ziehen, Schulter hochgezogen.")
    case .shoulderRolls:
        return T("Schulterkreisen",
                 "Schultern hoch, nach hinten und nach unten in einem fließenden Kreis.",
                 "Kleine, schnelle Kreise.")
    case .sunSalutation:
        return T("Sonnengruß",
                 "Steh. Einatmen, Arme hoch. Ausatmen, Vorbeuge. Einatmen, halbe Vorbeuge mit geradem Rücken. Ausatmen, Schritt zurück in den Liegestütz und Knie und Brust zum Boden senken. Einatmen, Kobra. Ausatmen, herabschauender Hund für 5 Atemzüge. Schritt nach vorn, Vorbeuge, einatmend hoch, ausatmend Arme runter. Die Knie dürfen am Boden bleiben.",
                 "Hetzen, Hohlkreuz im Liegestütz.")
    case .warriorTwo:
        return T("Krieger II",
                 "Breiter Stand, vordere Zehen nach vorn, hintere leicht nach innen. Beug das vordere Knie über den Knöchel, Arme zur Seite, Blick über die vordere Hand.",
                 "Knie fällt nach innen, Oberkörper lehnt nach vorn.")
    case .triangle:
        return T("Dreieck",
                 "Breiter Stand wie beim Krieger, beide Beine gestreckt. Schieb den Oberkörper über das vordere Bein und neig dich zur Seite. Untere Hand ans Schienbein, obere zur Decke.",
                 "Vorbeugen statt seitlich neigen.")
    case .lizard:
        return T("Eidechse",
                 "Tiefer Ausfallschritt, beide Hände innen neben dem vorderen Fuß, hinteres Knie am Boden. Becken tief, wenn es geht, die Unterarme zum Boden.",
                 "Runder Rücken.")
    case .tree:
        return T("Baum",
                 "Steh auf einem Bein, die andere Fußsohle an Wade oder Oberschenkel, nicht am Knie. Hände vor der Brust oder nach oben, Blick auf einen Punkt.",
                 "Fuß drückt aufs Knie, Hüfte schiebt zur Seite.")
    case .happyBaby:
        return T("Glückliches Baby",
                 "Leg dich auf den Rücken, greif die Füße oder Schienbeine, Knie Richtung Achseln. Der untere Rücken bleibt am Boden; sanft schaukeln.",
                 "Kopf und Becken anheben.")
    case .legsUpTheWall:
        return T("Beine an der Wand",
                 "Leg dich seitlich an eine Wand und schwing die Beine an der Wand hoch. Po an der Wand oder etwas davon weg, Arme locker.",
                 "Schnell aufstehen.")
    case .finalRelaxation:
        return T("Endentspannung",
                 "Leg dich auf den Rücken, Arme neben dem Körper, Handflächen nach oben. Atme frei. Lass nacheinander Gesicht, Schultern, Arme, Bauch und Beine locker.",
                 "Kiefer und Schultern angespannt lassen.")
    case .slowBreathing:
        return T("Langsames Atmen",
                 "Sitz oder lieg. Atme 4 s durch die Nase in den Bauch ein, 6 s aus. Nicht beim Autofahren und nicht im Wasser.",
                 "Große Atemzüge mit Kraft, Schultern hochziehen.")
    case .longExhale:
        return T("Langes Ausatmen",
                 "Wie langsames Atmen, nur länger aus: 4 s ein, 8 s aus. Wenn 8 s zu viel sind, atme 6 s aus.",
                 "Große Atemzüge mit Kraft, Schultern hochziehen.")
    case .boxBreathing:
        return T("Box-Atmung",
                 "4 s einatmen, 4 s halten, 4 s ausatmen, 4 s halten. Nie länger als 4 s halten.",
                 "Den Atem mit Kraft anhalten.")
    case .bodyScan:
        return T("Body-Scan",
                 "Leg dich hin. Nimm nacheinander Füße, Waden, Oberschenkel, Becken, Bauch, Hände, Schultern und Gesicht wahr und lass jeden Bereich locker.",
                 "Durch den Körper hetzen.")
    }
}
