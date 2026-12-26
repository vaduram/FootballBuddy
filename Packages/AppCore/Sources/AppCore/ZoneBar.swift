/// One bar of the heart rate zones: how long the zone lasted, drawn against the longest zone.
public struct ZoneBar: Sendable, Hashable, Identifiable {
    /// 1 for the lowest zone.
    public var number: Int
    public var seconds: Double
    /// The bar's length as a share of the longest one; 0 without any time in the zone.
    public var fraction: Double

    public var id: Int { number }

    /// The time on the bar.
    public var time: String { Format.duration(seconds) }

    /// One bar per zone, lowest first; a zone without a value has 0 seconds.
    public static func bars(zones: Int, seconds: [Double]) -> [ZoneBar] {
        let values = (0..<max(0, zones)).map { seconds.indices.contains($0) ? max(0, seconds[$0]) : 0 }
        let longest = values.max() ?? 0
        return values.enumerated().map {
            ZoneBar(number: $0.offset + 1, seconds: $0.element, fraction: longest > 0 ? $0.element / longest : 0)
        }
    }
}
