import Foundation
import SwiftUI

/// Values as VoiceOver says them: units written out ("12.4 kilometres per hour", not "km slash h")
/// in the app's language. Foundation localizes the unit names.
enum Spoken {
    static func kmh(_ metersPerSecond: Double, digits: Int = 1) -> String {
        measurement(metersPerSecond * 3.6, UnitSpeed.kilometersPerHour, digits: digits)
    }

    static func km(_ meters: Double, digits: Int = 2) -> String {
        measurement(meters / 1000, UnitLength.kilometers, digits: digits)
    }

    static func meters(_ meters: Double, digits: Int = 0) -> String {
        measurement(meters, UnitLength.meters, digits: digits)
    }

    static func centimeters(_ centimeters: Double, digits: Int = 0) -> String {
        measurement(centimeters, UnitLength.centimeters, digits: digits)
    }

    static func seconds(_ seconds: Double, digits: Int = 2) -> String {
        measurement(seconds, UnitDuration.seconds, digits: digits)
    }

    static func minutes(_ minutes: Double) -> String {
        measurement(minutes, UnitDuration.minutes, digits: 0)
    }

    /// "1 hour, 12 minutes" for a "1:12:00" clock.
    static func duration(_ seconds: Double) -> String {
        Duration.seconds(Int64(max(0, seconds.rounded())))
            .formatted(.units(allowed: [.hours, .minutes, .seconds], width: .wide))
    }

    static func bpm(_ value: Double) -> String {
        String(localized: "\(Int(value.rounded())) beats per minute")
    }

    /// "kilometres per hour", for ranges such as a speed zone.
    static var kmhUnit: String {
        let formatter = MeasurementFormatter()
        formatter.unitStyle = .long
        return formatter.string(from: UnitSpeed.kilometersPerHour)
    }

    static func measurement<U: Dimension>(_ value: Double, _ unit: U, digits: Int) -> String {
        Measurement(value: value, unit: unit).formatted(.measurement(
            width: .wide, usage: .asProvided,
            numberFormatStyle: FloatingPointFormatStyle<Double>.number.precision(.fractionLength(digits))
        ))
    }
}

/// A design size that still follows Dynamic Type, scaled like `relativeTo`.
private struct ScaledFont: ViewModifier {
    @ScaledMetric private var size: CGFloat
    private let weight: Font.Weight
    private let design: Font.Design

    init(size: CGFloat, weight: Font.Weight, design: Font.Design, relativeTo style: Font.TextStyle) {
        _size = ScaledMetric(wrappedValue: size, relativeTo: style)
        self.weight = weight
        self.design = design
    }

    func body(content: Content) -> some View {
        content.font(.system(size: size, weight: weight, design: design))
    }
}

extension View {
    func scaledFont(size: CGFloat, weight: Font.Weight = .regular, design: Font.Design = .default,
                    relativeTo style: Font.TextStyle = .largeTitle) -> some View {
        modifier(ScaledFont(size: size, weight: weight, design: design, relativeTo: style))
    }
}
