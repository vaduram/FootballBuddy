/// The first run, one question per step.
public enum OnboardingStep: Int, CaseIterable, Sendable {
    case welcome, health, birthYear, club, lookups, watch

    /// Steps the progress bar counts: all but the welcome.
    public static let counted = allCases.count - 1

    /// The step after this one. A question that already has an answer (an onboarding the app was killed in) is not asked again.
    public func next(lookupsAnswered: Bool) -> OnboardingStep {
        let following = OnboardingStep(rawValue: rawValue + 1) ?? self
        return following == .lookups && lookupsAnswered ? .watch : following
    }
}

/// What the sleep card still has to ask, one thing at a time.
public enum SleepCardAsk: Equatable, Sendable {
    case health
    case sleepNeed

    public static func pending(healthAsked: Bool, profile: SleepProfile) -> SleepCardAsk? {
        if !healthAsked { return .health }
        if profile.needAsked != true && profile.needAnswerHours == nil { return .sleepNeed }
        return nil
    }
}
