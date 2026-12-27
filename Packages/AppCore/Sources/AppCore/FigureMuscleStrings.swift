/// The muscles coloured on the body, by the names players use; several drawn muscles share one name.
public enum FigureMuscleGroup: String, CaseIterable, Sendable {
    case glutes, quads, hamstrings, adductors, abductors, hipFlexors, calves
    case abs, obliques, lowerBack
    case chest, shoulders, lats, upperBack, biceps, triceps, forearms

    public init?(muscle: String) {
        switch muscle {
        case "pecs", "serratus": self = .chest
        case "delts", "rotatorCuff": self = .shoulders
        case "traps", "rhomboids": self = .upperBack
        case "biceps", "brachialis": self = .biceps
        case "forearmFlexors", "forearmExtensors", "brachioradialis": self = .forearms
        default: self.init(rawValue: muscle)
        }
    }

    /// In the order given, each name once.
    public static func groups(of muscles: [String]) -> [FigureMuscleGroup] {
        muscles.compactMap(FigureMuscleGroup.init(muscle:)).reduce(into: []) { if !$0.contains($1) { $0.append($1) } }
    }
}

public struct FigureMuscleStrings: Sendable {
    /// Before the names, for VoiceOver: on the screen their colour says it.
    public let working: String
    public let helping: String
    /// In the order of `FigureMuscleGroup.allCases`.
    public let names: [String]

    public func name(_ group: FigureMuscleGroup) -> String {
        names[FigureMuscleGroup.allCases.firstIndex(of: group)!]
    }

    /// "Glutes, front of thighs"; a name already said by another list is left out.
    public func list(_ muscles: [String], without named: [String] = []) -> String {
        let known = FigureMuscleGroup.groups(of: named)
        let text = FigureMuscleGroup.groups(of: muscles).filter { !known.contains($0) }.map(name).joined(separator: ", ")
        return text.prefix(1).uppercased() + text.dropFirst()
    }

    public static var current: FigureMuscleStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> FigureMuscleStrings {
        switch language {
        case .en:
            FigureMuscleStrings(working: "Work most", helping: "Help", names: [
                "glutes", "front of thighs", "hamstrings", "groin", "outer hips", "hip flexors", "calves",
                "abs", "side abs", "lower back",
                "chest", "shoulders", "lats", "upper back", "biceps", "triceps", "forearms"])
        case .cs:
            FigureMuscleStrings(working: "Pracují nejvíc", helping: "Pomáhají", names: [
                "hýždě", "přední stehna", "zadní stehna", "třísla", "boky", "ohýbače kyčle", "lýtka",
                "břicho", "šikmé břicho", "spodní záda",
                "hrudník", "ramena", "široký sval zádový", "horní záda", "biceps", "triceps", "předloktí"])
        case .de:
            FigureMuscleStrings(working: "Arbeiten am meisten", helping: "Helfen mit", names: [
                "Gesäß", "vordere Oberschenkel", "hintere Oberschenkel", "Adduktoren", "äußere Hüfte", "Hüftbeuger", "Waden",
                "Bauch", "seitlicher Bauch", "unterer Rücken",
                "Brust", "Schultern", "Latissimus", "oberer Rücken", "Bizeps", "Trizeps", "Unterarme"])
        case .fr:
            FigureMuscleStrings(working: "Travaillent le plus", helping: "Aident", names: [
                "fessiers", "avant des cuisses", "ischio-jambiers", "adducteurs", "côtés des hanches", "fléchisseurs de hanche", "mollets",
                "abdos", "obliques", "bas du dos",
                "pectoraux", "épaules", "grands dorsaux", "haut du dos", "biceps", "triceps", "avant-bras"])
        case .es:
            FigureMuscleStrings(working: "Trabajan más", helping: "Ayudan", names: [
                "glúteos", "cuádriceps", "isquiotibiales", "aductores", "lado de la cadera", "flexores de cadera", "gemelos",
                "abdominales", "oblicuos", "zona lumbar",
                "pecho", "hombros", "dorsales", "espalda alta", "bíceps", "tríceps", "antebrazos"])
        case .pl:
            FigureMuscleStrings(working: "Pracują najmocniej", helping: "Pomagają", names: [
                "pośladki", "przód ud", "tył ud", "przywodziciele", "boki bioder", "zginacze bioder", "łydki",
                "brzuch", "skośne brzucha", "dół pleców",
                "klatka piersiowa", "barki", "najszersze grzbietu", "góra pleców", "biceps", "triceps", "przedramiona"])
        }
    }
}
