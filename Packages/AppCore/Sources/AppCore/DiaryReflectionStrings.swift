import Foundation

/// The texts of the diary's counters and reflection questions (package D7a), in the six app languages. No sentence says that
/// writing something down improves play, names a study or judges an answer. French addresses the player with "tu"; Czech and
/// Polish avoid past-tense forms that carry the player's gender.
public struct DiaryReflectionStrings: Sendable {
    public let shotsOnTarget: String
    public let saves: String
    public let goalsConceded: String
    public let countersNote: String
    public let notCounted: String
    public let reflectionTitle: String
    public let reflectionHint: String
    public let wentWellQuestion: String
    public let nextTimeQuestion: String
    public let tagsHint: String
    public let textPlaceholder: String
    public let privacyNote: String
    public let tagEffort: String
    public let tagPositioning: String
    public let tagPassing: String
    public let tagShooting: String
    public let tagDuels: String
    public let tagCommunication: String
    public let tagCalm: String
    public let chipOn: String
    public let chipOff: String
    /// On the summary's diary card, before the tags and the text.
    public let wentWellLabel: String
    public let nextTimeLabel: String
    /// A counter's season total: its name, the total and the matches it comes from ("7 matches").
    public let seasonTotal: @Sendable (String, Int, String) -> String
    /// The grey line on the match-day card, with the player's own words.
    public let lastTime: @Sendable (String) -> String

    public static var current: DiaryReflectionStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> DiaryReflectionStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }

    public func counter(_ counter: DiaryCounter) -> String {
        switch counter {
        case .shotsOnTarget: shotsOnTarget
        case .saves: saves
        case .goalsConceded: goalsConceded
        }
    }

    public func tag(_ tag: DiaryTag) -> String {
        switch tag {
        case .effort: tagEffort
        case .positioning: tagPositioning
        case .passing: tagPassing
        case .shooting: tagShooting
        case .duels: tagDuels
        case .communication: tagCommunication
        case .calm: tagCalm
        }
    }

    public func question(isWentWell: Bool) -> String { isWentWell ? wentWellQuestion : nextTimeQuestion }
    public func label(isWentWell: Bool) -> String { isWentWell ? wentWellLabel : nextTimeLabel }

    static let en = DiaryReflectionStrings(
        shotsOnTarget: "Shots on target",
        saves: "Saves",
        goalsConceded: "Goals conceded",
        countersNote: "Optional. Count only what you remember clearly. An empty counter is not counted, which is not the same as zero.",
        notCounted: "Not counted",
        reflectionTitle: "Look back",
        reflectionHint: "Two optional questions, only for you. Skip them if you like.",
        wentWellQuestion: "What went well?",
        nextTimeQuestion: "What will I try next time?",
        tagsHint: "Tap up to 6 words that fit.",
        textPlaceholder: "A few words (optional)",
        privacyNote: "These answers stay on this iPhone and in your own backup. They are not shared.",
        tagEffort: "Effort", tagPositioning: "Positioning", tagPassing: "Passing", tagShooting: "Shooting", tagDuels: "Duels",
        tagCommunication: "Communication", tagCalm: "Calm on the ball",
        chipOn: "Selected", chipOff: "Not selected",
        wentWellLabel: "Went well",
        nextTimeLabel: "Next time",
        seasonTotal: { name, total, matches in "\(name) \(total) (\(matches))" },
        lastTime: { words in "Last time you wrote: \(words)" }
    )

    static let cs = DiaryReflectionStrings(
        shotsOnTarget: "Střely na branku",
        saves: "Zákroky",
        goalsConceded: "Inkasované góly",
        countersNote: "Nepovinné. Počítej jen to, co si jasně pamatuješ. Prázdné počítadlo se nepočítá, a to není totéž co nula.",
        notCounted: "Nepočítáno",
        reflectionTitle: "Ohlédnutí",
        reflectionHint: "Dvě nepovinné otázky jen pro tebe. Klidně je přeskoč.",
        wentWellQuestion: "Co se povedlo?",
        nextTimeQuestion: "Co zkusím příště?",
        tagsHint: "Klepni na nejvýš 6 slov, která sedí.",
        textPlaceholder: "Pár slov (nepovinné)",
        privacyNote: "Tyhle odpovědi zůstávají v tomto iPhonu a v tvé vlastní záloze. Nikam se nesdílejí.",
        tagEffort: "Úsilí", tagPositioning: "Postavení", tagPassing: "Přihrávky", tagShooting: "Střelba", tagDuels: "Souboje",
        tagCommunication: "Komunikace", tagCalm: "Klid na míči",
        chipOn: "Vybráno", chipOff: "Nevybráno",
        wentWellLabel: "Povedlo se",
        nextTimeLabel: "Příště",
        seasonTotal: { name, total, matches in "\(name) \(total) (\(matches))" },
        lastTime: { words in "Minule zapsáno: \(words)" }
    )

    static let de = DiaryReflectionStrings(
        shotsOnTarget: "Schüsse aufs Tor",
        saves: "Paraden",
        goalsConceded: "Gegentore",
        countersNote: "Optional. Zähle nur, woran du dich klar erinnerst. Ein leerer Zähler wird nicht mitgezählt; das ist etwas anderes als null.",
        notCounted: "Nicht gezählt",
        reflectionTitle: "Rückblick",
        reflectionHint: "Zwei optionale Fragen, nur für dich. Überspring sie ruhig.",
        wentWellQuestion: "Was lief gut?",
        nextTimeQuestion: "Was probiere ich nächstes Mal?",
        tagsHint: "Tippe bis zu 6 Wörter an, die passen.",
        textPlaceholder: "Ein paar Worte (optional)",
        privacyNote: "Diese Antworten bleiben auf diesem iPhone und in deinem eigenen Backup. Sie werden nicht geteilt.",
        tagEffort: "Einsatz", tagPositioning: "Stellungsspiel", tagPassing: "Passspiel", tagShooting: "Torschuss", tagDuels: "Zweikämpfe",
        tagCommunication: "Kommunikation", tagCalm: "Ruhe am Ball",
        chipOn: "Ausgewählt", chipOff: "Nicht ausgewählt",
        wentWellLabel: "Lief gut",
        nextTimeLabel: "Nächstes Mal",
        seasonTotal: { name, total, matches in "\(name) \(total) (\(matches))" },
        lastTime: { words in "Letztes Mal hast du geschrieben: \(words)" }
    )

    static let fr = DiaryReflectionStrings(
        shotsOnTarget: "Tirs cadrés",
        saves: "Arrêts",
        goalsConceded: "Buts encaissés",
        countersNote: "Facultatif. Ne compte que ce dont tu te souviens clairement. Un compteur vide n’est pas compté, ce qui n’est pas la même chose que zéro.",
        notCounted: "Non compté",
        reflectionTitle: "Retour sur le match",
        reflectionHint: "Deux questions facultatives, rien que pour toi. Tu peux les passer.",
        wentWellQuestion: "Qu’est-ce qui s’est bien passé ?",
        nextTimeQuestion: "Qu’est-ce que j’essaie la prochaine fois ?",
        tagsHint: "Touche jusqu’à 6 mots qui conviennent.",
        textPlaceholder: "Quelques mots (facultatif)",
        privacyNote: "Ces réponses restent sur cet iPhone et dans ta propre sauvegarde. Elles ne sont pas partagées.",
        tagEffort: "Engagement", tagPositioning: "Placement", tagPassing: "Passes", tagShooting: "Tirs", tagDuels: "Duels",
        tagCommunication: "Communication", tagCalm: "Calme avec le ballon",
        chipOn: "Sélectionné", chipOff: "Non sélectionné",
        wentWellLabel: "Bien passé",
        nextTimeLabel: "Prochaine fois",
        seasonTotal: { name, total, matches in "\(name) \(total) (\(matches))" },
        lastTime: { words in "La dernière fois, tu as écrit : \(words)" }
    )

    static let es = DiaryReflectionStrings(
        shotsOnTarget: "Tiros a puerta",
        saves: "Paradas",
        goalsConceded: "Goles encajados",
        countersNote: "Opcional. Cuenta solo lo que recuerdes con claridad. Un contador vacío no se cuenta, y eso no es lo mismo que cero.",
        notCounted: "No contado",
        reflectionTitle: "Mirar atrás",
        reflectionHint: "Dos preguntas opcionales, solo para ti. Sáltalas si quieres.",
        wentWellQuestion: "¿Qué salió bien?",
        nextTimeQuestion: "¿Qué probaré la próxima vez?",
        tagsHint: "Toca hasta 6 palabras que encajen.",
        textPlaceholder: "Unas palabras (opcional)",
        privacyNote: "Estas respuestas se quedan en este iPhone y en tu propia copia de seguridad. No se comparten.",
        tagEffort: "Esfuerzo", tagPositioning: "Colocación", tagPassing: "Pases", tagShooting: "Disparo", tagDuels: "Duelos",
        tagCommunication: "Comunicación", tagCalm: "Calma con el balón",
        chipOn: "Seleccionado", chipOff: "No seleccionado",
        wentWellLabel: "Salió bien",
        nextTimeLabel: "La próxima vez",
        seasonTotal: { name, total, matches in "\(name) \(total) (\(matches))" },
        lastTime: { words in "La última vez escribiste: \(words)" }
    )

    static let pl = DiaryReflectionStrings(
        shotsOnTarget: "Strzały na bramkę",
        saves: "Obrony",
        goalsConceded: "Stracone gole",
        countersNote: "Opcjonalne. Licz tylko to, co wyraźnie pamiętasz. Pusty licznik nie jest liczony, a to co innego niż zero.",
        notCounted: "Nie liczone",
        reflectionTitle: "Spojrzenie wstecz",
        reflectionHint: "Dwa opcjonalne pytania, tylko dla ciebie. Możesz je pominąć.",
        wentWellQuestion: "Co się udało?",
        nextTimeQuestion: "Co spróbuję następnym razem?",
        tagsHint: "Dotknij do 6 słów, które pasują.",
        textPlaceholder: "Kilka słów (opcjonalnie)",
        privacyNote: "Te odpowiedzi zostają na tym iPhonie i w twojej własnej kopii zapasowej. Nie są nigdzie udostępniane.",
        tagEffort: "Zaangażowanie", tagPositioning: "Ustawianie się", tagPassing: "Podania", tagShooting: "Strzały", tagDuels: "Pojedynki",
        tagCommunication: "Komunikacja", tagCalm: "Spokój przy piłce",
        chipOn: "Wybrane", chipOff: "Niewybrane",
        wentWellLabel: "Udało się",
        nextTimeLabel: "Następnym razem",
        seasonTotal: { name, total, matches in "\(name) \(total) (\(matches))" },
        lastTime: { words in "Ostatnio zapisane: \(words)" }
    )
}
