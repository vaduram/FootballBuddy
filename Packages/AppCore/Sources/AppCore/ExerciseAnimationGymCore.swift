import Foundation

// Gym drawings, trunk and carries: planks, hollow hold, dead bug, bird dog, roll-out, Pallof press, suitcase carry,
// woodchop, rotational throw and medicine ball slam.

extension ExerciseAnimationCatalog {
    private static let floorMat = EquipmentItem(.mat, .fixed(origin: FigurePoint(-0.65, 0), size: FigurePoint(1.45, 0.012)))

    private static func holdPhases(_ up: ExerciseCue, _ hold: ExerciseCue?, kind: MovementPhase = .rise, focus: BodyJoint) -> [AnimationPhase] {
        [
            AnimationPhase(kind, [0, 1], seconds: 1.2, cue: up, focus: focus),
            AnimationPhase(.hold, [1], seconds: 4.0, cue: hold),
            AnimationPhase(.lower, [1, 0], seconds: 1.2, focus: focus),
            AnimationPhase(.pause, [0], seconds: 0.5),
        ]
    }

    // MARK: Planks

    /// A body straight from the toes to the head, `angle` above the floor, balanced on the toes.
    private static func plankBody(_ angle: Double) -> FigureSketch {
        var s = FigureSketch()
        s.footOnToe(.right, toe: .zero, turn: angle - 90)
        s.bone(.rightAnkle, .rightKnee, angle, S.shank)
        s.bone(.rightKnee, .rightHip, angle, S.thigh)
        s.sideTrunk(pelvis: s[.rightHip], angle, head: angle + 4)
        return s
    }

    static func frontPlank() -> ExerciseAnimation {
        let shoulderY = 0.03 + S.upperArm
        let alpha = bisect(0, 60) { plankBody($0)[.neck].y - shoulderY }
        let neck = plankBody(alpha)[.neck]
        func pose(kneeling: Bool) -> FigurePose {
            var s = FigureSketch()
            if kneeling {
                let knee = FigurePoint(neck.x - (S.thigh + S.spine) * 0.94, 0.04)
                let beta = bisect(0, 60) { (knee + u($0) * (S.thigh + S.spine)).y - shoulderY }
                let hip = knee + u(beta) * S.thigh
                s.sideTrunk(pelvis: hip, beta, head: beta + 4)
                s.joints[.rightHip] = hip
                s[.rightKnee] = knee
                s.place(.right, .ankle(knee + FigurePoint(-S.shank, 0)), turn: 180)
                s[.rightElbow] = FigurePoint(s[.neck].x, 0.03)
                s[.rightWrist] = FigurePoint(s[.neck].x + S.forearm, 0.03)
            } else {
                s.footOnToe(.right, toe: .zero, turn: alpha - 90)
                s.bone(.rightAnkle, .rightKnee, alpha, S.shank)
                s.bone(.rightKnee, .rightHip, alpha, S.thigh)
                s.sideTrunk(pelvis: s[.rightHip], alpha, head: alpha + 4)
                s[.rightElbow] = FigurePoint(neck.x, 0.03)
                s[.rightWrist] = FigurePoint(neck.x + S.forearm, 0.03)
            }
            s.sameArms(as: .right)
            s.sameLegs(as: .right)
            return s.pose
        }
        return gym(.frontPlank, root: .rightElbow, keyframes: [pose(kneeling: true), pose(kneeling: false)],
                   phases: holdPhases(.plankLine, .plankHold, focus: .pelvis), equipment: [floorMat], keyPose: 1,
                   sources: "ACE front plank, with the modified version on the knees as the start (forearms on the floor, elbows under the shoulders, body in one line from head to heels; search summary, full text not read); lifting from the knees is a design choice")
    }

    static func sidePlank() -> ExerciseAnimation {
        func pose(_ lift: Double) -> FigurePose {
            var s = FigureSketch()
            let neckY = lerp(0.09, 0.03 + S.upperArm, lift)
            let ankle = FigurePoint(0, 0.04)
            let neck = FigurePoint(ankle.x + (pow(0.779, 2) - pow(neckY - ankle.y, 2)).squareRoot(), neckY)
            let angle = atan2(neck.y - ankle.y, neck.x - ankle.x) * 180 / .pi
            s.sideTrunk(pelvis: neck - u(angle) * S.spine, angle, head: angle + 4)
            s.joints[.rightAnkle] = ankle
            s.bone(.rightAnkle, .rightKnee, angle, S.shank)
            s.bone(.rightKnee, .rightHip, angle, S.thigh)
            s[.rightToe] = ankle + FigurePoint(0, -0.03)
            s[.rightHeel] = ankle + FigurePoint(0, -0.03)
            s.sameLegs(as: .right)
            let elbow = FigurePoint(neck.x, Swift.max(0.03, neckY - S.upperArm))
            s[.leftElbow] = elbow
            s[.leftWrist] = elbow + FigurePoint(0.03, 0)
            s[.rightWrist] = neck + FigurePoint(0, S.upperArm + S.forearm)
            s[.rightElbow] = neck + FigurePoint(0, S.upperArm)
            return s.pose
        }
        return gym(.sidePlank, view: .front, perSide: true, root: .leftElbow, keyframes: [pose(0), pose(1)],
                   phases: holdPhases(.sidePlankLift, .sidePlankHold, focus: .pelvis), equipment: [floorMat],
                   outOfPlane: frontOutOfPlane.union(bothArms).union(Set(BodySide.allCases.flatMap { [FigureBone(.neck, .shoulder($0)), FigureBone(.pelvis, .hip($0))] })), keyPose: 1,
                   sources: "ACE side plank (modified version; elbow under the shoulder, body in one line; search summary, full text not read); the free arm reaching up is a design choice")
    }

    // MARK: Lying on the back: hollow hold and dead bug

    private static let backPelvis = FigurePoint(0, 0.07)

    /// Lying on the back, head towards -x: toes up.
    private static func lying(_ trunk: Double) -> FigureSketch {
        var s = FigureSketch()
        s.sideTrunk(pelvis: backPelvis, trunk, head: trunk)
        return s
    }

    private static func straightLeg(_ s: inout FigureSketch, _ side: BodySide, _ angle: Double) {
        s.joints[.hip(side)] = s[.pelvis]
        s.bone(.hip(side), .knee(side), angle, S.thigh)
        s.bone(.knee(side), .ankle(side), angle, S.shank)
        s.foot(side, turn: 90 - 0.1)
    }

    static func hollowHold() -> ExerciseAnimation {
        func pose(_ hollow: Double) -> FigurePose {
            var s = lying(lerp(180, 164, hollow))
            straightLeg(&s, .right, lerp(0, 22, hollow))
            s.sameLegs(as: .right)
            s.hands(s[.neck] + u(lerp(178, 160, hollow)) * 0.325)
            return s.pose
        }
        return gym(.hollowHold, root: .pelvis, keyframes: [pose(0), pose(1)],
                   phases: holdPhases(.hollowLift, .hollowHold, focus: .rightAnkle), equipment: [floorMat], keyPose: 1,
                   sources: "Design choice (no source read): lower back kept on the floor, shoulders and straight legs lifted a little, arms overhead")
    }

    static func deadBug() -> ExerciseAnimation {
        func pose(_ reach: Double) -> FigurePose {
            var s = lying(180)
            // Table-top: thighs vertical, shins level.
            let tableAnkle = backPelvis + FigurePoint(S.shank, S.thigh)
            let outAnkle = backPelvis + u(12) * 0.485
            s.joints[.rightHip] = backPelvis
            s.joints[.leftHip] = backPelvis
            s.place(.right, .ankle(tableAnkle), turn: 90)
            s.leg(.right)
            s.place(.left, .ankle(FigurePoint.lerp(tableAnkle, outAnkle, reach)), turn: 90)
            s.leg(.left)
            s.arm(.left, wrist: s[.neck] + FigurePoint(0, 0.325))
            s.arm(.right, wrist: FigurePoint.lerp(s[.neck] + FigurePoint(0, 0.325), s[.neck] + u(170) * 0.325, reach))
            return s.pose
        }
        return gym(.deadBug, perSide: true, root: .pelvis, keyframes: [pose(0), pose(0.5), pose(1)],
                   phases: [
                       AnimationPhase(.stepForward, [0, 1, 2], seconds: 1.6, cue: .deadBugReach, focus: .leftAnkle),
                       AnimationPhase(.hold, [2], seconds: 0.4),
                       AnimationPhase(.stepBack, [2, 1, 0], seconds: 1.6, cue: .deadBugReturn, focus: .leftAnkle),
                       AnimationPhase(.pause, [0], seconds: 0.5),
                   ],
                   equipment: [floorMat], keyPose: 2,
                   sources: "ACE dead bug article (lower back flat on the floor, opposite arm and leg lowered slowly; search summary, full text not read); table-top start is the standard position")
    }

    // MARK: Quadruped: bird dog and roll-out

    static func birdDog() -> ExerciseAnimation {
        func pose(_ reach: Double) -> FigurePose {
            var s = FigureSketch()
            let hip = FigurePoint(0, 0.285)
            s.sideTrunk(pelvis: hip, 15, head: 15)
            let neck = s[.neck]
            s.arm(.left, wrist: FigurePoint(neck.x, 0.03 + 0.0))
            s.arm(.right, wrist: FigurePoint.lerp(FigurePoint(neck.x, neck.y - 0.325), neck + u(5) * 0.325, reach))
            s.joints[.rightHip] = hip
            s[.rightKnee] = FigurePoint(0, 0.04)
            s.place(.right, .ankle(FigurePoint(-S.shank, 0.04)), turn: 180)
            s.joints[.leftHip] = hip
            s.place(.left, .ankle(FigurePoint.lerp(FigurePoint(-S.shank, 0.04), hip + FigurePoint(-0.485, 0.0), reach)), turn: lerp(180, -90, reach))
            s.leg(.left)
            s[.leftKnee] = reach < 0.01 ? FigurePoint(0, 0.04) : s[.leftKnee]
            return s.pose
        }
        return gym(.birdDog, perSide: true, root: .rightKnee, keyframes: [pose(0), pose(0.5), pose(1)],
                   phases: [
                       AnimationPhase(.stepForward, [0, 1, 2], seconds: 1.6, cue: .birdReach, focus: .rightWrist),
                       AnimationPhase(.hold, [2], seconds: 2.0),
                       AnimationPhase(.stepBack, [2, 1, 0], seconds: 1.6, cue: .birdReturn, focus: .rightWrist),
                       AnimationPhase(.pause, [0], seconds: 0.5),
                   ],
                   equipment: [floorMat], outOfPlane: [], keyPose: 2,
                   sources: "ACE bird dog (hands under shoulders, knees under hips, extend opposite arm and leg without rotating the hips; search summary, full text not read)")
    }

    static func rollout() -> ExerciseAnimation {
        let knee = FigurePoint(0, 0.04)
        func pose(thigh: Double, trunk: Double, reach: Double) -> FigurePose {
            var s = FigureSketch()
            let hip = knee + u(thigh) * S.thigh
            s.sideTrunk(pelvis: hip, trunk, head: trunk)
            s.joints[.rightHip] = hip
            s[.rightKnee] = knee
            s.place(.right, .ankle(knee + FigurePoint(-S.shank, 0)), turn: 180)
            s.sameLegs(as: .right)
            s.hands(FigurePoint(s[.neck].x + reach, 0.07))
            return s.pose
        }
        let keyframes = [pose(thigh: 90, trunk: 21, reach: 0), pose(thigh: 50, trunk: 28, reach: 0.12), pose(thigh: 15, trunk: 15, reach: 0.30)]
        return gym(.rollout, root: .rightKnee, keyframes: keyframes,
                   phases: [
                       AnimationPhase(.stepForward, [0, 1, 2], seconds: 2.0, cue: .rolloutOut, focus: .rightWrist),
                       AnimationPhase(.hold, [2], seconds: 0.4),
                       AnimationPhase(.stepBack, [2, 1, 0], seconds: 1.8, cue: .rolloutBack, focus: .rightWrist),
                       AnimationPhase(.pause, [0], seconds: 0.5),
                   ],
                   equipment: [floorMat, EquipmentItem(.ball, .grip(.right), radius: 0.05)], keyPose: 2,
                   sources: "Design choice (no source read): kneeling, roll the wheel out with the body in one line and the abs braced, stop before the lower back sags")
    }

    // MARK: Standing trunk work

    private static func standing(hip: FigurePoint = FigurePoint(0, 0.52), hands: FigurePoint) -> JumpFrame {
        var f = JumpFrame(hip: hip, trunk: 90, hold: .ankle(FigurePoint(0, S.ankleHeight)))
        f.wrist = hip + u(90) * S.spine + hands
        return f
    }

    static func pallofPress() -> ExerciseAnimation {
        let frames = [standing(hands: FigurePoint(0.17, -0.14)), standing(hands: FigurePoint(0.26, -0.08)), standing(hands: FigurePoint(0.32, -0.03))]
        return gym(.pallofPress, root: .rightAnkle, keyframes: frames.map(\.pose),
                   phases: [
                       AnimationPhase(.press, [0, 1, 2], seconds: 1.2, cue: .pallofPush, focus: .rightWrist),
                       AnimationPhase(.hold, [2], seconds: 1.0),
                       AnimationPhase(.pull, [2, 1, 0], seconds: 1.2, cue: .pallofReturn, focus: .rightWrist),
                       AnimationPhase(.pause, [0], seconds: 0.5),
                   ],
                   equipment: [], keyPose: 2,
                   sources: "Design choice (no source read): hands pressed straight out from the chest while the trunk resists the pull of a cable from the side; the cable is out of the drawing plane and not drawn")
    }

    static func suitcaseCarry() -> ExerciseAnimation {
        /// A foot at `c` (0-1) of its step: on the floor sliding back for 60 %, then swinging forward.
        func foot(_ c: Double) -> (hold: FigureSketch.Foothold, turn: Double, stanceX: Double?) {
            let c = c - c.rounded(.down)
            if c < 0.6 {
                let x = 0.17 - 0.34 * (c / 0.6)
                return (.ankle(FigurePoint(x, S.ankleHeight)), 0, x)
            }
            let s = (c - 0.6) / 0.4
            return (.ankle(FigurePoint(-0.17 + 0.34 * s, S.ankleHeight + 0.16 * sin(.pi * s))), -25 * sin(.pi * s), nil)
        }
        let count = 24
        let frames = (0..<count).map { i -> JumpFrame in
            let c = Double(i) / Double(count)
            let near = foot(c), far = foot(c + 0.5)
            let stance = Swift.max(abs(near.stanceX ?? 0), abs(far.stanceX ?? 0)) / 0.17
            let hip = FigurePoint(0, 0.52 - 0.03 * stance * stance)
            var f = JumpFrame(hip: hip, trunk: 90, hold: near.hold, turn: near.turn)
            f.other = (far.hold, far.turn)
            f.wrist = hip + u(90) * S.spine + FigurePoint(0.0, -0.32)
            return f
        }
        return gym(.suitcaseCarry, root: .pelvis, keyframes: frames.map(\.pose),
                   phases: [
                       AnimationPhase(.step, Array(0...12), seconds: 1.4, easing: .linear, cue: .carryTall, focus: .rightAnkle),
                       AnimationPhase(.step, Array(12..<count) + [0], seconds: 1.2, easing: .linear, cue: .carryBrace, focus: .rightAnkle),
                   ],
                   equipment: [EquipmentItem(.weight, .grip(.right), radius: 0.06)], keyPose: 0,
                   sources: "Design choice (no source read): walk tall with a weight in one hand and do not let it pull the trunk sideways; walking in place, one weight shown (the figure hides the other arm)")
    }

    // MARK: Rotational work (front view)

    static func cableWoodchop() -> ExerciseAnimation {
        func pose(_ t: Double) -> FigurePose {
            frontPose(pelvis: FigurePoint(0, 0.50), lean: lerp(-8, 8, t), left: FigurePoint(0.14, S.ankleHeight), right: FigurePoint(-0.14, S.ankleHeight),
                      armLeft: lerp(-50, 100, t), armRight: lerp(-60, 105, t))
        }
        return gym(.cableWoodchop, view: .front, root: .pelvis, keyframes: [0, 0.5, 1].map(pose),
                   phases: [
                       AnimationPhase(.pull, [0, 1, 2], seconds: 1.4, cue: .chopDrive, focus: .leftWrist),
                       AnimationPhase(.hold, [2], seconds: 0.4),
                       AnimationPhase(.release, [2, 1, 0], seconds: 1.8, cue: .chopReturn, focus: .leftWrist),
                       AnimationPhase(.pause, [0], seconds: 0.5),
                   ],
                   equipment: [EquipmentItem(.cable, .tether(anchor: FigurePoint(0.58, 0.12), joint: .leftWrist))],
                   outOfPlane: frontOutOfPlane, keyPose: 2,
                   sources: "Design choice (no source read): a low-to-high diagonal pull across the body, the hips and shoulders turn together and the arms stay long")
    }

    static func rotationalThrow() -> ExerciseAnimation {
        func pose(_ t: Double) -> FigurePose {
            frontPose(pelvis: FigurePoint(0, 0.50), lean: lerp(-8, 8, t), left: FigurePoint(0.14, S.ankleHeight), right: FigurePoint(-0.14, S.ankleHeight),
                      armLeft: lerp(-30, -150, t), armRight: lerp(-40, -160, t))
        }
        return gym(.rotationalThrow, view: .front, root: .pelvis, keyframes: [0, 0.5, 1].map(pose),
                   phases: [
                       AnimationPhase(.pause, [0], seconds: 0.8, cue: .throwLoad),
                       AnimationPhase(.swing, [0, 1, 2], seconds: 0.4, easing: .easeIn, cue: .throwDrive, focus: .leftWrist),
                       AnimationPhase(.hold, [2], seconds: 0.4),
                       AnimationPhase(.release, [2, 1, 0], seconds: 1.4, focus: .leftWrist),
                   ],
                   equipment: [EquipmentItem(.ball, .grip(.left), radius: 0.06)],
                   outOfPlane: frontOutOfPlane, keyPose: 2,
                   sources: "Design choice (no source read): load the back hip, then turn the hips first and let the arms follow and throw the ball; the ball stays in the hands in the drawing")
    }

    static func medBallSlam() -> ExerciseAnimation {
        let overhead = standing(hands: FigurePoint(0.03, 0.31))
        var mid = JumpFrame(hip: FigurePoint(-0.10, 0.43), trunk: 60, hold: .ankle(FigurePoint(0, S.ankleHeight)))
        mid.wrist = FigurePoint(-0.10, 0.43) + u(60) * S.spine + FigurePoint(0.17, -0.10)
        var slam = JumpFrame(hip: FigurePoint(-0.20, 0.28), trunk: 30, hold: .ankle(FigurePoint(0, S.ankleHeight)))
        slam.wrist = FigurePoint(0.15, 0.14)
        return gym(.medBallSlam, root: .rightAnkle, keyframes: [overhead, mid, slam].map(\.pose),
                   phases: [
                       AnimationPhase(.pause, [0], seconds: 0.8),
                       AnimationPhase(.swing, [0, 1, 2], seconds: 0.4, easing: .easeIn, cue: .slamDrive, focus: .rightWrist),
                       AnimationPhase(.hold, [2], seconds: 0.3),
                       AnimationPhase(.rise, [2, 1, 0], seconds: 1.4, cue: .slamReset, focus: .rightWrist),
                   ],
                   equipment: [EquipmentItem(.ball, .grip(.right), radius: 0.06)], keyPose: 2,
                   sources: "Design choice (no source read): ball overhead with the body tall, then throw it down hard in front of the feet with the hips and trunk")
    }
}
