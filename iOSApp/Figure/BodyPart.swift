import AppCore
import SwiftUI

/// A part of the body coloured on the same standing figure, so that a part looks the same on every screen.
struct BodyPart: Equatable {
    var muscles: Set<String>
    /// 0 from the front, half a turn from the back.
    var azimuth: Float
    /// Centre x y z, half height, half width.
    var box: [Float]?

    var scene: FigureScene {
        FigureScene(exercise: "standing", main: muscles, turn: azimuth - Self.standingAzimuth, box: box)
    }

    /// The angle the standing motion is baked with.
    static let standingAzimuth: Float = 0.35
}

extension GymPart {
    var body: BodyPart {
        switch self {
        case .legs: BodyPart(muscles: ["quads", "adductors"], azimuth: 0.35, box: [0, -3.6, 0, 5.2, 4])
        case .core: BodyPart(muscles: ["abs", "obliques"], azimuth: 0.3, box: [0, 2.6, 0, 3.4, 3])
        case .chest: BodyPart(muscles: ["pecs"], azimuth: 0.3, box: [0, 4.6, 0, 3.4, 3])
        case .back: BodyPart(muscles: ["lats", "traps", "rhomboids", "rotatorCuff"], azimuth: .pi + 0.2, box: [0, 4, 0, 3.9, 3])
        case .shoulders: BodyPart(muscles: ["delts"], azimuth: 0.75, box: [0, 5.2, 0, 3.4, 3])
        case .arms:
            BodyPart(muscles: ["biceps", "triceps", "brachialis", "brachioradialis", "forearmFlexors", "forearmExtensors"], azimuth: 1.15,
                     box: [0, 3.7, 0, 3.6, 3])
        case .fullBody:
            BodyPart(muscles: ["quads", "adductors", "abs", "obliques", "pecs", "delts", "biceps", "forearmFlexors", "calves"], azimuth: 0.35)
        }
    }
}

extension MobilityArea {
    var body: BodyPart {
        switch self {
        case .hips: BodyPart(muscles: ["glutes", "abductors", "hipFlexors"], azimuth: 1.15, box: [0, 0.4, 0, 3.6, 3])
        case .groin: BodyPart(muscles: ["adductors"], azimuth: 0.2, box: [0, -1.8, 0, 3.8, 3])
        case .hamstrings: BodyPart(muscles: ["hamstrings"], azimuth: .pi + 0.25, box: [0, -2.6, 0, 3.8, 3])
        case .calvesAnkles: BodyPart(muscles: ["calves"], azimuth: .pi + 0.3, box: [0, -5.6, 0, 3.6, 3])
        case .quads: BodyPart(muscles: ["quads"], azimuth: 0.35, box: [0, -2.6, 0, 3.8, 3])
        case .lowerBack: BodyPart(muscles: ["lowerBack"], azimuth: .pi + 0.2, box: [0, 2.4, 0, 3.4, 3])
        case .thoracic: BodyPart(muscles: ["traps", "rhomboids"], azimuth: .pi + 0.2, box: [0, 4.6, 0, 3.4, 3])
        case .shoulders: BodyPart(muscles: ["delts", "rotatorCuff"], azimuth: 0.75, box: [0, 5.2, 0, 3.4, 3])
        case .neck: BodyPart(muscles: ["neckFront"], azimuth: 0.6, box: [0, 6.4, 0, 2.6, 2.4])
        }
    }
}

/// The stretched area, in the lists and pages of mobility.
struct MobilityAreaPicture: View {
    let area: MobilityArea

    var body: some View {
        BodyPicture(scene: area.body.scene) {
            Image(systemName: "figure.flexibility").font(.title3).foregroundStyle(Theme.accent)
        }
        .accessibilityHidden(true)
    }
}

/// The picture of a part; its symbol where the body cannot be drawn.
struct GymPartPicture: View {
    let part: GymPart

    var body: some View {
        BodyPicture(scene: part.body.scene) {
            Image(systemName: part.symbol).font(.title3).foregroundStyle(Theme.accent)
        }
        .accessibilityHidden(true)
    }
}
