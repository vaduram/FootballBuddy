import Foundation

/// Names the app gives new pitches, in the six app languages. Kept apart from `Strings` so the
/// pitch work does not touch the shared tables.
public struct PitchStrings: Sendable {
    /// "Pitch at Polní": from the address (street, district or town) when the map has no name.
    public let pitchAt: @Sendable (String) -> String
    /// "Pitch 3": when not even the address is known.
    public let numbered: @Sendable (Int) -> String
    /// On the watch while marking the corners: walk them one after another. A design choice, not a measured effect.
    public let markingHint: String
    /// On the watch after the fourth corner: metres the marked corners were from the rectangle, metres the watch reported.
    public let markingResult: @Sendable (Int, Int) -> String

    public static var current: PitchStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> PitchStrings {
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

extension PitchStrings {
    // A dash instead of a preposition: street names would need a case ending or an article.
    static let en = PitchStrings(pitchAt: { "Pitch at \($0)" }, numbered: { "Pitch \($0)" },
        markingHint: "Walk the four corners one after another, without a break.",
        markingResult: { "Corners \($0) m from the rectangle. The watch reported \($1) m." })
    static let cs = PitchStrings(pitchAt: { "Hřiště – \($0)" }, numbered: { "Hřiště \($0)" },
        markingHint: "Projdi čtyři rohy jeden po druhém, bez přestávky.",
        markingResult: { "Rohy jsou \($0) m od obdélníku. Hodinky hlásily \($1) m." })
    static let de = PitchStrings(pitchAt: { "Platz – \($0)" }, numbered: { "Platz \($0)" },
        markingHint: "Geh die vier Ecken nacheinander ab, ohne Pause.",
        markingResult: { "Ecken \($0) m vom Rechteck entfernt. Die Uhr meldete \($1) m." })
    static let fr = PitchStrings(pitchAt: { "Terrain – \($0)" }, numbered: { "Terrain \($0)" },
        markingHint: "Fais les quatre coins l’un après l’autre, sans pause.",
        markingResult: { "Coins à \($0) m du rectangle. La montre indiquait \($1) m." })
    static let es = PitchStrings(pitchAt: { "Campo – \($0)" }, numbered: { "Campo \($0)" },
        markingHint: "Recorre las cuatro esquinas una tras otra, sin parar.",
        markingResult: { "Esquinas a \($0) m del rectángulo. El reloj indicó \($1) m." })
    static let pl = PitchStrings(pitchAt: { "Boisko – \($0)" }, numbered: { "Boisko \($0)" },
        markingHint: "Obejdź cztery rogi jeden po drugim, bez przerwy.",
        markingResult: { "Rogi \($0) m od prostokąta. Zegarek zgłosił \($1) m." })
}
