import Foundation

extension L10n {
    /// Rep counting on the watch (beta), in the current language.
    public static var reps: RepStrings { reps(.current) }

    public static func reps(_ language: AppLanguage) -> RepStrings {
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

/// The live count during a strength set and the confirmation after it. Kept apart from `GuidedStrings`, which
/// other guided-workout features change at the same time.
public struct RepStrings: Sendable {
    public let beta: String
    /// Under the live count: "of 12".
    public let ofTarget: @Sendable (Int) -> String
    /// A one-sided set counts both sides in one go.
    public let bothSides: String
    public let confirmTitle: String
    public let confirmHint: String
    /// Shown once the player turned the crown away from the counted number.
    public let counted: @Sendable (Int) -> String
    public let save: String
    /// The counter was off by 2 or more too often for this exercise (RepCountTrust).
    public let countingOff: String
}

extension RepStrings {
    static let en = RepStrings(
        beta: "Estimate",
        ofTarget: { "of \($0)" },
        bothSides: "both sides",
        confirmTitle: "Reps",
        confirmHint: "Turn the crown to correct",
        counted: { "Counted: \($0)" },
        save: "Save",
        countingOff: "Rep counting is off for this exercise: it missed by 2 or more too often."
    )

    static let cs = RepStrings(
        beta: "Odhad",
        ofTarget: { "z \($0)" },
        bothSides: "obě strany",
        confirmTitle: "Opakování",
        confirmHint: "Opravíš otočením korunky",
        counted: { "Napočítáno: \($0)" },
        save: "Uložit",
        countingOff: "Počítání je u tohoto cviku vypnuté: moc často se spletlo o 2 a víc."
    )

    static let de = RepStrings(
        beta: "Schätzung",
        ofTarget: { "von \($0)" },
        bothSides: "beide Seiten",
        confirmTitle: "Wiederholungen",
        confirmHint: "Mit der Krone korrigieren",
        counted: { "Gezählt: \($0)" },
        save: "Sichern",
        countingOff: "Zählen ist bei dieser Übung aus: Es lag zu oft um 2 oder mehr daneben."
    )

    static let fr = RepStrings(
        beta: "Estimation",
        ofTarget: { "sur \($0)" },
        bothSides: "les deux côtés",
        confirmTitle: "Répétitions",
        confirmHint: "Tourne la couronne pour corriger",
        counted: { "Compté : \($0)" },
        save: "Enregistrer",
        countingOff: "Comptage désactivé pour cet exercice : il s’est trop souvent trompé de 2 ou plus."
    )

    static let es = RepStrings(
        beta: "Estimación",
        ofTarget: { "de \($0)" },
        bothSides: "ambos lados",
        confirmTitle: "Repeticiones",
        confirmHint: "Gira la corona para corregir",
        counted: { "Contadas: \($0)" },
        save: "Guardar",
        countingOff: "El conteo está desactivado en este ejercicio: falló por 2 o más demasiadas veces."
    )

    static let pl = RepStrings(
        beta: "Szacunek",
        ofTarget: { "z \($0)" },
        bothSides: "obie strony",
        confirmTitle: "Powtórzenia",
        confirmHint: "Popraw, obracając koronką",
        counted: { "Zliczono: \($0)" },
        save: "Zapisz",
        countingOff: "Liczenie jest wyłączone dla tego ćwiczenia: zbyt często myliło się o 2 lub więcej."
    )
}
