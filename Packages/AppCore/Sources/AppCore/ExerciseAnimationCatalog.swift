import Foundation

// The drawn exercises. Every pose is built from joint angles (degrees, 0 = the way the athlete faces,
// counter-clockwise) and true segment lengths, so no bone changes length; where the technique fixes a
// position (bar over mid-foot, toes on the floor), a small solver finds the angle. Key positions and
// their coaching sources: docs/research/EXERCISE_ANIMATIONS.md.

public enum ExerciseAnimationCatalog {
    public static let all: [ExerciseAnimation] = ExerciseAnimationID.allCases.map(make)

    public static func animation(_ id: ExerciseAnimationID) -> ExerciseAnimation {
        all.first { $0.id == id } ?? make(id)
    }

    static func make(_ id: ExerciseAnimationID) -> ExerciseAnimation {
        switch id {
        case .backSquat: backSquat()
        case .romanianDeadlift: romanianDeadlift()
        case .reverseLunge: reverseLunge()
        case .pushUp: pushUp()
        case .nordicCurl: nordicCurl()
        case .copenhagenPlank: copenhagenPlank()
        case .gluteBridge: gluteBridge()
        case .hipFlexorStretch: hipFlexorStretch()
        case .gobletSquat: gobletSquat()
        case .legPress: legPress()
        case .wallSit: wallSit()
        case .isoSquatPins: isoSquatPins()
        case .legExtension: legExtension()
        case .splitSquat: splitSquat()
        case .splitSquatRearFoot: splitSquatRearFoot()
        case .forwardLunge: forwardLunge()
        case .stepUp: stepUp()
        case .trapBarDeadlift: trapBarDeadlift()
        case .singleLegDeadlift: singleLegDeadlift()
        case .hipThrust: hipThrust()
        case .kettlebellSwing: kettlebellSwing()
        case .isoMidThighPull: isoMidThighPull()
        case .lyingLegCurl: lyingLegCurl()
        case .squatJump: squatJump()
        case .countermovementJump: countermovementJump()
        case .boxJump: boxJump()
        case .trapBarJump: trapBarJump()
        case .broadJump: broadJump()
        case .splitSquatJump: splitSquatJump()
        case .lateralBound: lateralBound()
        case .singleLegHop: singleLegHop()
        case .pogoHops: pogoHops()
        case .standingCalfRaise: standingCalfRaise()
        case .singleLegCalfRaise: singleLegCalfRaise()
        case .sideLyingAdduction: sideLyingAdduction()
        case .barbellBenchPress: barbellBenchPress()
        case .dumbbellBenchPress: dumbbellBenchPress()
        case .inclineDumbbellPress: inclineDumbbellPress()
        case .chestFly: chestFly()
        case .dips: dips()
        case .plyoPushUp: plyoPushUp()
        case .medBallChestPass: medBallChestPass()
        case .overheadPress: overheadPress()
        case .dumbbellShoulderPress: dumbbellShoulderPress()
        case .pushPress: pushPress()
        case .lateralRaise: lateralRaise()
        case .facePull: facePull()
        case .bandPullApart: bandPullApart()
        case .pullUp: pullUp()
        case .latPulldown: latPulldown()
        case .barbellRow: barbellRow()
        case .dumbbellRow: dumbbellRow()
        case .seatedCableRow: seatedCableRow()
        case .invertedRow: invertedRow()
        case .frontPlank: frontPlank()
        case .sidePlank: sidePlank()
        case .hollowHold: hollowHold()
        case .deadBug: deadBug()
        case .birdDog: birdDog()
        case .rollout: rollout()
        case .pallofPress: pallofPress()
        case .suitcaseCarry: suitcaseCarry()
        case .cableWoodchop: cableWoodchop()
        case .rotationalThrow: rotationalThrow()
        case .medBallSlam: medBallSlam()
        case .underhandChinUp: underhandChinUp()
        case .closeGripPushUp: closeGripPushUp()
        case .bicepsCurl: bicepsCurl()
        case .hammerCurl: hammerCurl()
        case .tricepsPushdown: tricepsPushdown()
        case .overheadTricepsExtension: overheadTricepsExtension()
        }
    }

    typealias S = FigureSkeleton

    static func arms(_ side: BodySide) -> [FigureBone] {
        [FigureBone(.shoulder(side), .elbow(side)), FigureBone(.elbow(side), .wrist(side))]
    }

    static let bothArms = Set(arms(.left) + arms(.right))

    // MARK: Back squat (high bar)

    /// NSCA checklist: bar at the base of the neck, heels down, knees over the feet, down until the
    /// thighs are parallel, hips and knees extend at the same rate. The trunk angle is solved so the bar
    /// stays over the middle of the foot; at parallel the shin and trunk lean about equally (~32°).
    /// The back squat's pose at `depth` (0 standing, 1 thighs level), and where the bar sits.
    static func backSquatPose(_ depth: Double) -> FigurePose {
        let ankle = FigurePoint(0, S.ankleHeight)
        let barX = 0.025
        var s = FigureSketch()
        s[.rightAnkle] = ankle
        s.foot(.right, turn: 0)
        s.bone(.rightAnkle, .rightKnee, lerp(84, 58, depth), S.shank)
        s.bone(.rightKnee, .rightHip, lerp(92, 180, depth), S.thigh)
        let hip = s[.rightHip]
        func bar(_ trunk: Double) -> FigurePoint { hip + u(trunk) * (S.spine + 0.01) + u(trunk + 90) * 0.02 }
        let trunk = bisect(20, 110) { bar($0).x - barX }
        s.sideTrunk(pelvis: hip, trunk, head: min(95, trunk + 12))
        // Hands a little wider than the shoulders: from the side the arms fold under the bar.
        let grip = bar(trunk)
        s[.rightElbow] = s[.neck] - u(trunk) * 0.14 + u(trunk + 90) * 0.09
        s[.rightWrist] = grip + (s[.rightElbow] - grip).unit * S.grip
        s.sameArms(as: .right)
        s.sameLegs(as: .right)
        return s.pose
    }

    static func backSquat() -> ExerciseAnimation {
        let pose = backSquatPose
        return ExerciseAnimation(
            id: .backSquat, view: .side, nearSide: .right, perSide: false, root: .rightAnkle,
            keyframes: [0, 0.25, 0.5, 0.75, 1].map(pose),
            phases: [
                AnimationPhase(.lower, [0, 1, 2, 3, 4], seconds: 2.0, cue: .squatDown, focus: .pelvis),
                AnimationPhase(.hold, [4], seconds: 0.4, cue: .squatBottom),
                AnimationPhase(.rise, [4, 3, 2, 1, 0], seconds: 1.2, cue: .squatUp, focus: .pelvis),
                AnimationPhase(.pause, [0], seconds: 0.8),
            ],
            equipment: [EquipmentItem(.barbell, .grip(.right))],
            outOfPlane: bothArms, keyPose: 4,
            sources: "NSCA lifting proficiency checklist: back squat")
    }

    // MARK: Romanian deadlift

    /// NSCA: knees slightly bent (about 15°, Bird & Barrington-Higgs 2010) and held, hips go back, bar
    /// close to the legs, shoulders over or ahead of the bar, down to just below the knees.
    static func romanianDeadlift() -> ExerciseAnimation {
        let ankle = FigurePoint(0, S.ankleHeight)
        let reach = S.upperArm + S.forearm + S.grip
        let clearance = 0.035
        func legs(_ depth: Double) -> FigureSketch {
            var s = FigureSketch()
            s[.rightAnkle] = ankle
            s.foot(.right, turn: 0)
            let shank = lerp(84, 90, depth)
            s.bone(.rightAnkle, .rightKnee, shank, S.shank)
            s.bone(.rightKnee, .rightHip, shank + lerp(15, 20, depth), S.thigh)
            return s
        }
        /// Where the bar sits at height `y`: just in front of the thigh above the knee, of the shin below.
        func barX(_ s: FigureSketch, _ y: Double) -> Double {
            let (a, b) = y >= s[.rightKnee].y ? (s[.rightKnee], s[.rightHip]) : (s[.rightAnkle], s[.rightKnee])
            return a.x + (b.x - a.x) * (y - a.y) / (b.y - a.y) + clearance
        }
        func finish(_ s: inout FigureSketch, trunk: Double, bar: FigurePoint) {
            s.sideTrunk(pelvis: s[.rightHip], trunk, head: trunk + 5)
            let neck = s[.neck], toward = (bar - neck).unit
            s[.rightElbow] = neck + toward * S.upperArm
            s[.rightWrist] = neck + toward * (S.upperArm + S.forearm)
            s.sameArms(as: .right)
            s.sameLegs(as: .right)
        }
        var top = legs(0)
        let topTrunk = 87.0
        let topNeck = top[.rightHip] + u(topTrunk) * S.spine
        let topY = bisect(top[.rightKnee].y, topNeck.y - 0.2) { FigurePoint(barX(top, $0), $0).distance(to: topNeck) - reach }
        finish(&top, trunk: topTrunk, bar: FigurePoint(barX(top, topY), topY))
        func pose(_ depth: Double) -> FigurePose {
            if depth == 0 { return top.pose }
            var s = legs(depth)
            let y = lerp(topY, s[.rightKnee].y - 0.01, depth)
            let bar = FigurePoint(barX(s, y), y)
            let hip = s[.rightHip]
            func gap(_ trunk: Double) -> Double { (hip + u(trunk) * S.spine).distance(to: bar) - reach }
            // Leaning forward from upright, the first angle at which the straight arms reach the bar.
            var upper = 88.0
            while upper > 1 && gap(upper - 1) > 0 { upper -= 1 }
            finish(&s, trunk: bisect(upper - 1, upper, gap), bar: bar)
            return s.pose
        }
        return ExerciseAnimation(
            id: .romanianDeadlift, view: .side, nearSide: .right, perSide: false, root: .rightAnkle,
            keyframes: [0, 0.25, 0.5, 0.75, 1].map(pose),
            phases: [
                AnimationPhase(.lower, [0, 1, 2, 3, 4], seconds: 2.5, cue: .rdlDown, focus: .pelvis),
                AnimationPhase(.hold, [4], seconds: 0.4, cue: .rdlBottom),
                AnimationPhase(.rise, [4, 3, 2, 1, 0], seconds: 1.5, cue: .rdlUp, focus: .pelvis),
                AnimationPhase(.pause, [0], seconds: 0.7),
            ],
            equipment: [EquipmentItem(.barbell, .grip(.right))],
            outOfPlane: [], keyPose: 4,
            sources: "NSCA Exercise Technique Manual (3rd ed.): RDL; Bird & Barrington-Higgs 2010")
    }

    // MARK: Reverse lunge

    /// ACE: step back, lower the back knee towards the floor with the chest up, push through the front
    /// foot to stand. NSCA (lunge): lead knee over the lead foot, trailing knee 3–5 cm above the floor,
    /// weight between the ball of the back foot and the whole front foot, torso upright.
    /// The split stance the lunges and split squats share: the front foot flat at the origin, the back foot on its ball.
    struct LungeStance {
        enum Back { case beside, swing(ankle: FigurePoint, turn: Double), onToe(FigurePoint, turn: Double) }
        let front = FigurePoint(0, S.ankleHeight)
        let bottomHip = FigurePoint(-0.20, 0.28), backKneeY = 0.05, bottomTurn = -50.0, splitTurn = -30.0, splitHipX = -0.21
        let backToe: FigurePoint
        let splitHip: FigurePoint
        let splitAnkle: FigurePoint

        init() {
            let ankleFromToe = FigurePoint.zero - FigureSketch.toeVector.rotated(by: radians(bottomTurn))
            let backKneeX = bottomHip.x - (S.thigh * S.thigh - pow(bottomHip.y - backKneeY, 2)).squareRoot()
            let backAnkleX = backKneeX - (S.shank * S.shank - pow(ankleFromToe.y - backKneeY, 2)).squareRoot()
            backToe = FigurePoint(backAnkleX - ankleFromToe.x, 0)
            splitAnkle = backToe - FigureSketch.toeVector.rotated(by: radians(splitTurn))
            splitHip = FigurePoint(splitHipX, splitAnkle.y + (0.485 * 0.485 - pow(splitHipX - splitAnkle.x, 2)).squareRoot())
        }

        func pose(hip: FigurePoint, back: Back, front frontAnkle: FigurePoint? = nil) -> FigurePose {
            let front = frontAnkle ?? self.front
            var s = FigureSketch()
            s[.rightAnkle] = front
            s.foot(.right, turn: 0)
            s.sideTrunk(pelvis: hip, 88, head: 90)
            s.bend(.rightHip, .rightKnee, .rightAnkle, S.thigh, S.shank, turn: 1)
            switch back {
            case .beside:
                s[.leftAnkle] = front
                s.foot(.left, turn: 0)
            case let .swing(ankle, turn):
                s[.leftAnkle] = ankle
                s.foot(.left, turn: turn)
            case let .onToe(toe, turn):
                s.footOnToe(.left, toe: toe, turn: turn)
            }
            s.bend(.leftHip, .leftKnee, .leftAnkle, S.thigh, S.shank, turn: 1)
            s[.rightElbow] = s[.neck] + u(-88) * S.upperArm
            s[.rightWrist] = s[.rightElbow] + u(-88) * S.forearm
            s.sameArms(as: .right)
            return s.pose
        }

        /// Split stance keyframes: top, halfway, bottom.
        var splitKeyframes: [FigurePose] {
            [pose(hip: splitHip, back: .onToe(backToe, turn: splitTurn)),
             pose(hip: .lerp(splitHip, bottomHip, 0.5), back: .onToe(backToe, turn: (splitTurn + bottomTurn) / 2)),
             pose(hip: bottomHip, back: .onToe(backToe, turn: bottomTurn))]
        }
    }

    static func reverseLunge() -> ExerciseAnimation {
        let stance = LungeStance()
        let split = stance.splitKeyframes
        let keyframes = [
            stance.pose(hip: FigurePoint(-0.01, 0.52), back: .beside),
            stance.pose(hip: FigurePoint(-0.07, 0.50), back: .swing(ankle: FigurePoint(-0.26, 0.15), turn: -15)),
            split[0], split[1], split[2],
        ]
        return ExerciseAnimation(
            id: .reverseLunge, view: .side, nearSide: .right, perSide: true, root: .rightAnkle,
            keyframes: keyframes,
            phases: [
                AnimationPhase(.stepBack, [0, 1, 2], seconds: 1.0, cue: .lungeStepBack, focus: .leftToe),
                AnimationPhase(.lower, [2, 3, 4], seconds: 1.4, cue: .lungeLower, focus: .leftKnee),
                AnimationPhase(.hold, [4], seconds: 0.4, cue: .lungeBottom),
                AnimationPhase(.rise, [4, 3, 2], seconds: 1.0, cue: .lungeRise, focus: .pelvis),
                AnimationPhase(.stepIn, [2, 1, 0], seconds: 1.0, focus: .leftToe),
                AnimationPhase(.pause, [0], seconds: 0.6),
            ],
            equipment: [EquipmentItem(.dumbbell, .grip(.right)), EquipmentItem(.dumbbell, .grip(.left))],
            outOfPlane: [], keyPose: 4,
            sources: "ACE Exercise Library: reverse lunge; NSCA lifting proficiency checklist: lunge")
    }

    // MARK: Push-up

    /// ACE: hands under the shoulders, body rigid in one line with the head, lower until the chest
    /// nearly touches, press until the elbows are straight; no sagging or piking hips.
    static func pushUp() -> ExerciseAnimation {
        let toe = FigurePoint(0, 0)
        let wristY = 0.03
        /// Straight from the heels to the head, `angle` above the floor, balanced on the toes.
        func body(_ angle: Double) -> FigureSketch {
            var s = FigureSketch()
            s.footOnToe(.right, toe: toe, turn: angle - 90)
            s.bone(.rightAnkle, .rightKnee, angle, S.shank)
            s.bone(.rightKnee, .rightHip, angle, S.thigh)
            s.sideTrunk(pelvis: s[.rightHip], angle, head: angle + 4)
            return s
        }
        func angle(shoulderHeight: Double) -> Double { bisect(0, 60) { body($0)[.neck].y - shoulderHeight } }
        let topHeight = wristY + S.upperArm + S.forearm, bottomHeight = 0.11
        let top = angle(shoulderHeight: topHeight)
        let handX = body(top)[.neck].x
        func pose(_ angle: Double) -> FigurePose {
            var s = body(angle)
            s[.rightWrist] = FigurePoint(handX, wristY)
            // The elbows flare out on the way down (ACE), so from the side the upper arm looks shorter.
            let flare = (topHeight - s[.neck].y) / (topHeight - bottomHeight)
            s.bend(.rightShoulder, .rightElbow, .rightWrist, lerp(S.upperArm, 0.15, flare), S.forearm, turn: -1)
            s.sameArms(as: .right)
            s.sameLegs(as: .right)
            return s.pose
        }
        return ExerciseAnimation(
            id: .pushUp, view: .side, nearSide: .right, perSide: false, root: .rightToe,
            keyframes: [top, angle(shoulderHeight: 0.24), angle(shoulderHeight: bottomHeight)].map(pose),
            phases: [
                AnimationPhase(.lower, [0, 1, 2], seconds: 2.0, cue: .pushUpDown, focus: .neck),
                AnimationPhase(.hold, [2], seconds: 0.2, cue: .pushUpBottom),
                AnimationPhase(.rise, [2, 1, 0], seconds: 1.0, cue: .pushUpUp, focus: .neck),
                AnimationPhase(.pause, [0], seconds: 0.8, cue: .pushUpLine),
            ],
            equipment: [EquipmentItem(.mat, .fixed(origin: FigurePoint(-0.12, 0), size: FigurePoint(0.95, 0.012)))],
            outOfPlane: [FigureBone(.leftShoulder, .leftElbow), FigureBone(.rightShoulder, .rightElbow)], keyPose: 2,
            sources: "ACE Exercise Library: push-up")
    }

    // MARK: Nordic hamstring curl

    /// FIFA 11+ (exercise 9): kneeling, arms crossed on the chest, partner holds the lower legs down;
    /// body straight from head to knees, lean forward slowly, and when you can no longer hold it take
    /// the weight on the hands into a press-up position. Here a strap stands in for the partner.
    static func nordicCurl() -> ExerciseAnimation {
        let knee = FigurePoint(0, 0.05)
        enum Arms { case crossed, onFloor(Double) }
        func pose(_ angle: Double, _ arms: Arms) -> FigurePose {
            var s = FigureSketch()
            s[.rightKnee] = knee
            s.bone(.rightKnee, .rightAnkle, 181, S.shank)
            s.foot(.right, turn: -150)
            s.bone(.rightKnee, .rightHip, angle, S.thigh)
            s.sideTrunk(pelvis: s[.rightHip], angle, head: angle)
            let along = u(angle), forward = u(angle - 90), neck = s[.neck]
            switch arms {
            case .crossed:
                s[.rightElbow] = neck - along * 0.15 + forward * 0.06
                s[.rightWrist] = neck - along * 0.05 + forward * 0.08
            case let .onFloor(x):
                s[.rightWrist] = FigurePoint(x, 0.03)
                s.bend(.rightShoulder, .rightElbow, .rightWrist, S.upperArm, S.forearm, turn: -1)
            }
            s.sameArms(as: .right)
            s.sameLegs(as: .right)
            return s.pose
        }
        let landing = 30.0
        let handX = knee.x + (S.thigh + S.spine) * cos(radians(landing)) + 0.03
        return ExerciseAnimation(
            id: .nordicCurl, view: .side, nearSide: .right, perSide: false, root: .rightKnee,
            keyframes: [pose(90, .crossed), pose(40, .crossed), pose(landing, .onFloor(handX)), pose(20, .onFloor(handX)),
                        pose(50, .crossed)],
            phases: [
                AnimationPhase(.lower, [0, 1], seconds: 3.5, easing: .easeIn, cue: .nordicLower, focus: .neck),
                AnimationPhase(.catchFall, [1, 2], seconds: 0.35, easing: .easeIn, cue: .nordicCatch, focus: .rightWrist),
                AnimationPhase(.catchFall, [2, 3], seconds: 0.35, easing: .easeOut, cue: .nordicCatch, focus: .neck),
                AnimationPhase(.pushBack, [3, 2, 4, 0], seconds: 1.8, cue: .nordicPushBack, focus: .neck),
                AnimationPhase(.pause, [0], seconds: 1.0),
            ],
            equipment: [
                EquipmentItem(.mat, .fixed(origin: FigurePoint(-0.45, 0), size: FigurePoint(1.12, 0.015))),
                EquipmentItem(.band, .tether(anchor: FigurePoint(-0.33, 0), joint: .rightAnkle)),
            ],
            outOfPlane: bothArms, keyPose: 1,
            sources: "FIFA 11+ manual, exercise 9: Nordic hamstrings")
    }

    // MARK: Copenhagen plank, short lever

    /// Seen from the front, lying on the left side: forearm on the floor under the shoulder, the top
    /// knee on a bench (WORKOUTS.md S5 level 2; Polglass et al. 2019 level 2 used a 30 cm box). Lift the
    /// hips until head, hips and top knee are in one line and bring the bottom knee up to meet the top
    /// one; lower slowly (about 3 s).
    static func copenhagenPlank() -> ExerciseAnimation {
        let benchHeight = 0.24
        let knee = FigurePoint(-0.40, benchHeight + 0.04)
        let shoulderHalf = S.shoulderHalf, hipHalf = S.hipHalf
        // Up: one straight line from the top knee through the hips, upper arm vertical.
        let upAngle = bisect(-10, 50) { a in
            (knee + u(a) * (S.thigh + S.spine) - u(a + 90) * (hipHalf + shoulderHalf)).y - (0.03 + S.upperArm)
        }
        let elbow = knee + u(upAngle) * (S.thigh + S.spine) - u(upAngle + 90) * (hipHalf + shoulderHalf) - FigurePoint(0, S.upperArm)
        let downAngle = 32.0
        func pose(_ lift: Double) -> FigurePose {
            let angle = lerp(downAngle, upAngle, lift)
            let along = u(angle), across = u(angle + 90)
            func body(_ tilt: Double) -> (shoulder: FigurePoint, neck: FigurePoint, pelvis: FigurePoint) {
                let shoulder = elbow + u(90 + tilt) * S.upperArm
                let neck = shoulder + across * shoulderHalf
                return (shoulder, neck, neck - along * S.spine)
            }
            // The upper arm tilts just enough for the top thigh to keep its length.
            let tilt = bisect(-40, 30) { (body($0).pelvis + across * hipHalf).distance(to: knee) - S.thigh }
            let (shoulder, neck, pelvis) = body(tilt)
            var s = FigureSketch()
            s[.leftElbow] = elbow
            s[.leftWrist] = elbow + FigurePoint(0.04, -0.008)
            s[.leftShoulder] = shoulder
            s[.neck] = neck
            s[.rightShoulder] = neck + across * shoulderHalf
            s[.head] = neck + along * S.neckToHead
            s[.pelvis] = pelvis
            s[.rightHip] = pelvis + across * hipHalf
            s[.leftHip] = pelvis - across * hipHalf
            // Top leg: knee on the bench, shin along the bench away from the viewer.
            s[.rightKnee] = knee
            s[.rightAnkle] = knee + FigurePoint(-0.03, 0.005)
            s[.rightHeel] = s[.rightAnkle] + FigurePoint(-0.012, 0.012)
            s[.rightToe] = s[.rightAnkle] + FigurePoint(-0.02, -0.008)
            // Top arm rests along the side of the body.
            s.bone(.rightShoulder, .rightElbow, angle + 186, S.upperArm)
            s.bone(.rightElbow, .rightWrist, angle + 182, S.forearm)
            // Bottom leg: lying on the floor, then lifted until the knees meet at the bench.
            let lifted = (FigurePoint(knee.x + 0.05, knee.y - 0.09) - s[.leftHip]).angle * 180 / .pi
            let thigh = lerp(188, lifted, lift)
            s.bone(.leftHip, .leftKnee, thigh, S.thigh)
            let shin = thigh + lerp(-7, 2, lift)
            s.bone(.leftKnee, .leftAnkle, shin, S.shank)
            s.bone(.leftAnkle, .leftToe, shin, 0.06)
            s.bone(.leftAnkle, .leftHeel, shin + 90, 0.025)
            return s.pose
        }
        let outOfPlane: Set<FigureBone> = [
            FigureBone(.leftElbow, .leftWrist), FigureBone(.rightKnee, .rightAnkle),
            FigureBone(.rightAnkle, .rightHeel), FigureBone(.rightAnkle, .rightToe),
            FigureBone(.leftAnkle, .leftHeel), FigureBone(.leftAnkle, .leftToe),
        ]
        return ExerciseAnimation(
            id: .copenhagenPlank, view: .front, nearSide: .right, perSide: true, root: .rightKnee,
            keyframes: [0, 0.25, 0.5, 0.75, 1].map(pose),
            phases: [
                AnimationPhase(.rise, [0, 1, 2, 3, 4], seconds: 1.2, cue: .copenhagenLift, focus: .pelvis),
                AnimationPhase(.hold, [4], seconds: 1.5, cue: .copenhagenHold),
                AnimationPhase(.lower, [4, 3, 2, 1, 0], seconds: 3.0, cue: .copenhagenLower, focus: .pelvis),
                AnimationPhase(.pause, [0], seconds: 0.6),
            ],
            equipment: [
                EquipmentItem(.mat, .fixed(origin: FigurePoint(-0.30, 0), size: FigurePoint(0.62, 0.012))),
                EquipmentItem(.bench, .fixed(origin: FigurePoint(knee.x - 0.14, 0), size: FigurePoint(0.16, benchHeight))),
            ],
            outOfPlane: outOfPlane, keyPose: 4,
            sources: "Polglass et al. 2019, BMJ Open Sport Exerc Med (short lever); Harøy et al. 2019")
    }

    // MARK: Glute bridge

    /// ACE: on the back, knees bent, feet flat and hip-width; press the heels down and lift the hips by
    /// squeezing the glutes, without arching the lower back. At the top the shoulders, hips and knees
    /// are in one line with the knees at about 90°.
    static func gluteBridge() -> ExerciseAnimation {
        let neck = FigurePoint(-S.spine, 0.05)
        let topAngle = bisect(5, 45) { a in
            neck.y + (S.spine + S.thigh) * sin(radians(a)) - S.shank * cos(radians(a)) - S.ankleHeight
        }
        let ankle = neck + u(topAngle) * (S.spine + S.thigh) + u(topAngle - 90) * S.shank
        func pose(_ lift: Double) -> FigurePose {
            var s = FigureSketch()
            s[.neck] = neck
            s[.leftShoulder] = neck
            s[.rightShoulder] = neck
            s.bone(.neck, .head, 172, S.neckToHead)
            s.bone(.neck, .pelvis, lerp(2, topAngle, lift), S.spine)
            s[.leftHip] = s[.pelvis]
            s[.rightHip] = s[.pelvis]
            s[.rightAnkle] = ankle
            s.foot(.right, turn: 0)
            s.bend(.rightHip, .rightKnee, .rightAnkle, S.thigh, S.shank, turn: 1)
            s.bone(.rightShoulder, .rightElbow, -7, S.upperArm)
            s.bone(.rightElbow, .rightWrist, 0, S.forearm)
            s.sameArms(as: .right)
            s.sameLegs(as: .right)
            return s.pose
        }
        return ExerciseAnimation(
            id: .gluteBridge, view: .side, nearSide: .right, perSide: false, root: .neck,
            keyframes: [0, 1.0 / 3, 2.0 / 3, 1].map(pose),
            phases: [
                AnimationPhase(.rise, [0, 1, 2, 3], seconds: 1.0, cue: .bridgeUp, focus: .pelvis),
                AnimationPhase(.hold, [3], seconds: 1.5, cue: .bridgeHold),
                AnimationPhase(.lower, [3, 2, 1, 0], seconds: 2.0, cue: .bridgeDown, focus: .pelvis),
                AnimationPhase(.pause, [0], seconds: 0.6),
            ],
            equipment: [EquipmentItem(.mat, .fixed(origin: FigurePoint(-0.52, 0), size: FigurePoint(0.95, 0.012)))],
            outOfPlane: [], keyPose: 3,
            sources: "ACE Exercise Library: glute bridge")
    }

    // MARK: Half-kneeling hip flexor stretch

    /// ACE: back knee under the hip, front foot ahead with the knee over the ankle and the hip at 90°;
    /// squeeze the glute of the kneeling side (NASM: with a posterior pelvic tuck), stay tall, shift the
    /// hips forward a few centimetres and hold 30–45 s.
    static func hipFlexorStretch() -> ExerciseAnimation {
        let backKnee = FigurePoint(0, 0.05)
        let frontAnkle = FigurePoint(S.thigh, S.ankleHeight)
        func pose(_ shift: Double) -> FigurePose {
            var s = FigureSketch()
            s[.rightKnee] = backKnee
            s.bone(.rightKnee, .rightAnkle, 181, S.shank)
            s.foot(.right, turn: -150)
            let hip = FigurePoint(backKnee.x + shift, backKnee.y + (S.thigh * S.thigh - shift * shift).squareRoot())
            s.sideTrunk(pelvis: hip, 90, head: 90)
            s[.leftAnkle] = frontAnkle
            s.foot(.left, turn: 0)
            s.bend(.leftHip, .leftKnee, .leftAnkle, S.thigh, S.shank, turn: 1)
            // Hands on the hips, elbows out to the sides.
            s[.rightElbow] = s[.neck] + FigurePoint(-0.07, -0.15)
            s[.rightWrist] = hip + FigurePoint(0.03, 0.03)
            s.sameArms(as: .right)
            return s.pose
        }
        return ExerciseAnimation(
            id: .hipFlexorStretch, view: .side, nearSide: .right, perSide: true, root: .rightKnee,
            keyframes: [0, 0.022, 0.045].map(pose),
            phases: [
                AnimationPhase(.pause, [0], seconds: 1.2, cue: .stretchSetup),
                AnimationPhase(.shift, [0, 1, 2], seconds: 2.0, cue: .stretchShift, focus: .pelvis),
                AnimationPhase(.hold, [2], seconds: 4.0, cue: .stretchHold),
                AnimationPhase(.release, [2, 1, 0], seconds: 1.5, focus: .pelvis),
            ],
            equipment: [EquipmentItem(.mat, .fixed(origin: FigurePoint(-0.42, 0), size: FigurePoint(0.55, 0.02)))],
            outOfPlane: bothArms, keyPose: 2,
            sources: "ACE Exercise Library: kneeling hip-flexor stretch; NASM")
    }
}

// MARK: Drawing helpers

/// Builds one pose joint by joint. Angles are in degrees, counter-clockwise from +x.
struct FigureSketch {
    var joints: [BodyJoint: FigurePoint] = [:]

    subscript(_ joint: BodyJoint) -> FigurePoint {
        get { joints[joint] ?? .zero }
        set { joints[joint] = newValue }
    }

    var pose: FigurePose { FigurePose(joints) }

    mutating func bone(_ from: BodyJoint, _ to: BodyJoint, _ degrees: Double, _ length: Double) {
        joints[to] = self[from] + u(degrees) * length
    }

    /// Places the middle joint with true lengths; `turn` 1 bends it like a knee, -1 like an elbow.
    mutating func bend(_ start: BodyJoint, _ mid: BodyJoint, _ end: BodyJoint, _ upper: Double, _ lower: Double, turn: Double) {
        joints[mid] = TwoBone.solve(self[start], self[end], upper, lower, turn: turn)
    }

    /// Ankle to toe tip and to heel of a standing foot facing +x.
    static let toeVector = FigurePoint(FigureSkeleton.toeFront, -FigureSkeleton.ankleHeight)
    static let heelVector = FigurePoint(-FigureSkeleton.heelBack, -FigureSkeleton.ankleHeight)

    /// The standing foot turned about the ankle; positive lifts the toes.
    mutating func foot(_ side: BodySide, turn degrees: Double) {
        let ankle = self[.ankle(side)]
        joints[.toe(side)] = ankle + Self.toeVector.rotated(by: radians(degrees))
        joints[.heel(side)] = ankle + Self.heelVector.rotated(by: radians(degrees))
    }

    /// The same foot standing on its toe tip.
    mutating func footOnToe(_ side: BodySide, toe: FigurePoint, turn degrees: Double) {
        joints[.toe(side)] = toe
        joints[.ankle(side)] = toe - Self.toeVector.rotated(by: radians(degrees))
        joints[.heel(side)] = self[.ankle(side)] + Self.heelVector.rotated(by: radians(degrees))
    }

    /// Side view: both hips at the pelvis, both shoulders at the base of the neck.
    mutating func sideTrunk(pelvis: FigurePoint, _ degrees: Double, head: Double) {
        joints[.pelvis] = pelvis
        joints[.leftHip] = pelvis
        joints[.rightHip] = pelvis
        bone(.pelvis, .neck, degrees, FigureSkeleton.spine)
        joints[.leftShoulder] = self[.neck]
        joints[.rightShoulder] = self[.neck]
        bone(.neck, .head, head, FigureSkeleton.neckToHead)
    }

    /// Side view, both arms doing the same: the far arm hides behind the near one.
    mutating func sameArms(as side: BodySide) {
        for joint in [BodyJoint.shoulder(side), .elbow(side), .wrist(side)] { joints[joint.mirrored] = self[joint] }
    }

    mutating func sameLegs(as side: BodySide) {
        for joint in [BodyJoint.hip(side), .knee(side), .ankle(side), .heel(side), .toe(side)] { joints[joint.mirrored] = self[joint] }
    }
}

extension FigurePoint {
    var unit: FigurePoint { length > 1e-12 ? self * (1 / length) : FigurePoint(1, 0) }
}

func radians(_ degrees: Double) -> Double { degrees * .pi / 180 }

/// Unit vector at `degrees`.
func u(_ degrees: Double) -> FigurePoint { .polar(radians(degrees), 1) }

func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }

/// A root of `f` between `low` and `high` by bisection; without a sign change, the end nearer zero.
func bisect(_ low: Double, _ high: Double, _ f: (Double) -> Double) -> Double {
    var low = low, high = high
    var fLow = f(low)
    let fHigh = f(high)
    if (fLow < 0) == (fHigh < 0) { return abs(fLow) <= abs(fHigh) ? low : high }
    for _ in 0..<80 {
        let mid = (low + high) / 2
        let fMid = f(mid)
        if (fMid < 0) == (fLow < 0) {
            low = mid
            fLow = fMid
        } else {
            high = mid
        }
    }
    return (low + high) / 2
}
