import Foundation

extension L10n {
    /// Text for the sprint technique hints (beta) in the current language.
    public static var technique: TechniqueStrings { technique(.current) }

    public static func technique(_ language: AppLanguage) -> TechniqueStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }
}

/// The technique card and its detail sheet. Hints speak about speed only, never about injuries.
public struct TechniqueStrings: Sendable {
    public let title: String
    public let beta: String
    /// Zone from and to (formatted metres), steps measured.
    public let zoneSteps: @Sendable (String, String, Int) -> String
    public let confidence: @Sendable (TechniqueConfidence) -> String
    public let footAheadTitle: String
    /// Degrees (formatted), steps that showed it, steps measured.
    public let footAheadSeen: @Sendable (String, Int, Int) -> String
    /// Centimetres the foot landed ahead of the hips.
    public let aheadOfHips: @Sendable (Int) -> String
    /// Video seconds and metres along the lane (formatted) of the example touchdown.
    public let exampleFrame: @Sendable (String, String) -> String
    public let footAheadWhy: String
    public let footAheadCue: String
    public let noHint: String
    /// Frames per second the video was filmed at.
    public let lowFrameRate: @Sendable (Int) -> String
    public let zoneNotSeen: String
    public let runnerTooSmall: String
    public let lowConfidence: String
    /// Steps found, steps needed.
    public let tooFewSteps: @Sendable (Int, Int) -> String
    /// Formatted numbers.
    public let stepRate: @Sendable (String) -> String
    public let stepLength: @Sendable (String) -> String
    public let trunkLean: @Sendable (String) -> String
    public let measuredNote: String
    public let seenTitle: String
    public let whyTitle: String
    public let tryTitle: String
    public let confidenceTitle: String
    public let confidenceNote: String
    public let seeFrame: String
    public let frameNote: String
    public let figureNote: String
    public let limits: String
    public let setupNote: String
    public let done: String
}

extension TechniqueStrings {
    public func title(_ check: TechniqueCheck) -> String {
        switch check {
        case .footAhead: footAheadTitle
        }
    }

    public func why(_ check: TechniqueCheck) -> String {
        switch check {
        case .footAhead: footAheadWhy
        }
    }

    public func cue(_ check: TechniqueCheck) -> String {
        switch check {
        case .footAhead: footAheadCue
        }
    }

    /// The card's line: what was seen, in one sentence.
    public func summary(_ hint: TechniqueHint, language: AppLanguage = .current) -> String {
        switch hint.check {
        case .footAhead: footAheadSeen(Format.number(hint.value, digits: 0, language: language), hint.flagged, hint.steps)
        }
    }

    /// The detail sheet's text: the summary and the supporting numbers.
    public func seen(_ hint: TechniqueHint, language: AppLanguage = .current) -> String {
        var text = summary(hint, language: language)
        switch hint.check {
        case .footAhead:
            if let ahead = hint.aheadOfHips, ahead > 0 { text += " " + aheadOfHips(Int((ahead * 100).rounded())) }
        }
        return text
    }

    public func example(_ hint: TechniqueHint, language: AppLanguage = .current) -> String {
        exampleFrame(Format.number(hint.frameTime, digits: 2, language: language), Format.number(hint.distance, digits: 0, language: language))
    }

    /// Why a video gave no hints.
    public func notice(_ technique: SprintTechnique, recordedFPS: Double) -> String? {
        guard let notice = technique.notice else { return nil }
        switch notice {
        case .lowFrameRate: return lowFrameRate(Int(recordedFPS.rounded()))
        case .zoneNotSeen: return zoneNotSeen
        case .runnerTooSmall: return runnerTooSmall
        case .lowConfidence: return lowConfidence
        case .tooFewSteps: return tooFewSteps(technique.stepsFound, TechniqueAnalyzer.minimumSteps)
        }
    }

    /// "4.4 steps/s · 1.95 m per step · trunk 7° forward", or `nil` before anything was measured.
    public func measured(_ technique: SprintTechnique, language: AppLanguage = .current) -> String? {
        var parts: [String] = []
        if let rate = technique.stepRate { parts.append(stepRate(Format.number(rate, digits: 1, language: language))) }
        if let length = technique.stepLength { parts.append(stepLength(Format.number(length, digits: 2, language: language))) }
        if let lean = technique.trunkLean { parts.append(trunkLean(Format.number(lean, digits: 0, language: language))) }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}

extension TechniqueStrings {
    static let en = TechniqueStrings(
        title: "Technique",
        beta: "Beta",
        zoneSteps: { from, to, n in "\(from)–\(to) m · " + simplePlural(n, "\(n) step", "\(n) steps") },
        confidence: { confidence in
            switch confidence {
            case .medium: "Medium confidence"
            case .high: "High confidence"
            }
        },
        footAheadTitle: "Foot lands in front of the knee",
        footAheadSeen: { "At touchdown your ankle was \($0)° in front of your knee (median); \($1) of \($2) steps showed it." },
        aheadOfHips: { "Your foot landed about \($0) cm ahead of your hips." },
        exampleFrame: { "Example: touchdown at \($0) s in the video, near \($1) m." },
        footAheadWhy: "A foot that lands far in front of the body brakes every contact. In sprinters, a shorter touchdown distance and a foot that barely moved forward as it landed went with less braking (Hunter et al. 2005). Among team-sport players, those whose foot landed less far ahead of their centre of mass were faster at top speed (Clark et al. 2025).",
        footAheadCue: "Try: run tall and think \"step down under the hips\". Just before landing, let the foot come down and back to the ground instead of reaching forward with it. Practise it in a few relaxed build-up runs before you sprint flat out again.",
        noHint: "No hint from this run: at touchdown your ankle was not clearly in front of your knee.",
        lowFrameRate: { "Filmed at \($0) fps: technique needs at least \(Int(TechniqueAnalyzer.minimumFPS)) fps." },
        zoneNotSeen: "The 20–30 m part of the run was not seen clearly enough.",
        runnerTooSmall: "You were too small in the picture to judge technique. Use the Finish zone setup: the phone stands closer and sees 20–30 m.",
        lowConfidence: "Your knees and ankles were not seen clearly enough (light, motion blur or someone in front of you).",
        tooFewSteps: { "Steps found between 20 and 30 m: \($0); \($1) are needed." },
        stepRate: { "\($0) steps/s" },
        stepLength: { "\($0) m per step" },
        trunkLean: { "trunk \($0)° forward" },
        measuredNote: "Measured at touchdown in 20–30 m, for comparing your own runs; the app does not judge these.",
        seenTitle: "What the camera saw",
        whyTitle: "Why it matters for speed",
        tryTitle: "Try this",
        confidenceTitle: "Confidence",
        confidenceNote: "Higher when more steps showed it, the value was clearly past the limit, and your knees and ankles were big and sharp in the picture.",
        seeFrame: "See the frame",
        frameNote: "The touchdown is the middle frame; step through the frames around it.",
        figureNote: "Drawn from the stored body points: the video was deleted after the analysis.",
        limits: "Beta. From one side camera and the body points the phone finds, tuned on simulated runs only and not yet checked against a coach. It looks at where the foot lands at touchdown in 20–30 m. It cannot see the pelvis, trunk rotation, knees caving in or arms crossing, and it does not judge the start. Hints are about speed, not about injuries.",
        setupNote: "Technique hints (beta) need the Finish zone setup: only from there are you big enough in the picture.",
        done: "Done"
    )

    static let cs = TechniqueStrings(
        title: "Technika",
        beta: "Beta",
        zoneSteps: { from, to, n in "\(from)–\(to) m · " + czechPlural(n, one: "1 krok", few: "\(n) kroky", many: "\(n) kroků") },
        confidence: { confidence in
            switch confidence {
            case .medium: "Střední jistota"
            case .high: "Vysoká jistota"
            }
        },
        footAheadTitle: "Noha dopadá před koleno",
        footAheadSeen: { "Při došlapu byl kotník \($0)° před kolenem (medián); ukázalo to \($1) z \($2) kroků." },
        aheadOfHips: { "Chodidlo dopadlo asi \($0) cm před boky." },
        exampleFrame: { "Příklad: došlap v \($0) s videa, kolem \($1) m." },
        footAheadWhy: "Noha, která dopadne daleko před tělo, při každém kontaktu brzdí. U sprinterů šla kratší vzdálenost došlapu a noha, která se při dopadu skoro nepohybovala dopředu, s menším brzděním (Hunter a kol. 2005). Mezi hráči kolektivních sportů byli v maximální rychlosti rychlejší ti, kterým noha dopadala méně daleko před těžiště (Clark a kol. 2025).",
        footAheadCue: "Zkus: běž vzpřímeně a mysli na „šlápni pod boky“. Těsně před dopadem nech nohu jít dolů a dozadu k zemi, nesahej s ní dopředu. Vyzkoušej to v několika volných stupňovaných bězích, než zase poběžíš naplno.",
        noHint: "Z tohoto běhu žádná rada: při došlapu nebyl kotník zřetelně před kolenem.",
        lowFrameRate: { "Natočeno rychlostí \($0) snímků/s: technika potřebuje aspoň \(Int(TechniqueAnalyzer.minimumFPS)) snímků/s." },
        zoneNotSeen: "Úsek 20–30 m nebyl vidět dost zřetelně.",
        runnerTooSmall: "Na záběru jsi byl moc malý, aby šla technika posoudit. Použij nastavení Cílový úsek: telefon stojí blíž a vidí 20–30 m.",
        lowConfidence: "Kolena a kotníky nebyly vidět dost zřetelně (světlo, rozmazání pohybem nebo někdo před tebou).",
        tooFewSteps: { "Nalezené kroky mezi 20 a 30 m: \($0); potřeba je \($1)." },
        stepRate: { "\($0) kroků/s" },
        stepLength: { "\($0) m na krok" },
        trunkLean: { "trup \($0)° vpřed" },
        measuredNote: "Měřeno při došlapu v úseku 20–30 m, pro srovnání tvých vlastních běhů; aplikace tyto hodnoty nehodnotí.",
        seenTitle: "Co kamera viděla",
        whyTitle: "Proč je to důležité pro rychlost",
        tryTitle: "Zkus tohle",
        confidenceTitle: "Jistota",
        confidenceNote: "Vyšší, když to ukázalo víc kroků, hodnota byla zřetelně za hranicí a kolena i kotníky byly na záběru velké a ostré.",
        seeFrame: "Ukázat snímek",
        frameNote: "Došlap je prostřední snímek; projdi si snímky kolem něj.",
        figureNote: "Nakresleno z uložených bodů těla: video se po analýze smazalo.",
        limits: "Beta. Z jedné kamery ze strany a z bodů těla, které najde telefon; vyladěno jen na simulovaných bězích a zatím neporovnáno s trenérem. Sleduje, kam dopadá noha při došlapu v úseku 20–30 m. Nevidí pánev, rotaci trupu, padání kolen dovnitř ani křížení paží a neposuzuje start. Rady jsou o rychlosti, ne o zraněních.",
        setupNote: "Rady k technice (beta) potřebují nastavení Cílový úsek: jen odtud jsi na záběru dost velký.",
        done: "Hotovo"
    )

    static let de = TechniqueStrings(
        title: "Technik",
        beta: "Beta",
        zoneSteps: { from, to, n in "\(from)–\(to) m · " + simplePlural(n, "\(n) Schritt", "\(n) Schritte") },
        confidence: { confidence in
            switch confidence {
            case .medium: "Mittlere Sicherheit"
            case .high: "Hohe Sicherheit"
            }
        },
        footAheadTitle: "Fuß landet vor dem Knie",
        footAheadSeen: { "Beim Aufsetzen war dein Knöchel \($0)° vor dem Knie (Median); \($1) von \($2) Schritten zeigten das." },
        aheadOfHips: { "Dein Fuß landete etwa \($0) cm vor der Hüfte." },
        exampleFrame: { "Beispiel: Aufsetzen bei \($0) s im Video, bei etwa \($1) m." },
        footAheadWhy: "Ein Fuß, der weit vor dem Körper landet, bremst bei jedem Bodenkontakt. Bei Sprintern gingen ein kürzerer Aufsetzabstand und ein Fuß, der sich beim Aufsetzen kaum noch nach vorn bewegte, mit weniger Bremsen einher (Hunter et al. 2005). Unter Teamsportlern waren diejenigen, deren Fuß weniger weit vor dem Körperschwerpunkt landete, bei Höchstgeschwindigkeit schneller (Clark et al. 2025).",
        footAheadCue: "Probier: Lauf aufrecht und denk „unter die Hüfte treten“. Lass den Fuß kurz vor dem Aufsetzen nach unten und hinten zum Boden gehen, statt nach vorn zu greifen. Übe das in ein paar lockeren Steigerungsläufen, bevor du wieder voll sprintest.",
        noHint: "Kein Hinweis aus diesem Lauf: Beim Aufsetzen war dein Knöchel nicht deutlich vor dem Knie.",
        lowFrameRate: { "Mit \($0) Bildern/s gefilmt: Für die Technik braucht es mindestens \(Int(TechniqueAnalyzer.minimumFPS)) Bilder/s." },
        zoneNotSeen: "Der Abschnitt 20–30 m war nicht deutlich genug zu sehen.",
        runnerTooSmall: "Du warst im Bild zu klein, um die Technik zu beurteilen. Nimm die Aufstellung Zielbereich: Das Handy steht näher und sieht 20–30 m.",
        lowConfidence: "Knie und Knöchel waren nicht deutlich genug zu sehen (Licht, Bewegungsunschärfe oder jemand vor dir).",
        tooFewSteps: { "Gefundene Schritte zwischen 20 und 30 m: \($0); nötig sind \($1)." },
        stepRate: { "\($0) Schritte/s" },
        stepLength: { "\($0) m pro Schritt" },
        trunkLean: { "Oberkörper \($0)° nach vorn" },
        measuredNote: "Beim Aufsetzen in 20–30 m gemessen, zum Vergleich deiner eigenen Läufe; die App bewertet diese Werte nicht.",
        seenTitle: "Was die Kamera sah",
        whyTitle: "Warum es für das Tempo zählt",
        tryTitle: "Probier das",
        confidenceTitle: "Sicherheit",
        confidenceNote: "Höher, wenn mehr Schritte es zeigten, der Wert deutlich über der Grenze lag und Knie und Knöchel groß und scharf im Bild waren.",
        seeFrame: "Bild ansehen",
        frameNote: "Das Aufsetzen ist das mittlere Bild; blättere durch die Bilder darum herum.",
        figureNote: "Aus den gespeicherten Körperpunkten gezeichnet: Das Video wurde nach der Analyse gelöscht.",
        limits: "Beta. Aus einer seitlichen Kamera und den Körperpunkten, die das Handy findet; nur an simulierten Läufen abgestimmt und noch nicht mit einem Trainer abgeglichen. Bewertet wird, wo der Fuß in 20–30 m aufsetzt. Becken, Rumpfrotation, nach innen knickende Knie oder überkreuzende Arme sieht die Kamera nicht, und den Start bewertet sie nicht. Die Hinweise betreffen das Tempo, nicht Verletzungen.",
        setupNote: "Technik-Hinweise (Beta) brauchen die Aufstellung Zielbereich: Nur von dort bist du groß genug im Bild.",
        done: "Fertig"
    )

    static let fr = TechniqueStrings(
        title: "Technique",
        beta: "Bêta",
        zoneSteps: { from, to, n in "\(from)–\(to) m · " + simplePlural(n, "\(n) foulée", "\(n) foulées") },
        confidence: { confidence in
            switch confidence {
            case .medium: "Confiance moyenne"
            case .high: "Confiance élevée"
            }
        },
        footAheadTitle: "Le pied se pose devant le genou",
        footAheadSeen: { "Au contact, ta cheville était \($0)° devant ton genou (médiane) ; \($1) foulées sur \($2) le montraient." },
        aheadOfHips: { "Ton pied s'est posé environ \($0) cm devant tes hanches." },
        exampleFrame: { "Exemple : contact à \($0) s dans la vidéo, vers \($1) m." },
        footAheadWhy: "Un pied qui se pose loin devant le corps freine à chaque appui. Chez des sprinteurs, une distance de pose plus courte et un pied qui n'avançait presque plus au contact allaient avec moins de freinage (Hunter et al. 2005). Chez des joueurs de sports collectifs, ceux dont le pied se posait moins loin devant le centre de masse étaient plus rapides en vitesse maximale (Clark et al. 2025).",
        footAheadCue: "Essaie : cours grand et pense « poser sous les hanches ». Juste avant le contact, laisse le pied redescendre vers le sol en revenant vers l'arrière au lieu d'aller le chercher devant. Entraîne-le sur quelques accélérations progressives détendues avant de resprinter à fond.",
        noHint: "Aucun conseil pour cette course : au contact, ta cheville n'était pas nettement devant ton genou.",
        lowFrameRate: { "Filmé à \($0) images/s : la technique demande au moins \(Int(TechniqueAnalyzer.minimumFPS)) images/s." },
        zoneNotSeen: "La portion 20–30 m n'a pas été vue assez nettement.",
        runnerTooSmall: "Tu étais trop petit à l'image pour juger la technique. Utilise le réglage Zone d'arrivée : le téléphone est plus près et voit 20–30 m.",
        lowConfidence: "Tes genoux et tes chevilles n'étaient pas assez nets (lumière, flou de bougé ou quelqu'un devant toi).",
        tooFewSteps: { "Foulées trouvées entre 20 et 30 m : \($0) ; il en faut \($1)." },
        stepRate: { "\($0) foulées/s" },
        stepLength: { "\($0) m par foulée" },
        trunkLean: { "buste incliné de \($0)° vers l'avant" },
        measuredNote: "Mesuré au contact entre 20 et 30 m, pour comparer tes propres courses ; l'app ne juge pas ces valeurs.",
        seenTitle: "Ce que la caméra a vu",
        whyTitle: "Pourquoi c'est important pour la vitesse",
        tryTitle: "À essayer",
        confidenceTitle: "Confiance",
        confidenceNote: "Plus élevée quand plus de foulées le montraient, que la valeur dépassait nettement la limite et que genoux et chevilles étaient grands et nets à l'image.",
        seeFrame: "Voir l'image",
        frameNote: "Le contact est l'image du milieu ; fais défiler les images autour.",
        figureNote: "Dessiné à partir des points du corps enregistrés : la vidéo a été supprimée après l'analyse.",
        limits: "Bêta. À partir d'une caméra de côté et des points du corps que trouve le téléphone ; réglé uniquement sur des courses simulées et pas encore comparé à l'avis d'un entraîneur. Il regarde où le pied se pose au contact entre 20 et 30 m. Il ne voit ni le bassin, ni la rotation du buste, ni les genoux qui rentrent, ni les bras qui se croisent, et il ne juge pas le départ. Les conseils portent sur la vitesse, pas sur les blessures.",
        setupNote: "Les conseils de technique (bêta) demandent le réglage Zone d'arrivée : c'est seulement de là que tu es assez grand à l'image.",
        done: "OK"
    )

    static let es = TechniqueStrings(
        title: "Técnica",
        beta: "Beta",
        zoneSteps: { from, to, n in "\(from)–\(to) m · " + simplePlural(n, "\(n) paso", "\(n) pasos") },
        confidence: { confidence in
            switch confidence {
            case .medium: "Confianza media"
            case .high: "Confianza alta"
            }
        },
        footAheadTitle: "El pie aterriza delante de la rodilla",
        footAheadSeen: { "Al apoyar, tu tobillo estaba \($0)° por delante de la rodilla (mediana); \($1) de \($2) pasos lo mostraron." },
        aheadOfHips: { "Tu pie aterrizó unos \($0) cm por delante de la cadera." },
        exampleFrame: { "Ejemplo: apoyo a los \($0) s del vídeo, hacia los \($1) m." },
        footAheadWhy: "Un pie que aterriza muy por delante del cuerpo frena en cada apoyo. En velocistas, una distancia de apoyo más corta y un pie que apenas avanzaba al tocar el suelo iban con menos frenado (Hunter et al. 2005). Entre jugadores de deportes de equipo, los que apoyaban el pie menos por delante de su centro de masas eran más rápidos a velocidad máxima (Clark et al. 2025).",
        footAheadCue: "Prueba: corre alto y piensa «pisa bajo la cadera». Justo antes de apoyar, deja que el pie baje hacia el suelo y hacia atrás en vez de estirarlo hacia delante. Pruébalo en unas cuantas progresiones relajadas antes de volver a esprintar a tope.",
        noHint: "Sin consejo en esta carrera: al apoyar, tu tobillo no estaba claramente por delante de la rodilla.",
        lowFrameRate: { "Grabado a \($0) fps: la técnica necesita al menos \(Int(TechniqueAnalyzer.minimumFPS)) fps." },
        zoneNotSeen: "El tramo de 20–30 m no se vio con suficiente claridad.",
        runnerTooSmall: "Salías demasiado pequeño en la imagen para juzgar la técnica. Usa la colocación Zona de llegada: el teléfono está más cerca y ve 20–30 m.",
        lowConfidence: "Las rodillas y los tobillos no se vieron con suficiente claridad (luz, desenfoque por movimiento o alguien delante de ti).",
        tooFewSteps: { "Pasos encontrados entre 20 y 30 m: \($0); hacen falta \($1)." },
        stepRate: { "\($0) pasos/s" },
        stepLength: { "\($0) m por paso" },
        trunkLean: { "tronco \($0)° hacia delante" },
        measuredNote: "Medido al apoyar entre 20 y 30 m, para comparar tus propias carreras; la app no valora estos datos.",
        seenTitle: "Lo que vio la cámara",
        whyTitle: "Por qué importa para la velocidad",
        tryTitle: "Prueba esto",
        confidenceTitle: "Confianza",
        confidenceNote: "Más alta cuando más pasos lo mostraron, el valor superó claramente el límite y las rodillas y los tobillos se veían grandes y nítidos.",
        seeFrame: "Ver el fotograma",
        frameNote: "El apoyo es el fotograma del medio; pasa por los fotogramas de alrededor.",
        figureNote: "Dibujado con los puntos del cuerpo guardados: el vídeo se borró tras el análisis.",
        limits: "Beta. Con una cámara lateral y los puntos del cuerpo que encuentra el teléfono; ajustado solo con carreras simuladas y aún sin comparar con un entrenador. Mira dónde apoya el pie entre 20 y 30 m. No ve la pelvis, la rotación del tronco, las rodillas que se van hacia dentro ni los brazos que se cruzan, y no valora la salida. Los consejos tratan de velocidad, no de lesiones.",
        setupNote: "Los consejos de técnica (beta) necesitan la colocación Zona de llegada: solo desde ahí sales lo bastante grande en la imagen.",
        done: "Hecho"
    )

    static let pl = TechniqueStrings(
        title: "Technika",
        beta: "Beta",
        zoneSteps: { from, to, n in "\(from)–\(to) m · " + slavicPlural(n, one: "1 krok", few: "\(n) kroki", many: "\(n) kroków") },
        confidence: { confidence in
            switch confidence {
            case .medium: "Średnia pewność"
            case .high: "Wysoka pewność"
            }
        },
        footAheadTitle: "Stopa ląduje przed kolanem",
        footAheadSeen: { "Przy postawieniu stopy kostka była \($0)° przed kolanem (mediana); pokazało to \($1) z \($2) kroków." },
        aheadOfHips: { "Stopa wylądowała około \($0) cm przed biodrami." },
        exampleFrame: { "Przykład: postawienie stopy w \($0) s nagrania, około \($1) m." },
        footAheadWhy: "Stopa, która ląduje daleko przed ciałem, hamuje przy każdym kontakcie. U sprinterów krótsza odległość postawienia stopy i stopa, która przy lądowaniu prawie nie przesuwała się do przodu, wiązały się z mniejszym hamowaniem (Hunter i in. 2005). Wśród zawodników sportów zespołowych szybsi przy maksymalnej prędkości byli ci, którym stopa lądowała mniej daleko przed środkiem masy (Clark i in. 2025).",
        footAheadCue: "Spróbuj: biegnij wysoko i myśl „stawiam stopę pod biodrami”. Tuż przed lądowaniem pozwól stopie iść w dół i do tyłu, do ziemi, zamiast sięgać nią do przodu. Przećwicz to w kilku luźnych przebieżkach z narastającą prędkością, zanim znów pobiegniesz na maksa.",
        noHint: "Brak wskazówki z tego biegu: przy postawieniu stopy kostka nie była wyraźnie przed kolanem.",
        lowFrameRate: { "Nagrano z \($0) kl./s: technika wymaga co najmniej \(Int(TechniqueAnalyzer.minimumFPS)) kl./s." },
        zoneNotSeen: "Odcinek 20–30 m nie był widoczny wystarczająco wyraźnie.",
        runnerTooSmall: "Byłeś na obrazie za mały, by ocenić technikę. Użyj ustawienia Strefa mety: telefon stoi bliżej i widzi 20–30 m.",
        lowConfidence: "Kolana i kostki nie były widoczne wystarczająco wyraźnie (światło, rozmycie ruchu lub ktoś przed tobą).",
        tooFewSteps: { "Znalezione kroki między 20 a 30 m: \($0); potrzeba \($1)." },
        stepRate: { "\($0) kroków/s" },
        stepLength: { "\($0) m na krok" },
        trunkLean: { "tułów \($0)° do przodu" },
        measuredNote: "Zmierzone przy postawieniu stopy na odcinku 20–30 m, do porównania twoich własnych biegów; aplikacja tych wartości nie ocenia.",
        seenTitle: "Co zobaczyła kamera",
        whyTitle: "Dlaczego to ważne dla prędkości",
        tryTitle: "Spróbuj tego",
        confidenceTitle: "Pewność",
        confidenceNote: "Wyższa, gdy pokazało to więcej kroków, wartość była wyraźnie ponad granicą, a kolana i kostki były na obrazie duże i ostre.",
        seeFrame: "Pokaż klatkę",
        frameNote: "Postawienie stopy to środkowa klatka; przejrzyj klatki wokół niej.",
        figureNote: "Narysowane z zapisanych punktów ciała: nagranie zostało usunięte po analizie.",
        limits: "Beta. Z jednej kamery z boku i punktów ciała, które znajduje telefon; dostrojone tylko na symulowanych biegach i jeszcze nieporównane z oceną trenera. Ocenia, gdzie ląduje stopa na odcinku 20–30 m. Nie widzi miednicy, rotacji tułowia, kolan uciekających do środka ani krzyżujących się rąk i nie ocenia startu. Wskazówki dotyczą prędkości, nie kontuzji.",
        setupNote: "Wskazówki techniczne (beta) wymagają ustawienia Strefa mety: tylko stamtąd jesteś na obrazie wystarczająco duży.",
        done: "Gotowe"
    )
}
