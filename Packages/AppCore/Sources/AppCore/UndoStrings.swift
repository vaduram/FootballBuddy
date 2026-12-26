/// The bar after a deletion: what went, and the way back.
public struct UndoStrings: Sendable {
    public let undo: String
    public let matchDeleted: String
    public let trainingDeleted: String
    public let pitchDeleted: String
    public let runDeleted: String
    public let testDeleted: String
    public let planRemoved: String
    public let photoRemoved: String
    public let exerciseRemoved: String
    public let stepRemoved: String
    public let blockRemoved: String

    public static var current: UndoStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> UndoStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }

    static let en = UndoStrings(
        undo: "Undo",
        matchDeleted: "Match deleted",
        trainingDeleted: "Training deleted",
        pitchDeleted: "Pitch deleted",
        runDeleted: "Run deleted",
        testDeleted: "Test deleted",
        planRemoved: "Plan removed",
        photoRemoved: "Photo removed",
        exerciseRemoved: "Exercise removed",
        stepRemoved: "Step removed",
        blockRemoved: "Block removed"
    )

    static let cs = UndoStrings(
        undo: "Vrátit",
        matchDeleted: "Zápas smazán",
        trainingDeleted: "Trénink smazán",
        pitchDeleted: "Hřiště smazáno",
        runDeleted: "Běh smazán",
        testDeleted: "Test smazán",
        planRemoved: "Plán odebrán",
        photoRemoved: "Fotka odebrána",
        exerciseRemoved: "Cvik odebrán",
        stepRemoved: "Krok odebrán",
        blockRemoved: "Blok odebrán"
    )

    static let de = UndoStrings(
        undo: "Rückgängig",
        matchDeleted: "Spiel gelöscht",
        trainingDeleted: "Training gelöscht",
        pitchDeleted: "Platz gelöscht",
        runDeleted: "Lauf gelöscht",
        testDeleted: "Test gelöscht",
        planRemoved: "Plan entfernt",
        photoRemoved: "Foto entfernt",
        exerciseRemoved: "Übung entfernt",
        stepRemoved: "Schritt entfernt",
        blockRemoved: "Block entfernt"
    )

    static let fr = UndoStrings(
        undo: "Annuler",
        matchDeleted: "Match supprimé",
        trainingDeleted: "Entraînement supprimé",
        pitchDeleted: "Terrain supprimé",
        runDeleted: "Course supprimée",
        testDeleted: "Test supprimé",
        planRemoved: "Plan retiré",
        photoRemoved: "Photo retirée",
        exerciseRemoved: "Exercice retiré",
        stepRemoved: "Étape retirée",
        blockRemoved: "Bloc retiré"
    )

    static let es = UndoStrings(
        undo: "Deshacer",
        matchDeleted: "Partido eliminado",
        trainingDeleted: "Entrenamiento eliminado",
        pitchDeleted: "Campo eliminado",
        runDeleted: "Carrera eliminada",
        testDeleted: "Test eliminado",
        planRemoved: "Plan quitado",
        photoRemoved: "Foto quitada",
        exerciseRemoved: "Ejercicio quitado",
        stepRemoved: "Paso quitado",
        blockRemoved: "Bloque quitado"
    )

    static let pl = UndoStrings(
        undo: "Cofnij",
        matchDeleted: "Usunięto mecz",
        trainingDeleted: "Usunięto trening",
        pitchDeleted: "Usunięto boisko",
        runDeleted: "Usunięto bieg",
        testDeleted: "Usunięto test",
        planRemoved: "Usunięto plan",
        photoRemoved: "Usunięto zdjęcie",
        exerciseRemoved: "Usunięto ćwiczenie",
        stepRemoved: "Usunięto krok",
        blockRemoved: "Usunięto blok"
    )
}
