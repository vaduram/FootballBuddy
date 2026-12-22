@testable import AppCore
import Foundation
import Testing

private let catalog = ExerciseAnimationCatalog.all
/// Every drawing as it can appear on screen, the other side included.
private let drawings = catalog + catalog.filter(\.perSide).map { $0.mirrored() }

private func frames(_ animation: ExerciseAnimation, fps: Double = 60) -> [ExerciseFrame] {
    stride(from: 0.0, to: animation.duration, by: 1 / fps).map(animation.frame(at:))
}

private func frames(_ animation: ExerciseAnimation, in kind: MovementPhase) -> [ExerciseFrame] {
    frames(animation).filter { $0.phase.kind == kind }
}

/// Unsigned angle between two directions, in degrees.
private func angle(_ a: FigurePoint, _ b: FigurePoint) -> Double {
    abs(atan2(a.x * b.y - a.y * b.x, a.x * b.x + a.y * b.y)) * 180 / .pi
}

/// Degrees from the horizontal, 0–90.
private func tilt(_ v: FigurePoint) -> Double { min(angle(v, FigurePoint(1, 0)), angle(v, FigurePoint(-1, 0))) }

private func pose(_ id: ExerciseAnimationID, _ index: Int) -> FigurePose { id.animation.keyframes[index] }

struct ExerciseAnimationTests {
    // MARK: The figure never stretches

    @Test func everyKeyframeKeepsTheTrueBoneLengths() {
        for animation in drawings {
            for (index, pose) in animation.keyframes.enumerated() {
                for bone in FigureSkeleton.bones {
                    let length = pose.length(bone), reference = animation.referenceLength(bone)
                    if animation.outOfPlane.contains(bone) {
                        #expect(length <= reference + 0.003, "\(animation.id) key \(index) \(bone): \(length) > \(reference)")
                    } else {
                        #expect(abs(length - reference) <= 0.003, "\(animation.id) key \(index) \(bone): \(length) vs \(reference)")
                    }
                }
            }
        }
    }

    @Test func limbsKeepTheirLengthWhilePlaying() {
        for animation in drawings {
            var worst = 0.0
            var worstBone: FigureBone?
            for frame in frames(animation) {
                for bone in FigureSkeleton.bones {
                    let length = frame.pose.length(bone), reference = animation.referenceLength(bone)
                    let error = animation.outOfPlane.contains(bone) ? max(0, length - reference) : abs(length - reference)
                    if error > worst { worst = error; worstBone = bone }
                }
            }
            #expect(worst <= 0.003, "\(animation.id): \(String(describing: worstBone)) off by \(worst) body heights")
        }
    }

    /// A foot or hand that is in the same place at both ends of a step stays there in between.
    @Test func plantedFeetAndHandsStayPut() {
        for animation in drawings {
            for phase in animation.phases where phase.isMovement {
                for (a, b) in zip(phase.path, phase.path.dropFirst()) {
                    let start = animation.keyframes[a], end = animation.keyframes[b]
                    let planted = BodyJoint.allCases.filter { start[$0].distance(to: end[$0]) < 1e-9 }
                    for t in stride(from: 0.0, through: 1.0, by: 0.05) {
                        let blended = animation.rig.blend(start, end, t)
                        for joint in planted {
                            #expect(blended[joint].distance(to: start[joint]) < 0.002, "\(animation.id) \(phase.kind) \(joint) at \(t)")
                        }
                    }
                }
            }
        }
    }

    @Test func nothingGoesThroughTheFloor() {
        for animation in drawings {
            for frame in frames(animation) {
                for (joint, point) in frame.pose.joints {
                    let bottom = point.y - (joint == .head ? FigureSkeleton.headRadius : 0)
                    #expect(bottom >= -0.004, "\(animation.id) \(joint) at \(frame.time) s: \(bottom)")
                }
            }
        }
    }

    /// Seen from the side, knees bend forward and elbows backward, never the other way. An arm that
    /// leaves the drawing plane (hands on a bar behind the neck) cannot be judged from its shadow.
    @Test func kneesAndElbowsBendTheRightWay() {
        for animation in drawings where animation.view == .side {
            let facing = animation.isMirrored ? -1.0 : 1.0
            for frame in frames(animation) {
                let p = frame.pose
                for side in BodySide.allCases {
                    let thigh = p[.ankle(side)] - p[.hip(side)], knee = p[.knee(side)] - p[.hip(side)]
                    let kneeTurn = (thigh.x * knee.y - thigh.y * knee.x) * facing
                    #expect(kneeTurn >= -0.0005, "\(animation.id) \(side) knee bends backwards at \(frame.time) s")
                    guard !animation.outOfPlane.contains(FigureBone(.shoulder(side), .elbow(side))) else { continue }
                    let arm = p[.wrist(side)] - p[.shoulder(side)], elbow = p[.elbow(side)] - p[.shoulder(side)]
                    let elbowTurn = (arm.x * elbow.y - arm.y * elbow.x) * facing
                    #expect(elbowTurn <= 0.0005, "\(animation.id) \(side) elbow bends forwards at \(frame.time) s")
                }
            }
        }
    }

    @Test func theLoopEndsWhereItStarts() {
        for animation in drawings {
            let first = animation.frame(at: 0).pose, last = animation.frame(at: animation.duration - 1e-6).pose
            for joint in BodyJoint.allCases {
                #expect(first[joint].distance(to: last[joint]) < 0.002, "\(animation.id) \(joint)")
            }
        }
    }

    @Test func theDrawingAreaHoldsEveryFrame() {
        for animation in drawings {
            let bounds = animation.bounds
            for frame in frames(animation, fps: 20) {
                for point in frame.pose.joints.values {
                    #expect(point.x >= bounds.min.x - 0.01 && point.x <= bounds.max.x + 0.01, "\(animation.id) x \(point.x)")
                    #expect(point.y >= bounds.min.y - 0.01 && point.y <= bounds.max.y + 0.01, "\(animation.id) y \(point.y)")
                }
            }
        }
    }

    // MARK: Data

    @Test func everyMovementHasACueAndEveryCueIsUsed() {
        var used = Set<ExerciseCue>()
        for animation in catalog {
            #expect(animation.phases.count >= 2)
            #expect(animation.phases.allSatisfy { $0.seconds > 0 && $0.path.allSatisfy(animation.keyframes.indices.contains) })
            for phase in animation.phases {
                if let cue = phase.cue { used.insert(cue) }
            }
            let moving = animation.phases.first { $0.isMovement }
            #expect(moving?.cue != nil, "\(animation.id) needs a cue for the first movement")
            #expect(!animation.sources.isEmpty)
            #expect(animation.keyframes.indices.contains(animation.keyPose))
        }
        #expect(used == Set(ExerciseCue.allCases))
    }

    @Test func mirroringTwiceGivesTheSameDrawing() {
        for animation in catalog {
            let twice = animation.mirrored().mirrored()
            #expect(twice.root == animation.root && twice.nearSide == animation.nearSide && !twice.isMirrored)
            for (a, b) in zip(animation.keyframes, twice.keyframes) {
                for joint in BodyJoint.allCases { #expect(a[joint].distance(to: b[joint]) < 1e-12) }
            }
        }
    }

    @Test func theOtherSideIsTheMirrorImage() {
        let lunge = ExerciseAnimationID.reverseLunge.animation
        let other = lunge.mirrored()
        #expect(other.nearSide == .left && other.isMirrored)
        for t in [0.3, 1.7, 3.1] {
            let a = lunge.frame(at: t).pose, b = other.frame(at: t).pose
            for joint in BodyJoint.allCases {
                #expect(abs(a[joint].x + b[joint.mirrored].x) < 1e-9 && abs(a[joint].y - b[joint.mirrored].y) < 1e-9)
            }
        }
        // The stepping leg changes: the left foot steps back on the right side's drawing.
        #expect(lunge.keyframes[lunge.keyPose][.leftToe].x < -0.3)
        #expect(other.keyframes[other.keyPose][.rightToe].x > 0.3)
    }

    @Test func framesFollowTheClock() {
        let squat = ExerciseAnimationID.backSquat.animation
        #expect(abs(squat.duration - 4.4) < 1e-9)
        #expect(squat.frame(at: 1.0).phase.kind == .lower)
        #expect(squat.frame(at: 2.2).phase.kind == .hold)
        #expect(squat.frame(at: 3.0).phase.kind == .rise)
        #expect(squat.frame(at: 4.0).phase.kind == .pause)
        #expect(squat.frame(at: 4.4 + 1.0).phase.kind == .lower)
        #expect(squat.frame(at: -0.4).phase.kind == .pause)
        // Halfway down the hips are between standing and the bottom.
        let middle = squat.frame(at: 1.0).pose[.pelvis].y
        #expect(middle < squat.keyframes[0][.pelvis].y && middle > squat.keyframes[4][.pelvis].y)
        #expect(squat.frame(at: squat.keyPoseTime).phase.kind == .lower)
        #expect(squat.frame(at: squat.keyPoseTime).pose[.pelvis].distance(to: squat.keyframes[4][.pelvis]) < 0.01)
    }

    @Test func stillsCoverEveryMovementWithAnArrow() {
        for animation in drawings {
            let stills = animation.stills()
            #expect(stills.count == animation.phases.filter(\.isMovement).count)
            for still in stills {
                #expect(still.trail.first == still.from[still.focus] && still.trail.last == still.to[still.focus])
                #expect(still.from[still.focus].distance(to: still.to[still.focus]) > 0.01,
                        "\(animation.id) mirrored: \(animation.isMirrored) \(still.phase.kind)")
            }
        }
    }

    /// Reduce Motion on the other side: each arrow follows the same joint of the working leg, mirrored.
    @Test func theOtherSideStillsFollowTheMirroredJoint() {
        for animation in catalog.filter(\.perSide) {
            for (a, b) in zip(animation.stills(), animation.mirrored().stills()) {
                #expect(b.focus == a.focus.mirrored, "\(animation.id) \(a.phase.kind)")
                for (p, q) in zip(a.trail, b.trail) {
                    #expect(abs(p.x + q.x) < 1e-9 && abs(p.y - q.y) < 1e-9, "\(animation.id) \(a.phase.kind)")
                }
            }
        }
    }

    @Test func libraryExercisesFindTheirDrawing() {
        #expect(ExerciseAnimationID(exercise: .squat) == .backSquat)
        #expect(ExerciseAnimationID(exercise: .nordic) == .nordicCurl)
        #expect(ExerciseAnimationID(exercise: .copenhagenShort) == .copenhagenPlank)
        #expect(ExerciseAnimationID(exercise: .gluteBridge) == .gluteBridge)
        #expect(ExerciseAnimationID(exercise: .hipStretches) == .hipFlexorStretch)
        #expect(ExerciseAnimationID(exercise: .copenhagenLong) == nil)
        // The gym session's technique row.
        #expect(ExerciseAnimationID(exercise: .backSquat) == .backSquat)
        #expect(ExerciseAnimationID(exercise: .romanianDeadlift) == .romanianDeadlift)
        #expect(ExerciseAnimationID(exercise: .reverseLunge) == .reverseLunge)
        #expect(ExerciseAnimationID(exercise: .pushUp) == .pushUp)
        let drawn = Set(Exercise.allCases.compactMap(ExerciseAnimationID.init(exercise:)))
        #expect(drawn == Set(ExerciseAnimationID.allCases))
    }

    /// Every exercise of the gym catalogue shows the technique row on the phone.
    @Test func everyGymExerciseHasADrawing() {
        let missing = GymCatalog.all.map(\.exercise).filter { ExerciseAnimationID(exercise: $0) == nil }
        #expect(missing.isEmpty, "no drawing for \(missing.map(\.rawValue))")
        #expect(ExerciseAnimationID(exercise: .copenhagenHold) == .copenhagenPlank)
        #expect(ExerciseAnimationID(exercise: .splitSquatHold) == .splitSquat)
        #expect(ExerciseAnimationID(exercise: .calfRaiseHold) == .standingCalfRaise)
        #expect(ExerciseAnimationID(exercise: .pushUpHold) == .pushUp)
        #expect(ExerciseAnimationID(exercise: .chinUpHold) == .pullUp)
        #expect(ExerciseAnimationID(exercise: .pallofHold) == .pallofPress)
    }

    /// Key positions of a few of the new drawings, not only the generic checks.
    @Test func gymDrawingsReachTheirKeyPositions() {
        let squat = ExerciseAnimationID.gobletSquat.animation.keyframes[ExerciseAnimationID.gobletSquat.animation.keyPose]
        #expect(abs(squat[.rightHip].y - squat[.rightKnee].y) < 0.03, "goblet squat: thighs level")
        let press = ExerciseAnimationID.overheadPress.animation
        #expect(press.keyframes[press.keyPose][.rightWrist].y > press.keyframes[press.keyPose][.head].y + 0.1, "overhead press: bar above the head")
        let pull = ExerciseAnimationID.pullUp.animation
        let top = pull.keyframes[pull.keyPose]
        #expect(top[.head].y - FigureSkeleton.headRadius > top[.rightWrist].y - 0.03, "pull-up: chin over the bar")
        let bench = ExerciseAnimationID.barbellBenchPress.animation
        #expect(bench.keyframes[0][.rightWrist].y > bench.keyframes[bench.keyPose][.rightWrist].y + 0.15, "bench press: bar goes up")
        let broad = ExerciseAnimationID.broadJump.animation
        #expect(broad.keyframes[6][.rightAnkle].x > broad.keyframes[0][.rightAnkle].x + 0.5, "broad jump: lands well ahead")
        let plank = ExerciseAnimationID.frontPlank.animation.keyframes[1]
        #expect(abs(plank[.pelvis].y - (plank[.neck].y + plank[.rightAnkle].y) / 2) < 0.04, "front plank: hips on the line")
    }

    /// The workout page offers the drawing on the lines that have one.
    @Test func workoutLinesCarryTheirDrawing() {
        let anchors = WorkoutAnchors(maxHeartRate: 190, maxHeartRateBasis: .measured, viftKmh: 19)
        func lines(_ id: WorkoutID) -> [WorkoutStepLine] {
            let progress = WorkoutProgress(level: 0, levels: id.workout.levels.count, exposures: 3, lastDone: nil, step: .repeatLevel,
                                           phase: .standard, deloadWeek: false)
            let detail = WorkoutFormat.detail(id.workout, permit: nil, progress: progress, anchors: anchors, language: .en)
            return detail.warmUp + detail.main + detail.coolDown
        }
        let mobility = lines(.mobility)
        #expect(mobility.compactMap(\.animation) == [.hipFlexorStretch, .gluteBridge])
        #expect(mobility.contains { $0.animation == nil })
        #expect(lines(.nordic).contains { $0.animation == .nordicCurl })
        #expect(lines(.fourByFour).allSatisfy { $0.animation == nil })
    }

    @Test func timingReadsInTheLanguage() {
        let squat = ExerciseAnimationID.backSquat.animation
        #expect(L10n.exerciseAnimation(.en).timing(squat, language: .en) == "Down 2 s · Hold 0.4 s · Up 1.2 s")
        #expect(L10n.exerciseAnimation(.cs).timing(squat, language: .cs) == "Dolů 2 s · Výdrž 0,4 s · Nahoru 1,2 s")
        // The Nordic's two catch steps read as one.
        let nordic = L10n.exerciseAnimation(.en).timing(ExerciseAnimationID.nordicCurl.animation, language: .en)
        #expect(nordic == "Down 3.5 s · Catch 0.7 s · Push back 1.8 s")
    }

    // MARK: Technique: the key positions the sources describe

    /// NSCA: thighs parallel to the floor, heels down, knees over the feet; bar over the foot throughout.
    @Test func backSquat() {
        let squat = ExerciseAnimationID.backSquat.animation
        let bottom = squat.keyframes[squat.keyPose]
        #expect(tilt(bottom[.rightHip] - bottom[.rightKnee]) < 3)
        let shinLean = angle(bottom[.rightKnee] - bottom[.rightAnkle], FigurePoint(0, 1))
        let trunkLean = angle(bottom[.neck] - bottom[.pelvis], FigurePoint(0, 1))
        #expect(abs(shinLean - trunkLean) < 6, "shin \(shinLean)°, trunk \(trunkLean)°")
        #expect(bottom[.rightKnee].x <= bottom[.rightToe].x + 0.03)
        for frame in frames(squat) {
            let p = frame.pose
            #expect(abs(p[.rightHeel].y) < 0.002 && abs(p[.rightToe].y) < 0.002)
            let bar = frame.equipment[0].center
            #expect(bar.x > p[.rightHeel].x + 0.02 && bar.x < p[.rightToe].x - 0.04, "bar at \(bar.x) at \(frame.time) s")
            #expect(bar.y > p[.neck].y - 0.03)
        }
    }

    /// NSCA: knees slightly bent (~15°) and held, bar close to the legs, shoulders over or ahead of the
    /// bar, down to just below the knees.
    @Test func romanianDeadlift() {
        let rdl = ExerciseAnimationID.romanianDeadlift.animation
        for frame in frames(rdl) {
            let p = frame.pose
            let kneeBend = angle(p[.rightKnee] - p[.rightAnkle], p[.rightHip] - p[.rightKnee])
            #expect(kneeBend >= 12 && kneeBend <= 24, "knee \(kneeBend)° at \(frame.time) s")
            let bar = frame.equipment[0].center
            if bar.y < p[.rightKnee].y + 0.12 {
                #expect(p[.neck].x >= bar.x, "shoulders behind the bar at \(frame.time) s")
            }
            let leg = bar.y >= p[.rightKnee].y ? (p[.rightKnee], p[.rightHip]) : (p[.rightAnkle], p[.rightKnee])
            let legX = leg.0.x + (leg.1.x - leg.0.x) * (bar.y - leg.0.y) / (leg.1.y - leg.0.y)
            #expect(bar.x - legX > 0 && bar.x - legX < 0.06, "bar \(bar.x - legX) from the legs at \(frame.time) s")
        }
        let bottom = rdl.placedEquipment(for: rdl.keyframes[rdl.keyPose])[0].center
        #expect(abs(bottom.y - rdl.keyframes[rdl.keyPose][.rightKnee].y) < 0.03)
    }

    /// NSCA lunge: lead knee over the lead foot, trailing knee 3–5 cm off the floor, torso upright.
    @Test func reverseLunge() {
        let lunge = ExerciseAnimationID.reverseLunge.animation
        let bottom = lunge.keyframes[lunge.keyPose]
        #expect(bottom[.leftKnee].y > 0.03 && bottom[.leftKnee].y < 0.07)
        #expect(bottom[.rightKnee].x >= bottom[.rightAnkle].x && bottom[.rightKnee].x <= bottom[.rightToe].x)
        #expect(tilt(bottom[.rightHip] - bottom[.rightKnee]) < 8)
        #expect(bottom[.leftHeel].y > bottom[.leftToe].y + 0.05, "back foot on its ball")
        for frame in frames(lunge) {
            #expect(angle(frame.pose[.neck] - frame.pose[.pelvis], FigurePoint(0, 1)) < 5)
        }
    }

    /// ACE: hands under the shoulders, one rigid line from head to heels, chest close to the floor.
    @Test func pushUp() {
        let pushUp = ExerciseAnimationID.pushUp.animation
        let top = pushUp.keyframes[0], bottom = pushUp.keyframes[pushUp.keyPose]
        #expect(abs(top[.rightWrist].x - top[.neck].x) < 0.005)
        #expect(bottom[.neck].y <= 0.12)
        for frame in frames(pushUp) {
            let p = frame.pose
            #expect(angle(p[.rightHip] - p[.rightAnkle], p[.neck] - p[.rightHip]) < 1, "body bends at \(frame.time) s")
            #expect(p[.rightElbow].y > p[.rightWrist].y)
        }
    }

    /// FIFA 11+: straight from head to knees while leaning forward, then the hands catch.
    @Test func nordicCurl() {
        let nordic = ExerciseAnimationID.nordicCurl.animation
        for frame in frames(nordic, in: .lower) {
            let p = frame.pose
            #expect(angle(p[.rightHip] - p[.rightKnee], p[.neck] - p[.rightHip]) < 1)
            #expect(angle(p[.neck] - p[.rightHip], p[.head] - p[.neck]) < 1, "head tilts at \(frame.time) s")
        }
        let deepest = nordic.keyframes[nordic.keyPose]
        #expect(tilt(deepest[.neck] - deepest[.rightKnee]) <= 45)
        let caught = nordic.keyframes[3]
        #expect(abs(caught[.rightWrist].y - 0.03) < 0.001 && caught[.neck].y > 0.15)
    }

    /// Polglass 2019 level 2: hips lifted into one line with the top knee, knees together; lowered towards the floor.
    @Test func copenhagenPlank() {
        let plank = ExerciseAnimationID.copenhagenPlank.animation
        let up = plank.keyframes[plank.keyPose], down = plank.keyframes[0]
        #expect(angle(up[.rightHip] - up[.rightKnee], up[.neck] - up[.pelvis]) < 2)
        #expect(up[.leftKnee].distance(to: up[.rightKnee]) < 0.12)
        #expect(down[.leftHip].y < 0.12 && up[.leftHip].y > down[.leftHip].y + 0.05)
        #expect(abs(up[.leftShoulder].x - up[.leftElbow].x) < 0.005, "upper arm vertical when up")
        let lowering = plank.phases.first { $0.kind == .lower }
        #expect((lowering?.seconds ?? 0) >= 3)
    }

    /// ACE: shoulders, hips and knees in line at the top, feet flat throughout.
    @Test func gluteBridge() {
        let bridge = ExerciseAnimationID.gluteBridge.animation
        let top = bridge.keyframes[bridge.keyPose]
        #expect(angle(top[.pelvis] - top[.neck], top[.rightKnee] - top[.pelvis]) < 1)
        let knee = angle(top[.rightHip] - top[.rightKnee], top[.rightAnkle] - top[.rightKnee])
        #expect(knee > 80 && knee < 100, "knee \(knee)°")
        for frame in frames(bridge) {
            #expect(abs(frame.pose[.rightHeel].y) < 0.002 && abs(frame.pose[.rightToe].y) < 0.002)
            #expect(frame.pose[.neck].distance(to: top[.neck]) < 1e-9)
        }
    }

    /// ACE: back knee under the hip, front knee over the ankle, trunk tall, hips shift forward a little.
    @Test func hipFlexorStretch() {
        let stretch = ExerciseAnimationID.hipFlexorStretch.animation
        let start = stretch.keyframes[0], held = stretch.keyframes[stretch.keyPose]
        #expect(abs(start[.pelvis].x - start[.rightKnee].x) < 0.005)
        #expect(abs(start[.leftKnee].x - start[.leftAnkle].x) < 0.03)
        let shift = held[.pelvis].x - start[.pelvis].x
        #expect(shift > 0.02 && shift < 0.06)
        for frame in frames(stretch) {
            #expect(angle(frame.pose[.neck] - frame.pose[.pelvis], FigurePoint(0, 1)) < 1)
        }
    }
    /// "How to do it" lists each step once: the Nordic catch is drawn in two segments but is one step, and no cue
    /// shows up twice (the push-up's hold has its own).
    @Test func howToListsEachStepOnce() {
        for id in ExerciseAnimationID.allCases {
            let cues = id.animation.steps.map(\.cue)
            #expect(Set(cues).count == cues.count, "\(id) repeats a cue: \(cues)")
        }
        #expect(ExerciseAnimationID.nordicCurl.animation.steps.filter { $0.cue == .nordicCatch }.count == 1)
        #expect(ExerciseAnimationID.pushUp.animation.steps.map(\.cue) == [.pushUpDown, .pushUpBottom, .pushUpUp, .pushUpLine])
    }

}
