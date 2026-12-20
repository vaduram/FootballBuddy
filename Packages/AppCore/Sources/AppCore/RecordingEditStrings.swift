import Foundation

/// The texts of the recording edit (package D1): the edit screen, the match line "On the pitch 0–32, 51–78 min" and the two
/// words of the watch's control during a match. Kept apart from `Strings` so this work does not touch the shared tables.
/// None of them names a national association, a study or a number of ours: the substitution rules differ by country.
public struct RecordingEditStrings: Sendable {
    /// Title of the edit screen.
    public let screenTitle: String
    /// The row in the session details that opens it.
    public let entryTitle: String
    /// Under the row.
    public let entryDetail: String
    /// Chart title when the curve is speed.
    public let curveSpeed: String
    /// Chart title when there is no GPS and the curve is heart rate.
    public let curveHeart: String
    /// VoiceOver label of the speed chart.
    public let curveSpeedLabel: String
    /// VoiceOver label of the heart rate chart.
    public let curveHeartLabel: String
    /// Header of the list of stretches.
    public let stretchesHeader: String
    /// "Half 1" (number as text).
    public let halfLabel: @Sendable (String) -> String
    /// Start of a stretch.
    public let fromLabel: String
    /// End of a stretch.
    public let toLabel: String
    /// Between two stretches of a half: "Off the pitch · 19 min".
    public let offLine: @Sendable (String) -> String
    /// Button.
    public let addOff: String
    /// Title of the sheet that asks for the two times.
    public let addOffTitle: String
    /// Confirms the sheet.
    public let addOffAdd: String
    /// Puts the time between two stretches back on the pitch.
    public let removeOff: String
    /// Button: the watch's own stretches.
    public let restore: String
    /// Question before the way back.
    public let restoreConfirm: String
    /// Saves the edit.
    public let save: String
    /// Leaves without saving.
    public let cancel: String
    /// Old and new minutes on the pitch, before saving.
    public let beforeAfter: @Sendable (String, String) -> String
    /// Shown while nothing differs from the saved recording.
    public let unchanged: String
    /// Footnote: the watch's stretches, the readings and the marks stay.
    public let footKept: String
    /// Footnote: Apple Health keeps the original length.
    public let footHealth: String
    /// Footnote: what the edit does to the session load (`SessionDuration.recorded`).
    public let footLoad: String
    /// The diary's own minutes are not changed.
    public let diaryNote: @Sendable (String) -> String
    /// Offer after the final whistle (time as text).
    public let hintEnd: @Sendable (String) -> String
    /// Offer before kick-off (time as text).
    public let hintStart: @Sendable (String) -> String
    /// Takes the offer.
    public let hintApply: String
    /// Leaves the recording as it is.
    public let hintDismiss: String
    /// Refusal (minutes as text).
    public let tooShort: @Sendable (String) -> String
    /// Refusal.
    public let noStretchLeft: String
    /// Refusal.
    public let halfWouldBeEmpty: String
    /// Refusal.
    public let outsideRecording: String
    /// Refusal.
    public let noSamples: String
    /// Refusal.
    public let overlap: String
    /// Refusal.
    public let notSameHalf: String
    /// Refusal.
    public let nothingToChange: String
    /// Match details: "On the pitch 0–32, 51–78 min" (the minutes as text).
    public let pitchLine: @Sendable (String) -> String
    /// The mark on an edited match.
    public let editedMark: String
    /// Next to the mark.
    public let editedNote: String
    /// The watch's control during a match, and the line the clock shows while it is on.
    public let offThePitch: String
    /// The same control while the player is off the pitch.
    public let backOn: String

    public static var current: RecordingEditStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> RecordingEditStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }

    /// The refusal of an edit in words.
    public func text(for refusal: RecordingEdit.Refusal) -> String {
        switch refusal {
        case .noStretchLeft: noStretchLeft
        case .halfWouldBeEmpty: halfWouldBeEmpty
        case .stretchTooShort: tooShort(String(Int(RecordingEdit.minimumStretchSeconds / 60)))
        case .outsideRecording: outsideRecording
        case .noSamples: noSamples
        case .overlap: overlap
        case .notSameHalf: notSameHalf
        case .nothingToChange: nothingToChange
        }
    }


    static let en = RecordingEditStrings(
        screenTitle: "Edit recording",
        entryTitle: "Edit recording",
        entryDetail: "Trim the start or the end, or add time off the pitch.",
        curveSpeed: "Speed",
        curveHeart: "Heart rate",
        curveSpeedLabel: "Speed during the recording. The marked parts are the time on the pitch.",
        curveHeartLabel: "Heart rate during the recording. The marked parts are the time on the pitch.",
        stretchesHeader: "Time on the pitch",
        halfLabel: { n in "Half \(n)" },
        fromLabel: "From",
        toLabel: "To",
        offLine: { m in "Off the pitch · \(m) min" },
        addOff: "Add time off the pitch",
        addOffTitle: "Time off the pitch",
        addOffAdd: "Add",
        removeOff: "Remove",
        restore: "Back to the recording from the watch",
        restoreConfirm: "Go back to the recording from the watch?",
        save: "Save",
        cancel: "Cancel",
        beforeAfter: { a, b in "On the pitch: \(a) min → \(b) min" },
        unchanged: "No changes yet.",
        footKept: "The stretches the watch recorded stay stored, so you can always go back to them. Readings, goals and marks are never deleted or moved.",
        footHealth: "The workout in Apple Health keeps its original length. The app does not change Apple Health.",
        footLoad: "The load still counts the whole recorded time, from the start of the recording to the end of the last stretch: trimming the end lowers it; trimming the start or adding time off the pitch in the middle does not.",
        diaryNote: { m in "Your match diary says \(m) min. It is not changed here." },
        hintEnd: { t in "It looks like the recording ran on after play ended. Trim to \(t)?" },
        hintStart: { t in "It looks like the recording began well before play started. Trim to \(t)?" },
        hintApply: "Trim",
        hintDismiss: "Not now",
        tooShort: { m in "A stretch on the pitch must last at least \(m) min." },
        noStretchLeft: "At least one stretch on the pitch must stay.",
        halfWouldBeEmpty: "Each half needs some time on the pitch.",
        outsideRecording: "The watch recorded nothing before its first or after its last reading.",
        noSamples: "The watch measured nothing at that time, so it cannot be added to the time on the pitch.",
        overlap: "Stretches must not overlap.",
        notSameHalf: "Time off the pitch can only be removed between two stretches of the same half.",
        nothingToChange: "There is nothing to change here.",
        pitchLine: { list in "On the pitch \(list) min" },
        editedMark: "Edited",
        editedNote: "Edited by you. The watch's own recording stays stored.",
        offThePitch: "Off the pitch",
        backOn: "Back on"
    )

    static let cs = RecordingEditStrings(
        screenTitle: "Upravit záznam",
        entryTitle: "Upravit záznam",
        entryDetail: "Zkrátit začátek nebo konec, nebo přidat čas mimo hřiště.",
        curveSpeed: "Rychlost",
        curveHeart: "Tep",
        curveSpeedLabel: "Rychlost během záznamu. Označené části jsou čas na hřišti.",
        curveHeartLabel: "Tep během záznamu. Označené části jsou čas na hřišti.",
        stretchesHeader: "Čas na hřišti",
        halfLabel: { n in "\(n). poločas" },
        fromLabel: "Od",
        toLabel: "Do",
        offLine: { m in "Mimo hřiště · \(m) min" },
        addOff: "Přidat čas mimo hřiště",
        addOffTitle: "Čas mimo hřiště",
        addOffAdd: "Přidat",
        removeOff: "Odebrat",
        restore: "Zpět na záznam z hodinek",
        restoreConfirm: "Vrátit se k záznamu z hodinek?",
        save: "Uložit",
        cancel: "Zrušit",
        beforeAfter: { a, b in "Na hřišti: \(a) min → \(b) min" },
        unchanged: "Zatím beze změny.",
        footKept: "Úseky, které zaznamenaly hodinky, zůstávají uložené, takže se k nim lze kdykoli vrátit. Naměřené hodnoty, góly a značky se nikdy nemažou ani neposouvají.",
        footHealth: "Trénink v Apple Zdraví si nechává původní délku. Aplikace Apple Zdraví nemění.",
        footLoad: "Zátěž se dál počítá z celého zaznamenaného času, od začátku záznamu do konce posledního úseku: zkrácení konce ji sníží, zkrácení začátku ani čas mimo hřiště uprostřed ne.",
        diaryNote: { m in "V deníku zápasu je \(m) min. Tady se to nemění." },
        hintEnd: { t in "Vypadá to, že záznam běžel ještě dlouho po konci hry. Zkrátit na \(t)?" },
        hintStart: { t in "Vypadá to, že záznam začal dlouho před začátkem hry. Zkrátit na \(t)?" },
        hintApply: "Zkrátit",
        hintDismiss: "Teď ne",
        tooShort: { m in "Úsek na hřišti musí trvat aspoň \(m) min." },
        noStretchLeft: "Na hřišti musí zůstat aspoň jeden úsek.",
        halfWouldBeEmpty: "Každý poločas potřebuje nějaký čas na hřišti.",
        outsideRecording: "Hodinky před první a po poslední naměřené hodnotě nic nezaznamenaly.",
        noSamples: "V tu dobu hodinky nic neměřily, takže ji nejde přidat k času na hřišti.",
        overlap: "Úseky se nesmí překrývat.",
        notSameHalf: "Čas mimo hřiště jde odebrat jen mezi dvěma úseky téhož poločasu.",
        nothingToChange: "Tady není co měnit.",
        pitchLine: { list in "Na hřišti \(list) min" },
        editedMark: "Upraveno",
        editedNote: "Upraveno tebou. Záznam z hodinek zůstává uložený.",
        offThePitch: "Mimo hřiště",
        backOn: "Zpět na hřišti"
    )

    static let de = RecordingEditStrings(
        screenTitle: "Aufnahme bearbeiten",
        entryTitle: "Aufnahme bearbeiten",
        entryDetail: "Anfang oder Ende kürzen oder Zeit außerhalb des Platzes hinzufügen.",
        curveSpeed: "Tempo",
        curveHeart: "Herzfrequenz",
        curveSpeedLabel: "Tempo während der Aufnahme. Die markierten Teile sind die Zeit auf dem Platz.",
        curveHeartLabel: "Herzfrequenz während der Aufnahme. Die markierten Teile sind die Zeit auf dem Platz.",
        stretchesHeader: "Zeit auf dem Platz",
        halfLabel: { n in "\(n). Halbzeit" },
        fromLabel: "Von",
        toLabel: "Bis",
        offLine: { m in "Nicht auf dem Platz · \(m) Min." },
        addOff: "Zeit außerhalb des Platzes hinzufügen",
        addOffTitle: "Zeit außerhalb des Platzes",
        addOffAdd: "Hinzufügen",
        removeOff: "Entfernen",
        restore: "Zurück zur Aufnahme der Uhr",
        restoreConfirm: "Zur Aufnahme der Uhr zurückkehren?",
        save: "Speichern",
        cancel: "Abbrechen",
        beforeAfter: { a, b in "Auf dem Platz: \(a) Min. → \(b) Min." },
        unchanged: "Noch keine Änderungen.",
        footKept: "Die Abschnitte, die die Uhr aufgezeichnet hat, bleiben gespeichert, du kannst also jederzeit dorthin zurück. Messwerte, Tore und Markierungen werden nie gelöscht oder verschoben.",
        footHealth: "Das Training in Apple Health behält seine ursprüngliche Länge. Die App ändert Apple Health nicht.",
        footLoad: "Die Belastung zählt weiter die gesamte aufgezeichnete Zeit, vom Beginn der Aufnahme bis zum Ende des letzten Abschnitts: Ein früheres Ende senkt sie, ein späterer Beginn oder Zeit außerhalb des Platzes mittendrin nicht.",
        diaryNote: { m in "Im Spieltagebuch steht \(m) Min. Das wird hier nicht geändert." },
        hintEnd: { t in "Es sieht so aus, als wäre die Aufnahme nach dem Ende weitergelaufen. Auf \(t) kürzen?" },
        hintStart: { t in "Es sieht so aus, als hätte die Aufnahme lange vor dem Beginn angefangen. Auf \(t) kürzen?" },
        hintApply: "Kürzen",
        hintDismiss: "Jetzt nicht",
        tooShort: { m in "Ein Abschnitt auf dem Platz muss mindestens \(m) Min. dauern." },
        noStretchLeft: "Mindestens ein Abschnitt auf dem Platz muss bleiben.",
        halfWouldBeEmpty: "Jede Halbzeit braucht etwas Zeit auf dem Platz.",
        outsideRecording: "Vor dem ersten und nach dem letzten Messwert hat die Uhr nichts aufgezeichnet.",
        noSamples: "Zu dieser Zeit hat die Uhr nichts gemessen, sie lässt sich daher nicht zur Zeit auf dem Platz hinzufügen.",
        overlap: "Abschnitte dürfen sich nicht überlappen.",
        notSameHalf: "Zeit außerhalb des Platzes lässt sich nur zwischen zwei Abschnitten derselben Halbzeit entfernen.",
        nothingToChange: "Hier gibt es nichts zu ändern.",
        pitchLine: { list in "Auf dem Platz \(list) Min." },
        editedMark: "Bearbeitet",
        editedNote: "Von dir bearbeitet. Die Aufnahme der Uhr bleibt gespeichert.",
        offThePitch: "Nicht auf dem Platz",
        backOn: "Wieder auf dem Platz"
    )

    static let fr = RecordingEditStrings(
        screenTitle: "Modifier l’enregistrement",
        entryTitle: "Modifier l’enregistrement",
        entryDetail: "Raccourcir le début ou la fin, ou ajouter du temps hors du terrain.",
        curveSpeed: "Vitesse",
        curveHeart: "Fréquence cardiaque",
        curveSpeedLabel: "Vitesse pendant l’enregistrement. Les parties marquées sont le temps sur le terrain.",
        curveHeartLabel: "Fréquence cardiaque pendant l’enregistrement. Les parties marquées sont le temps sur le terrain.",
        stretchesHeader: "Temps sur le terrain",
        halfLabel: { n in "Mi-temps \(n)" },
        fromLabel: "De",
        toLabel: "À",
        offLine: { m in "Hors du terrain · \(m) min" },
        addOff: "Ajouter du temps hors du terrain",
        addOffTitle: "Temps hors du terrain",
        addOffAdd: "Ajouter",
        removeOff: "Retirer",
        restore: "Revenir à l’enregistrement de la montre",
        restoreConfirm: "Revenir à l’enregistrement de la montre ?",
        save: "Enregistrer",
        cancel: "Annuler",
        beforeAfter: { a, b in "Sur le terrain : \(a) min → \(b) min" },
        unchanged: "Aucun changement pour l’instant.",
        footKept: "Les périodes enregistrées par la montre restent stockées, tu peux donc toujours y revenir. Les mesures, les buts et les repères ne sont jamais supprimés ni déplacés.",
        footHealth: "L’entraînement dans Santé garde sa durée d’origine. L’appli ne modifie pas Santé.",
        footLoad: "La charge compte toujours tout le temps enregistré, du début de l’enregistrement à la fin de la dernière période : raccourcir la fin la réduit ; raccourcir le début ou ajouter du temps hors du terrain au milieu, non.",
        diaryNote: { m in "Le journal du match indique \(m) min. Ce n’est pas modifié ici." },
        hintEnd: { t in "On dirait que l’enregistrement a continué après la fin du jeu. Raccourcir à \(t) ?" },
        hintStart: { t in "On dirait que l’enregistrement a commencé bien avant le début du jeu. Raccourcir à \(t) ?" },
        hintApply: "Raccourcir",
        hintDismiss: "Pas maintenant",
        tooShort: { m in "Une période sur le terrain doit durer au moins \(m) min." },
        noStretchLeft: "Il faut garder au moins une période sur le terrain.",
        halfWouldBeEmpty: "Chaque mi-temps a besoin d’un peu de temps sur le terrain.",
        outsideRecording: "La montre n’a rien enregistré avant la première ni après la dernière mesure.",
        noSamples: "La montre n’a rien mesuré à ce moment-là, on ne peut donc pas l’ajouter au temps sur le terrain.",
        overlap: "Les périodes ne peuvent pas se chevaucher.",
        notSameHalf: "Le temps hors du terrain ne peut être retiré qu’entre deux périodes de la même mi-temps.",
        nothingToChange: "Il n’y a rien à changer ici.",
        pitchLine: { list in "Sur le terrain \(list) min" },
        editedMark: "Modifié",
        editedNote: "Modifié par toi. L’enregistrement de la montre reste stocké.",
        offThePitch: "Hors du terrain",
        backOn: "Retour sur le terrain"
    )

    static let es = RecordingEditStrings(
        screenTitle: "Editar la grabación",
        entryTitle: "Editar la grabación",
        entryDetail: "Recortar el inicio o el final, o añadir tiempo fuera del campo.",
        curveSpeed: "Velocidad",
        curveHeart: "Pulso",
        curveSpeedLabel: "Velocidad durante la grabación. Las partes marcadas son el tiempo en el campo.",
        curveHeartLabel: "Pulso durante la grabación. Las partes marcadas son el tiempo en el campo.",
        stretchesHeader: "Tiempo en el campo",
        halfLabel: { n in "Parte \(n)" },
        fromLabel: "Desde",
        toLabel: "Hasta",
        offLine: { m in "Fuera del campo · \(m) min" },
        addOff: "Añadir tiempo fuera del campo",
        addOffTitle: "Tiempo fuera del campo",
        addOffAdd: "Añadir",
        removeOff: "Quitar",
        restore: "Volver a la grabación del reloj",
        restoreConfirm: "¿Volver a la grabación del reloj?",
        save: "Guardar",
        cancel: "Cancelar",
        beforeAfter: { a, b in "En el campo: \(a) min → \(b) min" },
        unchanged: "Aún sin cambios.",
        footKept: "Los tramos que grabó el reloj siguen guardados, así que siempre se puede volver a ellos. Las mediciones, los goles y las marcas nunca se borran ni se mueven.",
        footHealth: "El entrenamiento en Salud conserva su duración original. La app no modifica Salud.",
        footLoad: "La carga sigue contando todo el tiempo grabado, desde el inicio de la grabación hasta el final del último tramo: recortar el final la reduce; recortar el inicio o añadir tiempo fuera del campo a la mitad, no.",
        diaryNote: { m in "El diario del partido dice \(m) min. Aquí no se cambia." },
        hintEnd: { t in "Parece que la grabación siguió después de acabar de jugar. ¿Recortar a las \(t)?" },
        hintStart: { t in "Parece que la grabación empezó mucho antes de empezar a jugar. ¿Recortar a las \(t)?" },
        hintApply: "Recortar",
        hintDismiss: "Ahora no",
        tooShort: { m in "Un tramo en el campo debe durar al menos \(m) min." },
        noStretchLeft: "Debe quedar al menos un tramo en el campo.",
        halfWouldBeEmpty: "Cada parte necesita algo de tiempo en el campo.",
        outsideRecording: "El reloj no grabó nada antes de la primera ni después de la última medición.",
        noSamples: "El reloj no midió nada en ese momento, así que no se puede añadir al tiempo en el campo.",
        overlap: "Los tramos no pueden solaparse.",
        notSameHalf: "El tiempo fuera del campo solo se puede quitar entre dos tramos de la misma parte.",
        nothingToChange: "Aquí no hay nada que cambiar.",
        pitchLine: { list in "En el campo \(list) min" },
        editedMark: "Editado",
        editedNote: "Editado por ti. La grabación del reloj sigue guardada.",
        offThePitch: "Fuera del campo",
        backOn: "Vuelta al campo"
    )

    static let pl = RecordingEditStrings(
        screenTitle: "Edytuj zapis",
        entryTitle: "Edytuj zapis",
        entryDetail: "Skróć początek lub koniec albo dodaj czas poza boiskiem.",
        curveSpeed: "Prędkość",
        curveHeart: "Tętno",
        curveSpeedLabel: "Prędkość podczas zapisu. Zaznaczone części to czas na boisku.",
        curveHeartLabel: "Tętno podczas zapisu. Zaznaczone części to czas na boisku.",
        stretchesHeader: "Czas na boisku",
        halfLabel: { n in "Połowa \(n)" },
        fromLabel: "Od",
        toLabel: "Do",
        offLine: { m in "Poza boiskiem · \(m) min" },
        addOff: "Dodaj czas poza boiskiem",
        addOffTitle: "Czas poza boiskiem",
        addOffAdd: "Dodaj",
        removeOff: "Usuń",
        restore: "Wróć do zapisu z zegarka",
        restoreConfirm: "Wrócić do zapisu z zegarka?",
        save: "Zapisz",
        cancel: "Anuluj",
        beforeAfter: { a, b in "Na boisku: \(a) min → \(b) min" },
        unchanged: "Na razie bez zmian.",
        footKept: "Odcinki zapisane przez zegarek zostają w pamięci, więc zawsze można do nich wrócić. Pomiary, gole i znaczniki nigdy nie są usuwane ani przesuwane.",
        footHealth: "Trening w aplikacji Zdrowie zachowuje pierwotną długość. Aplikacja nie zmienia danych w Zdrowiu.",
        footLoad: "Obciążenie nadal liczy cały zapisany czas, od początku zapisu do końca ostatniego odcinka: skrócenie końca je zmniejsza, skrócenie początku ani czas poza boiskiem w środku nie.",
        diaryNote: { m in "W dzienniku meczu jest \(m) min. Tu się tego nie zmienia." },
        hintEnd: { t in "Wygląda na to, że zapis trwał jeszcze po zakończeniu gry. Skrócić do \(t)?" },
        hintStart: { t in "Wygląda na to, że zapis zaczął się długo przed rozpoczęciem gry. Skrócić do \(t)?" },
        hintApply: "Skróć",
        hintDismiss: "Nie teraz",
        tooShort: { m in "Odcinek na boisku musi trwać co najmniej \(m) min." },
        noStretchLeft: "Na boisku musi zostać co najmniej jeden odcinek.",
        halfWouldBeEmpty: "Każda połowa potrzebuje trochę czasu na boisku.",
        outsideRecording: "Zegarek nic nie zapisał przed pierwszym ani po ostatnim pomiarze.",
        noSamples: "W tym czasie zegarek niczego nie mierzył, więc nie można go dodać do czasu na boisku.",
        overlap: "Odcinki nie mogą się nakładać.",
        notSameHalf: "Czas poza boiskiem można usunąć tylko między dwoma odcinkami tej samej połowy.",
        nothingToChange: "Nie ma tu czego zmieniać.",
        pitchLine: { list in "Na boisku \(list) min" },
        editedMark: "Edytowano",
        editedNote: "Edytowane przez ciebie. Zapis z zegarka zostaje w pamięci.",
        offThePitch: "Poza boiskiem",
        backOn: "Z powrotem na boisku"
    )
}
