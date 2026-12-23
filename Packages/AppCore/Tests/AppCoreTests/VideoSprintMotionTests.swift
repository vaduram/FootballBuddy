@testable import AppCore
import Foundation
import Testing

/// Synthetic frame differences: a moving body changes the columns within 0.35 m of where it is.
private struct Scene {
    var lane: LaneMapping
    var band: LaneBand
    /// Metres at a time, `nil` when not there or standing still.
    var movers: [(Double) -> Double?]

    init(movers: [(Double) -> Double?]) throws {
        lane = try #require(LaneMapping(points: [(ImagePoint(x: 300, y: 700), 0), (ImagePoint(x: 1650, y: 700), 30)]))
        band = try #require(LaneBand(lane: lane, from: 0, to: 30, width: 1920))
        self.movers = movers
    }

    func samples(seconds: Double) -> [LaneMotion.Sample] {
        (1..<Int(seconds * 15)).map { i in
            let time = Double(i) / 15
            var columns = [Int](repeating: 0, count: band.columns)
            // Sensor noise: a changed sample here and there.
            for c in stride(from: (i * 37) % 50, to: columns.count, by: 97) { columns[c] = 1 }
            for mover in movers {
                guard let metres = mover(time) else { continue }
                let centre = band.column(meters: metres), half = 0.35 * band.columnsPerMeter
                for c in stride(from: 0, to: columns.count, by: 2) where abs(Double(c) - centre) <= half { columns[c] += 12 }
            }
            return LaneMotion.Sample(time: time, columns: columns)
        }
    }

    func find(seconds: Double = 12) -> LaneMotion.Run? {
        LaneMotion.find(samples(seconds: seconds), band: band, from: 0, to: 30)
    }
}

/// Stands still at 0 m until `leaves`, then accelerates to 7 m/s (τ = 1 s) and runs out of the picture.
private func sprinter(leaves: Double) -> (Double) -> Double? {
    { t in
        guard t > leaves else { return nil }
        let metres = SprintModel.distance(at: t - leaves, vmax: 7, tau: 1)
        return metres <= 32 ? metres : nil
    }
}

private func crossingTime(_ metres: Double, leaves: Double) -> Double {
    leaves + SprintModel.time(at: metres, vmax: 7, tau: 1)
}

private func expectRun(_ run: LaneMotion.Run?, leaves: Double) throws {
    let run = try #require(run)
    #expect(run.window.lowerBound > leaves - 0.3 && run.window.lowerBound < leaves + 1)
    #expect(abs(run.window.upperBound - crossingTime(30, leaves: leaves)) < 0.25)
    for metres in [10.0, 20, 25] {
        let time = try #require(run.crossings(markers: [metres])[0])
        #expect(abs(time - crossingTime(metres, leaves: leaves)) < 0.1, "\(metres) m")
        #expect(abs(run.position(at: crossingTime(metres, leaves: leaves)) - metres) < 1)
    }
}

struct VideoSprintMotionTests {
    @Test func findsTheRunner() throws {
        try expectRun(Scene(movers: [sprinter(leaves: 3)]).find(), leaves: 3)
    }

    @Test func somebodyMovingNearTheStartIsNotTheRunner() throws {
        let friend: (Double) -> Double? = { 0.8 + 0.3 * sin($0 * 5) }
        try expectRun(Scene(movers: [friend, sprinter(leaves: 4)]).find(), leaves: 4)
    }

    @Test func theRunnerWalkingIntoTheStartFirst() throws {
        let walkIn: (Double) -> Double? = { t in t < 2 ? -3 + 1.5 * t : nil }
        try expectRun(Scene(movers: [walkIn, sprinter(leaves: 5)]).find(), leaves: 5)
    }

    @Test func nobody() throws {
        #expect(try Scene(movers: []).find() == nil)
        let friend: (Double) -> Double? = { 0.8 + 0.3 * sin($0 * 5) }
        #expect(try Scene(movers: [friend]).find() == nil)
    }

    @Test func joggingBackTheOtherWayIsNotARun() throws {
        let jogger: (Double) -> Double? = { t in
            let metres = 32 - 3 * t
            return metres >= -1 ? metres : nil
        }
        #expect(try Scene(movers: [jogger]).find(seconds: 12) == nil)
        let later = sprinter(leaves: 12)
        try expectRun(Scene(movers: [jogger, later]).find(seconds: 20), leaves: 12)
    }

    @Test func stoppingHalfWayIsNotARun() throws {
        let half: (Double) -> Double? = { t in sprinter(leaves: 2)(t).flatMap { $0 < 14 ? $0 : nil } }
        #expect(try Scene(movers: [half]).find() == nil)
    }

    @Test func runningRightToLeft() throws {
        var scene = try Scene(movers: [sprinter(leaves: 3)])
        scene.lane = try #require(LaneMapping(points: [(ImagePoint(x: 1650, y: 700), 0), (ImagePoint(x: 300, y: 700), 30)]))
        scene.band = try #require(LaneBand(lane: scene.lane, from: 0, to: 30, width: 1920))
        try expectRun(scene.find(), leaves: 3)
    }

    /// The body track starts far down the lane and is followed back, past somebody at the start.
    @Test func theBodyTrackStaysOnTheRunner() throws {
        let run = try #require(Scene(movers: [sprinter(leaves: 3)]).find())
        let lane = try Scene(movers: []).lane
        let times = (0..<240).map { Double($0) / 30 }
        func torso(_ metres: Double) -> ImagePoint {
            let foot = lane.point(meters: metres)
            return ImagePoint(x: foot.x, y: foot.y - 0.9 * lane.pixelsPerMeter)
        }
        let frames: [[ImagePoint]] = times.map { t in
            var people = [torso(0.7)]
            // The runner walks in and stands at 0 m from 1 s on.
            if t >= 1 { people.append(torso(sprinter(leaves: 3)(t) ?? (t > 3 ? 40 : 0))) }
            return people
        }
        let track = PersonTracker.track(frames, times: times, run: run, lane: lane, fps: 30)
        for i in 30..<times.count where times[i] < crossingTime(29, leaves: 3) {
            #expect(track[i] == frames[i].last, "frame \(i)")
        }
        #expect(track[..<30].allSatisfy { $0 == nil })
    }

    // MARK: Band

    @Test func bandCoversTheLaneAtTheTriedScale() throws {
        let band = try Scene(movers: []).band
        #expect(abs(band.columnsPerMeter - 22.8) < 0.01)
        #expect(band.columns > 700 && band.columns < 800)
        #expect(band.rows == Int(2.6 * 22.8))
        #expect(abs(band.meters(column: band.column(meters: 12)) - 12) < 1e-9)
    }

    /// The same upright picture gives the same band however the frame is stored.
    @Test func bandSamplingTurnsTheFrameUpright() throws {
        let lane = try #require(LaneMapping(points: [(ImagePoint(x: 20, y: 60), 0), (ImagePoint(x: 80, y: 60), 3)]))
        let band = try #require(LaneBand(lane: lane, from: 0, to: 3, width: 100))
        let width = 100, height = 80
        let upright = (0..<(width * height)).map { UInt8(($0 % width) * 2 + ($0 / width) / 2) }
        func stored(_ rotation: FrameRotation) -> [UInt8] {
            let swapped = rotation == .clockwise || rotation == .counterClockwise
            let rawWidth = swapped ? height : width, rawHeight = swapped ? width : height
            var raw = [UInt8](repeating: 0, count: width * height)
            for y in 0..<height {
                for x in 0..<width {
                    let position: (x: Int, y: Int) = switch rotation {
                    case .none: (x, y)
                    case .clockwise: (y, rawHeight - 1 - x)
                    case .half: (rawWidth - 1 - x, rawHeight - 1 - y)
                    case .counterClockwise: (rawWidth - 1 - y, x)
                    }
                    raw[position.y * rawWidth + position.x] = upright[y * width + x]
                }
            }
            return raw
        }
        func sample(_ rotation: FrameRotation) -> [UInt8] {
            let swapped = rotation == .clockwise || rotation == .counterClockwise
            let rawWidth = swapped ? height : width
            return stored(rotation).withUnsafeBufferPointer {
                band.sample(luma: $0.baseAddress!, width: rawWidth, height: swapped ? width : height, bytesPerRow: rawWidth,
                            rotation: rotation)
            }
        }
        let expected = sample(.none)
        #expect(expected.contains { $0 > 0 })
        for rotation in [FrameRotation.clockwise, .half, .counterClockwise] {
            #expect(sample(rotation) == expected, "\(rotation)")
        }
    }

    @Test func changedColumnsCountsEverySecondSample() {
        let before = [UInt8](repeating: 100, count: 12)
        var after = before
        after[0] = 130
        after[2] = 110
        after[8] = 60
        after[1] = 200
        #expect(LaneBand.changedColumns(after, before, columns: 4) == [2, 0, 0, 0])
    }

    // MARK: Markers and mapping

    @Test func markersStartAtTwentyAndEightyPercent() throws {
        var markers = SprintMarkers(width: 1920, height: 1080, setup: .wholeRun)
        #expect(markers.handles == [.first, .last])
        #expect(markers.first == ImagePoint(x: 384, y: 756))
        #expect(markers.last == ImagePoint(x: 1536, y: 756))
        #expect(markers.distance(.first) == 0 && markers.distance(.middle) == 15 && markers.distance(.last) == 30)
        markers.setMiddle(true)
        #expect(markers.handles == [.first, .middle, .last])
        #expect(markers.middle?.x == 960)
        markers.nudge(.middle, dx: -1, dy: 1)
        #expect(markers.middle == ImagePoint(x: 959, y: 757))
        markers.move(.first, to: ImagePoint(x: -5, y: 2000))
        #expect(markers.first == ImagePoint(x: 0, y: 1080))
        #expect(markers.lane != nil)
        markers.move(.first, to: ImagePoint(x: 1800, y: 700))
        #expect(markers.lane == nil)
        let zone = SprintMarkers(width: 1920, height: 1080, setup: .finishZone)
        #expect(zone.distance(.first) == 20 && zone.distance(.middle) == 25)
    }

    @Test func twoPointsAreLinear() throws {
        let lane = try #require(LaneMapping(points: [(ImagePoint(x: 100, y: 500), 0), (ImagePoint(x: 700, y: 500), 30)]))
        #expect(abs(lane.meters(ImagePoint(x: 400, y: 450)) - 15) < 1e-9)
        #expect(abs(lane.point(meters: 5).x - 200) < 1e-9)
    }

    /// A camera turned towards the lane: x = 960 + 900·(d − 12)/(20 + 0.3·d).
    @Test func threePointsAreExactUnderPerspective() throws {
        func x(_ metres: Double) -> Double { 960 + 900 * (metres - 12) / (20 + 0.3 * metres) }
        let points = [0.0, 15, 30].map { (point: ImagePoint(x: x($0), y: 700), distance: $0) }
        let lane = try #require(LaneMapping(points: points))
        for metres in stride(from: -2.0, through: 32, by: 1.7) {
            #expect(abs(lane.meters(ImagePoint(x: x(metres), y: 700)) - metres) < 1e-9)
            #expect(abs(lane.point(meters: metres).x - x(metres)) < 1e-6)
        }
        // Linear between the outer two would be metres off here.
        let linear = try #require(LaneMapping(points: [points[0], points[2]]))
        #expect(abs(linear.meters(ImagePoint(x: x(10), y: 700)) - 10) > 1)
    }

    @Test func pointsOutOfOrderGiveNothing() {
        let a = ImagePoint(x: 100, y: 500), b = ImagePoint(x: 400, y: 500), c = ImagePoint(x: 700, y: 500)
        #expect(LaneMapping(points: [(a, 0), (c, 15), (b, 30)]) == nil)
        #expect(LaneMapping(points: [(a, 0), (a, 30)]) == nil)
        #expect(LaneMapping(points: [(a, 0)]) == nil)
        // In order, but so lopsided that the horizon would fall between the markers.
        #expect(LaneMapping(points: [(a, 0), (ImagePoint(x: 699, y: 500), 15), (c, 30)]) == nil)
    }

    // MARK: Crossing times

    private func test() -> SprintTest {
        SprintTest(date: Date(timeIntervalSince1970: 0), setup: .wholeRun, spacing: 10, fps: 30, gates: [], videoStart: nil)
    }

    @Test func gatesPreferTheBodyAndFillFromTheShape() {
        let distances = [0.0, 10, 20, 30]
        var run = test()
        run.setGates(distances: distances, body: [1, 2.5, 3.9, 5.3], motion: [1.1, 2.6, 4, 5.4])
        #expect(run.approximateTiming == false)
        #expect(run.gates.map(\.time) == [1, 2.5, 3.9, 5.3])
        run.setGates(distances: distances, body: [1, 2.5, nil, 5.3], motion: [1.1, 2.6, 4, 5.4])
        #expect(run.approximateTiming == true)
        #expect(run.gates.map(\.time) == [1, 2.5, 4, 5.3])
        run.setGates(distances: distances, body: [nil, 2.5, nil, nil], motion: [1.1, 2.6, 4, 5.4])
        #expect(run.approximateTiming == true)
        #expect(run.gates.map(\.time) == [1.1, 2.6, 4, 5.4])
        // A body time that makes no plausible run is not mixed in.
        run.setGates(distances: distances, body: [1, 5.2, nil, 5.3], motion: [1.1, 2.6, 4, 5.4])
        #expect(run.gates.map(\.time) == [1.1, 2.6, 4, 5.4])
        #expect(run.result != nil)
    }
}
