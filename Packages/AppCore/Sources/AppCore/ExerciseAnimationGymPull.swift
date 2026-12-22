import Foundation

// Gym drawings, pulls: pull-up, lat pulldown, rows.

extension ExerciseAnimationCatalog {
    private static func pullPhases(_ pull: ExerciseCue, _ back: ExerciseCue, pullKind: MovementPhase = .pull, focus: BodyJoint,
                                   pullSeconds: Double = 1.2, backSeconds: Double = 1.8) -> [AnimationPhase] {
        [
            AnimationPhase(pullKind, [0, 1, 2], seconds: pullSeconds, cue: pull, focus: focus),
            AnimationPhase(.hold, [2], seconds: 0.4),
            AnimationPhase(.release, [2, 1, 0], seconds: backSeconds, cue: back, focus: focus),
            AnimationPhase(.pause, [0], seconds: 0.6),
        ]
    }

    // MARK: Pull-up

    static func pullUp() -> ExerciseAnimation {
        hangingPull(.pullUp, tuck: 1, pull: .pullUpPull, lower: .pullUpLower,
                    sources: "ACE pull-up article (hang with the arms straight, pull until the chin is over the bar, lower with control; search summary, full text not read)")
    }

    /// Pull-up and chin-up share the poses; the grip changes only in the cues and the description.
    static func hangingPull(_ id: ExerciseAnimationID, tuck: Double, pull: ExerciseCue, lower: ExerciseCue, sources: String) -> ExerciseAnimation {
        let bar = FigurePoint(0, 1.165)
        func pose(neck: FigurePoint, trunk: Double, flare: Double) -> FigurePose {
            var s = FigureSketch()
            s.sideTrunk(pelvis: neck - u(trunk) * S.spine, trunk, head: trunk + 3)
            s.hands(bar, upper: lerp(S.upperArm, 0.14, flare * tuck))
            s.place(.right, .ankle(s[.pelvis] + FigurePoint(-0.12, -0.38)), turn: -60)
            s.leg(.right)
            s.sameLegs(as: .right)
            return s.pose
        }
        let keyframes = [pose(neck: FigurePoint(0, bar.y - 0.328), trunk: 90, flare: 0), pose(neck: FigurePoint(-0.01, 0.98), trunk: 92, flare: 0.5),
                         pose(neck: FigurePoint(-0.02, 1.12), trunk: 95, flare: 1)]
        return gym(id, root: .rightWrist, keyframes: keyframes, phases: pullPhases(pull, lower, focus: .neck),
                   equipment: [EquipmentItem(.mat, .fixed(origin: FigurePoint(-0.20, bar.y - 0.01), size: FigurePoint(0.40, 0.02)))],
                   outOfPlane: bothArms, keyPose: 2, sources: sources)
    }

    // MARK: Lat pulldown

    static func latPulldown() -> ExerciseAnimation {
        func pose(_ hands: FigurePoint, flare: Double, trunk: Double) -> FigurePose {
            var s = FigureSketch()
            s.sideTrunk(pelvis: FigurePoint(0, 0.35), trunk, head: trunk)
            s.standOn(.ankle(FigurePoint(0.27, S.ankleHeight)))
            s.hands(s[.neck] + hands, upper: lerp(S.upperArm, 0.15, flare))
            return s.pose
        }
        let keyframes = [pose(FigurePoint(0.07, 0.31), flare: 0, trunk: 97), pose(FigurePoint(0.10, 0.15), flare: 0.5, trunk: 99),
                         pose(FigurePoint(0.13, -0.04), flare: 1, trunk: 101)]
        return gym(.latPulldown, root: .pelvis, keyframes: keyframes, phases: pullPhases(.latPull, .latReturn, focus: .rightWrist),
                   equipment: [EquipmentItem(.box, .fixed(origin: FigurePoint(-0.17, 0), size: FigurePoint(0.34, 0.30))),
                               EquipmentItem(.cable, .tether(anchor: FigurePoint(0.14, 1.20), joint: .rightWrist))],
                   outOfPlane: bothArms, keyPose: 2,
                   sources: "NSCA TSAC module, lat pulldown (pull the bar to the upper chest, shoulder blades down; search summary, full text not read)")
    }

    // MARK: Barbell row and dumbbell row

    static func barbellRow() -> ExerciseAnimation {
        func pose(_ row: Double) -> FigurePose {
            var s = FigureSketch()
            s.sideTrunk(pelvis: FigurePoint(-0.15, 0.47), 35, head: 40)
            s.standOn(.ankle(FigurePoint(0, S.ankleHeight)))
            let hang = s[.neck] + FigurePoint(0, -0.33), top = FigurePoint(0.03, 0.50)
            s.hands(FigurePoint.lerp(hang, top, row))
            return s.pose
        }
        return gym(.barbellRow, root: .rightAnkle, keyframes: [0, 0.5, 1].map(pose),
                   phases: pullPhases(.rowPull, .rowLower, focus: .rightWrist),
                   equipment: [EquipmentItem(.barbell, .grip(.right))], keyPose: 2,
                   sources: "NSCA TSAC module, barbell row (hinge with a flat back, pull the bar to the lower ribs, elbows back; search summary, full text not read)")
    }

    static func dumbbellRow() -> ExerciseAnimation {
        func pose(_ row: Double) -> FigurePose {
            var s = FigureSketch()
            s.sideTrunk(pelvis: FigurePoint(-0.10, 0.45), 25, head: 30)
            s.standOn(.ankle(FigurePoint(-0.02, S.ankleHeight)))
            s.arm(.left, wrist: FigurePoint(0.17, 0.27))
            let hang = FigurePoint(0.10, 0.25), top = FigurePoint(0, 0.52)
            s.arm(.right, wrist: FigurePoint.lerp(hang, top, row))
            return s.pose
        }
        return gym(.dumbbellRow, perSide: true, root: .leftWrist, keyframes: [0, 0.5, 1].map(pose),
                   phases: pullPhases(.dbRowPull, .dbRowLower, focus: .rightWrist),
                   equipment: [EquipmentItem(.bench, .fixed(origin: FigurePoint(0.10, 0), size: FigurePoint(0.45, 0.25))),
                               EquipmentItem(.dumbbell, .grip(.right))], keyPose: 2,
                   sources: "ACE dumbbell row article (one hand supported on a bench, flat back, pull the dumbbell towards the hip; search summary, full text not read); both feet on the floor is a simplification")
    }

    // MARK: Seated cable row and inverted row

    static func seatedCableRow() -> ExerciseAnimation {
        func pose(_ row: Double) -> FigurePose {
            var s = FigureSketch()
            let trunk = lerp(95, 102, row)
            s.sideTrunk(pelvis: FigurePoint(0, 0.21), trunk, head: trunk)
            s.place(.right, .ankle(FigurePoint(0.42, 0.30)), turn: 85)
            s.leg(.right)
            s.sameLegs(as: .right)
            s.hands(FigurePoint.lerp(s[.neck] + FigurePoint(0.31, -0.10), FigurePoint(0.10, 0.34), row))
            return s.pose
        }
        return gym(.seatedCableRow, root: .pelvis, keyframes: [0, 0.5, 1].map(pose),
                   phases: pullPhases(.cableRowPull, .cableRowReturn, focus: .rightWrist),
                   equipment: [EquipmentItem(.box, .fixed(origin: FigurePoint(-0.20, 0), size: FigurePoint(0.30, 0.15))),
                               EquipmentItem(.box, .fixed(origin: FigurePoint(0.50, 0.15), size: FigurePoint(0.04, 0.35))),
                               EquipmentItem(.cable, .tether(anchor: FigurePoint(0.52, 0.36), joint: .rightWrist))],
                   keyPose: 2, sources: "Design choice (no source read): sit tall with the knees slightly bent, pull the handle to the abdomen, elbows back")
    }

    static func invertedRow() -> ExerciseAnimation {
        let bar = FigurePoint(0.62, 0.68)
        func pose(_ angle: Double, flare: Double) -> FigurePose {
            var s = FigureSketch()
            s.footOnHeel(.right, heel: FigurePoint(-0.05, 0), turn: 20)
            s.bone(.rightAnkle, .rightKnee, angle, S.shank)
            s.bone(.rightKnee, .rightHip, angle, S.thigh)
            s.sideTrunk(pelvis: s[.rightHip], angle, head: angle + 3)
            s.hands(bar, upper: lerp(S.upperArm, 0.14, flare))
            s.sameLegs(as: .right)
            return s.pose
        }
        let keyframes = [pose(25, flare: 0), pose(36, flare: 0.5), pose(46, flare: 1)]
        return gym(.invertedRow, root: .rightHeel, keyframes: keyframes, phases: pullPhases(.invRowPull, .invRowLower, focus: .neck),
                   equipment: [EquipmentItem(.mat, .fixed(origin: FigurePoint(0.52, bar.y - 0.01), size: FigurePoint(0.20, 0.02))),
                               EquipmentItem(.box, .fixed(origin: FigurePoint(0.72, 0), size: FigurePoint(0.02, bar.y + 0.01)))],
                   outOfPlane: bothArms, keyPose: 2,
                   sources: "Design choice (no source read): body straight from heels to head under a bar, pull the chest to the bar")
    }
}
