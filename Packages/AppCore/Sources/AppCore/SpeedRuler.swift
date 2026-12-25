import Foundation

/// The speed zones as one ruler from standing still to past the sprint bound: where each zone lies, the numbers
/// under its edges and the mark of the player's top speed. Places are shares of the ruler's length.
public struct SpeedRuler: Sendable, Hashable {
    public struct Segment: Sendable, Hashable, Identifiable {
        /// 0 for walking.
        public var id: Int
        /// Short, to stand above the segment; the band's own title is too long there.
        public var name: String
        public var start: Double
        public var end: Double
        public var length: Double { end - start }
    }

    public struct Bound: Sendable, Hashable {
        public var place: Double
        public var label: String
        /// 1 when the label goes one line lower because the one before it is too close.
        public var line: Int
    }

    public struct Mark: Sendable, Hashable {
        public var place: Double
        public var label: String
    }

    /// Every segment at least this long keeps its name readable above it; else the view lists the zones.
    static let shortestNamedLength = 0.11
    /// Two numbers closer than this would run into each other.
    static let closestLabels = 0.09

    public var segments: [Segment]
    public var bounds: [Bound]
    /// The player's top speed; `nil` without one.
    public var topSpeed: Mark?

    public var namesFit: Bool { segments.allSatisfy { $0.length >= Self.shortestNamedLength } }

    public init(bands: [ZoneBand], topSpeedKmh: Double?, language: AppLanguage = .current) {
        let top = topSpeedKmh.flatMap { $0 > 0 ? $0 : nil }
        let highest = bands.last?.lowerBound ?? 0
        let length = max(highest * 1.25, (top ?? 0) * 1.06, 1)
        let names = Self.names(language)
        segments = bands.indices.map { index in
            Segment(id: index, name: index < names.count ? names[index] : bands[index].title,
                    start: bands[index].lowerBound / length,
                    end: index + 1 < bands.count ? bands[index + 1].lowerBound / length : 1)
        }
        var marks: [Bound] = []
        for band in bands.dropFirst() {
            let place = band.lowerBound / length
            let crowded = marks.last.map { $0.line == 0 && place - $0.place < Self.closestLabels } ?? false
            marks.append(Bound(place: place, label: Self.text(band.lowerBound, language), line: crowded ? 1 : 0))
        }
        bounds = marks
        topSpeed = top.map { Mark(place: $0 / length, label: Self.youLabel(Format.number($0, digits: 1, language: language), language)) }
    }

    /// "7,2", "20".
    static func text(_ kmh: Double, _ language: AppLanguage) -> String {
        let tenths = (kmh * 10).rounded() / 10
        return Format.number(tenths, digits: tenths == tenths.rounded() ? 0 : 1, language: language)
    }

    /// Walk, jog, run, fast running, sprint.
    static func names(_ language: AppLanguage) -> [String] {
        switch language {
        case .en: ["walk", "jog", "run", "fast", "sprint"]
        case .cs: ["chůze", "klus", "běh", "rychle", "sprint"]
        case .de: ["Gehen", "Traben", "Laufen", "schnell", "Sprint"]
        case .fr: ["marche", "trot", "course", "rapide", "sprint"]
        case .es: ["andar", "trote", "carrera", "rápido", "sprint"]
        case .pl: ["chód", "trucht", "bieg", "szybko", "sprint"]
        }
    }

    /// The text at the mark.
    static func youLabel(_ speed: String, _ language: AppLanguage) -> String {
        switch language {
        case .en: "you \(speed)"
        case .cs: "ty \(speed)"
        case .de: "du \(speed)"
        case .fr: "toi \(speed)"
        case .es: "tú \(speed)"
        case .pl: "ty \(speed)"
        }
    }
}
