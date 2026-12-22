import Foundation

// Helpers the gym drawings share: legs and arms placed with two-bone IK on true segment lengths, so a
// pose is described by where the pelvis, the feet and the hands are.

extension FigureSketch {
    enum Foothold {
        case ankle(FigurePoint)
        case toe(FigurePoint)
    }

    /// A foot on the floor (or a step) at `hold`, turned about the ankle; positive lifts the toes.
    mutating func place(_ side: BodySide, _ hold: Foothold, turn: Double = 0) {
        switch hold {
        case let .ankle(point):
            joints[.ankle(side)] = point
            foot(side, turn: turn)
        case let .toe(point):
            footOnToe(side, toe: point, turn: turn)
        }
    }

    /// The same foot standing on its heel, toes up.
    mutating func footOnHeel(_ side: BodySide, heel: FigurePoint, turn degrees: Double) {
        joints[.heel(side)] = heel
        joints[.ankle(side)] = heel - Self.heelVector.rotated(by: radians(degrees))
        joints[.toe(side)] = self[.ankle(side)] + Self.toeVector.rotated(by: radians(degrees))
    }

    /// Knee by IK between hip and ankle; the knee points the way the athlete faces.
    mutating func leg(_ side: BodySide) {
        bend(.hip(side), .knee(side), .ankle(side), FigureSkeleton.thigh, FigureSkeleton.shank, turn: 1)
    }

    /// Both legs the same, planted at `hold`.
    mutating func standOn(_ hold: Foothold, turn: Double = 0) {
        place(.right, hold, turn: turn)
        leg(.right)
        sameLegs(as: .right)
    }

    /// Arm by IK from the shoulder to `wrist`; `upper` is shorter for an elbow that flares out of the plane.
    mutating func arm(_ side: BodySide, wrist: FigurePoint, turn: Double = -1, upper: Double = FigureSkeleton.upperArm) {
        joints[.wrist(side)] = wrist
        bend(.shoulder(side), .elbow(side), .wrist(side), upper, FigureSkeleton.forearm, turn: turn)
    }

    /// Both arms the same.
    mutating func hands(_ wrist: FigurePoint, turn: Double = -1, upper: Double = FigureSkeleton.upperArm) {
        arm(.right, wrist: wrist, turn: turn, upper: upper)
        sameArms(as: .right)
    }

    /// The point `back` down the trunk and `forward` ahead of it, from the neck: where the chest is.
    func onTrunk(_ trunk: Double, back: Double, forward: Double) -> FigurePoint {
        self[.neck] - u(trunk) * back + u(trunk - 90) * forward
    }
}

extension ExerciseAnimationCatalog {
    /// A drawing from keyframes and phases with the gym defaults.
    static func gym(_ id: ExerciseAnimationID, view: FigureView = .side, perSide: Bool = false, root: BodyJoint,
                    keyframes: [FigurePose], phases: [AnimationPhase], equipment: [EquipmentItem] = [],
                    outOfPlane: Set<FigureBone> = [], keyPose: Int, sources: String) -> ExerciseAnimation {
        ExerciseAnimation(id: id, view: view, nearSide: .right, perSide: perSide, root: root, keyframes: keyframes,
                          phases: phases, equipment: equipment, outOfPlane: outOfPlane, keyPose: keyPose, sources: sources)
    }

    static let dumbbells = [EquipmentItem(.dumbbell, .grip(.right)), EquipmentItem(.dumbbell, .grip(.left))]
}
