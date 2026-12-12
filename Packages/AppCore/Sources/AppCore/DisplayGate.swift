import Foundation

/// Lets a value that runs on continuously reach a view only when the view would draw something different. A watch ticker
/// that fires five times a second writes its observed clock through this, so the live screen redraws once a second.
public struct WholeSecondGate: Sendable {
    private var shown: Int?

    public init() {}

    /// True for the first value and whenever `seconds` is in another whole second than the last value that passed.
    public mutating func passes(_ seconds: Double) -> Bool {
        let key = Int(seconds.rounded(.down))
        guard key != shown else { return false }
        shown = key
        return true
    }

    /// The next value passes, whatever it is.
    public mutating func reset() { shown = nil }
}

public enum ShownSpeed {
    /// The two speeds read the same on screen (one decimal), or both are missing.
    public static func isSame(_ a: Double?, _ b: Double?) -> Bool {
        switch (a, b) {
        case (nil, nil): true
        case (let a?, let b?): Format.number(a, digits: 1, language: .en) == Format.number(b, digits: 1, language: .en)
        default: false
        }
    }
}
