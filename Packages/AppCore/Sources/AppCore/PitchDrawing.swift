import Foundation

/// What the phone draws for a pitch, decided here so every place that draws one agrees and the views only draw.
/// The pitch keeps its real length-to-width ratio, clamped to `minimumAspect...maximumAspect`. The outline, the halfway
/// line, the penalty and goal areas and the centre circle are the markings of a full-size pitch: a shorter pitch gets the
/// outline and the halfway line only, because its real markings are unknown. A pitch estimated from the player's own
/// track gets no lines at all (research Dec 2026, note 25: no thirds, boxes or ends are implied by a guess).
public struct PitchDrawing: Sendable, Equatable {
    /// The shortest and the longest ratio drawn; our choice, so a freak outline cannot make a sliver.
    public static let minimumAspect = 1.0
    public static let maximumAspect = 2.4
    /// Law 1 (IFAB): a pitch for the full game is at least 90 m long and 45 m wide. Only a pitch this size gets the
    /// penalty and goal areas and the centre circle (the areas are 40.32 m wide, so a narrower pitch cannot hold them).
    public static let markingsMinimumLength = 90.0
    public static let markingsMinimumWidth = 45.0
    /// The size the app drew every pitch at before.
    public static let standardLength = 105.0
    public static let standardWidth = 68.0

    /// The pitch's size in metres.
    public let lengthMeters: Double
    public let widthMeters: Double
    /// The outline and the halfway line.
    public let showsOutline: Bool
    /// The penalty and goal areas and the centre circle.
    public let showsMarkings: Bool

    /// The standard full-size pitch, also what is drawn without any outline.
    public static let fullSize = PitchDrawing(lengthMeters: standardLength, widthMeters: standardWidth, estimated: false)

    public init(lengthMeters: Double, widthMeters: Double, estimated: Bool) {
        let usable = lengthMeters.isFinite && widthMeters.isFinite && lengthMeters > 0 && widthMeters > 0
        self.lengthMeters = usable ? lengthMeters : Self.standardLength
        self.widthMeters = usable ? widthMeters : Self.standardWidth
        showsOutline = !estimated
        showsMarkings = !estimated && self.lengthMeters >= Self.markingsMinimumLength && self.widthMeters >= Self.markingsMinimumWidth
    }

    public init(projector: PitchProjector, estimated: Bool) {
        self.init(lengthMeters: projector.lengthMeters, widthMeters: projector.widthMeters, estimated: estimated)
    }

    /// Length over width as drawn, `minimumAspect...maximumAspect`.
    public var aspect: Double {
        min(Self.maximumAspect, max(Self.minimumAspect, lengthMeters / widthMeters))
    }
}
