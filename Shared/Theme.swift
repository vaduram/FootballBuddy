import SwiftUI

/// Colors from the design canvas. Zone ramps and the two-series pair were checked for
/// contrast on the dark surface and for colour-blind separation.
enum Theme {
    static let background = Color(hex: 0x0B0E0C)
    static let surface = Color(hex: 0x161B18)
    static let card = Color(hex: 0x1E2420)
    static let raised = Color(hex: 0x232A25)
    static let divider = Color(hex: 0x2A322D)
    static let text = Color(hex: 0xF1F4EE)
    static let secondary = Color(hex: 0xA3ADA6)
    static let accent = Color(hex: 0xD4F55A)
    static let onAccent = Color(hex: 0x0B0E0C)
    static let heart = Color(hex: 0xFF8A4C)
    static let pause = Color(hex: 0xFFE14D)
    static let pitch = Color(hex: 0x132119)
    static let heat = Color(hex: 0xDDFF6B)

    static let speedZones: [Color] = [0x4A6B1F, 0x6B9424, 0x8FBC2B, 0xB5E03A, 0xDDFF6B].map { Color(hex: $0) }
    static let heartZones: [Color] = [0x7A3B1C, 0xA84E22, 0xD2642A, 0xF5823A, 0xFFB27A].map { Color(hex: $0) }
    /// First and second half, or training and match.
    static let seriesA = Color(hex: 0x7FA626)
    static let seriesB = Color(hex: 0x4A93E6)
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
