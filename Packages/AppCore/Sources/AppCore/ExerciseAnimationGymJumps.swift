import Foundation

// Gym drawings, jumps and calf raises.

extension ExerciseAnimationCatalog {
    /// One side-view frame of a jump: the hips, the trunk angle, where both feet are and where the arms point
    /// (degrees from +x, straight arms) or the hands go.
    struct JumpFrame {
        var hip: FigurePoint
        var trunk: Double
        var hold: FigureSketch.Foothold
        var turn: Double = 0
        var arms: Double = -90
        var wrist: FigurePoint?
        var upper = FigureSkeleton.upperArm
        /// The other foot, when it is not the same as the near one (single-leg work, a split).
        var other: (hold: FigureSketch.Foothold, turn: Double)?

        var pose: FigurePose {
            var s = FigureSketch()
            s.sideTrunk(pelvis: hip, trunk, head: min(trunk + 4, 95))
            s.place(.right, hold, turn: turn)
            s.leg(.right)
            if let other {
                s.place(.left, other.hold, turn: other.turn)
                s.leg(.left)
            } else {
                s.sameLegs(as: .right)
            }
            s.hands(wrist ?? s[.neck] + u(arms) * (S.upperArm + S.forearm), upper: upper)
            return s.pose
        }
    }

    static let toeFloor = FigurePoint(0.112, 0)

    // MARK: Vertical jumps

    /// Squat position, roll onto the toes, takeoff, apex, landing: shared by the squat jump, the countermovement
    /// jump and the trap-bar jump.
    private static func jumpFrames(armsUp: Bool, hanging: Bool) -> (squat: JumpFrame, dip: JumpFrame, roll: JumpFrame, takeoff: JumpFrame,
                                                                    lift: JumpFrame, apex: JumpFrame, land: JumpFrame) {
        func arms(_ angle: Double) -> Double { hanging ? -90 : angle }
        return (
            JumpFrame(hip: FigurePoint(-0.17, 0.33), trunk: 60, hold: .ankle(FigurePoint(0, S.ankleHeight)), arms: arms(-45)),
            JumpFrame(hip: FigurePoint(-0.14, 0.37), trunk: 62, hold: .ankle(FigurePoint(0, S.ankleHeight)), arms: arms(-140)),
            JumpFrame(hip: FigurePoint(-0.03, 0.55), trunk: 78, hold: .toe(toeFloor), turn: -30, arms: arms(armsUp ? 5 : -60)),
            JumpFrame(hip: FigurePoint(0.048, 0.595), trunk: 88, hold: .toe(toeFloor), turn: -60, arms: arms(armsUp ? 75 : -80)),
            JumpFrame(hip: FigurePoint(0.04, 0.67), trunk: 89, hold: .ankle(FigurePoint(0.04, 0.20)), turn: -55, arms: arms(armsUp ? 88 : -85)),
            JumpFrame(hip: FigurePoint(0.03, 0.74), trunk: 90, hold: .ankle(FigurePoint(0.02, 0.30)), turn: -45, arms: arms(armsUp ? 100 : -90)),
            JumpFrame(hip: FigurePoint(-0.14, 0.38), trunk: 62, hold: .ankle(FigurePoint(0, S.ankleHeight)), arms: arms(-20)))
    }

    static func squatJump() -> ExerciseAnimation {
        let f = jumpFrames(armsUp: true, hanging: false)
        return gym(.squatJump, root: .pelvis, keyframes: [f.squat, f.roll, f.takeoff, f.lift, f.apex, f.land].map(\.pose),
                   phases: [
                       AnimationPhase(.pause, [0], seconds: 1.0, cue: .squatJumpSetup),
                       AnimationPhase(.jump, [0, 1, 2], seconds: 0.5, easing: .easeIn, cue: .jumpDrive, focus: .pelvis),
                       AnimationPhase(.flight, [2, 3, 4], seconds: 0.35, easing: .easeOut),
                       AnimationPhase(.land, [4, 5], seconds: 0.35, easing: .easeIn, cue: .jumpLand, focus: .pelvis),
                       AnimationPhase(.lower, [5, 0], seconds: 0.5, focus: .pelvis),
                   ],
                   equipment: [], keyPose: 2,
                   sources: "Design choice (no source read): start in a squat with the knees about 90°, no countermovement, land softly on the whole foot")
    }

    static func countermovementJump() -> ExerciseAnimation {
        let f = jumpFrames(armsUp: true, hanging: false)
        let stand = JumpFrame(hip: FigurePoint(0.0, 0.525), trunk: 88, hold: .ankle(FigurePoint(0, S.ankleHeight)), arms: -88)
        return gym(.countermovementJump, root: .pelvis, keyframes: [stand, f.dip, f.roll, f.takeoff, f.lift, f.apex, f.land].map(\.pose),
                   phases: [
                       AnimationPhase(.lower, [0, 1], seconds: 0.6, cue: .cmjDip, focus: .pelvis),
                       AnimationPhase(.jump, [1, 2, 3], seconds: 0.4, easing: .easeIn, cue: .jumpDrive, focus: .pelvis),
                       AnimationPhase(.flight, [3, 4, 5], seconds: 0.35, easing: .easeOut),
                       AnimationPhase(.land, [5, 6], seconds: 0.35, easing: .easeIn, cue: .jumpLand, focus: .pelvis),
                       AnimationPhase(.rise, [6, 0], seconds: 0.6, focus: .pelvis),
                       AnimationPhase(.pause, [0], seconds: 0.8),
                   ],
                   equipment: [], keyPose: 3,
                   sources: "Design choice (no source read): quick dip with the arms back, then jump as high as possible with the arms driving up")
    }

    static func trapBarJump() -> ExerciseAnimation {
        let f = jumpFrames(armsUp: false, hanging: true)
        let stand = JumpFrame(hip: FigurePoint(0.0, 0.525), trunk: 88, hold: .ankle(FigurePoint(0, S.ankleHeight)))
        return gym(.trapBarJump, root: .pelvis, keyframes: [stand, f.dip, f.roll, f.takeoff, f.lift, f.apex, f.land].map(\.pose),
                   phases: [
                       AnimationPhase(.lower, [0, 1], seconds: 0.6, cue: .trapJumpDip, focus: .pelvis),
                       AnimationPhase(.jump, [1, 2, 3], seconds: 0.4, easing: .easeIn, cue: .jumpDrive, focus: .pelvis),
                       AnimationPhase(.flight, [3, 4, 5], seconds: 0.35, easing: .easeOut),
                       AnimationPhase(.land, [5, 6], seconds: 0.35, easing: .easeIn, cue: .jumpLand, focus: .pelvis),
                       AnimationPhase(.rise, [6, 0], seconds: 0.6, focus: .pelvis),
                       AnimationPhase(.pause, [0], seconds: 0.8),
                   ],
                   equipment: [EquipmentItem(.barbell, .grip(.right))], keyPose: 3,
                   sources: "Design choice (no source read): a light trap bar held at the sides with straight arms, a countermovement jump")
    }

    // MARK: Pogo hops

    static func pogoHops() -> ExerciseAnimation {
        let ground = JumpFrame(hip: FigurePoint(0.0, 0.50), trunk: 90, hold: .ankle(FigurePoint(0, S.ankleHeight + 0.015)), turn: 5, arms: -75)
        let push = JumpFrame(hip: FigurePoint(0.0, 0.54), trunk: 90, hold: .toe(toeFloor), turn: -40, arms: -75)
        let air = JumpFrame(hip: FigurePoint(0.0, 0.66), trunk: 90, hold: .ankle(FigurePoint(0.01, 0.20)), turn: -50, arms: -75)
        return gym(.pogoHops, root: .pelvis, keyframes: [ground, push, air].map(\.pose),
                   phases: [
                       AnimationPhase(.jump, [0, 1], seconds: 0.18, easing: .easeIn, cue: .pogoPush, focus: .pelvis),
                       AnimationPhase(.flight, [1, 2], seconds: 0.2, easing: .easeOut),
                       AnimationPhase(.land, [2, 0], seconds: 0.2, easing: .easeIn, cue: .pogoLand, focus: .pelvis),
                       AnimationPhase(.pause, [0], seconds: 0.3, cue: .pogoStiff),
                   ],
                   equipment: [], keyPose: 1,
                   sources: "Design choice (no source read): small, quick hops from the ankles with the knees almost straight")
    }

    // MARK: Broad jump and single-leg hop (the figure slides back to the line at the end)

    static func broadJump() -> ExerciseAnimation {
        let flatAt: (Double) -> FigureSketch.Foothold = { .ankle(FigurePoint($0, S.ankleHeight)) }
        let distance = 0.85
        let stand = JumpFrame(hip: FigurePoint(0.0, 0.525), trunk: 88, hold: flatAt(0), arms: -88)
        let dip = JumpFrame(hip: FigurePoint(-0.14, 0.37), trunk: 52, hold: flatAt(0), arms: -130)
        let roll = JumpFrame(hip: FigurePoint(0.02, 0.50), trunk: 62, hold: .toe(toeFloor), turn: -30, arms: -20)
        let takeoff = JumpFrame(hip: FigurePoint(0.17, 0.56), trunk: 62, hold: .toe(toeFloor), turn: -60, arms: 40)
        let apex = JumpFrame(hip: FigurePoint(0.45, 0.66), trunk: 70, hold: .ankle(FigurePoint(0.62, 0.30)), turn: -20, arms: 30)
        let preland = JumpFrame(hip: FigurePoint(distance - 0.20, 0.52), trunk: 62, hold: .ankle(FigurePoint(distance - 0.03, 0.15)), turn: -10, arms: 20)
        let land = JumpFrame(hip: FigurePoint(distance - 0.14, 0.40), trunk: 60, hold: flatAt(distance), arms: 10)
        let stuck = JumpFrame(hip: FigurePoint(distance - 0.17, 0.33), trunk: 58, hold: flatAt(distance), arms: 20)
        let slides = [0.875, 0.75, 0.625, 0.5, 0.375, 0.25, 0.125].map { f in
            JumpFrame(hip: FigurePoint(distance * f - 0.17 * f, lerp(0.525, 0.33, f)), trunk: lerp(88, 58, f), hold: flatAt(distance * f), arms: lerp(-88, 20, f))
        }
        return gym(.broadJump, root: .pelvis, keyframes: ([stand, dip, roll, takeoff, apex, preland, land, stuck] + slides).map(\.pose),
                   phases: [
                       AnimationPhase(.lower, [0, 1], seconds: 0.6, cue: .broadDip, focus: .pelvis),
                       AnimationPhase(.jump, [1, 2, 3], seconds: 0.45, easing: .easeIn, cue: .broadDrive, focus: .pelvis),
                       AnimationPhase(.flight, [3, 4], seconds: 0.4, easing: .linear),
                       AnimationPhase(.land, [4, 5, 6, 7], seconds: 0.5, easing: .easeOut, cue: .broadLand, focus: .pelvis),
                       AnimationPhase(.hold, [7], seconds: 0.8),
                       AnimationPhase(.step, [7, 8, 9, 10, 11, 12, 13, 14, 0], seconds: 1.2, focus: .pelvis),
                       AnimationPhase(.pause, [0], seconds: 0.4),
                   ],
                   equipment: [EquipmentItem(.mat, .fixed(origin: FigurePoint(0.02, 0), size: FigurePoint(0.012, 0.01)))], keyPose: 3,
                   sources: "Design choice (no source read): arms back, jump forward and up, land on both feet and hold; the figure slides back to the line")
    }

    static func singleLegHop() -> ExerciseAnimation {
        func frame(_ hip: FigurePoint, _ trunk: Double, _ hold: FigureSketch.Foothold, _ turn: Double = 0, arms: Double = -60) -> JumpFrame {
            var f = JumpFrame(hip: hip, trunk: trunk, hold: hold, turn: turn, arms: arms)
            f.other = (.ankle(hip + FigurePoint(-0.20, -0.28)), -50)
            return f
        }
        let flatAt: (Double) -> FigureSketch.Foothold = { .ankle(FigurePoint($0, S.ankleHeight)) }
        let distance = 0.70
        let stand = frame(FigurePoint(0.0, 0.53), 88, flatAt(0), arms: -88)
        let dip = frame(FigurePoint(-0.10, 0.42), 70, flatAt(0), arms: -120)
        let takeoff = frame(FigurePoint(0.10, 0.58), 75, .toe(toeFloor), -60, arms: 30)
        let apex = frame(FigurePoint(0.38, 0.66), 78, .ankle(FigurePoint(0.46, 0.30)), -30, arms: 20)
        let preland = frame(FigurePoint(distance - 0.16, 0.54), 72, .ankle(FigurePoint(distance - 0.03, 0.15)), -10, arms: 10)
        let land = frame(FigurePoint(distance - 0.10, 0.42), 70, flatAt(distance), arms: 0)
        let slides = [0.875, 0.75, 0.625, 0.5, 0.375, 0.25, 0.125].map { f in
            frame(FigurePoint(distance * f - 0.10 * f, lerp(0.53, 0.42, f)), lerp(88, 70, f), flatAt(distance * f), arms: lerp(-88, 0, f))
        }
        return gym(.singleLegHop, perSide: true, root: .pelvis, keyframes: ([stand, dip, takeoff, apex, preland, land] + slides).map(\.pose),
                   phases: [
                       AnimationPhase(.lower, [0, 1], seconds: 0.5, cue: .hopDip, focus: .pelvis),
                       AnimationPhase(.jump, [1, 2], seconds: 0.4, easing: .easeIn, cue: .hopDrive, focus: .pelvis),
                       AnimationPhase(.flight, [2, 3], seconds: 0.4, easing: .linear),
                       AnimationPhase(.land, [3, 4, 5], seconds: 0.4, easing: .easeOut, cue: .hopLand, focus: .pelvis),
                       AnimationPhase(.hold, [5], seconds: 0.8),
                       AnimationPhase(.step, [5, 6, 7, 8, 9, 10, 11, 12, 0], seconds: 1.2, focus: .pelvis),
                       AnimationPhase(.pause, [0], seconds: 0.4),
                   ],
                   equipment: [], keyPose: 2,
                   sources: "Design choice (no source read): hop forward off one leg, land on the same leg and hold; the figure slides back to the line")
    }

    // MARK: Box jump

    static func boxJump() -> ExerciseAnimation {
        let boxTop = 0.25, boxX = 0.20, landX = 0.50
        let flat0 = FigureSketch.Foothold.ankle(FigurePoint(0, S.ankleHeight))
        let onBox = FigureSketch.Foothold.ankle(FigurePoint(landX, boxTop + S.ankleHeight))
        let stand = JumpFrame(hip: FigurePoint(0.0, 0.525), trunk: 88, hold: flat0, arms: -88)
        let dip = JumpFrame(hip: FigurePoint(-0.14, 0.37), trunk: 55, hold: flat0, arms: -130)
        let roll = JumpFrame(hip: FigurePoint(0.02, 0.50), trunk: 65, hold: .toe(toeFloor), turn: -30, arms: -20)
        let takeoff = JumpFrame(hip: FigurePoint(0.15, 0.56), trunk: 68, hold: .toe(toeFloor), turn: -60, arms: 40)
        let apex = JumpFrame(hip: FigurePoint(0.34, 0.90), trunk: 75, hold: .ankle(FigurePoint(0.46, 0.50)), turn: -15, arms: 30)
        let land = JumpFrame(hip: FigurePoint(landX - 0.14, boxTop + 0.38), trunk: 60, hold: onBox, arms: 10)
        let top = JumpFrame(hip: FigurePoint(landX, boxTop + 0.525), trunk: 88, hold: onBox, arms: -88)
        let down = JumpFrame(hip: FigurePoint(0.30, 0.80), trunk: 88, hold: .ankle(FigurePoint(0.30, 0.34)), turn: -10, arms: -88)
        return gym(.boxJump, root: .pelvis, keyframes: [stand, dip, roll, takeoff, apex, land, top, down].map(\.pose),
                   phases: [
                       AnimationPhase(.lower, [0, 1], seconds: 0.6, cue: .boxDip, focus: .pelvis),
                       AnimationPhase(.jump, [1, 2, 3], seconds: 0.4, easing: .easeIn, cue: .boxDrive, focus: .pelvis),
                       AnimationPhase(.flight, [3, 4], seconds: 0.35, easing: .easeOut),
                       AnimationPhase(.land, [4, 5], seconds: 0.4, easing: .easeIn, cue: .boxLand, focus: .pelvis),
                       AnimationPhase(.rise, [5, 6], seconds: 0.7, focus: .pelvis),
                       AnimationPhase(.step, [6, 7, 0], seconds: 1.2, cue: .boxStepDown, focus: .pelvis),
                       AnimationPhase(.pause, [0], seconds: 0.4),
                   ],
                   equipment: [EquipmentItem(.box, .fixed(origin: FigurePoint(boxX, 0), size: FigurePoint(0.45, boxTop)))], keyPose: 5,
                   sources: "Design choice (no source read): box 0.25 H high (about 45 cm); land on the whole foot in a squat, then step down")
    }

    // MARK: Calf raises

    private static func calfPose(_ raise: Double, single: Bool) -> FigurePose {
        var s = FigureSketch()
        let box = 0.06
        s.footOnToe(.right, toe: FigurePoint(0.05, box), turn: lerp(15, -60, raise))
        let hip = s[.rightAnkle] + FigurePoint(0, S.thigh + S.shank)
        s.sideTrunk(pelvis: hip, 90, head: 90)
        s[.rightKnee] = s[.rightAnkle] + FigurePoint(0, S.shank)
        if single {
            s.hands(s[.neck] - FigurePoint(0, S.upperArm + S.forearm))
            s[.leftKnee] = hip - FigurePoint(0, S.thigh)
            s.bone(.leftKnee, .leftAnkle, 195, S.shank)
            s.foot(.left, turn: 105)
        } else {
            s.hands(hip + FigurePoint(0.03, 0.02))
            s.sameLegs(as: .right)
        }
        return s.pose
    }

    private static func calfRaise(_ id: ExerciseAnimationID, single: Bool, sources: String) -> ExerciseAnimation {
        let keyframes = [0, 0.25, 0.5, 0.75, 1].map { calfPose($0, single: single) }
        return gym(id, perSide: single, root: .rightToe, keyframes: keyframes,
                   phases: [
                       AnimationPhase(.rise, [0, 1, 2, 3, 4], seconds: 1.2, cue: .calfUp, focus: .rightAnkle),
                       AnimationPhase(.hold, [4], seconds: 1.0, cue: .calfTop),
                       AnimationPhase(.lower, [4, 3, 2, 1, 0], seconds: 2.0, cue: .calfLower, focus: .rightAnkle),
                       AnimationPhase(.pause, [0], seconds: 0.4),
                   ],
                   equipment: [EquipmentItem(.box, .fixed(origin: FigurePoint(0.02, 0), size: FigurePoint(0.30, 0.06)))] +
                       (single ? [EquipmentItem(.dumbbell, .grip(.right))] : []),
                   keyPose: 4, sources: sources)
    }

    static func standingCalfRaise() -> ExerciseAnimation {
        calfRaise(.standingCalfRaise, single: false,
                  sources: "Design choice (no source read): balls of the feet on a step edge, heels from below the step to as high as possible")
    }

    static func singleLegCalfRaise() -> ExerciseAnimation {
        calfRaise(.singleLegCalfRaise, single: true,
                  sources: "Design choice (no source read): as the two-leg calf raise on one leg, the other foot lifted behind, a dumbbell in the near hand")
    }
}
