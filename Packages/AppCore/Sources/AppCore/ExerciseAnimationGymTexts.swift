import Foundation

/// One text in the six languages.
struct GymText: Sendable {
    let en, cs, de, fr, es, pl: String

    init(_ en: String, _ cs: String, _ de: String, _ fr: String, _ es: String, _ pl: String) {
        self.en = en; self.cs = cs; self.de = de; self.fr = fr; self.es = es; self.pl = pl
    }

    func text(_ language: AppLanguage) -> String {
        switch language {
        case .en: en
        case .cs: cs
        case .de: de
        case .fr: fr
        case .es: es
        case .pl: pl
        }
    }
}

/// Phase names, cues and descriptions of the gym drawings; the first eight drawings keep theirs in
/// `ExerciseAnimationStrings`. Technique only: nothing about pain or injuries; French says "tu".
enum GymAnimationTexts {
    static let phases: [MovementPhase: GymText] = [
        .stepForward: GymText("Step forward", "Krok vpřed", "Schritt vor", "Pas en avant", "Paso adelante", "Krok w przód"),
        .press: GymText("Press", "Tlak", "Drücken", "Poussée", "Empuje", "Wyciskanie"),
        .pull: GymText("Pull", "Tah", "Ziehen", "Tirage", "Tirón", "Przyciąganie"),
        .jump: GymText("Jump", "Skok", "Sprung", "Saut", "Salto", "Skok"),
        .flight: GymText("In the air", "Ve vzduchu", "In der Luft", "En l'air", "En el aire", "W powietrzu"),
        .land: GymText("Land", "Dopad", "Landung", "Atterrissage", "Aterrizaje", "Lądowanie"),
        .swing: GymText("Swing", "Švih", "Schwung", "Balancé", "Balanceo", "Wymach"),
        .step: GymText("Step", "Krok", "Schritt", "Pas", "Paso", "Krok"),
    ]

    static let cues: [ExerciseCue: GymText] = merged([squatCues, hingeCues, jumpCues, pushCues, pullCues, coreCues, armCues])

    static let shows: [ExerciseAnimationID: GymText] = merged([squatShows, hingeShows, jumpShows, pushShows, pullShows, coreShows, armShows])

    static func merged<K: Hashable>(_ tables: [[K: GymText]]) -> [K: GymText] {
        var all: [K: GymText] = [:]
        for table in tables { all.merge(table) { first, _ in first } }
        return all
    }
}
