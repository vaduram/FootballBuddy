import Foundation
import Testing
@testable import AppCore

struct FigureMotionsTests {
    static let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        .appendingPathComponent("../../../../iOSApp/Figure/figure-motions.bin")
    let motions: FigureMotions

    init() throws { motions = try FigureMotions(Data(contentsOf: Self.file)) }

    @Test func everyDrawnExerciseHasItsMotionWithTheSameLength() throws {
        for id in ExerciseAnimationID.allCases {
            let motion = try #require(motions.exercise(id), "\(id)")
            #expect(abs(motion.duration - id.animation.duration) < 0.001, "\(id): run tools/figure again")
            #expect(motion.view == id.animation.view, "\(id)")
            #expect(!motion.main.isEmpty, "\(id)")
        }
    }

    @Test func theFigureStandsWhereTheDrawingDoes() throws {
        for id in ExerciseAnimationID.allCases {
            let animation = id.animation, motion = try #require(motions.exercise(id))
            var worst: Float = 0
            for step in 0..<12 {
                let time = animation.duration * Double(step) / 12
                let at = try #require(motions.path(motion, of: .leftAnkle, from: time, to: time, steps: 1).first)
                let drawn = animation.frame(at: time).pose[.leftAnkle]
                let gap = SIMD3((animation.view == .side ? at.z : at.x) - Float(drawn.x * 17.48), at.y - Float(drawn.y * 17.48 - 8.18), 0)
                worst = max(worst, (gap * gap).sum().squareRoot())
            }
            #expect(worst < 2.5, "\(id) \(worst): run tools/figure again")
        }
    }

    @Test func bonesStayTurnsAndTheLoopCloses() throws {
        for id in ExerciseAnimationID.allCases {
            let motion = try #require(motions.exercise(id))
            for time in [0, motion.duration * 0.37, motion.duration * 0.999] {
                let bones = motions.moment(motion, at: time).bones
                #expect(bones.count == motions.boneNames.count * 8)
                for b in stride(from: 0, to: bones.count, by: 8) {
                    let length = (0..<4).reduce(Float(0)) { $0 + bones[b + $1] * bones[b + $1] }
                    let across = (0..<4).reduce(Float(0)) { $0 + bones[b + $1] * bones[b + 4 + $1] }
                    #expect(abs(length - 1) < 0.001 && abs(across) < 0.01, "\(id)")
                }
            }
            let start = motions.moment(motion, at: 0), end = motions.moment(motion, at: motion.duration)
            #expect(start.bones == end.bones && start.items == end.items, "\(id)")
        }
    }

    @Test func equipmentIsWhole() throws {
        for id in ExerciseAnimationID.allCases {
            let motion = try #require(motions.exercise(id))
            for item in motions.moment(motion, at: motion.duration / 3).items {
                #expect(item.values.count == item.shape.valueCount)
                #expect(item.size.count == (item.shape == .box ? 3 : 1) && item.size.allSatisfy { $0 > 0 }, "\(id)")
            }
        }
        let bench = try #require(motions.exercise(.barbellBenchPress))
        let items = motions.moment(bench, at: 0).items
        #expect(items.contains { $0.material == .lime && $0.side == 1 } && items.contains { $0.material == .pad })
    }

    @Test func aSquatGoesDownAndTheStandingBodyStands() throws {
        let animation = ExerciseAnimationID.backSquat.animation, motion = try #require(motions.exercise(.backSquat))
        let down = try #require(animation.stills().first { $0.phase.kind == .lower })
        let way = motions.path(motion, of: .pelvis, from: down.start, to: down.end)
        #expect(way.count == 13 && way[12].y < way[0].y - 3)
        let standing = try #require(motions.standing)
        let hip = motions.path(standing, of: .leftHip, from: 0, to: 0)[0], ankle = motions.path(standing, of: .leftAnkle, from: 0, to: 0)[0]
        #expect(hip.y - ankle.y > 7.5 && motions.moment(standing, at: 0.4).items.isEmpty)
        for joint in BodyJoint.allCases { #expect(motions.boneNames.contains(FigureMotions.bone(at: joint))) }
    }

    @Test func everyColouredMuscleHasAName() throws {
        for id in ExerciseAnimationID.allCases {
            let motion = try #require(motions.exercise(id))
            for muscle in motion.main + motion.second { #expect(FigureMuscleGroup(muscle: muscle) != nil, "\(id) \(muscle)") }
        }
        for language in AppLanguage.allCases {
            #expect(FigureMuscleStrings.strings(language).names.count == FigureMuscleGroup.allCases.count)
        }
        #expect(FigureMuscleStrings.strings(.cs).list(["glutes", "traps", "rhomboids"]) == "Hýždě, horní záda")
        #expect(FigureMuscleStrings.strings(.cs).list(["traps", "brachialis"], without: ["lats", "biceps"]) == "Horní záda")
    }

    @Test func aBrokenFileIsRefused() throws {
        let data = try Data(contentsOf: Self.file)
        #expect(throws: (any Error).self) { try FigureMotions(Data()) }
        #expect(throws: (any Error).self) { try FigureMotions(Data("hello world, this is no motion".utf8)) }
        #expect(throws: (any Error).self) { try FigureMotions(data.prefix(data.count / 2)) }
        #expect(throws: (any Error).self) { try FigureMotions(data.prefix(100)) }
    }
}
