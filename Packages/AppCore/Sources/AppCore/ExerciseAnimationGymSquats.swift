import Foundation

// Gym drawings, squat and single-leg family. Sources and design choices: docs/research/EXERCISE_ANIMATIONS.md.

extension ExerciseAnimationCatalog {
    // MARK: Goblet squat

    static func gobletSquat() -> ExerciseAnimation {
        let ankle = FigurePoint(0, S.ankleHeight)
        func pose(_ depth: Double) -> FigurePose {
            var s = FigureSketch()
            s[.rightAnkle] = ankle
            s.foot(.right, turn: 0)
            s.bone(.rightAnkle, .rightKnee, lerp(84, 58, depth), S.shank)
            s.bone(.rightKnee, .rightHip, lerp(92, 180, depth), S.thigh)
            let trunk = lerp(88, 70, depth)
            s.sideTrunk(pelvis: s[.rightHip], trunk, head: trunk + 5)
            s.hands(s.onTrunk(trunk, back: 0.08, forward: 0.09))
            s.sameLegs(as: .right)
            return s.pose
        }
        return gym(.gobletSquat, root: .rightAnkle, keyframes: [0, 0.25, 0.5, 0.75, 1].map(pose),
                   phases: [
                       AnimationPhase(.lower, [0, 1, 2, 3, 4], seconds: 2.0, cue: .squatDown, focus: .pelvis),
                       AnimationPhase(.hold, [4], seconds: 0.4, cue: .gobletBottom),
                       AnimationPhase(.rise, [4, 3, 2, 1, 0], seconds: 1.2, cue: .squatUp, focus: .pelvis),
                       AnimationPhase(.pause, [0], seconds: 0.8),
                   ],
                   equipment: [EquipmentItem(.weight, .grip(.right), radius: 0.05)], keyPose: 4,
                   sources: "ACE Exercise Library: goblet squat; depth as the back squat (design choice)")
    }

    // MARK: Leg press

    static func legPress() -> ExerciseAnimation {
        let hip = FigurePoint(-0.28, 0.32), push = 45.0
        func pose(_ reach: Double) -> FigurePose {
            var s = FigureSketch()
            s.sideTrunk(pelvis: hip, 135, head: 140)
            s.place(.right, .ankle(hip + u(push) * reach), turn: push + 90)
            s.leg(.right)
            s.hands(hip + FigurePoint(0.06, 0.05))
            s.sameLegs(as: .right)
            return s.pose
        }
        return gym(.legPress, root: .pelvis, keyframes: [0.47, 0.415, 0.36].map(pose),
                   phases: [
                       AnimationPhase(.lower, [0, 1, 2], seconds: 2.0, cue: .legPressLower, focus: .rightAnkle),
                       AnimationPhase(.press, [2, 1, 0], seconds: 1.2, cue: .legPressPush, focus: .rightAnkle),
                       AnimationPhase(.pause, [0], seconds: 0.8),
                   ],
                   equipment: [EquipmentItem(.box, .fixed(origin: FigurePoint(-0.50, 0), size: FigurePoint(0.34, 0.25)))],
                   keyPose: 2, sources: "Design choice: a 45° sled seen from the side, knees about 90° at the bottom (no source read)")
    }

    // MARK: Wall sit

    static func wallSit() -> ExerciseAnimation {
        let ankle = FigurePoint(0, S.ankleHeight), x = -S.thigh
        func pose(_ depth: Double) -> FigurePose {
            var s = FigureSketch()
            let hip = FigurePoint(x, lerp(0.455, S.thigh + S.ankleHeight, depth))
            s.sideTrunk(pelvis: hip, 90, head: 90)
            s.standOn(.ankle(ankle))
            s.hands(hip + FigurePoint(0.09, 0.03))
            return s.pose
        }
        return gym(.wallSit, root: .rightAnkle, keyframes: [0, 0.5, 1].map(pose),
                   phases: [
                       AnimationPhase(.lower, [0, 1, 2], seconds: 2.0, cue: .wallSitLower, focus: .pelvis),
                       AnimationPhase(.hold, [2], seconds: 4.0, cue: .wallSitHold),
                       AnimationPhase(.rise, [2, 1, 0], seconds: 1.5, focus: .pelvis),
                       AnimationPhase(.pause, [0], seconds: 0.6),
                   ],
                   equipment: [EquipmentItem(.box, .fixed(origin: FigurePoint(x - 0.1, 0), size: FigurePoint(0.02, 1.05)))],
                   keyPose: 2, sources: "Design choice: thighs level, shins vertical (no source read)")
    }

    // MARK: Isometric squat against pins

    static func isoSquatPins() -> ExerciseAnimation {
        let depth = 0.55
        let hold = backSquatPose(depth)
        let bar = hold[.rightWrist] + (hold[.rightWrist] - hold[.rightElbow]).unit * S.grip
        return gym(.isoSquatPins, root: .rightAnkle, keyframes: [0, depth / 2, depth].map(backSquatPose),
                   phases: [
                       AnimationPhase(.lower, [0, 1, 2], seconds: 1.6, cue: .isoSquatSetup, focus: .pelvis),
                       AnimationPhase(.hold, [2], seconds: 4.0, cue: .isoPush),
                       AnimationPhase(.rise, [2, 1, 0], seconds: 1.2, cue: .isoRelease, focus: .pelvis),
                       AnimationPhase(.pause, [0], seconds: 0.8),
                   ],
                   equipment: [EquipmentItem(.barbell, .grip(.right)),
                               EquipmentItem(.box, .fixed(origin: FigurePoint(bar.x - 0.05, bar.y - 0.035), size: FigurePoint(0.1, 0.015)))],
                   outOfPlane: bothArms, keyPose: 2,
                   sources: "Design choice: the back squat's pose at a partial depth, 3–5 s maximal push (GymCatalog row)")
    }

    // MARK: Leg extension

    static func legExtension() -> ExerciseAnimation {
        let hip = FigurePoint(-0.12, 0.46)
        let knee = hip + FigurePoint(S.thigh, 0)
        func pose(_ bend: Double) -> FigurePose {
            var s = FigureSketch()
            let shank = lerp(-8, -90, bend)
            s.sideTrunk(pelvis: hip, 95, head: 98)
            s[.rightKnee] = knee
            s.bone(.rightKnee, .rightAnkle, shank, S.shank)
            s.foot(.right, turn: shank + 90)
            s.hands(hip + FigurePoint(0.05, 0.02))
            s.sameLegs(as: .right)
            return s.pose
        }
        return gym(.legExtension, root: .pelvis, keyframes: [0, 0.5, 1].map(pose),
                   phases: [
                       AnimationPhase(.lower, [0, 1, 2], seconds: 2.5, cue: .legExtLower, focus: .rightAnkle),
                       AnimationPhase(.rise, [2, 1, 0], seconds: 1.2, cue: .legExtRise, focus: .rightAnkle),
                       AnimationPhase(.hold, [0], seconds: 0.6, cue: .legExtTop),
                   ],
                   equipment: [EquipmentItem(.bench, .fixed(origin: FigurePoint(-0.3, 0), size: FigurePoint(0.3, 0.44)))],
                   keyPose: 2, sources: "Design choice: seated, thigh level, shin from hanging to nearly straight (no source read)")
    }

    // MARK: Split squat and rear-foot-elevated split squat

    static func splitSquat() -> ExerciseAnimation {
        let stance = LungeStance()
        return gym(.splitSquat, perSide: true, root: .rightAnkle, keyframes: stance.splitKeyframes,
                   phases: [
                       AnimationPhase(.lower, [0, 1, 2], seconds: 1.6, cue: .lungeLower, focus: .pelvis),
                       AnimationPhase(.hold, [2], seconds: 0.4, cue: .lungeBottom),
                       AnimationPhase(.rise, [2, 1, 0], seconds: 1.2, cue: .lungeRise, focus: .pelvis),
                       AnimationPhase(.pause, [0], seconds: 0.6),
                   ],
                   equipment: dumbbells, keyPose: 2,
                   sources: "NSCA lifting proficiency checklist: lunge (lead knee over the foot, trailing knee 3–5 cm off the floor); ACE reverse lunge")
    }

    static func splitSquatRearFoot() -> ExerciseAnimation {
        let benchHeight = 0.25
        let toe = FigurePoint(-0.5, benchHeight), front = FigurePoint(0, S.ankleHeight)
        func pose(_ hipY: Double) -> FigurePose {
            var s = FigureSketch()
            s.sideTrunk(pelvis: FigurePoint(-S.thigh, hipY), 88, head: 90)
            s.place(.right, .ankle(front))
            s.leg(.right)
            s.place(.left, .toe(toe), turn: -50)
            s.leg(.left)
            s.hands(s[.neck] - FigurePoint(0, S.upperArm + S.forearm))
            return s.pose
        }
        return gym(.splitSquatRearFoot, perSide: true, root: .rightAnkle, keyframes: [0.455, 0.37, 0.285].map(pose),
                   phases: [
                       AnimationPhase(.pause, [0], seconds: 1.0, cue: .splitRearFootSetup),
                       AnimationPhase(.lower, [0, 1, 2], seconds: 1.8, cue: .lungeLower, focus: .pelvis),
                       AnimationPhase(.hold, [2], seconds: 0.4, cue: .lungeBottom),
                       AnimationPhase(.rise, [2, 1, 0], seconds: 1.2, cue: .lungeRise, focus: .pelvis),
                   ],
                   equipment: dumbbells + [EquipmentItem(.bench, .fixed(origin: FigurePoint(-0.66, 0), size: FigurePoint(0.34, benchHeight)))],
                   keyPose: 2,
                   sources: "NSCA lifting proficiency checklist: lunge; the rear-foot bench is a design choice (bench 0.25 H high, ball of the foot on it)")
    }

    // MARK: Forward lunge

    static func forwardLunge() -> ExerciseAnimation {
        let stance = LungeStance()
        let back = stance.splitAnkle, flat = FigurePoint(back.x, S.ankleHeight)
        let split = stance.splitKeyframes
        let keyframes = [
            stance.pose(hip: FigurePoint(back.x - 0.01, 0.52), back: .swing(ankle: flat, turn: 0), front: flat),
            stance.pose(hip: FigurePoint(-0.40, 0.49), back: .swing(ankle: flat, turn: 0), front: FigurePoint(-0.28, 0.12)),
            split[0], split[1], split[2],
        ]
        return gym(.forwardLunge, perSide: true, root: .leftAnkle, keyframes: keyframes,
                   phases: [
                       AnimationPhase(.stepForward, [0, 1, 2], seconds: 1.0, cue: .lungeStepForward, focus: .rightAnkle),
                       AnimationPhase(.lower, [2, 3, 4], seconds: 1.4, cue: .lungeLower, focus: .pelvis),
                       AnimationPhase(.hold, [4], seconds: 0.4, cue: .lungeBottom),
                       AnimationPhase(.rise, [4, 3, 2], seconds: 1.0, cue: .lungePushBack, focus: .pelvis),
                       AnimationPhase(.stepIn, [2, 1, 0], seconds: 1.0, focus: .rightAnkle),
                       AnimationPhase(.pause, [0], seconds: 0.6),
                   ],
                   equipment: dumbbells, keyPose: 4,
                   sources: "NSCA lifting proficiency checklist: forward lunge; ACE reverse lunge (same bottom position)")
    }

    // MARK: Step-up

    static func stepUp() -> ExerciseAnimation {
        let boxHeight = 0.18
        let right = FigurePoint(0.05, boxHeight + S.ankleHeight)
        func pose(hip: FigurePoint, left: FigurePoint, turn: Double) -> FigurePose {
            var s = FigureSketch()
            s.sideTrunk(pelvis: hip, 88, head: 91)
            s.place(.right, .ankle(right))
            s.leg(.right)
            s.place(.left, .ankle(left), turn: turn)
            s.leg(.left)
            s.hands(s[.neck] - FigurePoint(0, S.upperArm + S.forearm))
            return s.pose
        }
        let keyframes = [
            pose(hip: FigurePoint(-0.05, 0.50), left: FigurePoint(-0.22, S.ankleHeight), turn: 0),
            pose(hip: FigurePoint(0.0, 0.60), left: FigurePoint(-0.10, 0.15), turn: -10),
            pose(hip: FigurePoint(0.05, 0.67), left: FigurePoint(0.18, 0.27), turn: 0),
        ]
        return gym(.stepUp, perSide: true, root: .rightAnkle, keyframes: keyframes,
                   phases: [
                       AnimationPhase(.pause, [0], seconds: 0.8, cue: .stepUpSetup),
                       AnimationPhase(.rise, [0, 1, 2], seconds: 1.2, cue: .stepUpRise, focus: .pelvis),
                       AnimationPhase(.hold, [2], seconds: 0.3),
                       AnimationPhase(.lower, [2, 1, 0], seconds: 1.6, cue: .stepUpLower, focus: .leftAnkle),
                   ],
                   equipment: dumbbells + [EquipmentItem(.box, .fixed(origin: FigurePoint(-0.08, 0), size: FigurePoint(0.38, boxHeight)))],
                   keyPose: 2, sources: "Design choice: step onto a box 0.18 H high (about 32 cm), the working foot flat on it (no source read)")
    }
}
