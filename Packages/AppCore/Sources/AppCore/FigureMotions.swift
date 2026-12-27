import Foundation

public enum FigureShape: String, Codable, Sendable {
    /// Two ends, 6 numbers; size: radius.
    case cylinder
    /// Centre, 3 numbers; size: radius.
    case ball
    /// Centre, direction of the height, direction of the depth, 9 numbers; size: width, height, depth.
    case box

    public var valueCount: Int {
        switch self {
        case .cylinder: 6
        case .ball: 3
        case .box: 9
        }
    }
}

public enum FigureMaterial: String, Codable, Sendable, CaseIterable {
    case steel, dark, lime, pad, band, mat, wood
}

/// One piece of equipment at a moment.
public struct FigureItem: Equatable, Sendable {
    public var shape: FigureShape
    public var material: FigureMaterial
    public var size: [Float]
    /// -1 or 1: a weight plate on that side, drawn see-through when it stands in front of the body.
    public var side: Int
    public var values: [Float]
}

public struct FigureMoment: Sendable {
    /// Per bone a dual quaternion: x y z w of the turn, then x y z w of the dual part.
    public var bones: [Float]
    public var items: [FigureItem]
}

/// Every exercise worked out beforehand by `tools/figure`: how each bone of the body turns and where the equipment is.
/// Unit 10 cm; x to the body's left, y up, z to its front.
public struct FigureMotions: Sendable {
    public struct Exercise: Codable, Sendable {
        struct Item: Codable, Sendable {
            var shape: FigureShape
            var material: FigureMaterial
            var size: [Float]
            var side: Int
            /// Missing for equipment that moves: its values are then in every step.
            var at: [Float]?
        }

        public var view: FigureView
        public var duration: Double
        var frames: Int
        var offset: Int
        /// How far each hand is closed, left and right, 0–1.
        public var grip: [Float]
        /// Centre x y z, half the height and half the width of all the loop ever shows.
        public var box: [Float]
        /// The camera's angle about the vertical, from which the working muscles show.
        public var azimuth: Float
        /// Muscles that do the work and those that help: our own reading of the movement, for the colours only.
        public var main: [String]
        public var second: [String]
        var items: [Item]
    }

    private struct Bone: Codable {
        var name: String
        var at: [Float]
    }

    private struct Header: Codable {
        var bones: [Bone]
        var exercises: [String: Exercise]
    }

    public enum ReadError: Error {
        case notMotions, cutShort
    }

    public let boneNames: [String]
    private let rest: [SIMD3<Float>]
    private let exercises: [String: Exercise]
    private let values: [Int16]

    public init(_ data: Data) throws {
        let bytes = [UInt8](data)
        guard bytes.count > 8, Array(bytes[0..<4]) == Array("FBM1".utf8) else { throw ReadError.notMotions }
        let length = (0..<4).reduce(0) { $0 | Int(bytes[4 + $1]) << (8 * $1) }
        guard length > 0, bytes.count >= 8 + length else { throw ReadError.cutShort }
        let header = try JSONDecoder().decode(Header.self, from: Data(bytes[8..<(8 + length)]))
        let start = 8 + length
        values = (0..<((bytes.count - start) / 2)).map {
            Int16(bitPattern: UInt16(bytes[start + 2 * $0]) | UInt16(bytes[start + 2 * $0 + 1]) << 8)
        }
        guard header.bones.allSatisfy({ $0.at.count == 3 }) else { throw ReadError.notMotions }
        boneNames = header.bones.map(\.name)
        rest = header.bones.map { SIMD3($0.at[0], $0.at[1], $0.at[2]) }
        exercises = header.exercises
        for exercise in exercises.values {
            guard exercise.frames > 0, exercise.duration > 0, exercise.box.count == 5, exercise.grip.count == 2,
                  exercise.offset >= 0, exercise.offset + exercise.frames * stride(exercise) <= values.count,
                  exercise.items.allSatisfy({ $0.at == nil || $0.at?.count == $0.shape.valueCount }) else { throw ReadError.cutShort }
        }
    }

    public func exercise(_ id: ExerciseAnimationID) -> Exercise? { exercises[id.rawValue] }

    /// The body standing on its own, for pictures of muscle groups.
    public var standing: Exercise? { exercises["standing"] }

    private func stride(_ exercise: Exercise) -> Int {
        rest.count * 7 + exercise.items.reduce(0) { $0 + ($1.at == nil ? $1.shape.valueCount : 0) }
    }

    /// The body and the equipment `seconds` into the loop, between two steps blended.
    public func moment(_ exercise: Exercise, at seconds: Double) -> FigureMoment {
        var part = (seconds / exercise.duration).truncatingRemainder(dividingBy: 1)
        if part < 0 { part += 1 }
        let place = part * Double(exercise.frames), first = min(exercise.frames - 1, Int(place))
        let t = Float(place - Double(first)), stride = stride(exercise)
        let a = exercise.offset + first * stride, b = exercise.offset + (first + 1) % exercise.frames * stride

        var bones: [Float] = []
        bones.reserveCapacity(rest.count * 8)
        for (index, origin) in rest.enumerated() {
            let q = turn(a + index * 7), other = turn(b + index * 7)
            let near = (q * other).sum() < 0 ? -other : other
            var r = q + (near - q) * t
            r /= (r * r).sum().squareRoot()
            let from = point(a + index * 7 + 4), to = point(b + index * 7 + 4)
            let m = from + (to - from) * t - Self.rotate(origin, by: r)
            bones += [r.x, r.y, r.z, r.w,
                      0.5 * (m.x * r.w + m.y * r.z - m.z * r.y), 0.5 * (-m.x * r.z + m.y * r.w + m.z * r.x),
                      0.5 * (m.x * r.y - m.y * r.x + m.z * r.w), 0.5 * (-m.x * r.x - m.y * r.y - m.z * r.z)]
        }

        var at = rest.count * 7
        let items = exercise.items.map { item -> FigureItem in
            var numbers = item.at ?? []
            if item.at == nil {
                numbers = (0..<item.shape.valueCount).map { k in
                    let x = Float(values[a + at + k]) / 1000, y = Float(values[b + at + k]) / 1000
                    return x + (y - x) * t
                }
                at += item.shape.valueCount
            }
            return FigureItem(shape: item.shape, material: item.material, size: item.size, side: item.side, values: numbers)
        }
        return FigureMoment(bones: bones, items: items)
    }

    /// The way a joint of the drawing goes between two moments of the loop.
    public func path(_ exercise: Exercise, of joint: BodyJoint, from start: Double, to end: Double, steps: Int = 12) -> [SIMD3<Float>] {
        guard let bone = boneNames.firstIndex(of: Self.bone(at: joint)) else { return [] }
        return (0...steps).map { step in
            let moment = moment(exercise, at: start + (end - start) * Double(step) / Double(steps))
            return Self.move(rest[bone], by: Array(moment.bones[(bone * 8)..<(bone * 8 + 8)]))
        }
    }

    /// The bone that begins at the joint.
    static func bone(at joint: BodyJoint) -> String {
        func side(_ name: String) -> String { (joint.side == .left ? "l" : "r") + name }
        return switch joint {
        case .pelvis: "trunk"
        case .neck, .head: "head"
        case .leftShoulder, .rightShoulder: side("Upper")
        case .leftElbow, .rightElbow: side("Fore")
        case .leftWrist, .rightWrist: side("Hand")
        case .leftHip, .rightHip: side("Thigh")
        case .leftKnee, .rightKnee: side("Shank")
        case .leftAnkle, .rightAnkle, .leftHeel, .rightHeel: side("Foot")
        case .leftToe, .rightToe: side("Toe")
        }
    }

    static func move(_ p: SIMD3<Float>, by v: [Float]) -> SIMD3<Float> {
        let u = SIMD3(v[0], v[1], v[2]), d = SIMD3(v[4], v[5], v[6])
        return rotate(p, by: SIMD4(v[0], v[1], v[2], v[3])) + 2 * (v[3] * d - v[7] * u + cross(u, d))
    }

    private func turn(_ index: Int) -> SIMD4<Float> {
        SIMD4(Float(values[index]), Float(values[index + 1]), Float(values[index + 2]), Float(values[index + 3])) / 32767
    }

    private func point(_ index: Int) -> SIMD3<Float> {
        SIMD3(Float(values[index]), Float(values[index + 1]), Float(values[index + 2])) / 1000
    }

    static func rotate(_ p: SIMD3<Float>, by q: SIMD4<Float>) -> SIMD3<Float> {
        let u = SIMD3(q.x, q.y, q.z)
        return p + 2 * cross(u, cross(u, p) + q.w * p)
    }

    static func cross(_ a: SIMD3<Float>, _ b: SIMD3<Float>) -> SIMD3<Float> {
        SIMD3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x)
    }
}
