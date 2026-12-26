import Foundation
import Testing
@testable import AppCore

struct ActivityColorTests {
    private func luminance(_ hex: UInt32) -> Double {
        let channels = [16, 8, 0].map { shift -> Double in
            let value = Double((hex >> UInt32(shift)) & 0xFF) / 255
            return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channels[0] + 0.7152 * channels[1] + 0.0722 * channels[2]
    }

    private func contrast(_ a: UInt32, _ b: UInt32) -> Double {
        let (x, y) = (luminance(a), luminance(b))
        return (max(x, y) + 0.05) / (min(x, y) + 0.05)
    }

    // The surfaces and the ink of `Shared/Theme.swift`.
    @Test func readableOnEverySurfaceAndUnderItsInk() {
        for color in ActivityColor.allCases {
            for surface: UInt32 in [0xF3F5F0, 0xFFFFFF, 0xEEF1EA, 0xE7EBE3] {
                let ratio = contrast(color.lightHex, surface)
                #expect(ratio >= 4.5, "\(color) on light \(String(surface, radix: 16)): \(ratio)")
            }
            for surface: UInt32 in [0x0B0E0C, 0x161B18, 0x1E2420, 0x232A25] {
                let ratio = contrast(color.darkHex, surface)
                #expect(ratio >= 4.5, "\(color) on dark \(String(surface, radix: 16)): \(ratio)")
            }
            let lightInk = contrast(color.lightHex, 0xFFFFFF), darkInk = contrast(color.darkHex, 0x0B0E0C)
            #expect(lightInk >= 4.5)
            #expect(darkInk >= 4.5)
        }
    }

    @Test func everyActivityHasItsOwnColour() {
        #expect(Set(ActivityColor.allCases.map(\.lightHex)).count == 5)
        #expect(Set(ActivityColor.allCases.map(\.darkHex)).count == 5)
    }

    @Test func sameActivitySameColourWhereverItComesFrom() {
        let gym: ActivityColor? = .gym, run: ActivityColor? = .run, stretching: ActivityColor? = .stretching
        #expect(WorkoutActivity.gym.activityColor == gym)
        #expect(ActivityKind.gymUpperCore.activityColor == gym)
        #expect(ActivitySlot.strength.activityColor == .gym)
        #expect(WeekDayMark.Kind.extra(.gymStrength).activityColor == gym)
        #expect(WorkoutActivity.running.activityColor == run)
        #expect(WeekDayMark.Kind.run.activityColor == run)
        #expect(ActivityKind.mobility.activityColor == stretching)
        #expect(SessionKind.match.activityColor == .match)
        #expect(SessionKind.training.activityColor == .training)
    }
}
