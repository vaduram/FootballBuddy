import Foundation

// Gym drawings, arms: chin-up, close-grip push-up, curls and triceps work.

extension ExerciseAnimationCatalog {
    private static func armPhases(_ down: ExerciseCue, _ up: ExerciseCue, kind: MovementPhase, back: MovementPhase, focus: BodyJoint,
                                  seconds: (Double, Double) = (1.2, 1.8)) -> [AnimationPhase] {
        [
            AnimationPhase(kind, [0, 1, 2], seconds: seconds.0, cue: down, focus: focus),
            AnimationPhase(.hold, [2], seconds: 0.4),
            AnimationPhase(back, [2, 1, 0], seconds: seconds.1, cue: up, focus: focus),
            AnimationPhase(.pause, [0], seconds: 0.6),
        ]
    }

    // MARK: Chin-up and close-grip push-up

    static func underhandChinUp() -> ExerciseAnimation {
        hangingPull(.underhandChinUp, tuck: 1.4, pull: .chinUpPull, lower: .chinUpLower,
                    sources: "ACE pull-up and chin-up articles (palms facing you, chin over the bar; search summary, full text not read); the grip is not visible in a side drawing, the elbows staying closer is a design choice")
    }

    static func closeGripPushUp() -> ExerciseAnimation {
        let wristY = 0.03
        func body(_ angle: Double) -> FigureSketch {
            var s = FigureSketch()
            s.footOnToe(.right, toe: .zero, turn: angle - 90)
            s.bone(.rightAnkle, .rightKnee, angle, S.shank)
            s.bone(.rightKnee, .rightHip, angle, S.thigh)
            s.sideTrunk(pelvis: s[.rightHip], angle, head: angle + 4)
            return s
        }
        func angle(shoulderHeight: Double) -> Double { bisect(0, 60) { body($0)[.neck].y - shoulderHeight } }
        let topHeight = wristY + S.upperArm + S.forearm, bottomHeight = 0.11
        let handX = body(angle(shoulderHeight: topHeight))[.neck].x
        func pose(_ shoulderHeight: Double) -> FigurePose {
            var s = body(angle(shoulderHeight: shoulderHeight))
            s.arm(.right, wrist: FigurePoint(handX, wristY))
            s.sameArms(as: .right)
            s.sameLegs(as: .right)
            return s.pose
        }
        return gym(.closeGripPushUp, root: .rightToe, keyframes: [topHeight, 0.24, bottomHeight].map(pose),
                   phases: [
                       AnimationPhase(.lower, [0, 1, 2], seconds: 2.0, cue: .closeGripLower, focus: .neck),
                       AnimationPhase(.hold, [2], seconds: 0.2),
                       AnimationPhase(.rise, [2, 1, 0], seconds: 1.0, cue: .closeGripPress, focus: .neck),
                       AnimationPhase(.pause, [0], seconds: 0.8),
                   ],
                   equipment: [EquipmentItem(.mat, .fixed(origin: FigurePoint(-0.12, 0), size: FigurePoint(0.95, 0.012)))], keyPose: 2,
                   sources: "ACE push-up (body in one line); hands under the chest with the elbows kept back along the ribs, so the elbows stay in the drawing plane, is a design choice")
    }

    // MARK: Curls

    /// A standing figure whose elbows are fixed at the sides; the forearms are set by `forearm(t)`.
    private static func curlPose(_ t: Double, forearm: (Double) -> Double) -> FigurePose {
        var f = JumpFrame(hip: FigurePoint(0, 0.525), trunk: 90, hold: .ankle(FigurePoint(0, S.ankleHeight)))
        f.wrist = f.hip + FigurePoint(0, S.spine + 0.01)
        var s = FigureSketch()
        s.joints = f.pose.joints
        let elbow = s[.neck] + u(-85) * S.upperArm
        s[.rightElbow] = elbow
        s[.rightWrist] = elbow + u(forearm(t)) * S.forearm
        s.sameArms(as: .right)
        return s.pose
    }

    static func bicepsCurl() -> ExerciseAnimation {
        gym(.bicepsCurl, root: .rightAnkle, keyframes: [0, 0.5, 1].map { curlPose($0) { lerp(-90, 75, $0) } },
            phases: armPhases(.curlUp, .curlLower, kind: .rise, back: .lower, focus: .rightWrist),
            equipment: dumbbells, outOfPlane: bothArms, keyPose: 2,
            sources: "Design choice (no source read): upper arms stay at the sides, the forearms curl the dumbbells up with the palms turning up; the palm turn is not visible in the drawing")
    }

    static func hammerCurl() -> ExerciseAnimation {
        func pose(_ t: Double) -> FigurePose {
            let base = frontPose(pelvis: FigurePoint(0, 0.52), lean: 0, left: FigurePoint(0.11, S.ankleHeight), right: FigurePoint(-0.11, S.ankleHeight),
                                 armLeft: -90, armRight: -90)
            var s = FigureSketch()
            s.joints = base.joints
            for (side, k) in [(BodySide.left, 1.0), (.right, -1.0)] {
                let elbow = s[.shoulder(side)] + FigurePoint(k * 0.02, -0.1849)
                s[.elbow(side)] = elbow
                s[.wrist(side)] = elbow + FigurePoint(0, lerp(-S.forearm, 0.03, t))
            }
            return s.pose
        }
        let forearms = Set(BodySide.allCases.map { FigureBone(.elbow($0), .wrist($0)) })
        return gym(.hammerCurl, view: .front, root: .pelvis, keyframes: [0, 0.5, 1].map(pose),
                   phases: armPhases(.hammerUp, .hammerLower, kind: .rise, back: .lower, focus: .leftWrist),
                   equipment: dumbbells, outOfPlane: frontOutOfPlane.union(forearms).union(bothArms), keyPose: 2,
                   sources: "Design choice (no source read): front view, upper arms at the sides, the forearms curl towards the viewer (shortened in the drawing); thumbs up, a neutral grip, is not drawn")
    }

    // MARK: Triceps

    static func tricepsPushdown() -> ExerciseAnimation {
        func pose(_ t: Double) -> FigurePose {
            var f = JumpFrame(hip: FigurePoint(-0.01, 0.525), trunk: 86, hold: .ankle(FigurePoint(0, S.ankleHeight)))
            f.wrist = f.hip + FigurePoint(0, S.spine + 0.01)
            var s = FigureSketch()
            s.joints = f.pose.joints
            let elbow = s[.neck] + u(-92) * S.upperArm
            s[.rightElbow] = elbow
            s[.rightWrist] = elbow + u(lerp(15, -80, t)) * S.forearm
            s.sameArms(as: .right)
            return s.pose
        }
        return gym(.tricepsPushdown, root: .rightAnkle, keyframes: [0, 0.5, 1].map(pose),
                   phases: armPhases(.pushdownDown, .pushdownUp, kind: .press, back: .release, focus: .rightWrist, seconds: (1.0, 1.8)),
                   equipment: [EquipmentItem(.cable, .tether(anchor: FigurePoint(0.14, 1.15), joint: .rightWrist))], outOfPlane: bothArms, keyPose: 2,
                   sources: "Design choice (no source read): cable from above, upper arms fixed at the sides, the forearms press down until the elbows are straight")
    }

    static func overheadTricepsExtension() -> ExerciseAnimation {
        func pose(_ t: Double) -> FigurePose {
            var f = JumpFrame(hip: FigurePoint(0, 0.525), trunk: 90, hold: .ankle(FigurePoint(0, S.ankleHeight)))
            f.wrist = f.hip + FigurePoint(0, S.spine + 0.3)
            var s = FigureSketch()
            s.joints = f.pose.joints
            let elbow = s[.neck] + u(86) * S.upperArm
            s[.rightElbow] = elbow
            s[.rightWrist] = elbow + u(lerp(-118, 88, t)) * S.forearm
            s.sameArms(as: .right)
            return s.pose
        }
        return gym(.overheadTricepsExtension, root: .rightAnkle, keyframes: [0, 0.5, 1].map(pose),
                   phases: armPhases(.ohExtDown, .ohExtUp, kind: .press, back: .lower, focus: .rightWrist),
                   equipment: [EquipmentItem(.dumbbell, .grip(.right))], outOfPlane: bothArms, keyPose: 2,
                   sources: "Design choice (no source read): one dumbbell held with both hands, upper arms pointing up and still, the forearms lower the weight behind the head and extend again")
    }
}
