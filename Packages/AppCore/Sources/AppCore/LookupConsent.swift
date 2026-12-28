import Foundation

/// What may go to the weather and pitch services (S1, docs/PRIVACY.md): nothing until the player answers "Weather and
/// pitch lookup" (the onboarding step, or once after the update for those who set the app up before it); after that each
/// of the two switches in Settings decides for its service.
public enum LookupGate: Sendable, Equatable {
    /// Answered and switched on: ask the service.
    case send
    /// Not answered yet: lookups wait in their queues and nothing is sent.
    case hold
    /// Switched off ("Don't allow" turns both off): the queue empties and nothing is sent.
    case drop
}

extension AppSettings {
    /// The player has not answered "Weather and pitch lookup" yet.
    public var needsLookupAnswer: Bool { lookupConsentAnswered == nil }

    /// Apple Weather gets a session's position rounded to 0.01° and its hour.
    public var weatherGate: LookupGate { Self.gate(automaticWeather, answered: lookupConsentAnswered != nil) }

    /// Overpass gets the box around a session, Apple's geocoder the centre of a new pitch.
    public var pitchLookupGate: LookupGate { Self.gate(automaticPitchLookup, answered: lookupConsentAnswered != nil) }

    /// "Allow" turns both lookups on, "Don't allow" both off; Settings changes each one later.
    public mutating func answerLookups(allow: Bool, at date: Date) {
        lookupConsentAnswered = date
        automaticWeather = allow
        automaticPitchLookup = allow
    }

    static func gate(_ switchedOn: Bool, answered: Bool) -> LookupGate {
        guard switchedOn else { return .drop }
        return answered ? .send : .hold
    }
}
