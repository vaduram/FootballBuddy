import Foundation

/// What the buttons say back: why one can't be used yet, that something was saved, and holding to confirm.
public struct FeedbackStrings: Sendable {
    public let saved: String
    public let restored: String
    public let holdToDelete: String
    public let keepHolding: String
    public let holdNote: String
    public let add: String
    public let needsOpponent: String
    public let needsSet: String
    public let needsRegion: String
    public let needsAnswers: String
    public let nothingChanged: String
    public let sameTimeTwice: String
    public let needsCorners: @Sendable (_ placed: Int) -> String
    public let outlineWrong: String
    public let needsAgreement: String
    public let needsStrap: String
    public let needsHandle: String
    public let needsSharing: String
    public let nothingRecorded: String

    public static var current: FeedbackStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> FeedbackStrings {
        switch language {
        case .en: en
        case .cs: cs
        case .de: de
        case .fr: fr
        case .es: es
        case .pl: pl
        }
    }

    private static let en = FeedbackStrings(
        saved: "Saved", restored: "Restored", holdToDelete: "Hold to delete", keepHolding: "Keep holding…",
        holdNote: "Hold the button until it fills. Letting go stops it.", add: "Add",
        needsOpponent: "Fill in the opponent, or turn on the weekly repeat.",
        needsSet: "Log at least one set first.",
        needsRegion: "Choose where it hurts first.",
        needsAnswers: "Answer every question first.",
        nothingChanged: "Nothing has changed yet.",
        sameTimeTwice: "The backup time is the same as the first one. Pick another day or part of the day.",
        needsCorners: { "Place all four corners first: \($0) of 4." },
        outlineWrong: "Fix the outline first: the note under the map says how.",
        needsAgreement: "Tick the agreement above first.",
        needsStrap: "Connect the chest strap first.",
        needsHandle: "Enter a handle of 3 to 20 letters or digits first.",
        needsSharing: "Turn on at least one kind of sharing first.",
        nothingRecorded: "There is no recording yet. One appears after your first session."
    )

    private static let cs = FeedbackStrings(
        saved: "Uloženo", restored: "Obnoveno", holdToDelete: "Podrž pro smazání", keepHolding: "Drž dál…",
        holdNote: "Drž tlačítko, dokud se nevyplní. Když ho pustíš, nic se nesmaže.", add: "Přidat",
        needsOpponent: "Doplň soupeře, nebo zapni opakování každý týden.",
        needsSet: "Nejdřív zapiš aspoň jednu sérii.",
        needsRegion: "Nejdřív vyber, kde to bolí.",
        needsAnswers: "Nejdřív odpověz na všechny otázky.",
        nothingChanged: "Zatím se nic nezměnilo.",
        sameTimeTwice: "Náhradní termín je stejný jako první. Vyber jiný den nebo jinou část dne.",
        needsCorners: { "Nejdřív umísti všechny čtyři rohy: \($0) ze 4." },
        outlineWrong: "Nejdřív uprav obrys: jak na to, píše poznámka pod mapou.",
        needsAgreement: "Nejdřív zaškrtni souhlas nahoře.",
        needsStrap: "Nejdřív připoj hrudní pás.",
        needsHandle: "Nejdřív zadej přezdívku, 3 až 20 písmen nebo číslic.",
        needsSharing: "Nejdřív zapni aspoň jeden způsob sdílení.",
        nothingRecorded: "Zatím tu není žádný záznam. Objeví se po prvním tréninku nebo zápase."
    )

    private static let de = FeedbackStrings(
        saved: "Gespeichert", restored: "Wiederhergestellt", holdToDelete: "Zum Löschen halten", keepHolding: "Weiter halten…",
        holdNote: "Halte die Taste, bis sie gefüllt ist. Lässt du los, wird nichts gelöscht.", add: "Hinzufügen",
        needsOpponent: "Trag den Gegner ein oder schalte die wöchentliche Wiederholung ein.",
        needsSet: "Trag zuerst mindestens einen Satz ein.",
        needsRegion: "Wähle zuerst, wo es wehtut.",
        needsAnswers: "Beantworte zuerst alle Fragen.",
        nothingChanged: "Es hat sich noch nichts geändert.",
        sameTimeTwice: "Der Ersatztermin ist derselbe wie der erste. Wähle einen anderen Tag oder eine andere Tageszeit.",
        needsCorners: { "Setz zuerst alle vier Ecken: \($0) von 4." },
        outlineWrong: "Korrigiere zuerst den Umriss: Der Hinweis unter der Karte sagt, wie.",
        needsAgreement: "Setz zuerst oben das Häkchen bei der Zustimmung.",
        needsStrap: "Verbinde zuerst den Brustgurt.",
        needsHandle: "Gib zuerst einen Namen mit 3 bis 20 Buchstaben oder Ziffern ein.",
        needsSharing: "Schalte zuerst mindestens eine Art des Teilens ein.",
        nothingRecorded: "Es gibt noch keine Aufzeichnung. Sie erscheint nach deiner ersten Einheit."
    )

    private static let fr = FeedbackStrings(
        saved: "Enregistré", restored: "Restauré", holdToDelete: "Maintiens pour supprimer", keepHolding: "Continue d’appuyer…",
        holdNote: "Maintiens le bouton jusqu’à ce qu’il soit rempli. Si tu relâches, rien n’est supprimé.", add: "Ajouter",
        needsOpponent: "Indique l’adversaire ou active la répétition chaque semaine.",
        needsSet: "Note d’abord au moins une série.",
        needsRegion: "Choisis d’abord où tu as mal.",
        needsAnswers: "Réponds d’abord à toutes les questions.",
        nothingChanged: "Rien n’a encore changé.",
        sameTimeTwice: "Le créneau de secours est le même que le premier. Choisis un autre jour ou un autre moment.",
        needsCorners: { "Place d’abord les quatre coins : \($0) sur 4." },
        outlineWrong: "Corrige d’abord le contour : la note sous la carte explique comment.",
        needsAgreement: "Coche d’abord l’accord ci-dessus.",
        needsStrap: "Connecte d’abord la ceinture cardio.",
        needsHandle: "Indique d’abord un pseudo de 3 à 20 lettres ou chiffres.",
        needsSharing: "Active d’abord au moins un type de partage.",
        nothingRecorded: "Il n’y a pas encore d’enregistrement. Il apparaîtra après ta première séance."
    )

    private static let es = FeedbackStrings(
        saved: "Guardado", restored: "Restaurado", holdToDelete: "Mantén para borrar", keepHolding: "Sigue pulsando…",
        holdNote: "Mantén el botón hasta que se llene. Si lo sueltas, no se borra nada.", add: "Añadir",
        needsOpponent: "Escribe el rival o activa la repetición semanal.",
        needsSet: "Anota primero al menos una serie.",
        needsRegion: "Elige primero dónde te duele.",
        needsAnswers: "Responde primero a todas las preguntas.",
        nothingChanged: "Todavía no ha cambiado nada.",
        sameTimeTwice: "El momento de reserva es igual que el primero. Elige otro día u otra parte del día.",
        needsCorners: { "Coloca primero las cuatro esquinas: \($0) de 4." },
        outlineWrong: "Corrige primero el contorno: la nota bajo el mapa explica cómo.",
        needsAgreement: "Marca primero el consentimiento de arriba.",
        needsStrap: "Conecta primero la banda de pecho.",
        needsHandle: "Escribe primero un apodo de 3 a 20 letras o cifras.",
        needsSharing: "Activa primero al menos una forma de compartir.",
        nothingRecorded: "Todavía no hay ninguna grabación. Aparecerá después de tu primera sesión."
    )

    private static let pl = FeedbackStrings(
        saved: "Zapisano", restored: "Przywrócono", holdToDelete: "Przytrzymaj, aby usunąć", keepHolding: "Trzymaj dalej…",
        holdNote: "Przytrzymaj przycisk, aż się wypełni. Jeśli go puścisz, nic nie zostanie usunięte.", add: "Dodaj",
        needsOpponent: "Wpisz przeciwnika albo włącz powtarzanie co tydzień.",
        needsSet: "Najpierw zapisz co najmniej jedną serię.",
        needsRegion: "Najpierw wybierz, gdzie boli.",
        needsAnswers: "Najpierw odpowiedz na wszystkie pytania.",
        nothingChanged: "Na razie nic się nie zmieniło.",
        sameTimeTwice: "Termin zapasowy jest taki sam jak pierwszy. Wybierz inny dzień albo inną porę dnia.",
        needsCorners: { "Najpierw ustaw wszystkie cztery rogi: \($0) z 4." },
        outlineWrong: "Najpierw popraw obrys: jak to zrobić, mówi notatka pod mapą.",
        needsAgreement: "Najpierw zaznacz zgodę powyżej.",
        needsStrap: "Najpierw połącz pas piersiowy.",
        needsHandle: "Najpierw wpisz pseudonim: od 3 do 20 liter lub cyfr.",
        needsSharing: "Najpierw włącz co najmniej jeden sposób udostępniania.",
        nothingRecorded: "Nie ma jeszcze żadnego nagrania. Pojawi się po pierwszej sesji."
    )
}
