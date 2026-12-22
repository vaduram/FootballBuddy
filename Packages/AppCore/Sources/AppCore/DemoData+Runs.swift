import Foundation

extension DemoData {
    /// One stretch of a demo run: how long, how fast, and whether it is a rep of the main part.
    struct RunLeg {
        var seconds: Int
        var kmh: Double
        var part: GuidedPart = .main
        var work = true
        var targetPaceKmh: ClosedRange<Double>?
        var targetHeartRate: ClosedRange<Int>?
    }

    /// Three guided runs for the demo screens and one run from Apple's Workout app: a 4 × 4 min VO2max session, an easy run and a 15/15 set. The track is a loop
    /// through a park; the heart rate follows the speed with a lag, so the reps look like real ones (the last 4 × 4 rep is
    /// a little slower and misses its band).
    public static func guidedRuns(now: Date, calendar: Calendar = .current) -> GuidedRunLog {
        func day(_ offset: Int, hour: Int) -> Date {
            let start = calendar.startOfDay(for: now)
            return calendar.date(byAdding: .day, value: -offset, to: start)?.addingTimeInterval(Double(hour) * 3600) ?? now
        }
        func demoID(_ n: Int) -> UUID { UUID(uuidString: "6B2E0000-0000-4000-8000-00000000000\(n)") ?? UUID() }
        let zones = ZoneScale.heartRate(maxHeartRate: 190)

        var fourByFour: [RunLeg] = [RunLeg(seconds: 480, kmh: 9, part: .warmUp, work: true)]
        let hard: [Double] = [15, 15, 14.5, 12.5]
        for (n, speed) in hard.enumerated() {
            fourByFour.append(RunLeg(seconds: 240, kmh: speed, targetHeartRate: 171...181))
            if n < hard.count - 1 { fourByFour.append(RunLeg(seconds: 180, kmh: 7, work: false)) }
        }
        fourByFour.append(RunLeg(seconds: 300, kmh: 8, part: .coolDown))

        var fifteen: [RunLeg] = [RunLeg(seconds: 420, kmh: 9, part: .warmUp)]
        for n in 0..<10 {
            fifteen.append(RunLeg(seconds: 15, kmh: 18.3, targetPaceKmh: 17...19))
            if n < 9 { fifteen.append(RunLeg(seconds: 15, kmh: 0, work: false)) }
        }
        fifteen.append(RunLeg(seconds: 300, kmh: 8, part: .coolDown))

        let easy = [RunLeg(seconds: 2760, kmh: 10.4, targetHeartRate: 0...133)]

        let recordings = [
            recording(demoID(1), .fourByFour, start: day(2, hour: 17), legs: fourByFour, effort: 8),
            recording(demoID(2), .easyRun, start: day(6, hour: 7), legs: easy, effort: 3),
            recording(demoID(3), .fifteenFifteen, start: day(11, hour: 18), legs: fifteen, effort: 7),
        ]
        var runs = recordings.map { GuidedRunBuilder.build($0, heartZones: zones) }

        let outside = [RunLeg(seconds: 300, kmh: 5), RunLeg(seconds: 1500, kmh: 11.2), RunLeg(seconds: 60, kmh: 16.5),
                       RunLeg(seconds: 240, kmh: 11.5), RunLeg(seconds: 90, kmh: 21), RunLeg(seconds: 240, kmh: 9.5)]
        let health = recording(demoID(4), .easyRun, start: day(4, hour: 18), legs: outside, effort: 0)
        runs.append(GuidedRunBuilder.build(
            HealthRunInput(id: health.id, start: health.start, seconds: health.seconds, meters: nil, sourceName: "Workout",
                           locations: health.locations, heartRates: health.heartRates),
            heartZones: zones))
        runs.sort { $0.start < $1.start }
        return GuidedRunLog(runs: runs)
    }

    static func recording(_ id: UUID, _ workout: WorkoutID, start: Date, legs: [RunLeg], effort: Int) -> GuidedRunRecording {
        let center = GeoCoordinate(latitude: 49.2020, longitude: 16.5960)
        let radius = 380.0
        let metersPerDegree = 111_195.0
        var locations: [LocationSample] = []
        var heartRates: [HeartRateSample] = []
        var marks: [GuidedBlockMark] = []
        var time = 0.0, distance = 0.0, heart = 78.0
        for leg in legs {
            let legStart = time
            for _ in 0..<leg.seconds {
                time += 1
                distance += leg.kmh / 3.6
                let angle = distance / radius
                let wobble = 1 + 0.01 * sin(time / 7)
                locations.append(LocationSample(
                    time: time,
                    coordinate: GeoCoordinate(latitude: center.latitude + radius * sin(angle) / metersPerDegree,
                                              longitude: center.longitude + radius * cos(angle) * wobble
                                                  / (metersPerDegree * cos(center.latitude * .pi / 180))),
                    horizontalAccuracy: 5))
                let target = 100 + 5.4 * leg.kmh
                heart += (target - heart) * (1 - exp(-1 / 25.0))
                if Int(time) % 5 == 0 { heartRates.append(HeartRateSample(time: time, bpm: (heart + 1.5 * sin(time / 3)).rounded())) }
            }
            marks.append(GuidedBlockMark(work: leg.work, part: leg.part, start: legStart, end: time, plannedSeconds: leg.seconds,
                                         targetPaceKmh: leg.targetPaceKmh, targetHeartRate: leg.targetHeartRate))
        }
        return GuidedRunRecording(id: id, planID: UUID(uuidString: "6B2E1111-0000-4000-8000-00000000000\(id.uuidString.suffix(1))") ?? UUID(),
                                  workout: workout, start: start, seconds: time, effort: effort, locations: locations,
                                  heartRates: heartRates, blocks: marks)
    }
}

extension DemoData {
    /// One session of two runs: 4 × 4 min, a walk, three flying sprints (the demo screen `rundetailcombined`).
    public static func combinedRun(now: Date, calendar: Calendar = .current) -> GuidedRunRecord {
        let start = (calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: now)) ?? now).addingTimeInterval(17 * 3600)
        var legs: [RunLeg] = [RunLeg(seconds: 480, kmh: 9, part: .warmUp)]
        for n in 0..<4 {
            legs.append(RunLeg(seconds: 240, kmh: 14.5, targetHeartRate: 171...181))
            if n < 3 { legs.append(RunLeg(seconds: 180, kmh: 7, work: false)) }
        }
        legs.append(RunLeg(seconds: 180, kmh: 5, work: false))
        let sprints = legs.count
        for _ in 0..<3 {
            legs.append(RunLeg(seconds: 6, kmh: 24))
            legs.append(RunLeg(seconds: 150, kmh: 4, work: false))
        }
        legs.append(RunLeg(seconds: 420, kmh: 8, part: .coolDown))
        var recording = recording(UUID(uuidString: "6B2E0000-0000-4000-8000-000000000005") ?? UUID(), .fourByFour, start: start,
                                  legs: legs, effort: 8)
        recording.workouts = [.fourByFour, .maxSpeed]
        for i in recording.blocks.indices where recording.blocks[i].part == .main {
            recording.blocks[i].segment = i < sprints ? 0 : 1
        }
        return GuidedRunBuilder.build(recording, heartZones: ZoneScale.heartRate(maxHeartRate: 190))
    }
}
