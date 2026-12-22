import Foundation

// Gym drawings seen from the front or lying on the side, and the split squat jump.

extension ExerciseAnimationCatalog {
    // MARK: Split squat jump

    static func splitSquatJump() -> ExerciseAnimation {
        let front = FigurePoint(0.22, S.ankleHeight), backToe = FigurePoint(-0.30, 0), turn = -50.0
        func frame(_ hipY: Double, rightFront: Bool) -> FigurePose {
            var f = JumpFrame(hip: FigurePoint(-0.04, hipY), trunk: 88, hold: rightFront ? .ankle(front) : .toe(backToe),
                              turn: rightFront ? 0 : turn, arms: -60)
            f.other = rightFront ? (.toe(backToe), turn) : (.ankle(front), 0)
            return f.pose
        }
        var air = JumpFrame(hip: FigurePoint(-0.02, 0.72), trunk: 90, hold: .ankle(FigurePoint(0.05, 0.30)), turn: -30, arms: -45)
        air.other = (.ankle(FigurePoint(-0.05, 0.30)), -30)
        let keyframes = [frame(0.33, rightFront: true), frame(0.44, rightFront: true), air.pose,
                         frame(0.33, rightFront: false), frame(0.44, rightFront: false)]
        return gym(.splitSquatJump, root: .pelvis, keyframes: keyframes,
                   phases: [
                       AnimationPhase(.pause, [0], seconds: 0.8, cue: .splitJumpSetup),
                       AnimationPhase(.jump, [0, 1], seconds: 0.3, easing: .easeIn, cue: .splitJumpDrive, focus: .pelvis),
                       AnimationPhase(.flight, [1, 2], seconds: 0.25, easing: .easeOut),
                       AnimationPhase(.land, [2, 3], seconds: 0.3, easing: .easeIn, cue: .splitJumpLand, focus: .pelvis),
                       AnimationPhase(.jump, [3, 4], seconds: 0.3, easing: .easeIn, focus: .pelvis),
                       AnimationPhase(.flight, [4, 2], seconds: 0.25, easing: .easeOut),
                       AnimationPhase(.land, [2, 0], seconds: 0.3, easing: .easeIn, focus: .pelvis),
                   ],
                   equipment: [], keyPose: 1,
                   sources: "Design choice (no source read): from a split squat, jump and swap the legs in the air, land in the opposite split")
    }

    // MARK: Lateral bound (front view)

    static func frontPose(pelvis: FigurePoint, lean: Double, left: FigurePoint, right: FigurePoint, armLeft: Double, armRight: Double) -> FigurePose {
        var s = FigureSketch()
        let along = u(90 - lean), across = u(-lean)
        s[.pelvis] = pelvis
        s[.neck] = pelvis + along * S.spine
        s[.head] = s[.neck] + along * S.neckToHead
        let hint = [BodySide.left: 1.0, .right: -1.0]
        for (side, ankle, arm) in [(BodySide.left, left, armLeft), (.right, right, armRight)] {
            let k = hint[side]!
            s[.shoulder(side)] = s[.neck] + across * (S.shoulderHalf * k)
            s[.hip(side)] = pelvis + across * (S.hipHalf * k)
            s[.ankle(side)] = ankle
            s[.knee(side)] = TwoBone.solve(s[.hip(side)], ankle, S.thigh, S.shank, hint: FigurePoint.lerp(s[.hip(side)], ankle, 0.5) + FigurePoint(k * 0.2, 0))
            s[.toe(side)] = ankle + FigurePoint(0, -0.03)
            s[.heel(side)] = ankle + FigurePoint(0, -0.03)
            s[.wrist(side)] = s[.shoulder(side)] + u(arm) * (S.upperArm + S.forearm)
            s[.elbow(side)] = TwoBone.solve(s[.shoulder(side)], s[.wrist(side)], S.upperArm, S.forearm,
                                            hint: FigurePoint.lerp(s[.shoulder(side)], s[.wrist(side)], 0.5) + FigurePoint(k * 0.1, 0))
        }
        return s.pose
    }

    static let frontOutOfPlane: Set<FigureBone> = Set(BodySide.allCases.flatMap {
        [FigureBone(.ankle($0), .heel($0)), FigureBone(.ankle($0), .toe($0))]
    })

    static func lateralBound() -> ExerciseAnimation {
        let land = frontPose(pelvis: FigurePoint(-0.27, 0.45), lean: 0, left: FigurePoint(-0.10, 0.14), right: FigurePoint(-0.30, S.ankleHeight),
                             armLeft: -35, armRight: -145)
        let push = frontPose(pelvis: FigurePoint(-0.20, 0.50), lean: 10, left: FigurePoint(-0.05, 0.18), right: FigurePoint(-0.30, S.ankleHeight),
                             armLeft: 20, armRight: -150)
        let apex = frontPose(pelvis: FigurePoint(0, 0.68), lean: 8, left: FigurePoint(0.14, 0.30), right: FigurePoint(-0.10, 0.25),
                             armLeft: 35, armRight: -15)
        let keyframes = [land, push, apex, land.mirrored(), push.mirrored(), apex.mirrored()]
        return gym(.lateralBound, view: .front, root: .pelvis, keyframes: keyframes,
                   phases: [
                       AnimationPhase(.jump, [0, 1, 2], seconds: 0.6, easing: .easeIn, cue: .boundDrive, focus: .pelvis),
                       AnimationPhase(.land, [2, 3], seconds: 0.4, easing: .easeOut, cue: .boundLand, focus: .pelvis),
                       AnimationPhase(.hold, [3], seconds: 0.6),
                       AnimationPhase(.jump, [3, 4, 5], seconds: 0.6, easing: .easeIn, focus: .pelvis),
                       AnimationPhase(.land, [5, 0], seconds: 0.4, easing: .easeOut, focus: .pelvis),
                       AnimationPhase(.hold, [0], seconds: 0.6),
                   ],
                   equipment: [], outOfPlane: frontOutOfPlane, keyPose: 2,
                   sources: "Design choice (no source read): a bound from one leg to the other, side to side, landing on one leg; the knee bend towards the viewer is not drawn")
    }

    // MARK: Side-lying hip adduction (front view, lying on the left side)

    static func sideLyingAdduction() -> ExerciseAnimation {
        func pose(_ lift: Double) -> FigurePose {
            var s = FigureSketch()
            let pelvis = FigurePoint(0, 0.13)
            let neck = pelvis + FigurePoint(S.spine, 0)
            s[.pelvis] = pelvis
            s[.neck] = neck
            s[.head] = neck + FigurePoint(S.neckToHead, 0.01)
            s[.leftShoulder] = neck - FigurePoint(0, S.shoulderHalf)
            s[.rightShoulder] = neck + FigurePoint(0, S.shoulderHalf)
            s[.leftHip] = pelvis - FigurePoint(0, S.hipHalf)
            s[.rightHip] = pelvis + FigurePoint(0, S.hipHalf)
            // Bottom leg lifts from the floor; the top leg rests bent in front of it.
            let angle = lerp(182, 152, lift)
            s.bone(.leftHip, .leftKnee, angle, S.thigh)
            s.bone(.leftKnee, .leftAnkle, angle, S.shank)
            s[.leftToe] = s[.leftAnkle] + u(angle) * 0.05
            s[.leftHeel] = s[.leftAnkle] + FigurePoint(0, -0.02)
            s[.rightKnee] = FigurePoint(-0.16, 0.30)
            s[.rightAnkle] = FigurePoint(-0.20, 0.07)
            s[.rightToe] = s[.rightAnkle] + FigurePoint(0, -0.03)
            s[.rightHeel] = s[.rightAnkle] + FigurePoint(0, -0.03)
            s[.leftElbow] = s[.leftShoulder] + FigurePoint(0.07, 0.03)
            s[.leftWrist] = s[.leftElbow] + FigurePoint(0.09, 0.03)
            s[.rightElbow] = s[.rightShoulder] + FigurePoint(0.01, -0.13)
            s[.rightWrist] = s[.rightElbow] + FigurePoint(0.04, -0.10)
            return s.pose
        }
        let outOfPlane: Set<FigureBone> = frontOutOfPlane.union(bothArms).union([
            FigureBone(.rightHip, .rightKnee), FigureBone(.rightKnee, .rightAnkle),
        ])
        return gym(.sideLyingAdduction, view: .front, perSide: true, root: .pelvis,
                   keyframes: [0, 0.5, 1].map(pose),
                   phases: [
                       AnimationPhase(.rise, [0, 1, 2], seconds: 1.2, cue: .adductionLift, focus: .leftAnkle),
                       AnimationPhase(.hold, [2], seconds: 0.6, cue: .adductionTop),
                       AnimationPhase(.lower, [2, 1, 0], seconds: 2.0, cue: .adductionLower, focus: .leftAnkle),
                       AnimationPhase(.pause, [0], seconds: 0.6),
                   ],
                   equipment: [EquipmentItem(.mat, .fixed(origin: FigurePoint(-0.55, 0), size: FigurePoint(1.0, 0.012)))],
                   outOfPlane: outOfPlane, keyPose: 2,
                   sources: "Design choice (no source read): lying on one side, the top knee bent in front, the bottom leg lifted straight up")
    }
}
