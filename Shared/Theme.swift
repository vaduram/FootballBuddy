import AppCore
import SwiftUI
#if os(iOS)
import UIKit
#endif

/// Colors from the design canvas. The iPhone follows the system appearance; the watch stays
/// dark. Zone ramps and the two-series pair were validated per appearance against its chart
/// surface (lightness steps, colour-blind separation, contrast).
enum Theme {
    static let background = adaptive(dark: 0x0B0E0C, light: 0xF3F5F0)
    static let surface = adaptive(dark: 0x161B18, light: 0xFFFFFF)
    static let card = adaptive(dark: 0x1E2420, light: 0xEEF1EA)
    static let raised = adaptive(dark: 0x232A25, light: 0xE7EBE3)
    static let divider = adaptive(dark: 0x2A322D, light: 0xD9DED5)
    static let text = adaptive(dark: 0xF1F4EE, light: 0x10140F)
    static let secondary = adaptive(dark: 0xA3ADA6, light: 0x59635C)
    /// Text, icons, links and tint. Volt is too light for text on a light background, so light
    /// mode uses a deep lime (4.5:1 on the background).
    static let accent = adaptive(dark: 0xD4F55A, light: 0x4D7C0F)
    /// Filled buttons, badges and selected chips that carry `onAccent` text: volt in both.
    static let accentFill = Color(hex: 0xD4F55A)
    static let onAccent = Color(hex: 0x0B0E0C)
    /// The track of a switched-on toggle: the light accent of dark mode would swallow the white knob.
    static let switchOn = adaptive(dark: 0x5C8A14, light: 0x4D7C0F)
    static let heart = adaptive(dark: 0xFF8A4C, light: 0xC2410C)
    /// Fills that carry `onAccent` text (readiness badge).
    static let heartFill = Color(hex: 0xFF8A4C)
    static let warningFill = Color(hex: 0xF5823A)
    static let pause = Color(hex: 0xFFE14D)
    /// The pitch canvas stays dark in both appearances so the heatmap and sprint arrows keep
    /// their contrast; draw on it with `heat` and `onPitch`.
    static let pitch = Color(hex: 0x132119)
    static let heat = Color(hex: 0xDDFF6B)
    static let onPitch = Color(hex: 0xF1F4EE)

    /// Low to high zone. Dark: brighter means faster; light: darker means faster.
    static let speedZones: [Color] = ramp(dark: [0x4A6B1F, 0x6B9424, 0x8FBC2B, 0xB5E03A, 0xDDFF6B],
                                          light: [0x93B835, 0x759E26, 0x5A8219, 0x426511, 0x2C4A09])
    /// The speed zones from walking to sprint, light to orange.
    static let speedRuler: [Color] = ramp(dark: [0xC9DE9F, 0x9CC24F, 0x6A9A1E, 0xE39A2D, 0xE05E26],
                                          light: [0xB4CF7C, 0x8FB83F, 0x5F8D17, 0xD98A1C, 0xC4480F])
    static let heartZones: [Color] = ramp(dark: [0x7A3B1C, 0xA84E22, 0xD2642A, 0xF5823A, 0xFFB27A],
                                          light: [0xEF9A4E, 0xE07A34, 0xC85E22, 0xA44716, 0x7E340F])
    /// First and second half, or training and match.
    static let seriesA = adaptive(dark: 0x7FA626, light: 0x5E8A12)
    static let seriesB = adaptive(dark: 0x4A93E6, light: 0x2F74D0)
    /// Text on a `seriesB` fill.
    static let onSeriesB = adaptive(dark: 0x0B0E0C, light: 0xFFFFFF)
    /// Sleep stages, light to dark like the depth of sleep; awake uses `heart`.
    static let sleepREM = adaptive(dark: 0x7CC6F5, light: 0x2A8BD0)
    static let sleepCore = adaptive(dark: 0x4C7EE8, light: 0x2E5BC4)
    static let sleepDeep = adaptive(dark: 0x7A62E0, light: 0x4B37A8)
    /// The sleep card's navy and the recovery card's warm brown on Today, with their borders and what is drawn on them.
    /// Text on them keeps 4.5:1: `secondary` and `text` on the tints, `accentOnTint` and `heartOnTint` for coloured text.
    static let sleepTint = adaptive(dark: 0x141A2E, light: 0xEAEEFA)
    static let sleepTintBorder = adaptive(dark: 0x27325C, light: 0xC6D1EE)
    static let sleepLink = adaptive(dark: 0x3A4672, light: 0x9AA6D0)
    static let recoveryTint = adaptive(dark: 0x211812, light: 0xFBEFE5)
    static let recoveryTintBorder = adaptive(dark: 0x40291B, light: 0xEBCDB4)
    static let recoveryTrack = adaptive(dark: 0x33231A, light: 0xF0D9C5)
    static let recoveryBand = adaptive(dark: 0x55742A, light: 0xAFCB7E)
    /// The player's usual range behind a chart, the same green on every one.
    static let usualBand = accent.opacity(0.18)
    static let accentOnTint = adaptive(dark: 0xD4F55A, light: 0x3B6309)
    static let heartOnTint = adaptive(dark: 0xFF8A4C, light: 0x9E3409)

    static func activity(_ activity: ActivityColor) -> Color {
        adaptive(dark: activity.darkHex, light: activity.lightHex)
    }
    /// An activity without a colour of its own (swimming, cycling) is grey.
    static func activity(_ activity: ActivityColor?) -> Color { activity.map { Self.activity($0) } ?? secondary }
    /// Text and icons on an activity's fill.
    static let onActivity = adaptive(dark: 0x0B0E0C, light: 0xFFFFFF)

    private static func ramp(dark: [UInt32], light: [UInt32]) -> [Color] {
        zip(dark, light).map { adaptive(dark: $0, light: $1) }
    }

    private static func adaptive(dark: UInt32, light: UInt32) -> Color {
        #if os(iOS)
        Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) })
        #else
        Color(hex: dark)
        #endif
    }
}

/// Every switch of the app, set once at the root.
struct SwitchStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Toggle(configuration).toggleStyle(.switch).tint(Theme.switchOn)
    }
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

#if os(iOS)
extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}
#endif
