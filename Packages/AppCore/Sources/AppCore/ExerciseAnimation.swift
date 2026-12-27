import Foundation

// Exercise animations the app draws itself: a 2D stick figure, seen from the side or the front,
// moving through keyframe poses. Units are body heights, y points up and the floor is y = 0.
// Segment lengths follow Winter's anthropometric proportions; the poses, timing and sources are in
// docs/research/EXERCISE_ANIMATIONS.md. Everything here is data: the iPhone only draws it.

public struct FigurePoint: Codable, Sendable, Hashable {
    public var x: Double
    public var y: Double

    public init(_ x: Double, _ y: Double) {
        self.x = x
        self.y = y
    }

    public static let zero = FigurePoint(0, 0)

    public static func + (a: FigurePoint, b: FigurePoint) -> FigurePoint { FigurePoint(a.x + b.x, a.y + b.y) }
    public static func - (a: FigurePoint, b: FigurePoint) -> FigurePoint { FigurePoint(a.x - b.x, a.y - b.y) }
    public static func * (a: FigurePoint, k: Double) -> FigurePoint { FigurePoint(a.x * k, a.y * k) }

    public var length: Double { (x * x + y * y).squareRoot() }
    /// Radians from +x, counter-clockwise.
    public var angle: Double { atan2(y, x) }

    public func distance(to other: FigurePoint) -> Double { (self - other).length }

    public static func polar(_ angle: Double, _ length: Double) -> FigurePoint {
        FigurePoint(cos(angle) * length, sin(angle) * length)
    }

    public func rotated(by angle: Double) -> FigurePoint {
        let c = cos(angle), s = sin(angle)
        return FigurePoint(x * c - y * s, x * s + y * c)
    }

    public static func lerp(_ a: FigurePoint, _ b: FigurePoint, _ t: Double) -> FigurePoint { a + (b - a) * t }
}

public enum BodySide: String, Codable, Sendable, CaseIterable {
    case left, right

    public var other: BodySide { self == .left ? .right : .left }
}

public enum BodyJoint: String, Codable, Sendable, CaseIterable {
    case head, neck, pelvis
    case leftShoulder, leftElbow, leftWrist, rightShoulder, rightElbow, rightWrist
    case leftHip, leftKnee, leftAnkle, leftHeel, leftToe
    case rightHip, rightKnee, rightAnkle, rightHeel, rightToe

    public var side: BodySide? {
        switch self {
        case .head, .neck, .pelvis: nil
        case .leftShoulder, .leftElbow, .leftWrist, .leftHip, .leftKnee, .leftAnkle, .leftHeel, .leftToe: .left
        default: .right
        }
    }

    /// The same joint on the other side of the body.
    public var mirrored: BodyJoint {
        let name = rawValue
        if name.hasPrefix("left") { return BodyJoint(rawValue: "right" + name.dropFirst(4)) ?? self }
        if name.hasPrefix("right") { return BodyJoint(rawValue: "left" + name.dropFirst(5)) ?? self }
        return self
    }

    public static func shoulder(_ side: BodySide) -> BodyJoint { side == .left ? .leftShoulder : .rightShoulder }
    public static func elbow(_ side: BodySide) -> BodyJoint { side == .left ? .leftElbow : .rightElbow }
    public static func wrist(_ side: BodySide) -> BodyJoint { side == .left ? .leftWrist : .rightWrist }
    public static func hip(_ side: BodySide) -> BodyJoint { side == .left ? .leftHip : .rightHip }
    public static func knee(_ side: BodySide) -> BodyJoint { side == .left ? .leftKnee : .rightKnee }
    public static func ankle(_ side: BodySide) -> BodyJoint { side == .left ? .leftAnkle : .rightAnkle }
    public static func heel(_ side: BodySide) -> BodyJoint { side == .left ? .leftHeel : .rightHeel }
    public static func toe(_ side: BodySide) -> BodyJoint { side == .left ? .leftToe : .rightToe }
}

/// A rigid segment between two joints; `from` is nearer the pelvis.
public struct FigureBone: Hashable, Sendable {
    public var from: BodyJoint
    public var to: BodyJoint

    public init(_ from: BodyJoint, _ to: BodyJoint) {
        self.from = from
        self.to = to
    }

    public var mirrored: FigureBone { FigureBone(from.mirrored, to.mirrored) }
    /// The limb it belongs to; `nil` for the trunk and head.
    public var side: BodySide? { to.side }
}

public enum FigureView: String, Codable, Sendable {
    /// The athlete faces +x; the right side is toward the viewer unless mirrored.
    case side
    /// The athlete's front faces the viewer.
    case front
}

/// The figure's segments and their true lengths in body heights: Winter DA, Biomechanics and Motor
/// Control of Human Movement (4th ed., 2009), after Drillis & Contini (1966). The hip width is a
/// design choice (joint centres, not the widest point of the hips).
public enum FigureSkeleton {
    public static let upperArm = 0.186
    public static let forearm = 0.146
    public static let thigh = 0.245
    public static let shank = 0.246
    /// Hip joint centre (0.530) to the base of the neck at shoulder height (0.818).
    public static let spine = 0.288
    /// Base of the neck to the centre of the head (chin 0.870, top 1.0).
    public static let neckToHead = 0.117
    public static let headRadius = 0.065
    public static let ankleHeight = 0.039
    /// Foot length 0.152: heel 0.04 behind the ankle, toe tip 0.112 in front.
    public static let heelBack = 0.04
    public static let toeFront = 0.112
    /// Half the shoulder width (0.259) and of the hip joint spacing (design choice 0.18).
    public static let shoulderHalf = 0.1295
    public static let hipHalf = 0.09
    /// From the wrist to the middle of the closed hand, where a bar or dumbbell sits.
    public static let grip = 0.05

    public static let bones: [FigureBone] = {
        var bones = [FigureBone(.pelvis, .neck), FigureBone(.neck, .head)]
        for side in BodySide.allCases {
            bones += [
                FigureBone(.neck, .shoulder(side)), FigureBone(.shoulder(side), .elbow(side)), FigureBone(.elbow(side), .wrist(side)),
                FigureBone(.pelvis, .hip(side)), FigureBone(.hip(side), .knee(side)), FigureBone(.knee(side), .ankle(side)),
                FigureBone(.ankle(side), .heel(side)), FigureBone(.ankle(side), .toe(side)),
            ]
        }
        return bones
    }()

    /// The length a bone has in the drawing when it lies in the drawing plane. Seen from the side,
    /// the shoulders and hips are one point each.
    public static func length(_ bone: FigureBone, view: FigureView) -> Double {
        switch (bone.from, bone.to) {
        case (.pelvis, .neck): spine
        case (.neck, .head): neckToHead
        case (.neck, _): view == .side ? 0 : shoulderHalf
        case (.pelvis, _): view == .side ? 0 : hipHalf
        case (.leftShoulder, _), (.rightShoulder, _): upperArm
        case (.leftElbow, _), (.rightElbow, _): forearm
        case (.leftHip, _), (.rightHip, _): thigh
        case (.leftKnee, _), (.rightKnee, _): shank
        case (.leftAnkle, .leftHeel), (.rightAnkle, .rightHeel): (heelBack * heelBack + ankleHeight * ankleHeight).squareRoot()
        default: (toeFront * toeFront + ankleHeight * ankleHeight).squareRoot()
        }
    }
}

public struct FigurePose: Sendable, Hashable {
    public var joints: [BodyJoint: FigurePoint]

    public init(_ joints: [BodyJoint: FigurePoint]) {
        self.joints = joints
    }

    public subscript(_ joint: BodyJoint) -> FigurePoint {
        get { joints[joint] ?? .zero }
        set { joints[joint] = newValue }
    }

    /// Mirror image: x flips and left and right swap.
    public func mirrored() -> FigurePose {
        FigurePose(Dictionary(uniqueKeysWithValues: joints.map { ($0.key.mirrored, FigurePoint(-$0.value.x, $0.value.y)) }))
    }

    public func length(_ bone: FigureBone) -> Double { self[bone.from].distance(to: self[bone.to]) }
}

// MARK: Equipment

public enum EquipmentKind: String, Codable, Sendable, CaseIterable {
    case barbell, dumbbell, bench, band, box, mat
    /// A kettlebell or a weight held at the chest, a medicine ball, an ab wheel: drawn as a disc.
    case weight, ball
    /// A cable from a pulley to the hand or the joint it pulls.
    case cable
}

public enum EquipmentPlacement: Sendable, Hashable {
    /// A block standing on the floor: bottom-left corner and size.
    case fixed(origin: FigurePoint, size: FigurePoint)
    /// Held in that hand, at the grip point beyond the wrist.
    case grip(BodySide)
    /// A strap or band from a fixed anchor to a joint.
    case tether(anchor: FigurePoint, joint: BodyJoint)
    /// A block that moves with a joint (a machine's foot plate): its centre is the joint plus `offset`.
    case follow(joint: BodyJoint, offset: FigurePoint, size: FigurePoint)
}

public struct EquipmentItem: Sendable, Hashable {
    public var kind: EquipmentKind
    public var placement: EquipmentPlacement
    /// For a disc: its radius in body heights.
    public var radius: Double

    public init(_ kind: EquipmentKind, _ placement: EquipmentPlacement, radius: Double = 0.05) {
        self.kind = kind
        self.placement = placement
        self.radius = radius
    }

    func mirrored() -> EquipmentItem {
        switch placement {
        case let .fixed(origin, size):
            EquipmentItem(kind, .fixed(origin: FigurePoint(-origin.x - size.x, origin.y), size: size), radius: radius)
        case let .grip(side):
            EquipmentItem(kind, .grip(side.other), radius: radius)
        case let .tether(anchor, joint):
            EquipmentItem(kind, .tether(anchor: FigurePoint(-anchor.x, anchor.y), joint: joint.mirrored), radius: radius)
        case let .follow(joint, offset, size):
            EquipmentItem(kind, .follow(joint: joint.mirrored, offset: FigurePoint(-offset.x, offset.y), size: size), radius: radius)
        }
    }
}

/// Equipment in one frame, ready to draw.
public struct PlacedEquipment: Sendable, Hashable {
    public var kind: EquipmentKind
    /// Rectangle centre for a block; grip point for a bar or dumbbell; the joint end of a band.
    public var center: FigurePoint
    /// Block size; for a barbell the plate radius in `x`; for a dumbbell the handle length in `x`.
    public var size: FigurePoint
    /// The anchor of a band.
    public var start: FigurePoint?
    /// Radians: the forearm's direction for something held.
    public var direction: Double
    public var side: BodySide?

    public static let plateRadius = 0.125
    public static let dumbbellLength = 0.12
}

// MARK: Phases and cues

public enum MovementPhase: String, Codable, Sendable, CaseIterable {
    case lower, rise, hold, pause, stepBack, stepIn, catchFall, pushBack, shift, release
    case stepForward, press, pull, jump, flight, land, swing, step
}

public enum PhaseEasing: String, Sendable {
    case linear, easeInOut, easeIn, easeOut

    public func apply(_ t: Double) -> Double {
        let t = min(1, max(0, t))
        switch self {
        case .linear: return t
        case .easeInOut: return 0.5 - 0.5 * cos(.pi * t)
        case .easeIn: return 1 - cos(.pi * t / 2)
        case .easeOut: return sin(.pi * t / 2)
        }
    }
}

/// A coaching cue bound to a phase; the text is in `ExerciseAnimationStrings`.
public enum ExerciseCue: String, Codable, Sendable, CaseIterable {
    case squatDown, squatBottom, squatUp
    case rdlDown, rdlBottom, rdlUp
    case lungeStepBack, lungeLower, lungeBottom, lungeRise
    case pushUpDown, pushUpBottom, pushUpUp, pushUpLine
    case nordicLower, nordicCatch, nordicPushBack
    case copenhagenLift, copenhagenHold, copenhagenLower
    case bridgeUp, bridgeHold, bridgeDown
    case stretchSetup, stretchShift, stretchHold
    // Gym: squats and single-leg work
    case gobletBottom, legPressLower, legPressPush, wallSitLower, wallSitHold, isoSquatSetup, isoPush, isoRelease
    case legExtLower, legExtRise, legExtTop, lungeStepForward, lungePushBack, splitRearFootSetup
    case stepUpSetup, stepUpRise, stepUpLower
    // Gym: hinge and leg curl
    case deadliftLower, deadliftBottom, deadliftRise, sldlDown, sldlBottom, sldlUp
    case hipThrustSetup, hipThrustRise, hipThrustTop, hipThrustLower, kbHike, kbSnap, kbTop
    case isoPullSetup, isoPull, legCurlPull, legCurlTop, legCurlLower
    // Gym: jumps, calves, adduction
    case squatJumpSetup, jumpDrive, jumpLand, cmjDip, trapJumpDip, pogoPush, pogoLand, pogoStiff
    case broadDip, broadDrive, broadLand, hopDip, hopDrive, hopLand, boxDip, boxDrive, boxLand, boxStepDown
    case splitJumpSetup, splitJumpDrive, splitJumpLand, boundDrive, boundLand
    case calfUp, calfTop, calfLower, adductionLift, adductionTop, adductionLower
    // Gym: pushes and shoulders
    case benchLower, benchPress, dbBenchLower, dbBenchPress, inclineLower, inclinePress, flyLower, flyRise, dipLower, dipPress
    case plyoDown, plyoPush, passPush, passCatch, ohpPress, ohpLower, dbPressPress, dbPressLower, ppDip, ppDrive
    case lateralUp, lateralLower, facePullPull, facePullReturn, bandPull, bandReturn
    // Gym: pulls
    case pullUpPull, pullUpLower, latPull, latReturn, rowPull, rowLower, dbRowPull, dbRowLower, cableRowPull, cableRowReturn
    case invRowPull, invRowLower
    // Gym: trunk and carries
    case plankLine, plankHold, sidePlankLift, sidePlankHold, hollowLift, hollowHold, deadBugReach, deadBugReturn, birdReach, birdReturn
    case rolloutOut, rolloutBack, pallofPush, pallofReturn, carryTall, carryBrace, chopDrive, chopReturn, throwLoad, throwDrive
    case slamDrive, slamReset
    // Gym: arms
    case chinUpPull, chinUpLower, closeGripLower, closeGripPress, curlUp, curlLower, hammerUp, hammerLower
    case pushdownDown, pushdownUp, ohExtDown, ohExtUp
}

public struct AnimationPhase: Sendable, Hashable {
    public var kind: MovementPhase
    /// Keyframes the figure passes through, at equal time steps; a single index holds still.
    public var path: [Int]
    public var seconds: Double
    public var easing: PhaseEasing
    public var cue: ExerciseCue?
    /// The joint the reduced-motion arrow follows; `nil` picks the one that moves most.
    public var focus: BodyJoint?

    public init(_ kind: MovementPhase, _ path: [Int], seconds: Double, easing: PhaseEasing = .easeInOut,
                cue: ExerciseCue? = nil, focus: BodyJoint? = nil) {
        self.kind = kind
        self.path = path
        self.seconds = seconds
        self.easing = easing
        self.cue = cue
        self.focus = focus
    }

    public var isMovement: Bool { Set(path).count > 1 }
}

// MARK: Animation

public enum ExerciseAnimationID: String, Codable, Sendable, CaseIterable, Identifiable {
    case backSquat, romanianDeadlift, reverseLunge, pushUp, nordicCurl, copenhagenPlank, gluteBridge, hipFlexorStretch
    // The gym catalogue (GymCatalog): the raw value is the `Exercise` the drawing is named after.
    case gobletSquat, legPress, wallSit, isoSquatPins, legExtension, splitSquat, splitSquatRearFoot, forwardLunge, stepUp
    case trapBarDeadlift, singleLegDeadlift, hipThrust, kettlebellSwing, isoMidThighPull, lyingLegCurl
    case squatJump, countermovementJump, boxJump, trapBarJump, broadJump, splitSquatJump, lateralBound, singleLegHop, pogoHops
    case standingCalfRaise, singleLegCalfRaise, sideLyingAdduction
    case barbellBenchPress, dumbbellBenchPress, inclineDumbbellPress, chestFly, dips, plyoPushUp, medBallChestPass
    case overheadPress, dumbbellShoulderPress, pushPress, lateralRaise, facePull, bandPullApart
    case pullUp, latPulldown, barbellRow, dumbbellRow, seatedCableRow, invertedRow
    case frontPlank, sidePlank, hollowHold, deadBug, birdDog, rollout, pallofPress, suitcaseCarry, cableWoodchop
    case rotationalThrow, medBallSlam
    case underhandChinUp, closeGripPushUp, bicepsCurl, hammerCurl, tricepsPushdown, overheadTricepsExtension

    public var id: String { rawValue }

    /// The drawing for an exercise of the workout library or the gym catalogue, when there is one.
    public init?(exercise: Exercise) {
        switch exercise {
        case .squat: self = .backSquat
        case .nordic: self = .nordicCurl
        case .copenhagenShort, .copenhagenHold: self = .copenhagenPlank
        case .hipStretches: self = .hipFlexorStretch
        case .splitSquatHold: self = .splitSquat
        case .calfRaiseHold: self = .standingCalfRaise
        case .chinUpHold: self = .pullUp
        case .pushUpHold: self = .pushUp
        case .pallofHold: self = .pallofPress
        default:
            guard let id = ExerciseAnimationID(rawValue: exercise.rawValue) else { return nil }
            self = id
        }
    }

    public var animation: ExerciseAnimation { ExerciseAnimationCatalog.animation(self) }

    public func title(in language: AppLanguage = .current) -> String { L10n.exerciseAnimation(language).title(self) }
    public func movementDescription(in language: AppLanguage = .current) -> String {
        L10n.exerciseAnimation(language).description(self)
    }
}

/// One exercise's drawing: keyframe poses, the phases that move between them, equipment and sources.
public struct ExerciseAnimation: Sendable, Identifiable {
    public var id: ExerciseAnimationID
    public var view: FigureView
    /// The side toward the viewer in a side view; its limbs are drawn in front.
    public var nearSide: BodySide
    /// Done one side at a time, so the screen offers the other side.
    public var perSide: Bool
    /// The joint the figure hangs from while it moves, usually the planted foot.
    public var root: BodyJoint
    public var keyframes: [FigurePose]
    public var phases: [AnimationPhase]
    public var equipment: [EquipmentItem]
    /// Bones that leave the drawing plane (arms holding a bar on the back) and so may look shorter, never longer.
    public var outOfPlane: Set<FigureBone>
    /// The hardest position: the thumbnail and the demo frame.
    public var keyPose: Int
    /// Coaching sources for the key positions, the same in every language.
    public var sources: String
    public var isMirrored: Bool = false

    public var duration: Double { phases.reduce(0) { $0 + $1.seconds } }

    /// The "How to do it" lines: each phase with a cue; a cue that repeats the line before it (the Nordic catch drawn
    /// in two segments) is listed once.
    public var steps: [(kind: MovementPhase, cue: ExerciseCue)] {
        var out: [(kind: MovementPhase, cue: ExerciseCue)] = []
        for phase in phases {
            guard let cue = phase.cue else { continue }
            if let last = out.last, last.cue == cue { continue }
            out.append((phase.kind, cue))
        }
        return out
    }

    public func referenceLength(_ bone: FigureBone) -> Double { FigureSkeleton.length(bone, view: view) }

    /// The mirror image: the other side does the work, facing the other way.
    public func mirrored() -> ExerciseAnimation {
        var copy = self
        copy.nearSide = nearSide.other
        copy.root = root.mirrored
        copy.keyframes = keyframes.map { $0.mirrored() }
        copy.equipment = equipment.map { $0.mirrored() }
        copy.outOfPlane = Set(outOfPlane.map(\.mirrored))
        copy.phases = phases.map { phase in
            var mirrored = phase
            mirrored.focus = phase.focus?.mirrored
            return mirrored
        }
        copy.isMirrored.toggle()
        return copy
    }

    /// Where the loop is at `seconds` (wrapped into one loop).
    public func frame(at seconds: Double) -> ExerciseFrame {
        let total = duration
        var t = total > 0 ? seconds.truncatingRemainder(dividingBy: total) : 0
        if t < 0 { t += total }
        var start = 0.0
        for (index, phase) in phases.enumerated() {
            if t < start + phase.seconds || index == phases.count - 1 {
                let progress = phase.seconds > 0 ? min(1, max(0, (t - start) / phase.seconds)) : 1
                let pose = self.pose(in: phase, progress: progress)
                return ExerciseFrame(time: t, phaseIndex: index, phase: phase, progress: progress, pose: pose,
                                     equipment: placedEquipment(for: pose))
            }
            start += phase.seconds
        }
        let pose = keyframes.first ?? FigurePose([:])
        return ExerciseFrame(time: 0, phaseIndex: 0, phase: phases[0], progress: 0, pose: pose, equipment: placedEquipment(for: pose))
    }

    /// The start of each phase on the loop's clock.
    public var phaseStarts: [Double] {
        var starts: [Double] = []
        var t = 0.0
        for phase in phases {
            starts.append(t)
            t += phase.seconds
        }
        return starts
    }

    /// A moment inside the key pose's first hold or, failing that, the end of the movement into it.
    public var keyPoseTime: Double {
        let starts = phaseStarts
        if let i = phases.firstIndex(where: { $0.path.last == keyPose && $0.isMovement }) {
            return starts[i] + phases[i].seconds * 0.999
        }
        return 0
    }

    func pose(in phase: AnimationPhase, progress: Double) -> FigurePose {
        guard phase.path.count > 1 else { return keyframes[phase.path[0]] }
        let segments = phase.path.count - 1
        let s = phase.easing.apply(progress) * Double(segments)
        let i = min(segments - 1, Int(s))
        let local = s - Double(i)
        return rig.blend(keyframes[phase.path[i]], keyframes[phase.path[i + 1]], local)
    }

    var rig: FigureRig { FigureRig(root: root) }

    public func placedEquipment(for pose: FigurePose) -> [PlacedEquipment] {
        equipment.map { item in
            switch item.placement {
            case let .fixed(origin, size):
                return PlacedEquipment(kind: item.kind, center: origin + size * 0.5, size: size, start: nil, direction: 0, side: nil)
            case let .grip(side):
                let elbow = pose[.elbow(side)], wrist = pose[.wrist(side)]
                let direction = (wrist - elbow).length > 1e-6 ? (wrist - elbow).angle : -Double.pi / 2
                let center = wrist + FigurePoint.polar(direction, FigureSkeleton.grip)
                let size: FigurePoint
                switch item.kind {
                case .barbell: size = FigurePoint(PlacedEquipment.plateRadius, 0)
                case .weight, .ball: size = FigurePoint(item.radius, 0)
                default: size = FigurePoint(PlacedEquipment.dumbbellLength, 0)
                }
                return PlacedEquipment(kind: item.kind, center: center, size: size, start: nil, direction: direction, side: side)
            case let .tether(anchor, joint):
                return PlacedEquipment(kind: item.kind, center: pose[joint], size: .zero, start: anchor, direction: 0, side: joint.side)
            case let .follow(joint, offset, size):
                return PlacedEquipment(kind: item.kind, center: pose[joint] + offset, size: size, start: nil, direction: 0, side: nil)
            }
        }
    }

    /// Everything the loop ever draws, so the drawing can be scaled once and never jumps.
    public var bounds: (min: FigurePoint, max: FigurePoint) {
        var minX = Double.infinity, minY = 0.0, maxX = -Double.infinity, maxY = -Double.infinity
        func include(_ p: FigurePoint, _ r: Double = 0) {
            minX = Swift.min(minX, p.x - r); maxX = Swift.max(maxX, p.x + r)
            minY = Swift.min(minY, p.y - r); maxY = Swift.max(maxY, p.y + r)
        }
        for pose in keyframes {
            for (joint, point) in pose.joints { include(point, joint == .head ? FigureSkeleton.headRadius : 0) }
            for item in placedEquipment(for: pose) {
                switch item.kind {
                case .barbell: include(item.center, item.size.x)
                case .dumbbell: include(item.center, item.size.x / 2)
                case .weight, .ball: include(item.center, item.size.x)
                case .band, .cable: include(item.center); if let start = item.start { include(start) }
                case .bench, .box, .mat: include(item.center - item.size * 0.5); include(item.center + item.size * 0.5)
                }
            }
        }
        return (FigurePoint(minX, minY), FigurePoint(maxX, maxY))
    }

    /// For reduced motion: each movement phase as its start pose, its end pose as a ghost and an
    /// arrow along the joint to follow.
    public func stills() -> [ExerciseStill] {
        zip(phases, phaseStarts).compactMap { phase, start in
            guard phase.isMovement, let first = phase.path.first, let last = phase.path.last else { return nil }
            let from = keyframes[first], to = keyframes[last]
            let focus = phase.focus ?? Self.mostMoved(phase.path.map { keyframes[$0] })
            let trail = phase.path.map { keyframes[$0][focus] }
            return ExerciseStill(phase: phase, from: from, to: to, equipment: placedEquipment(for: from), focus: focus, trail: trail,
                                 start: start, end: start + phase.seconds * 0.999)
        }
    }

    static func mostMoved(_ poses: [FigurePose]) -> BodyJoint {
        guard let first = poses.first, let last = poses.last else { return .pelvis }
        let candidates = BodyJoint.allCases.filter { $0 != .head }
        return candidates.max { a, b in
            let da = zip(poses, poses.dropFirst()).reduce(0) { $0 + $1.0[a].distance(to: $1.1[a]) } + first[a].distance(to: last[a])
            let db = zip(poses, poses.dropFirst()).reduce(0) { $0 + $1.0[b].distance(to: $1.1[b]) } + first[b].distance(to: last[b])
            return da < db
        } ?? .pelvis
    }
}

public struct ExerciseFrame: Sendable {
    /// Seconds into the loop.
    public var time: Double
    public var phaseIndex: Int
    public var phase: AnimationPhase
    /// 0–1 through the phase, before easing.
    public var progress: Double
    public var pose: FigurePose
    public var equipment: [PlacedEquipment]
}

public struct ExerciseStill: Sendable {
    public var phase: AnimationPhase
    public var from: FigurePose
    public var to: FigurePose
    public var equipment: [PlacedEquipment]
    public var focus: BodyJoint
    /// The focus joint at each keyframe of the phase, start to end.
    public var trail: [FigurePoint]
    /// When the phase starts and ends on the loop's clock.
    public var start: Double
    public var end: Double
}

// MARK: Interpolation

/// Moves the figure between two poses without stretching it: every bone turns about its parent
/// (angle and length blended separately), and a joint that stays put in both poses (a planted foot, a
/// hand on the floor) is held there by bending the two bones above it.
struct FigureRig {
    let root: BodyJoint
    /// Parent before child, from the root outwards.
    let order: [(parent: BodyJoint, child: BodyJoint)]
    let parent: [BodyJoint: BodyJoint]
    let children: [BodyJoint: [BodyJoint]]

    init(root: BodyJoint) {
        self.root = root
        var neighbours: [BodyJoint: [BodyJoint]] = [:]
        for bone in FigureSkeleton.bones {
            neighbours[bone.from, default: []].append(bone.to)
            neighbours[bone.to, default: []].append(bone.from)
        }
        var order: [(BodyJoint, BodyJoint)] = []
        var parent: [BodyJoint: BodyJoint] = [:]
        var children: [BodyJoint: [BodyJoint]] = [:]
        var seen: Set<BodyJoint> = [root]
        var queue = [root]
        while !queue.isEmpty {
            let joint = queue.removeFirst()
            for next in neighbours[joint, default: []] where !seen.contains(next) {
                seen.insert(next)
                order.append((joint, next))
                parent[next] = joint
                children[joint, default: []].append(next)
                queue.append(next)
            }
        }
        self.order = order
        self.parent = parent
        self.children = children
    }

    func subtree(_ joint: BodyJoint) -> [BodyJoint] {
        var result = [joint]
        var i = 0
        while i < result.count {
            result += children[result[i], default: []]
            i += 1
        }
        return result
    }

    func blend(_ a: FigurePose, _ b: FigurePose, _ t: Double) -> FigurePose {
        var out: [BodyJoint: FigurePoint] = [root: FigurePoint.lerp(a[root], b[root], t)]
        for (p, c) in order {
            let va = a[c] - a[p], vb = b[c] - b[p]
            let length = va.length + (vb.length - va.length) * t
            out[c] = out[p]! + .polar(Self.blendAngle(va, vb, t), length)
        }
        func pinned(_ j: BodyJoint) -> Bool { a[j].distance(to: b[j]) < 1e-9 }
        for (p, c) in order where pinned(c) {
            let target = a[c]
            let oldC = out[c]!
            if pinned(p) || p == root {
                for j in subtree(c) { out[j] = out[j]! + (target - oldC) }
                continue
            }
            guard let g = parent[p] else { continue }
            let oldP = out[p]!
            let upper = (oldP - out[g]!).length, lower = (oldC - oldP).length
            let newP = TwoBone.solve(out[g]!, target, upper, lower, hint: oldP)
            let turn = (target - newP).angle - (oldC - oldP).angle
            let below = Set(subtree(c))
            for j in subtree(p) where !below.contains(j) {
                out[j] = newP + (out[j]! - oldP).rotated(by: turn)
            }
            for j in below { out[j] = out[j]! + (target - oldC) }
        }
        return FigurePose(out)
    }

    /// The shorter way round; a bone of no length keeps the other pose's direction.
    static func blendAngle(_ va: FigurePoint, _ vb: FigurePoint, _ t: Double) -> Double {
        if va.length < 1e-9 { return vb.angle }
        if vb.length < 1e-9 { return va.angle }
        let a = va.angle
        let d = atan2(sin(vb.angle - a), cos(vb.angle - a))
        return a + d * t
    }
}

enum TwoBone {
    /// The middle joint of a two-bone chain from `start` to `end`, on the side of `hint`. Out of reach,
    /// the chain points straight at the end.
    static func solve(_ start: FigurePoint, _ end: FigurePoint, _ upper: Double, _ lower: Double, hint: FigurePoint) -> FigurePoint {
        let span = end - start
        let d = max(1e-9, min(upper + lower, max(abs(upper - lower), span.length)))
        let direction = span.length > 1e-9 ? span * (1 / span.length) : FigurePoint(1, 0)
        let along = (upper * upper - lower * lower + d * d) / (2 * d)
        let across = max(0, upper * upper - along * along).squareRoot()
        let normal = FigurePoint(-direction.y, direction.x)
        let a = start + direction * along + normal * across
        let b = start + direction * along - normal * across
        return a.distance(to: hint) <= b.distance(to: hint) ? a : b
    }

    /// The same, choosing the side by turn: `+1` puts the middle joint to the left of start → end
    /// (a knee of a figure facing +x), `-1` to the right (its elbow).
    static func solve(_ start: FigurePoint, _ end: FigurePoint, _ upper: Double, _ lower: Double, turn: Double) -> FigurePoint {
        let span = end - start
        let left = FigurePoint(-span.y, span.x)
        let mid = FigurePoint.lerp(start, end, 0.5)
        return solve(start, end, upper, lower, hint: mid + left * turn)
    }
}
