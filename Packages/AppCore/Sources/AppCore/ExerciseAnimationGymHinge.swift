import Foundation

// Gym drawings, hinge and leg-curl family.

extension ExerciseAnimationCatalog {
    // MARK: Trap bar deadlift

    static func trapBarDeadlift() -> ExerciseAnimation {
        let ankle = FigurePoint(0, S.ankleHeight), gripX = 0.03
        func pose(_ depth: Double) -> FigurePose {
            var s = FigureSketch()
            let trunk = lerp(87, 45, depth)
            let gripY = lerp(0.436, PlacedEquipment.plateRadius, depth)
            let neck = FigurePoint(gripX, gripY + S.grip + S.upperArm + S.forearm)
            s.sideTrunk(pelvis: neck - u(trunk) * S.spine, trunk, head: trunk + 5)
            s.standOn(.ankle(ankle))
            s.hands(neck - FigurePoint(0, S.upperArm + S.forearm))
            return s.pose
        }
        return gym(.trapBarDeadlift, root: .rightAnkle, keyframes: [0, 0.25, 0.5, 0.75, 1].map(pose),
                   phases: [
                       AnimationPhase(.lower, [0, 1, 2, 3, 4], seconds: 2.2, cue: .deadliftLower, focus: .pelvis),
                       AnimationPhase(.hold, [4], seconds: 0.4, cue: .deadliftBottom),
                       AnimationPhase(.rise, [4, 3, 2, 1, 0], seconds: 1.4, cue: .deadliftRise, focus: .pelvis),
                       AnimationPhase(.pause, [0], seconds: 0.8),
                   ],
                   equipment: [EquipmentItem(.barbell, .grip(.right))], keyPose: 4,
                   sources: "NSCA TSAC module (deadlift: neutral spine, hips and knees extend together; search summary); trap-bar positions are a design choice")
    }

    // MARK: Single-leg Romanian deadlift

    static func singleLegDeadlift() -> ExerciseAnimation {
        let ankle = FigurePoint(0, S.ankleHeight)
        func pose(_ t: Double) -> FigurePose {
            var s = FigureSketch()
            s.place(.right, .ankle(ankle))
            let shank = lerp(84, 90, t)
            s.bone(.rightAnkle, .rightKnee, shank, S.shank)
            s.bone(.rightKnee, .rightHip, shank + lerp(8, 20, t), S.thigh)
            let trunk = lerp(90, 8, t)
            s.sideTrunk(pelvis: s[.rightHip], trunk, head: trunk + 4)
            // The free leg stays straight and in line with the trunk, so standing it hangs beside the other.
            let back = trunk + 180
            s[.leftKnee] = s[.pelvis] + u(back) * S.thigh
            s[.leftAnkle] = s[.leftKnee] + u(back) * S.shank
            s.foot(.left, turn: (trunk - 90) * pow(max(0, (t - 0.1) / 0.9), 2))
            s.hands(s[.neck] - FigurePoint(0, S.upperArm + S.forearm))
            return s.pose
        }
        return gym(.singleLegDeadlift, perSide: true, root: .rightAnkle, keyframes: [0, 0.15, 0.3, 0.5, 0.75, 1].map(pose),
                   phases: [
                       AnimationPhase(.lower, [0, 1, 2, 3, 4, 5], seconds: 2.5, cue: .sldlDown, focus: .pelvis),
                       AnimationPhase(.hold, [5], seconds: 0.4, cue: .sldlBottom),
                       AnimationPhase(.rise, [5, 4, 3, 2, 1, 0], seconds: 1.5, cue: .sldlUp, focus: .pelvis),
                       AnimationPhase(.pause, [0], seconds: 0.7),
                   ],
                   equipment: [EquipmentItem(.dumbbell, .grip(.right))], keyPose: 5,
                   sources: "Design choice, from the Romanian deadlift (NSCA Exercise Technique Manual): standing knee slightly bent, free leg in line with the trunk")
    }

    // MARK: Hip thrust

    static func hipThrust() -> ExerciseAnimation {
        let neck = FigurePoint(-0.42, 0.30), ankle = FigurePoint(0, S.ankleHeight)
        func pose(_ lift: Double) -> FigurePose {
            var s = FigureSketch()
            s[.neck] = neck
            s[.leftShoulder] = neck
            s[.rightShoulder] = neck
            let angle = lerp(-5, 13, lift)
            s[.pelvis] = neck + u(angle) * S.spine
            s[.leftHip] = s[.pelvis]
            s[.rightHip] = s[.pelvis]
            s.bone(.neck, .head, 165, S.neckToHead)
            s.standOn(.ankle(ankle))
            s.hands(s[.pelvis] + FigurePoint(0.02, 0.04))
            return s.pose
        }
        return gym(.hipThrust, root: .neck, keyframes: [0, 1.0 / 3, 2.0 / 3, 1].map(pose),
                   phases: [
                       AnimationPhase(.pause, [0], seconds: 0.8, cue: .hipThrustSetup),
                       AnimationPhase(.rise, [0, 1, 2, 3], seconds: 1.2, cue: .hipThrustRise, focus: .pelvis),
                       AnimationPhase(.hold, [3], seconds: 1.0, cue: .hipThrustTop),
                       AnimationPhase(.lower, [3, 2, 1, 0], seconds: 1.8, cue: .hipThrustLower, focus: .pelvis),
                   ],
                   equipment: [EquipmentItem(.barbell, .grip(.right)),
                               EquipmentItem(.bench, .fixed(origin: FigurePoint(-0.62, 0), size: FigurePoint(0.40, 0.25)))],
                   keyPose: 3, sources: "ACE (hip thrust: push through the feet, lift the hips; dumbbell article, search summary); the bench height and the 90° knee at the top are a design choice")
    }

    // MARK: Kettlebell swing

    static func kettlebellSwing() -> ExerciseAnimation {
        let ankle = FigurePoint(0, S.ankleHeight)
        func pose(hip: FigurePoint, trunk: Double, wrist: (FigurePoint) -> FigurePoint) -> FigurePose {
            var s = FigureSketch()
            s.sideTrunk(pelvis: hip, trunk, head: trunk + 5)
            s.standOn(.ankle(ankle))
            s.hands(wrist(s[.neck]))
            return s.pose
        }
        let keyframes = [
            pose(hip: FigurePoint(0.0, 0.525), trunk: 88) { $0 + FigurePoint(0.33, -0.02) },
            pose(hip: FigurePoint(-0.03, 0.52), trunk: 80) { $0 + u(-35) * 0.33 },
            pose(hip: FigurePoint(-0.18, 0.40), trunk: 40) { _ in FigurePoint(-0.12, 0.30) },
        ]
        return gym(.kettlebellSwing, root: .rightAnkle, keyframes: keyframes,
                   phases: [
                       AnimationPhase(.lower, [0, 1, 2], seconds: 0.9, easing: .easeOut, cue: .kbHike, focus: .pelvis),
                       AnimationPhase(.swing, [2, 1, 0], seconds: 0.5, easing: .easeIn, cue: .kbSnap, focus: .rightWrist),
                       AnimationPhase(.hold, [0], seconds: 0.3, cue: .kbTop),
                   ],
                   equipment: [EquipmentItem(.weight, .grip(.right), radius: 0.05)], keyPose: 2,
                   sources: "Design choice: a hip hinge (back flat, knees soft) with straight arms; bell at chest height at the top (no source read)")
    }

    // MARK: Isometric mid-thigh pull

    static func isoMidThighPull() -> ExerciseAnimation {
        let ankle = FigurePoint(0, S.ankleHeight), wrist = FigurePoint(-0.015, 0.45)
        func pose(flexion: Double, trunk: Double) -> FigurePose {
            var s = FigureSketch()
            s[.rightAnkle] = ankle
            s.foot(.right, turn: 0)
            s.bone(.rightAnkle, .rightKnee, 82, S.shank)
            s.bone(.rightKnee, .rightHip, 82 + flexion, S.thigh)
            s.sideTrunk(pelvis: s[.rightHip], trunk, head: trunk + 3)
            s.sameLegs(as: .right)
            s.hands(wrist)
            return s.pose
        }
        return gym(.isoMidThighPull, root: .rightAnkle,
                   keyframes: [pose(flexion: 40, trunk: 72), pose(flexion: 42, trunk: 80), pose(flexion: 45, trunk: 87)],
                   phases: [
                       AnimationPhase(.lower, [0, 1, 2], seconds: 1.4, cue: .isoPullSetup, focus: .pelvis),
                       AnimationPhase(.hold, [2], seconds: 4.0, cue: .isoPull),
                       AnimationPhase(.rise, [2, 1, 0], seconds: 1.0, cue: .isoRelease, focus: .pelvis),
                       AnimationPhase(.pause, [0], seconds: 0.8),
                   ],
                   equipment: [EquipmentItem(.barbell, .grip(.right))], keyPose: 2,
                   sources: "Comfort et al. 2019, Strength Cond J 41(2):57–79 (knee 125–145°, hip 140–150°; search summary); bar height set to mid-thigh")
    }

    // MARK: Lying leg curl

    static func lyingLegCurl() -> ExerciseAnimation {
        let hip = FigurePoint(0, 0.22)
        func pose(_ curl: Double) -> FigurePose {
            var s = FigureSketch()
            s.sideTrunk(pelvis: hip, 0, head: 0)
            s.bone(.rightHip, .rightKnee, 180, S.thigh)
            let shank = lerp(180, 80, curl)
            s.bone(.rightKnee, .rightAnkle, shank, S.shank)
            s.foot(.right, turn: shank + 90)
            s.hands(FigurePoint(0.45, 0.18))
            s.sameLegs(as: .right)
            return s.pose
        }
        return gym(.lyingLegCurl, root: .pelvis, keyframes: [0, 0.25, 0.5, 0.75, 1].map(pose),
                   phases: [
                       AnimationPhase(.pull, [0, 1, 2, 3, 4], seconds: 1.3, cue: .legCurlPull, focus: .rightAnkle),
                       AnimationPhase(.hold, [4], seconds: 0.4, cue: .legCurlTop),
                       AnimationPhase(.lower, [4, 3, 2, 1, 0], seconds: 2.2, cue: .legCurlLower, focus: .rightAnkle),
                       AnimationPhase(.pause, [0], seconds: 0.6),
                   ],
                   equipment: [EquipmentItem(.box, .fixed(origin: FigurePoint(-0.28, 0), size: FigurePoint(0.75, 0.16)))],
                   keyPose: 4, sources: "Design choice: lying face down, heels curled towards the buttocks (no source read)")
    }
}
