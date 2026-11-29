import Foundation

/// Names the app gives new pitches, in the six app languages. Kept apart from `Strings` so the
/// pitch work does not touch the shared tables.
public struct PitchStrings: Sendable {
    /// "Pitch at Polní": from the address (street, district or town) when the map has no name.
    public let pitchAt: @Sendable (String) -> String
    /// "Pitch 3": when not even the address is known.
    public let numbered: @Sendable (Int) -> String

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
    static let en = PitchStrings(pitchAt: { "Pitch at \($0)" }, numbered: { "Pitch \($0)" })
    static let cs = PitchStrings(pitchAt: { "Hřiště – \($0)" }, numbered: { "Hřiště \($0)" })
    static let de = PitchStrings(pitchAt: { "Platz – \($0)" }, numbered: { "Platz \($0)" })
    static let fr = PitchStrings(pitchAt: { "Terrain – \($0)" }, numbered: { "Terrain \($0)" })
    static let es = PitchStrings(pitchAt: { "Campo – \($0)" }, numbered: { "Campo \($0)" })
    static let pl = PitchStrings(pitchAt: { "Boisko – \($0)" }, numbered: { "Boisko \($0)" })
}
