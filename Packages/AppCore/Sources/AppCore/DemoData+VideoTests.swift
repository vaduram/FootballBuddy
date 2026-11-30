import Foundation

extension DemoData {
    /// Three jump tests and three sprint tests over six weeks, for the `jumptest` and `sprinttest` screens.
    /// The latest whole run was filmed at 1080p, too small for the 20–30 m technique but with its
    /// first steps measured; a finish-zone run just before it carries the technique hint.
    public static func videoTests(now: Date, calendar: Calendar = Trends.weekCalendar()) -> VideoTestLog {
        let today = calendar.startOfDay(for: now)
        func day(_ daysAgo: Int, hour: Int) -> Date {
            let start = calendar.date(byAdding: .day, value: -daysAgo, to: today) ?? today
            return calendar.date(byAdding: .hour, value: hour, to: start) ?? start
        }
        let fps = 240.0
        func trial(_ cm: Double, seed: UInt64) -> JumpTrial {
            let flight = (8 * cm / 100 / JumpMath.gravity).squareRoot()
            let takeOff = 400
            return JumpTrial(id: DemoRandom.uuid(seed: seed), takeOffFrame: takeOff, landingFrame: takeOff + Int((flight * fps).rounded()),
                             fps: fps, source: seed % 3 == 0 ? .adjusted : .automatic)
        }
        let jumps = [
            JumpTest(id: DemoRandom.uuid(seed: 901), date: day(40, hour: 18),
                     trials: [trial(33.2, seed: 911), trial(34.1, seed: 912), trial(33.8, seed: 913)]),
            JumpTest(id: DemoRandom.uuid(seed: 902), date: day(19, hour: 18),
                     trials: [trial(34.6, seed: 921), trial(35.0, seed: 922), trial(34.2, seed: 923)]),
            JumpTest(id: DemoRandom.uuid(seed: 903), date: day(2, hour: 17),
                     trials: [trial(36.1, seed: 931), trial(37.2, seed: 932), trial(36.6, seed: 933)]),
        ]
        func sprint(daysAgo: Int, seed: UInt64, vmax: Double, tau: Double, watch: Bool,
                    technique: SprintTechnique? = nil) -> SprintTest {
            let start = 6.2
            let gates = SprintTest.markers(setup: .wholeRun, spacing: 5).map { distance in
                SprintGateTime(distance: distance, time: distance == 0 ? start + 0.31 : start + SprintModel.time(at: distance, vmax: vmax, tau: tau))
            }
            return SprintTest(id: DemoRandom.uuid(seed: seed), date: day(daysAgo, hour: 18), setup: .wholeRun, spacing: 5, fps: fps,
                              gates: gates, videoStart: start + (watch ? 0.02 : 0), watchStart: watch ? start : nil,
                              clapTime: watch ? start - 3.4 : nil, watchChecked: watch, watchNote: watch ? .used : nil,
                              bodyMassKg: 76, heightM: 1.80, temperatureC: watch ? 11 : 14, technique: technique)
        }
        let sprints = [
            sprint(daysAgo: 26, seed: 941, vmax: 8.35, tau: 1.08, watch: true),
            finishZoneSprint(date: day(3, hour: 18).addingTimeInterval(-12 * 60), fps: fps),
            sprint(daysAgo: 3, seed: 942, vmax: 8.55, tau: 1.04, watch: true,
                   technique: SprintTechnique(notice: .runnerTooSmall, analysedFPS: fps / 2, measures: [startLean(at: 6.2 + 0.95)])),
        ]
        return VideoTestLog(jumps: jumps, sprints: sprints)
    }

    /// Phone at 25 m, watch start, one medium-confidence hint (the ankle lands in front of the knee) and
    /// the contact times.
    static func finishZoneSprint(date: Date, fps: Double) -> SprintTest {
        let start = 4.1, vmax = 8.6, tau = 1.04
        let gates = SprintTest.markers(setup: .finishZone, spacing: 5).map { distance in
            SprintGateTime(distance: distance, time: start + SprintModel.time(at: distance, vmax: vmax, tau: tau))
        }
        let figure = TechniqueFigure(points: [
            PoseJoint.root.rawValue: ImagePoint(x: 0, y: 0), PoseJoint.leftHip.rawValue: ImagePoint(x: 0, y: 0),
            PoseJoint.rightHip.rawValue: ImagePoint(x: 0, y: 0), PoseJoint.neck.rawValue: ImagePoint(x: 0.07, y: 0.5),
            PoseJoint.leftShoulder.rawValue: ImagePoint(x: 0.07, y: 0.5), PoseJoint.rightShoulder.rawValue: ImagePoint(x: 0.07, y: 0.5),
            PoseJoint.rightKnee.rawValue: ImagePoint(x: 0.27, y: -0.42), PoseJoint.rightAnkle.rawValue: ImagePoint(x: 0.34, y: -0.85),
            PoseJoint.leftKnee.rawValue: ImagePoint(x: -0.06, y: -0.45), PoseJoint.leftAnkle.rawValue: ImagePoint(x: -0.4, y: -0.28),
        ], highlight: [PoseJoint.rightKnee.rawValue, PoseJoint.rightAnkle.rawValue])
        let hint = TechniqueHint(check: .footAhead, confidence: .medium, value: 9, threshold: TechniqueAnalyzer.shinThreshold,
                                 steps: 5, flagged: 4, frameTime: start + SprintModel.time(at: 24.2, vmax: vmax, tau: tau),
                                 distance: 24.2, aheadOfHips: 0.34, figure: figure)
        let toeOff = TechniqueFigure(points: [
            PoseJoint.root.rawValue: ImagePoint(x: 0, y: 0), PoseJoint.leftHip.rawValue: ImagePoint(x: 0, y: 0),
            PoseJoint.rightHip.rawValue: ImagePoint(x: 0, y: 0), PoseJoint.neck.rawValue: ImagePoint(x: 0.08, y: 0.5),
            PoseJoint.leftShoulder.rawValue: ImagePoint(x: 0.08, y: 0.5), PoseJoint.rightShoulder.rawValue: ImagePoint(x: 0.08, y: 0.5),
            PoseJoint.rightKnee.rawValue: ImagePoint(x: -0.24, y: -0.4), PoseJoint.rightAnkle.rawValue: ImagePoint(x: -0.5, y: -0.76),
            PoseJoint.leftKnee.rawValue: ImagePoint(x: 0.3, y: -0.3), PoseJoint.leftAnkle.rawValue: ImagePoint(x: 0.02, y: -0.55),
        ], highlight: [PoseJoint.rightKnee.rawValue, PoseJoint.rightAnkle.rawValue])
        let contactAt = start + SprintModel.time(at: 26.1, vmax: vmax, tau: tau)
        let contact = TechniqueMeasure(kind: .contact, confidence: .high, value: 0.118, flight: 0.112, count: 5, frameTime: contactAt,
                                       distance: 26.1, figures: [figure, toeOff])
        let technique = SprintTechnique(hints: [hint], analysedFPS: fps, stepsFound: 5, steps: 5, speed: 8.4, stepRate: 4.4,
                                        stepLength: 1.91, trunkLean: 7, shinAngle: 9, measures: [contact])
        return SprintTest(id: DemoRandom.uuid(seed: 943), date: date, setup: .finishZone, spacing: 5, fps: fps, gates: gates,
                          videoStart: nil, watchStart: start, clapTime: start - 3.1, watchChecked: true, watchNote: .used,
                          bodyMassKg: 76, heightM: 1.80, temperatureC: 11, technique: technique)
    }

    /// The first steps of a whole run: trunk 38° forward, measured small in the picture (medium confidence).
    static func startLean(at time: Double) -> TechniqueMeasure {
        let figure = TechniqueFigure(points: [
            PoseJoint.root.rawValue: ImagePoint(x: 0, y: 0), PoseJoint.leftHip.rawValue: ImagePoint(x: 0, y: 0),
            PoseJoint.rightHip.rawValue: ImagePoint(x: 0, y: 0), PoseJoint.neck.rawValue: ImagePoint(x: 0.31, y: 0.39),
            PoseJoint.leftShoulder.rawValue: ImagePoint(x: 0.31, y: 0.39), PoseJoint.rightShoulder.rawValue: ImagePoint(x: 0.31, y: 0.39),
            PoseJoint.rightKnee.rawValue: ImagePoint(x: 0.24, y: -0.38), PoseJoint.rightAnkle.rawValue: ImagePoint(x: 0.02, y: -0.78),
            PoseJoint.leftKnee.rawValue: ImagePoint(x: -0.22, y: -0.4), PoseJoint.leftAnkle.rawValue: ImagePoint(x: -0.52, y: -0.72),
        ], highlight: [PoseJoint.root.rawValue, PoseJoint.neck.rawValue])
        return TechniqueMeasure(kind: .startLean, confidence: .medium, value: 38, count: 92, frameTime: time, distance: 2.9,
                                figures: [figure])
    }
}
