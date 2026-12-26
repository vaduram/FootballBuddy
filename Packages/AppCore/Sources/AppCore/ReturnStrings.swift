import Foundation

/// The texts of package D4a, in the six app languages: the "Welcome back" card, the Returns badge's count, the challenge swap and
/// its "why this one" line, and the season goal. Warm and plain; no number of missed days, nothing that says a series was broken
/// or that the player failed, no advice about load, nothing about health. French addresses the player with "tu"; Czech and Polish
/// avoid forms that carry the player's gender. The goal hint quotes no study (docs/research/ACHIEVEMENTS.md).
private var returnWeeks: Int { MonthlyChallenges.baselineDays / 7 }
private var returnSleepHours: Int { Int(Achievements.sleepHours) }

public struct ReturnStrings: Sendable {
    public let welcomeTitle: String
    public let welcomeBody: String
    public let welcomeClose: String
    /// The Returns badge: how many returns so far.
    public let returnsCount: @Sendable (Int) -> String
    public let swapAction: String
    /// The title of the challenge the swapped one becomes.
    public let swapConfirmTitle: @Sendable (String) -> String
    public let swapConfirmMessage: String
    public let swapConfirm: String
    /// The kind, then the two numbers of its basis (the player's eight weeks before the month): "20 of 56".
    public let whyChallenge: @Sendable (ChallengeKind, Int, Int) -> String
    /// A challenge with nothing from the player's last eight weeks to go on.
    public let whyFresh: String
    public let goalTitle: String
    public let goalHint: String
    public let goalPlaceholder: String
    public let goalOffer: String
    public let goalSave: String
    public let goalEdit: String
    public let goalPrivacy: String
    /// 1 or 2, then the season's label: "First half 2026/27".
    public let goalHalf: @Sendable (Int, String) -> String
    public let goalEarlier: String
    /// The menu of goals the app can count.
    public let goalCounted: String
    public let goalCountedTitle: @Sendable (WeeklyGoal.Kind, Int) -> String
    public let goalCountedNote: String
    /// Weeks met, weeks finished.
    public let goalWeeksMet: @Sendable (Int, Int) -> String
    /// Done, target.
    public let goalThisWeek: @Sendable (Int, Int) -> String
    /// VoiceOver: day the week starts, done, target.
    public let goalWeekSpoken: @Sendable (String, Int, Int) -> String
    /// The top line of the weekly review, with the player's own text.
    public let reviewGoal: @Sendable (String) -> String

    public static var current: ReturnStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> ReturnStrings {
        switch language {
        case .en: en
        case .cs: cs
        case .de: de
        case .fr: fr
        case .es: es
        case .pl: pl
        }
    }

    static let en = ReturnStrings(
        welcomeTitle: "Welcome back",
        welcomeBody: "Good to see you again. Your sessions and your history are all here.",
        welcomeClose: "Close",
        returnsCount: { "Counted so far: \($0)" },
        swapAction: "Swap for another challenge",
        swapConfirmTitle: { "Swap for “\($0)”?" },
        swapConfirmMessage: "This challenge leaves the month together with what you have done in it. The new one counts from the 1st of the month. You can swap one challenge a month.",
        swapConfirm: "Swap",
        whyChallenge: { kind, done, of in
            let label = switch kind {
            case .checkIns: "mornings with a check-in"
            case .hrvMornings: "mornings with an HRV reading"
            case .goodNights: "nights of \(returnSleepHours) hours or more"
            case .mobility: "days with mobility work"
            case .recoveryAfterMatches: "matches followed by light recovery"
            case .restWeeks: "weeks with a rest day"
            case .warmUpWeeks: "weeks with the FIFA 11+ twice"
            case .ratedSessions: "sessions with a rating"
            case .matchNotes: "matches with a diary note"
            }
            return "Why this one: in the \(returnWeeks) weeks before this month, \(label): \(done) of \(of)."
        },
        whyFresh: "Why this one: there is nothing from your last weeks to go on yet, so it is a first suggestion.",
        goalTitle: "My goal for this half-season",
        goalHint: "A goal about what you do (“two trainings a week”, “warm up before every match”) is in your own hands. A result depends on others too.",
        goalPlaceholder: "e.g. Two trainings a week",
        goalOffer: "Write a goal for this half-season",
        goalSave: "Save",
        goalEdit: "Edit",
        goalPrivacy: "This goal stays on this iPhone and in your own backup. It is not shared and is in no export. Delete all data removes it.",
        goalHalf: { half, season in half == 1 ? "First half \(season)" : "Second half \(season)" },
        goalEarlier: "Earlier goals",
        goalCounted: "Choose a goal the app counts",
        goalCountedTitle: { kind, n in "\(n) " + (kind == .trainings ? simplePlural(n, "training", "trainings") : simplePlural(n, "match", "matches")) + " a week" },
        goalCountedNote: "A counted goal uses the trainings and matches recorded in the app, in weeks from Monday.",
        goalWeeksMet: { "Weeks met: \($0) of \($1)" },
        goalThisWeek: { "This week: \($0) of \($1)" },
        goalWeekSpoken: { "Week of \($0): \($1) of \($2)" },
        reviewGoal: { "Your goal for this half-season: \($0)" }
    )

    static let cs = ReturnStrings(
        welcomeTitle: "Vítej zpět",
        welcomeBody: "Je fajn, že jsi zpátky. Tvoje jednotky i celá historie tu pořád jsou.",
        welcomeClose: "Zavřít",
        returnsCount: { "Zatím započítáno: \($0)" },
        swapAction: "Vyměnit za jinou výzvu",
        swapConfirmTitle: { "Vyměnit za „\($0)“?" },
        swapConfirmMessage: "Tahle výzva z měsíce zmizí i s tím, co v ní už máš. Nová se počítá od 1. dne měsíce. Vyměnit jde jednu výzvu za měsíc.",
        swapConfirm: "Vyměnit",
        whyChallenge: { kind, done, of in
            let label = switch kind {
            case .checkIns: "rána s ranním dotazníkem"
            case .hrvMornings: "rána s měřením HRV"
            case .goodNights: "noci se spánkem \(returnSleepHours) hodin a víc"
            case .mobility: "dny s mobilitou"
            case .recoveryAfterMatches: "zápasy s lehkou regenerací po nich"
            case .restWeeks: "týdny s dnem volna"
            case .warmUpWeeks: "týdny s rozcvičkou FIFA 11+ dvakrát"
            case .ratedSessions: "ohodnocené jednotky"
            case .matchNotes: "zápasy s poznámkou v deníku"
            }
            return "Proč tahle: za \(returnWeeks) týdnů před tímto měsícem – \(label): \(done) z \(of)."
        },
        whyFresh: "Proč tahle: z posledních týdnů zatím není z čeho vycházet, je to první návrh.",
        goalTitle: "Můj cíl na tuto půlsezónu",
        goalHint: "Cíl o tom, co děláš („dva tréninky týdně“, „rozcvička před každým zápasem“), máš ve vlastních rukou. Výsledek záleží i na ostatních.",
        goalPlaceholder: "např. Dva tréninky týdně",
        goalOffer: "Napsat cíl na tuto půlsezónu",
        goalSave: "Uložit",
        goalEdit: "Upravit",
        goalPrivacy: "Tento cíl zůstává v tomto iPhonu a v tvé vlastní záloze. Nikam se nesdílí a není v žádném exportu. Smazat všechna data ho smaže.",
        goalHalf: { half, season in half == 1 ? "První půlka \(season)" : "Druhá půlka \(season)" },
        goalEarlier: "Dřívější cíle",
        goalCounted: "Vybrat cíl, který aplikace spočítá",
        goalCountedTitle: { kind, n in "\(n) " + (kind == .trainings ? czechPlural(n, one: "trénink", few: "tréninky", many: "tréninků") : czechPlural(n, one: "zápas", few: "zápasy", many: "zápasů")) + " týdně" },
        goalCountedNote: "Počítaný cíl vychází z tréninků a zápasů zaznamenaných v aplikaci, po týdnech od pondělí.",
        goalWeeksMet: { "Splněné týdny: \($0) z \($1)" },
        goalThisWeek: { "Tento týden: \($0) z \($1)" },
        goalWeekSpoken: { "Týden od \($0): \($1) z \($2)" },
        reviewGoal: { "Tvůj cíl na tuto půlsezónu: \($0)" }
    )

    static let de = ReturnStrings(
        welcomeTitle: "Willkommen zurück",
        welcomeBody: "Schön, dass du wieder da bist. Deine Einheiten und dein ganzer Verlauf sind noch da.",
        welcomeClose: "Schließen",
        returnsCount: { "Bisher gezählt: \($0)" },
        swapAction: "Gegen eine andere Challenge tauschen",
        swapConfirmTitle: { "Gegen „\($0)“ tauschen?" },
        swapConfirmMessage: "Diese Challenge verschwindet aus dem Monat, mit allem, was du darin schon geschafft hast. Die neue zählt ab dem 1. des Monats. Du kannst einmal im Monat eine Challenge tauschen.",
        swapConfirm: "Tauschen",
        whyChallenge: { kind, done, of in
            let label = switch kind {
            case .checkIns: "Morgen mit Check-in"
            case .hrvMornings: "Morgen mit HRV-Messung"
            case .goodNights: "Nächte mit \(returnSleepHours) Stunden oder mehr"
            case .mobility: "Tage mit Mobilitätsübungen"
            case .recoveryAfterMatches: "Spiele mit leichter Erholung danach"
            case .restWeeks: "Wochen mit einem Ruhetag"
            case .warmUpWeeks: "Wochen mit FIFA 11+ zweimal"
            case .ratedSessions: "bewertete Einheiten"
            case .matchNotes: "Spiele mit Tagebuchnotiz"
            }
            return "Darum diese: in den \(returnWeeks) Wochen vor diesem Monat – \(label): \(done) von \(of)."
        },
        whyFresh: "Darum diese: aus den letzten Wochen gibt es noch nichts, woran sie sich orientieren kann, es ist ein erster Vorschlag.",
        goalTitle: "Mein Ziel für diese Halbsaison",
        goalHint: "Ein Ziel dazu, was du tust („zweimal pro Woche trainieren“, „vor jedem Spiel aufwärmen“), hast du selbst in der Hand. Ein Ergebnis hängt auch von anderen ab.",
        goalPlaceholder: "z. B. Zweimal pro Woche trainieren",
        goalOffer: "Ziel für diese Halbsaison eintragen",
        goalSave: "Speichern",
        goalEdit: "Bearbeiten",
        goalPrivacy: "Dieses Ziel bleibt auf diesem iPhone und in deinem eigenen Backup. Es wird nicht geteilt und steht in keinem Export. „Alle Daten löschen“ entfernt es.",
        goalHalf: { half, season in half == 1 ? "Erste Halbserie \(season)" : "Zweite Halbserie \(season)" },
        goalEarlier: "Frühere Ziele",
        goalCounted: "Ziel wählen, das die App zählt",
        goalCountedTitle: { kind, n in "\(n) " + (kind == .trainings ? simplePlural(n, "Training", "Trainings") : simplePlural(n, "Spiel", "Spiele")) + " pro Woche" },
        goalCountedNote: "Ein gezähltes Ziel nutzt die in der App aufgezeichneten Trainings und Spiele, in Wochen ab Montag.",
        goalWeeksMet: { "Erfüllte Wochen: \($0) von \($1)" },
        goalThisWeek: { "Diese Woche: \($0) von \($1)" },
        goalWeekSpoken: { "Woche ab \($0): \($1) von \($2)" },
        reviewGoal: { "Dein Ziel für diese Halbsaison: \($0)" }
    )

    static let fr = ReturnStrings(
        welcomeTitle: "Bon retour",
        welcomeBody: "Ça fait plaisir de te revoir. Tes séances et tout ton historique sont toujours là.",
        welcomeClose: "Fermer",
        returnsCount: { "Comptés jusqu’ici : \($0)" },
        swapAction: "Remplacer par un autre défi",
        swapConfirmTitle: { "Remplacer par « \($0) » ?" },
        swapConfirmMessage: "Ce défi quitte le mois avec ce que tu y as déjà fait. Le nouveau compte à partir du 1er du mois. Tu peux remplacer un défi par mois.",
        swapConfirm: "Remplacer",
        whyChallenge: { kind, done, of in
            let label = switch kind {
            case .checkIns: "matins avec un check-in"
            case .hrvMornings: "matins avec une mesure de VFC"
            case .goodNights: "nuits de \(returnSleepHours) heures ou plus"
            case .mobility: "jours avec de la mobilité"
            case .recoveryAfterMatches: "matchs suivis d’une récup légère"
            case .restWeeks: "semaines avec un jour de repos"
            case .warmUpWeeks: "semaines avec le FIFA 11+ deux fois"
            case .ratedSessions: "séances notées"
            case .matchNotes: "matchs avec une note dans le journal"
            }
            return "Pourquoi celui-ci : sur les \(returnWeeks) semaines avant ce mois, \(label) : \(done) sur \(of)."
        },
        whyFresh: "Pourquoi celui-ci : rien de tes dernières semaines ne sert encore de base, c’est une première proposition.",
        goalTitle: "Mon objectif pour cette demi-saison",
        goalHint: "Un objectif sur ce que tu fais (« deux entraînements par semaine », « s’échauffer avant chaque match ») ne dépend que de toi. Un résultat dépend aussi des autres.",
        goalPlaceholder: "p. ex. Deux entraînements par semaine",
        goalOffer: "Écrire un objectif pour cette demi-saison",
        goalSave: "Enregistrer",
        goalEdit: "Modifier",
        goalPrivacy: "Cet objectif reste sur cet iPhone et dans ta propre sauvegarde. Il n’est pas partagé et ne figure dans aucun export. « Supprimer toutes les données » l’efface.",
        goalHalf: { half, season in half == 1 ? "Première moitié \(season)" : "Seconde moitié \(season)" },
        goalEarlier: "Objectifs précédents",
        goalCounted: "Choisir un objectif que l’app compte",
        goalCountedTitle: { kind, n in "\(n) " + (kind == .trainings ? frenchPlural(n, "entraînement", "entraînements") : frenchPlural(n, "match", "matchs")) + " par semaine" },
        goalCountedNote: "Un objectif compté utilise les entraînements et les matchs enregistrés dans l’app, par semaine à partir du lundi.",
        goalWeeksMet: { "Semaines atteintes : \($0) sur \($1)" },
        goalThisWeek: { "Cette semaine : \($0) sur \($1)" },
        goalWeekSpoken: { "Semaine du \($0) : \($1) sur \($2)" },
        reviewGoal: { "Ton objectif pour cette demi-saison : \($0)" }
    )

    static let es = ReturnStrings(
        welcomeTitle: "Qué bien verte de nuevo",
        welcomeBody: "Nos alegra que estés de vuelta. Tus sesiones y todo tu historial siguen aquí.",
        welcomeClose: "Cerrar",
        returnsCount: { "Contados hasta ahora: \($0)" },
        swapAction: "Cambiar por otro reto",
        swapConfirmTitle: { "¿Cambiar por «\($0)»?" },
        swapConfirmMessage: "Este reto sale del mes junto con lo que ya llevas hecho en él. El nuevo cuenta desde el día 1 del mes. Puedes cambiar un reto al mes.",
        swapConfirm: "Cambiar",
        whyChallenge: { kind, done, of in
            let label = switch kind {
            case .checkIns: "mañanas con check-in"
            case .hrvMornings: "mañanas con medición de VFC"
            case .goodNights: "noches de \(returnSleepHours) horas o más"
            case .mobility: "días con movilidad"
            case .recoveryAfterMatches: "partidos seguidos de recuperación ligera"
            case .restWeeks: "semanas con un día de descanso"
            case .warmUpWeeks: "semanas con el FIFA 11+ dos veces"
            case .ratedSessions: "sesiones valoradas"
            case .matchNotes: "partidos con nota en el diario"
            }
            return "Por qué este: en las \(returnWeeks) semanas anteriores a este mes, \(label): \(done) de \(of)."
        },
        whyFresh: "Por qué este: aún no hay nada de tus últimas semanas en lo que basarse, es una primera propuesta.",
        goalTitle: "Mi objetivo para esta media temporada",
        goalHint: "Un objetivo sobre lo que haces («dos entrenamientos a la semana», «calentar antes de cada partido») está en tus manos. Un resultado depende también de los demás.",
        goalPlaceholder: "p. ej. Dos entrenamientos a la semana",
        goalOffer: "Escribir un objetivo para esta media temporada",
        goalSave: "Guardar",
        goalEdit: "Editar",
        goalPrivacy: "Este objetivo se queda en este iPhone y en tu propia copia de seguridad. No se comparte y no va en ninguna exportación. «Eliminar todos los datos» lo borra.",
        goalHalf: { half, season in half == 1 ? "Primera mitad \(season)" : "Segunda mitad \(season)" },
        goalEarlier: "Objetivos anteriores",
        goalCounted: "Elegir un objetivo que la app cuente",
        goalCountedTitle: { kind, n in "\(n) " + (kind == .trainings ? simplePlural(n, "entrenamiento", "entrenamientos") : simplePlural(n, "partido", "partidos")) + " por semana" },
        goalCountedNote: "Un objetivo contado usa los entrenamientos y partidos grabados en la app, por semanas desde el lunes.",
        goalWeeksMet: { "Semanas cumplidas: \($0) de \($1)" },
        goalThisWeek: { "Esta semana: \($0) de \($1)" },
        goalWeekSpoken: { "Semana del \($0): \($1) de \($2)" },
        reviewGoal: { "Tu objetivo para esta media temporada: \($0)" }
    )

    static let pl = ReturnStrings(
        welcomeTitle: "Witaj z powrotem",
        welcomeBody: "Fajnie, że jesteś z powrotem. Twoje jednostki i cała historia nadal tu są.",
        welcomeClose: "Zamknij",
        returnsCount: { "Dotąd naliczone: \($0)" },
        swapAction: "Zamień na inne wyzwanie",
        swapConfirmTitle: { "Zamienić na „\($0)”?" },
        swapConfirmMessage: "To wyzwanie znika z miesiąca razem z tym, co już w nim masz. Nowe liczy się od 1. dnia miesiąca. Raz w miesiącu możesz zamienić jedno wyzwanie.",
        swapConfirm: "Zamień",
        whyChallenge: { kind, done, of in
            let label = switch kind {
            case .checkIns: "poranki z ankietą"
            case .hrvMornings: "poranki z pomiarem HRV"
            case .goodNights: "noce po \(returnSleepHours) godzin lub więcej"
            case .mobility: "dni z mobilnością"
            case .recoveryAfterMatches: "mecze z lekką regeneracją po nich"
            case .restWeeks: "tygodnie z dniem odpoczynku"
            case .warmUpWeeks: "tygodnie z FIFA 11+ dwa razy"
            case .ratedSessions: "ocenione treningi"
            case .matchNotes: "mecze z notatką w dzienniku"
            }
            return "Dlaczego to: w \(returnWeeks) tygodniach przed tym miesiącem – \(label): \(done) z \(of)."
        },
        whyFresh: "Dlaczego to: z ostatnich tygodni nie ma jeszcze na czym się oprzeć, to pierwsza propozycja.",
        goalTitle: "Mój cel na tę połowę sezonu",
        goalHint: "Cel o tym, co robisz („dwa treningi w tygodniu”, „rozgrzewka przed każdym meczem”), zależy od ciebie. Wynik zależy też od innych.",
        goalPlaceholder: "np. Dwa treningi w tygodniu",
        goalOffer: "Zapisz cel na tę połowę sezonu",
        goalSave: "Zapisz",
        goalEdit: "Edytuj",
        goalPrivacy: "Ten cel zostaje w tym iPhonie i w twojej własnej kopii zapasowej. Nie jest udostępniany i nie ma go w żadnym eksporcie. „Usuń wszystkie dane” go usuwa.",
        goalHalf: { half, season in half == 1 ? "Pierwsza połowa \(season)" : "Druga połowa \(season)" },
        goalEarlier: "Wcześniejsze cele",
        goalCounted: "Wybierz cel, który aplikacja liczy",
        goalCountedTitle: { kind, n in "\(n) " + (kind == .trainings ? slavicPlural(n, one: "trening", few: "treningi", many: "treningów") : slavicPlural(n, one: "mecz", few: "mecze", many: "meczów")) + " w tygodniu" },
        goalCountedNote: "Liczony cel korzysta z treningów i meczów zapisanych w aplikacji, w tygodniach od poniedziałku.",
        goalWeeksMet: { "Spełnione tygodnie: \($0) z \($1)" },
        goalThisWeek: { "W tym tygodniu: \($0) z \($1)" },
        goalWeekSpoken: { "Tydzień od \($0): \($1) z \($2)" },
        reviewGoal: { "Twój cel na tę połowę sezonu: \($0)" }
    )
}
