import Foundation

// Gym drawings, pushes: bench press family, dips, plyometric push-up, medicine ball pass, overhead presses,
// lateral raise, face pull and band pull-apart.

extension ExerciseAnimationCatalog {
    // MARK: Bench press family (lying on a bench, head towards -x)

    private static let benchTop = 0.25

    /// `press` 1 is the weight straight up over the shoulders, 0 at the chest (or, for a fly, out wide).
    private static func benchPose(_ press: Double, incline: Double, fly: Bool) -> FigurePose {
        var s = FigureSketch()
        let trunk = 180 - incline
        s.sideTrunk(pelvis: FigurePoint(0, benchTop + 0.06), trunk, head: trunk - 5)
        s.standOn(.ankle(FigurePoint(0.30, S.ankleHeight)))
        let neck = s[.neck]
        let chest = fly ? neck + FigurePoint(0.07, 0.03) : s.onTrunk(trunk, back: 0.10, forward: 0.09)
        let top = neck + FigurePoint(0.03, 0.31)
        let wrist = FigurePoint.lerp(chest, top, press)
        s.hands(wrist, upper: lerp(0.14, S.upperArm, press))
        return s.pose
    }

    private static func benchEquipment(incline: Double) -> [EquipmentItem] {
        if incline == 0 { return [EquipmentItem(.bench, .fixed(origin: FigurePoint(-0.55, 0), size: FigurePoint(0.75, benchTop)))] }
        let pelvis = FigurePoint(0, benchTop + 0.06)
        return [EquipmentItem(.box, .fixed(origin: FigurePoint(-0.12, 0), size: FigurePoint(0.28, benchTop))),
                EquipmentItem(.cable, .tether(anchor: pelvis + u(180 - incline) * 0.80, joint: .pelvis))]
    }

    private static func benchPress(_ id: ExerciseAnimationID, held: [EquipmentItem], incline: Double = 0, fly: Bool = false,
                                   lower: ExerciseCue, press: ExerciseCue, sources: String) -> ExerciseAnimation {
        gym(id, root: .pelvis, keyframes: [1, 0.5, 0].map { benchPose($0, incline: incline, fly: fly) },
            phases: [
                AnimationPhase(.lower, [0, 1, 2], seconds: 1.8, cue: lower, focus: .rightWrist),
                AnimationPhase(.hold, [2], seconds: 0.4),
                AnimationPhase(.press, [2, 1, 0], seconds: 1.2, cue: press, focus: .rightWrist),
                AnimationPhase(.pause, [0], seconds: 0.6),
            ],
            equipment: benchEquipment(incline: incline) + held, outOfPlane: bothArms, keyPose: 2, sources: sources)
    }

    static func barbellBenchPress() -> ExerciseAnimation {
        benchPress(.barbellBenchPress, held: [EquipmentItem(.barbell, .grip(.right))], lower: .benchLower, press: .benchPress,
                   sources: "NSCA TSAC module, bench press (head, upper back and buttocks on the bench, feet on the floor, bar touches the chest about nipple level; search summary, full text not read); elbow angle is a design choice")
    }

    static func dumbbellBenchPress() -> ExerciseAnimation {
        benchPress(.dumbbellBenchPress, held: dumbbells, lower: .dbBenchLower, press: .dbBenchPress,
                   sources: "As the barbell bench press (NSCA TSAC module, search summary); dumbbells lowered beside the chest is a design choice")
    }

    static func inclineDumbbellPress() -> ExerciseAnimation {
        benchPress(.inclineDumbbellPress, held: dumbbells, incline: 45, lower: .inclineLower, press: .inclinePress,
                   sources: "Design choice (no source read): bench at 45 degrees, dumbbells pressed up over the shoulders")
    }

    static func chestFly() -> ExerciseAnimation {
        benchPress(.chestFly, held: dumbbells, fly: true, lower: .flyLower, press: .flyRise,
                   sources: "Design choice (no source read): arms wide in an arc with the elbows slightly bent; from the side the arms look short at the bottom")
    }

    // MARK: Dips

    static func dips() -> ExerciseAnimation {
        let wrist = FigurePoint(0, 0.81)
        func pose(neck: FigurePoint, trunk: Double) -> FigurePose {
            var s = FigureSketch()
            s.sideTrunk(pelvis: neck - u(trunk) * S.spine, trunk, head: trunk + 8)
            s.arm(.right, wrist: wrist)
            s.sameArms(as: .right)
            s.place(.right, .ankle(s[.pelvis] + FigurePoint(-0.22, -0.33)), turn: -80)
            s.leg(.right)
            s.sameLegs(as: .right)
            return s.pose
        }
        let keyframes = [pose(neck: FigurePoint(0.04, 1.13), trunk: 75), pose(neck: FigurePoint(0.10, 1.04), trunk: 67),
                         pose(neck: FigurePoint(0.17, 0.95), trunk: 60)]
        return gym(.dips, root: .rightWrist, keyframes: keyframes,
                   phases: [
                       AnimationPhase(.lower, [0, 1, 2], seconds: 1.8, cue: .dipLower, focus: .neck),
                       AnimationPhase(.hold, [2], seconds: 0.3),
                       AnimationPhase(.press, [2, 1, 0], seconds: 1.2, cue: .dipPress, focus: .neck),
                       AnimationPhase(.pause, [0], seconds: 0.6),
                   ],
                   equipment: [EquipmentItem(.mat, .fixed(origin: FigurePoint(-0.15, 0.79), size: FigurePoint(0.30, 0.02))),
                               EquipmentItem(.box, .fixed(origin: FigurePoint(-0.17, 0), size: FigurePoint(0.02, 0.79)))],
                   keyPose: 2, sources: "ACE (dips: lower by bending the arms, press back up; search summary, full text not read); forward lean and depth are design choices")
    }

    // MARK: Plyometric push-up

    static func plyoPushUp() -> ExerciseAnimation {
        let wristY = 0.03, topHeight = wristY + S.upperArm + S.forearm, bottomHeight = 0.11
        func body(_ angle: Double, lift: Double) -> FigureSketch {
            var s = FigureSketch()
            s.footOnToe(.right, toe: FigurePoint(0, lift), turn: angle - 90)
            s.bone(.rightAnkle, .rightKnee, angle, S.shank)
            s.bone(.rightKnee, .rightHip, angle, S.thigh)
            s.sideTrunk(pelvis: s[.rightHip], angle, head: angle + 4)
            return s
        }
        func angle(shoulderHeight: Double) -> Double { bisect(0, 60) { body($0, lift: 0)[.neck].y - shoulderHeight } }
        let top = angle(shoulderHeight: topHeight)
        let handX = body(top, lift: 0)[.neck].x
        func pose(_ angle: Double, lift: Double = 0) -> FigurePose {
            var s = body(angle, lift: lift)
            s[.rightWrist] = FigurePoint(handX, wristY + lift)
            let flare = (topHeight + lift - s[.neck].y) / (topHeight - bottomHeight)
            s.bend(.rightShoulder, .rightElbow, .rightWrist, lerp(S.upperArm, 0.15, flare), S.forearm, turn: -1)
            s.sameArms(as: .right)
            s.sameLegs(as: .right)
            return s.pose
        }
        let keyframes = [pose(top), pose(angle(shoulderHeight: 0.24)), pose(angle(shoulderHeight: bottomHeight)), pose(top, lift: 0.12)]
        return gym(.plyoPushUp, root: .rightToe, keyframes: keyframes,
                   phases: [
                       AnimationPhase(.lower, [0, 1, 2], seconds: 1.0, cue: .plyoDown, focus: .neck),
                       AnimationPhase(.jump, [2, 1, 3], seconds: 0.35, easing: .easeIn, cue: .plyoPush, focus: .neck),
                       AnimationPhase(.land, [3, 1, 0], seconds: 0.5, easing: .easeOut, focus: .neck),
                       AnimationPhase(.pause, [0], seconds: 0.6),
                   ],
                   equipment: [EquipmentItem(.mat, .fixed(origin: FigurePoint(-0.12, 0), size: FigurePoint(0.95, 0.012)))],
                   outOfPlane: [FigureBone(.leftShoulder, .leftElbow), FigureBone(.rightShoulder, .rightElbow)], keyPose: 3,
                   sources: "ACE push-up (body in one line); the explosive push with the hands leaving the floor is a design choice")
    }

    // MARK: Standing presses and the medicine ball pass

    private static let standAnkle = FigureSketch.Foothold.ankle(FigurePoint(0, S.ankleHeight))

    /// A standing frame whose hands are given relative to the neck.
    private static func standing(hip: FigurePoint = FigurePoint(0, 0.525), trunk: Double = 90, hands: FigurePoint, upper: Double = S.upperArm) -> JumpFrame {
        var f = JumpFrame(hip: hip, trunk: trunk, hold: standAnkle)
        f.wrist = hip + u(trunk) * S.spine + hands
        f.upper = upper
        return f
    }

    static func medBallChestPass() -> ExerciseAnimation {
        let frames = [standing(hands: FigurePoint(0.19, -0.13)), standing(hip: FigurePoint(0.02, 0.52), hands: FigurePoint(0.27, -0.08)),
                      standing(hip: FigurePoint(0.04, 0.52), hands: FigurePoint(0.33, -0.02))]
        return gym(.medBallChestPass, root: .rightAnkle, keyframes: frames.map(\.pose),
                   phases: [
                       AnimationPhase(.press, [0, 1, 2], seconds: 0.35, easing: .easeIn, cue: .passPush, focus: .rightWrist),
                       AnimationPhase(.hold, [2], seconds: 0.4),
                       AnimationPhase(.pull, [2, 1, 0], seconds: 0.9, cue: .passCatch, focus: .rightWrist),
                       AnimationPhase(.pause, [0], seconds: 0.8),
                   ],
                   equipment: [EquipmentItem(.ball, .grip(.right), radius: 0.06)], keyPose: 2,
                   sources: "Design choice (no source read): ball at the chest, push it out with the arms and a small step of the hips; the ball stays in the hands in the drawing")
    }

    static func overheadPress() -> ExerciseAnimation {
        let frames = [standing(hands: FigurePoint(0.12, 0.03)), standing(hands: FigurePoint(0.07, 0.17)), standing(hands: FigurePoint(0.01, 0.31))]
        return gym(.overheadPress, root: .rightAnkle, keyframes: frames.map(\.pose),
                   phases: [
                       AnimationPhase(.press, [0, 1, 2], seconds: 1.2, cue: .ohpPress, focus: .rightWrist),
                       AnimationPhase(.hold, [2], seconds: 0.4),
                       AnimationPhase(.lower, [2, 1, 0], seconds: 1.6, cue: .ohpLower, focus: .rightWrist),
                       AnimationPhase(.pause, [0], seconds: 0.6),
                   ],
                   equipment: [EquipmentItem(.barbell, .grip(.right))], keyPose: 2,
                   sources: "NSCA TSAC module and PTQ (overhead press: neutral spine, hands, elbows and shoulders in one vertical plane; search summary, full text not read)")
    }

    static func dumbbellShoulderPress() -> ExerciseAnimation {
        let frames = [standing(hands: FigurePoint(0.06, 0.05)), standing(hands: FigurePoint(0.04, 0.18)), standing(hands: FigurePoint(0.01, 0.31))]
        return gym(.dumbbellShoulderPress, root: .rightAnkle, keyframes: frames.map(\.pose),
                   phases: [
                       AnimationPhase(.press, [0, 1, 2], seconds: 1.2, cue: .dbPressPress, focus: .rightWrist),
                       AnimationPhase(.hold, [2], seconds: 0.4),
                       AnimationPhase(.lower, [2, 1, 0], seconds: 1.6, cue: .dbPressLower, focus: .rightWrist),
                       AnimationPhase(.pause, [0], seconds: 0.6),
                   ],
                   equipment: dumbbells, keyPose: 2,
                   sources: "As the barbell overhead press (NSCA TSAC module, search summary); dumbbells at the shoulders is a design choice")
    }

    static func pushPress() -> ExerciseAnimation {
        let rack = FigurePoint(0.12, 0.03)
        let frames = [standing(hands: rack), standing(hip: FigurePoint(-0.03, 0.46), hands: rack), standing(hands: FigurePoint(0.09, 0.14)),
                      standing(hands: FigurePoint(0.01, 0.31))]
        return gym(.pushPress, root: .rightAnkle, keyframes: frames.map(\.pose),
                   phases: [
                       AnimationPhase(.lower, [0, 1], seconds: 0.5, cue: .ppDip, focus: .pelvis),
                       AnimationPhase(.press, [1, 2, 3], seconds: 0.5, easing: .easeIn, cue: .ppDrive, focus: .rightWrist),
                       AnimationPhase(.hold, [3], seconds: 0.5),
                       AnimationPhase(.lower, [3, 0], seconds: 1.4, focus: .rightWrist),
                       AnimationPhase(.pause, [0], seconds: 0.5),
                   ],
                   equipment: [EquipmentItem(.barbell, .grip(.right))], keyPose: 3,
                   sources: "Design choice (no source read): a short dip with the trunk upright, the legs drive the bar off the shoulders, the arms finish the press")
    }

    // MARK: Lateral raise, face pull, band pull-apart

    static func lateralRaise() -> ExerciseAnimation {
        func pose(_ raise: Double) -> FigurePose {
            frontPose(pelvis: FigurePoint(0, 0.52), lean: 0, left: FigurePoint(0.11, S.ankleHeight), right: FigurePoint(-0.11, S.ankleHeight),
                      armLeft: lerp(-85, -5, raise), armRight: lerp(-95, -175, raise))
        }
        return gym(.lateralRaise, view: .front, root: .pelvis, keyframes: [0, 0.5, 1].map(pose),
                   phases: [
                       AnimationPhase(.rise, [0, 1, 2], seconds: 1.4, cue: .lateralUp, focus: .leftWrist),
                       AnimationPhase(.hold, [2], seconds: 0.4),
                       AnimationPhase(.lower, [2, 1, 0], seconds: 2.0, cue: .lateralLower, focus: .leftWrist),
                       AnimationPhase(.pause, [0], seconds: 0.5),
                   ],
                   equipment: dumbbells, outOfPlane: frontOutOfPlane, keyPose: 2,
                   sources: "ACE Exercise Library: lateral raise (raise the dumbbells out to the sides to shoulder height, lower with control; search summary, full text not read)")
    }

    static func facePull() -> ExerciseAnimation {
        func frame(_ hands: FigurePoint, upper: Double) -> JumpFrame {
            var f = standing(hip: FigurePoint(-0.02, 0.50), trunk: 88, hands: hands, upper: upper)
            f.hold = standAnkle
            return f
        }
        let frames = [frame(FigurePoint(0.33, 0.0), upper: S.upperArm), frame(FigurePoint(0.18, 0.05), upper: 0.14), frame(FigurePoint(0.08, 0.10), upper: 0.10)]
        return gym(.facePull, root: .rightAnkle, keyframes: frames.map(\.pose),
                   phases: [
                       AnimationPhase(.pull, [0, 1, 2], seconds: 1.2, cue: .facePullPull, focus: .rightWrist),
                       AnimationPhase(.hold, [2], seconds: 0.5),
                       AnimationPhase(.release, [2, 1, 0], seconds: 1.6, cue: .facePullReturn, focus: .rightWrist),
                       AnimationPhase(.pause, [0], seconds: 0.5),
                   ],
                   equipment: [EquipmentItem(.cable, .tether(anchor: FigurePoint(0.95, 0.80), joint: .rightWrist))],
                   outOfPlane: bothArms, keyPose: 2,
                   sources: "Design choice (no source read): cable at about face height, pull the hands to the face with the elbows high; the elbows leave the drawing plane")
    }

    static func bandPullApart() -> ExerciseAnimation {
        func pose(_ apart: Double) -> FigurePose {
            var p = frontPose(pelvis: FigurePoint(0, 0.52), lean: 0, left: FigurePoint(0.11, S.ankleHeight), right: FigurePoint(-0.11, S.ankleHeight),
                              armLeft: 0, armRight: 180)
            let y = p[.leftShoulder].y - 0.01, x = lerp(0.06, 0.46, apart)
            var s = FigureSketch()
            s.joints = p.joints
            for (side, k) in [(BodySide.left, 1.0), (.right, -1.0)] {
                s[.wrist(side)] = FigurePoint(x * k, y)
                s[.elbow(side)] = TwoBone.solve(s[.shoulder(side)], s[.wrist(side)], S.upperArm, S.forearm,
                                                hint: FigurePoint.lerp(s[.shoulder(side)], s[.wrist(side)], 0.5) + FigurePoint(k * 0.1, -0.1))
            }
            p = s.pose
            return p
        }
        return gym(.bandPullApart, view: .front, root: .pelvis, keyframes: [0, 0.5, 1].map(pose),
                   phases: [
                       AnimationPhase(.pull, [0, 1, 2], seconds: 1.2, cue: .bandPull, focus: .leftWrist),
                       AnimationPhase(.hold, [2], seconds: 0.5),
                       AnimationPhase(.release, [2, 1, 0], seconds: 1.6, cue: .bandReturn, focus: .leftWrist),
                       AnimationPhase(.pause, [0], seconds: 0.5),
                   ],
                   equipment: [EquipmentItem(.band, .tether(anchor: FigurePoint(0, 0.79), joint: .leftWrist)),
                               EquipmentItem(.band, .tether(anchor: FigurePoint(0, 0.79), joint: .rightWrist))],
                   outOfPlane: frontOutOfPlane.union(bothArms), keyPose: 2,
                   sources: "Design choice (no source read): band held in front at shoulder height, pulled apart with the arms nearly straight")
    }
}
