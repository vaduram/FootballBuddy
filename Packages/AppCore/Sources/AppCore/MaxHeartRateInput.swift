import Foundation

extension MaxHeartRateSource {
    /// What a custom maximum heart rate may be; anything else is a typing slip.
    public static let customRange: ClosedRange<Double> = 120...230

    /// The custom source for what the player typed, or `nil` when it is not a whole number in `customRange`.
    public static func custom(typed text: String) -> MaxHeartRateSource? {
        guard let value = Int(text.trimmingCharacters(in: .whitespaces)), customRange.contains(Double(value)) else { return nil }
        return .custom(Double(value))
    }
}
