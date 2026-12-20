import Foundation

/// The texts of the match-day card (MatchDay.swift) and its settings, in the six app languages. Numbers appear only where
/// docs/research/NUTRITION.md or the report's chapter 4.5 already has them (meal 3–4 hours before kickoff; the warm-up break
/// of about 10–15 minutes, Silva 2018) or are our own choice, marked in docs/research/DAY_PLANNING.md (90 minutes for the
/// routine). No dose of anything, no promise of performance, nothing about injury. French addresses the player with "tu";
/// Czech and Polish avoid past-tense forms that carry the player's gender.
public struct MatchDayStrings: Sendable {
    public let title: String
    public let eveningBefore: String
    public let checkIn: String
    public let checkInAction: String
    public let meal: String
    public let drink: String
    public let tried: String
    public let routineTitle: String
    public let goalLabel: String
    public let cueLabel: String
    public let goalPrompt: String
    public let breathing: String
    public let breathingAction: String
    public let warmUp: String
    public let warmUpAction: String
    public let watchRules: String
    public let watchRulesAction: String
    public let afterMatch: String
    public let afterMatchAction: String
    public let offer: String
    public let offerTurnOn: String
    public let offerDismiss: String
    public let editRow: String
    public let editTitle: String
    public let routineHint: String
    public let routinePlaceholder: String
    public let goalHeader: String
    public let goalPlaceholder: String
    public let cueHeader: String
    public let cuePlaceholder: String
    public let privacy: String
    public let settingsToggle: String
    public let settingsFooter: String
    public let settingsRoutineRow: String

    public static var current: MatchDayStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> MatchDayStrings {
        switch language {
        case .en: en
        case .cs: cs
        case .de: de
        case .fr: fr
        case .es: es
        case .pl: pl
        }
    }

    /// The sentence of a step in `language`; the evening after a late kickoff reuses the neutral sentence of the morning
    /// readiness (PR #600) instead of a copy.
    public func text(_ step: MatchDayStep, _ language: AppLanguage) -> String {
        switch step {
        case .eveningBefore: eveningBefore
        case .checkIn: checkIn
        case .meal: meal
        case .drink: drink
        case .tried: tried
        case .watchRules: watchRules
        case .routine: routineTitle
        case .goalAndCue: goalPrompt
        case .breathing: breathing
        case .warmUp: warmUp
        case .afterMatch: afterMatch
        case .eveningAfter: L10n.readiness(language).eveningMatchExpected
        }
    }

    static let en = MatchDayStrings(
        title: "Match-day steps",
        eveningBefore: "Dinner tonight: a bigger portion of the side dish, such as rice, pasta or potatoes.",
        checkIn: "Start with the morning check-in.",
        checkInAction: "Open the check-in",
        meal: "Eat a meal 3–4 hours before kickoff.",
        drink: "Drink with the meal and in the hours before kickoff.",
        tried: "Eat and drink what you have tried in training.",
        routineTitle: "My routine",
        goalLabel: "Goal",
        cueLabel: "Cue word",
        goalPrompt: "Add one goal for how you play, one that is in your own hands, and one cue word.",
        breathing: "Two minutes of slow breathing: breathe out for longer than you breathe in.",
        breathingAction: "Open the breathing guide",
        warmUp: "Plan your warm-up so that the break between its end and kickoff is no longer than about 10–15 minutes.",
        warmUpAction: "Open the warm-up",
        watchRules: "Check your competition's rules about wearing a watch.",
        watchRulesAction: "The watch in a league match",
        afterMatch: "After the match: rate how hard it was and answer the diary questions. Both wait in your sessions.",
        afterMatchAction: "Open sessions",
        offer: "Turn on a match-day card? A few steps for the evening before a match and for the match day.",
        offerTurnOn: "Turn on",
        offerDismiss: "Don't ask again",
        editRow: "Edit my routine, goal and cue word",
        editTitle: "Match day: my words",
        routineHint: "A few lines in your own words. The card shows them as you write them, from 90 minutes before kickoff.",
        routinePlaceholder: "e.g. Boots on, music off, three deep breaths, first word to the team.",
        goalHeader: "Goal for how you play",
        goalPlaceholder: "e.g. Look up before every pass",
        cueHeader: "Cue word",
        cuePlaceholder: "e.g. Calm",
        privacy: "These words stay on this iPhone and in your own backup. They are not shared and are in no export. Delete all data removes them.",
        settingsToggle: "Match day card",
        settingsFooter: "On Today: a few steps for the evening before a match and for the match day, timed by the kickoff in your fixtures. Off by default. Not medical advice.",
        settingsRoutineRow: "My routine, goal and cue word"
    )

    static let cs = MatchDayStrings(
        title: "Kroky na zápasový den",
        eveningBefore: "K večeři dnes větší porce přílohy, třeba rýže, těstovin nebo brambor.",
        checkIn: "Začni ranním dotazníkem.",
        checkInAction: "Otevřít ranní dotazník",
        meal: "Najez se 3–4 hodiny před výkopem.",
        drink: "Pij k jídlu a v hodinách před výkopem.",
        tried: "Jez a pij to, co máš vyzkoušené z tréninku.",
        routineTitle: "Moje rutina",
        goalLabel: "Cíl",
        cueLabel: "Klíčové slovo",
        goalPrompt: "Přidej jeden cíl k tomu, jak hraješ, který máš ve svých rukou, a jedno klíčové slovo.",
        breathing: "Dvě minuty pomalého dýchání: výdech ať je delší než nádech.",
        breathingAction: "Otevřít dechové cvičení",
        warmUp: "Naplánuj rozcvičku tak, aby pauza mezi jejím koncem a výkopem nebyla delší než asi 10–15 minut.",
        warmUpAction: "Otevřít rozcvičku",
        watchRules: "Zjisti, co o nošení hodinek říkají pravidla tvé soutěže.",
        watchRulesAction: "Hodinky v ligovém zápase",
        afterMatch: "Po zápase: ohodnoť, jak byl těžký, a odpověz na otázky deníku. Obojí čeká v tvých trénincích.",
        afterMatchAction: "Otevřít tréninky",
        offer: "Zapnout kartu zápasového dne? Pár kroků na večer před zápasem a na den zápasu.",
        offerTurnOn: "Zapnout",
        offerDismiss: "Už se neptat",
        editRow: "Upravit mou rutinu, cíl a klíčové slovo",
        editTitle: "Zápasový den: má slova",
        routineHint: "Pár řádků vlastními slovy. Karta je ukáže tak, jak je napíšeš, od 90 minut před výkopem.",
        routinePlaceholder: "např. Kopačky obuté, hudba vypnutá, tři hluboké nádechy, první slovo do kabiny.",
        goalHeader: "Cíl k tomu, jak hraješ",
        goalPlaceholder: "např. Před každou přihrávkou zvednout hlavu",
        cueHeader: "Klíčové slovo",
        cuePlaceholder: "např. Klid",
        privacy: "Tato slova zůstávají v tomto iPhonu a v tvé vlastní záloze. Nikam se nesdílejí a nejsou v žádném exportu. Smazat všechna data je smaže.",
        settingsToggle: "Karta zápasového dne",
        settingsFooter: "Na Dnes: pár kroků na večer před zápasem a na den zápasu podle času výkopu v tvém rozpisu. Ve výchozím stavu vypnuto. Není to lékařská rada.",
        settingsRoutineRow: "Moje rutina, cíl a klíčové slovo"
    )

    static let de = MatchDayStrings(
        title: "Schritte für den Spieltag",
        eveningBefore: "Zum Abendessen heute eine größere Portion Beilage, etwa Reis, Nudeln oder Kartoffeln.",
        checkIn: "Beginne mit dem Morgen-Check-in.",
        checkInAction: "Check-in öffnen",
        meal: "Iss 3–4 Stunden vor dem Anpfiff eine Mahlzeit.",
        drink: "Trink zur Mahlzeit und in den Stunden vor dem Anpfiff.",
        tried: "Iss und trink, was du im Training schon ausprobiert hast.",
        routineTitle: "Meine Routine",
        goalLabel: "Ziel",
        cueLabel: "Schlüsselwort",
        goalPrompt: "Füge ein Ziel dafür hinzu, wie du spielst, eines, das in deiner Hand liegt, und ein Schlüsselwort.",
        breathing: "Zwei Minuten langsam atmen: länger aus- als einatmen.",
        breathingAction: "Atemübung öffnen",
        warmUp: "Plane das Aufwärmen so, dass die Pause zwischen seinem Ende und dem Anpfiff nicht länger als etwa 10–15 Minuten dauert.",
        warmUpAction: "Aufwärmen öffnen",
        watchRules: "Prüfe die Regeln deines Wettbewerbs zum Tragen einer Uhr.",
        watchRulesAction: "Die Uhr im Ligaspiel",
        afterMatch: "Nach dem Spiel: Bewerte, wie anstrengend es war, und beantworte die Tagebuchfragen. Beides wartet in deinen Einheiten.",
        afterMatchAction: "Einheiten öffnen",
        offer: "Spieltag-Karte einschalten? Ein paar Schritte für den Abend davor und den Spieltag.",
        offerTurnOn: "Einschalten",
        offerDismiss: "Nicht mehr fragen",
        editRow: "Meine Routine, mein Ziel und mein Schlüsselwort bearbeiten",
        editTitle: "Spieltag: meine Worte",
        routineHint: "Ein paar Zeilen in deinen eigenen Worten. Die Karte zeigt sie so, wie du sie schreibst, ab 90 Minuten vor dem Anpfiff.",
        routinePlaceholder: "z. B. Schuhe an, Musik aus, drei tiefe Atemzüge, erstes Wort an die Mannschaft.",
        goalHeader: "Ziel dafür, wie du spielst",
        goalPlaceholder: "z. B. Vor jedem Pass den Kopf heben",
        cueHeader: "Schlüsselwort",
        cuePlaceholder: "z. B. Ruhe",
        privacy: "Diese Worte bleiben auf diesem iPhone und in deinem eigenen Backup. Sie werden nicht geteilt und stehen in keinem Export. „Alle Daten löschen“ entfernt sie.",
        settingsToggle: "Spieltag-Karte",
        settingsFooter: "Auf Heute: ein paar Schritte für den Abend vor einem Spiel und den Spieltag, nach der Anstoßzeit in deinem Spielplan. Standardmäßig aus. Keine medizinische Beratung.",
        settingsRoutineRow: "Meine Routine, mein Ziel und mein Schlüsselwort"
    )

    static let fr = MatchDayStrings(
        title: "Étapes du jour de match",
        eveningBefore: "Ce soir, prends une part plus grosse d’accompagnement au dîner, par exemple du riz, des pâtes ou des pommes de terre.",
        checkIn: "Commence par le check-in du matin.",
        checkInAction: "Ouvrir le check-in",
        meal: "Mange un repas 3 à 4 heures avant le coup d’envoi.",
        drink: "Bois pendant le repas et dans les heures qui précèdent le coup d’envoi.",
        tried: "Mange et bois ce que tu as déjà essayé à l’entraînement.",
        routineTitle: "Ma routine",
        goalLabel: "Objectif",
        cueLabel: "Mot-clé",
        goalPrompt: "Ajoute un objectif sur ta façon de jouer, qui dépend de toi, et un mot-clé.",
        breathing: "Deux minutes de respiration lente : expire plus longtemps que tu n’inspires.",
        breathingAction: "Ouvrir le guide de respiration",
        warmUp: "Organise ton échauffement pour que la pause entre sa fin et le coup d’envoi ne dépasse pas environ 10 à 15 minutes.",
        warmUpAction: "Ouvrir l’échauffement",
        watchRules: "Vérifie le règlement de ta compétition sur le port d’une montre.",
        watchRulesAction: "La montre en match de championnat",
        afterMatch: "Après le match : note l’effort et réponds aux questions du journal. Les deux t’attendent dans tes séances.",
        afterMatchAction: "Ouvrir les séances",
        offer: "Activer la carte du jour de match ? Quelques étapes pour la veille au soir et le jour du match.",
        offerTurnOn: "Activer",
        offerDismiss: "Ne plus demander",
        editRow: "Modifier ma routine, mon objectif et mon mot-clé",
        editTitle: "Jour de match : mes mots",
        routineHint: "Quelques lignes avec tes propres mots. La carte les montre telles que tu les écris, dès 90 minutes avant le coup d’envoi.",
        routinePlaceholder: "p. ex. Crampons mis, musique coupée, trois grandes respirations, premier mot au groupe.",
        goalHeader: "Objectif sur ta façon de jouer",
        goalPlaceholder: "p. ex. Lever la tête avant chaque passe",
        cueHeader: "Mot-clé",
        cuePlaceholder: "p. ex. Calme",
        privacy: "Ces mots restent sur cet iPhone et dans ta propre sauvegarde. Ils ne sont pas partagés et ne figurent dans aucun export. « Supprimer toutes les données » les efface.",
        settingsToggle: "Carte du jour de match",
        settingsFooter: "Dans Aujourd’hui : quelques étapes pour la veille au soir et le jour d’un match, selon l’heure du coup d’envoi de ton calendrier. Désactivée par défaut. Pas un avis médical.",
        settingsRoutineRow: "Ma routine, mon objectif et mon mot-clé"
    )

    static let es = MatchDayStrings(
        title: "Pasos para el día de partido",
        eveningBefore: "En la cena de hoy, una ración más grande de guarnición, por ejemplo arroz, pasta o patatas.",
        checkIn: "Empieza con el check-in matutino.",
        checkInAction: "Abrir el check-in",
        meal: "Haz una comida 3–4 horas antes del saque inicial.",
        drink: "Bebe con la comida y en las horas previas al saque inicial.",
        tried: "Come y bebe lo que ya has probado en los entrenamientos.",
        routineTitle: "Mi rutina",
        goalLabel: "Objetivo",
        cueLabel: "Palabra clave",
        goalPrompt: "Añade un objetivo sobre cómo juegas, que dependa de ti, y una palabra clave.",
        breathing: "Dos minutos de respiración lenta: espira durante más tiempo del que inspiras.",
        breathingAction: "Abrir la guía de respiración",
        warmUp: "Planifica el calentamiento para que la pausa entre su final y el saque inicial no pase de unos 10–15 minutos.",
        warmUpAction: "Abrir el calentamiento",
        watchRules: "Comprueba las normas de tu competición sobre llevar reloj.",
        watchRulesAction: "El reloj en un partido de liga",
        afterMatch: "Después del partido: valora el esfuerzo y responde a las preguntas del diario. Ambas cosas esperan en tus sesiones.",
        afterMatchAction: "Abrir sesiones",
        offer: "¿Activar la tarjeta del día de partido? Unos pasos para la noche anterior y el día del partido.",
        offerTurnOn: "Activar",
        offerDismiss: "No volver a preguntar",
        editRow: "Editar mi rutina, objetivo y palabra clave",
        editTitle: "Día de partido: mis palabras",
        routineHint: "Unas líneas con tus propias palabras. La tarjeta las muestra tal como las escribes, desde 90 minutos antes del saque inicial.",
        routinePlaceholder: "p. ej. Botas puestas, música apagada, tres respiraciones profundas, primera palabra al equipo.",
        goalHeader: "Objetivo sobre cómo juegas",
        goalPlaceholder: "p. ej. Levantar la cabeza antes de cada pase",
        cueHeader: "Palabra clave",
        cuePlaceholder: "p. ej. Calma",
        privacy: "Estas palabras se quedan en este iPhone y en tu propia copia de seguridad. No se comparten y no van en ninguna exportación. «Eliminar todos los datos» las borra.",
        settingsToggle: "Tarjeta del día de partido",
        settingsFooter: "En Hoy: unos pasos para la noche anterior a un partido y para el día del partido, según la hora del saque inicial de tu calendario. Desactivada por defecto. No es consejo médico.",
        settingsRoutineRow: "Mi rutina, objetivo y palabra clave"
    )

    static let pl = MatchDayStrings(
        title: "Kroki na dzień meczu",
        eveningBefore: "Na dzisiejszą kolację większa porcja dodatku, na przykład ryżu, makaronu lub ziemniaków.",
        checkIn: "Zacznij od porannej ankiety.",
        checkInAction: "Otwórz poranną ankietę",
        meal: "Zjedz posiłek 3–4 godziny przed rozpoczęciem meczu.",
        drink: "Pij do posiłku i w godzinach przed rozpoczęciem meczu.",
        tried: "Jedz i pij to, co masz sprawdzone na treningach.",
        routineTitle: "Moja rutyna",
        goalLabel: "Cel",
        cueLabel: "Słowo-klucz",
        goalPrompt: "Dodaj jeden cel dotyczący tego, jak grasz, zależny od ciebie, i jedno słowo-klucz.",
        breathing: "Dwie minuty spokojnego oddychania: wydech niech będzie dłuższy niż wdech.",
        breathingAction: "Otwórz ćwiczenie oddechowe",
        warmUp: "Zaplanuj rozgrzewkę tak, aby przerwa między jej końcem a rozpoczęciem meczu nie trwała dłużej niż około 10–15 minut.",
        warmUpAction: "Otwórz rozgrzewkę",
        watchRules: "Sprawdź, co przepisy twoich rozgrywek mówią o noszeniu zegarka.",
        watchRulesAction: "Zegarek w meczu ligowym",
        afterMatch: "Po meczu: oceń, jak ciężki był, i odpowiedz na pytania dziennika. Jedno i drugie czeka w twoich treningach.",
        afterMatchAction: "Otwórz treningi",
        offer: "Włączyć kartę dnia meczu? Kilka kroków na wieczór przed meczem i na dzień meczu.",
        offerTurnOn: "Włącz",
        offerDismiss: "Nie pytaj więcej",
        editRow: "Edytuj moją rutynę, cel i słowo-klucz",
        editTitle: "Dzień meczu: moje słowa",
        routineHint: "Kilka linijek własnymi słowami. Karta pokaże je tak, jak je napiszesz, od 90 minut przed rozpoczęciem meczu.",
        routinePlaceholder: "np. Buty założone, muzyka wyłączona, trzy głębokie oddechy, pierwsze słowo do drużyny.",
        goalHeader: "Cel dotyczący tego, jak grasz",
        goalPlaceholder: "np. Podnieść głowę przed każdym podaniem",
        cueHeader: "Słowo-klucz",
        cuePlaceholder: "np. Spokój",
        privacy: "Te słowa zostają w tym iPhonie i w twojej własnej kopii zapasowej. Nie są udostępniane i nie ma ich w żadnym eksporcie. „Usuń wszystkie dane” je usuwa.",
        settingsToggle: "Karta dnia meczu",
        settingsFooter: "W Dziś: kilka kroków na wieczór przed meczem i na dzień meczu, według godziny rozpoczęcia z twojego terminarza. Domyślnie wyłączona. To nie jest porada medyczna.",
        settingsRoutineRow: "Moja rutyna, cel i słowo-klucz"
    )
}
