import Foundation

// MARK: Markers

/// The markers on a frame of the clip, in pixels of the upright video: the first and the last one,
/// and optionally the one in the middle for a phone that does not stand square to the lane.
public struct SprintMarkers: Sendable, Equatable {
    public enum Handle: Int, Sendable, CaseIterable {
        case first, middle, last
    }

    public let width: Double
    public let height: Double
    public let setup: SprintSetup
    public private(set) var first: ImagePoint
    public private(set) var middle: ImagePoint?
    public private(set) var last: ImagePoint

    /// Placed at 20 % and 80 % of the width in the lower half, to be dragged onto the real ones.
    public init(width: Double, height: Double, setup: SprintSetup) {
        self.width = width
        self.height = height
        self.setup = setup
        first = ImagePoint(x: width * 0.2, y: height * 0.7)
        last = ImagePoint(x: width * 0.8, y: height * 0.7)
    }

    public var handles: [Handle] { middle == nil ? [.first, .last] : Handle.allCases }

    public func distance(_ handle: Handle) -> Double {
        switch handle {
        case .first: setup == .wholeRun ? 0 : SprintTest.lengthMeters - 10
        case .middle: setup == .wholeRun ? SprintTest.lengthMeters / 2 : SprintTest.lengthMeters - 5
        case .last: SprintTest.lengthMeters
        }
    }

    public subscript(handle: Handle) -> ImagePoint? {
        switch handle {
        case .first: first
        case .middle: middle
        case .last: last
        }
    }

    public mutating func setMiddle(_ on: Bool) {
        if !on {
            middle = nil
        } else if middle == nil {
            middle = ImagePoint(x: (first.x + last.x) / 2, y: (first.y + last.y) / 2)
        }
    }

    /// Kept inside the picture. The middle marker moves only while it is on.
    public mutating func move(_ handle: Handle, to point: ImagePoint) {
        let inside = ImagePoint(x: min(max(0, point.x), width), y: min(max(0, point.y), height))
        switch handle {
        case .first: first = inside
        case .middle: if middle != nil { middle = inside }
        case .last: last = inside
        }
    }

    public mutating func nudge(_ handle: Handle, dx: Double, dy: Double) {
        guard let point = self[handle] else { return }
        move(handle, to: ImagePoint(x: point.x + dx, y: point.y + dy))
    }

    /// `nil` when the markers are out of order.
    public var lane: LaneMapping? {
        LaneMapping(points: handles.compactMap { handle in self[handle].map { (point: $0, distance: distance(handle)) } })
    }
}

// MARK: The lane band

/// How a decoded frame is turned to stand upright.
public enum FrameRotation: Sendable {
    case none, clockwise, half, counterClockwise
}

/// The strip of the picture the runner passes through: from 2.3 m above to 0.3 m below the marker
/// line, from 2 m before the first marker to 2 m past the last, reduced to about 23 samples per metre
/// (the scale the motion search was tried at; a whole 30 m run is then about 780 columns).
public struct LaneBand: Sendable, Equatable {
    public static let above = 2.3
    public static let below = 0.3
    public static let margin = 2.0
    public static let samplesPerMeter = 22.8
    /// A grey level must change by more than this to count as movement.
    static let changeThreshold = 14

    public let lane: LaneMapping
    /// Upright video pixels per sample.
    public let step: Double
    /// Upright video x of the first column.
    public let left: Double
    public let columns: Int
    public let rows: Int

    public init?(lane: LaneMapping, from start: Double, to end: Double, width: Double) {
        let ppm = lane.pixelsPerMeter
        guard ppm > 1, abs(lane.axis.x) > 0.5 else { return nil }
        let a = lane.point(meters: start - Self.margin).x, b = lane.point(meters: end + Self.margin).x
        let low = max(0, min(a, b)), high = min(width, max(a, b))
        step = max(1, ppm / Self.samplesPerMeter)
        left = low
        columns = Int((high - low) / step)
        rows = Int((Self.above + Self.below) * ppm / step)
        self.lane = lane
        guard columns > 1, rows > 1 else { return nil }
    }

    /// Columns per metre.
    public var columnsPerMeter: Double { lane.pixelsPerMeter / step }

    func x(column: Double) -> Double { left + (column + 0.5) * step }

    /// The marker line's height at `x`.
    func lineY(_ x: Double) -> Double { lane.origin.y + (x - lane.origin.x) * lane.axis.y / lane.axis.x }

    public func meters(column: Double) -> Double {
        let x = x(column: column)
        return lane.meters(ImagePoint(x: x, y: lineY(x)))
    }

    public func column(meters: Double) -> Double { (lane.point(meters: meters).x - left) / step - 0.5 }

    /// The band, row by row, from a frame's luma plane as decoded (not yet turned). `rotation` turns
    /// it upright. Each sample is the mean of 2 × 2 pixels; outside the frame it is 0.
    public func sample(luma: UnsafePointer<UInt8>, width: Int, height: Int, bytesPerRow: Int, rotation: FrameRotation) -> [UInt8] {
        var out = [UInt8](repeating: 0, count: columns * rows)
        let swapped = rotation == .clockwise || rotation == .counterClockwise
        let uprightWidth = swapped ? height : width, uprightHeight = swapped ? width : height
        let top = Self.above * lane.pixelsPerMeter
        let half = max(1, Int(step / 2))
        out.withUnsafeMutableBufferPointer { out in
            for c in 0..<columns {
                let x = left + Double(c) * step
                let y0 = lineY(x) - top
                let ux = Int(x)
                guard ux >= 0, ux < uprightWidth else { continue }
                for r in 0..<rows {
                    let uy = Int((y0 + Double(r) * step).rounded(.down))
                    guard uy >= 0, uy < uprightHeight else { continue }
                    var sum = 0
                    for (dx, dy) in [(0, 0), (half, 0), (0, half), (half, half)] {
                        let px = min(uprightWidth - 1, ux + dx), py = min(uprightHeight - 1, uy + dy)
                        let rawX: Int, rawY: Int
                        switch rotation {
                        case .none: (rawX, rawY) = (px, py)
                        case .clockwise: (rawX, rawY) = (py, height - 1 - px)
                        case .half: (rawX, rawY) = (width - 1 - px, height - 1 - py)
                        case .counterClockwise: (rawX, rawY) = (width - 1 - py, px)
                        }
                        sum += Int(luma[rawY * bytesPerRow + rawX])
                    }
                    out[r * columns + c] = UInt8(sum / 4)
                }
            }
        }
        return out
    }

    /// How many samples of each column changed, looking at every second row and column.
    public static func changedColumns(_ current: [UInt8], _ previous: [UInt8], columns: Int) -> [Int] {
        var counts = [Int](repeating: 0, count: max(0, columns))
        guard columns > 0, current.count == previous.count else { return counts }
        for row in stride(from: 0, to: current.count / columns, by: 2) {
            let offset = row * columns
            for c in stride(from: 0, to: columns, by: 2) where abs(Int(current[offset + c]) - Int(previous[offset + c])) > changeThreshold {
                counts[c] += 1
            }
        }
        return counts
    }
}

// MARK: Who ran the lane

/// Finds the one who runs the whole lane from frame differences alone (the phone stands still), so
/// that somebody standing or moving near the start is not taken for the runner. Dynamic programming
/// over (time, metres): the path of most movement from the start to past the last marker.
public enum LaneMotion {
    public struct Sample: Sendable, Equatable {
        /// Video seconds halfway between the two frames compared.
        public var time: Double
        /// Changed samples per band column (`LaneBand.changedColumns`).
        public var columns: [Int]

        public init(time: Double, columns: [Int]) {
            self.time = time
            self.columns = columns
        }
    }

    public struct Position: Sendable, Equatable {
        public var time: Double
        public var meters: Double

        public init(time: Double, meters: Double) {
            self.time = time
            self.meters = meters
        }
    }

    public struct Run: Sendable, Equatable {
        /// The best path, one position per sample.
        public var path: [Position]
        /// The centre of the moving shape along the path.
        public var blob: [Position]
        /// From leaving the start area to reaching the last marker.
        public var window: ClosedRange<Double>

        /// Where the path is at `time`; before it the path's start, after it its end.
        public func position(at time: Double) -> Double {
            LaneMotion.interpolate(path, at: time) ?? (time < (path.first?.time ?? 0) ? path.first?.meters : path.last?.meters) ?? 0
        }

        /// The moving shape at `time`; `nil` when it was not seen then.
        public func blobPosition(at time: Double) -> Double? {
            LaneMotion.interpolate(blob, at: time, maxGap: 0.3)
        }

        /// When the moving shape first passed each marker.
        public func crossings(markers: [Double]) -> [Double?] {
            markers.map { marker in
                for (a, b) in zip(blob, blob.dropFirst()) where a.meters < marker && marker <= b.meters {
                    return a.time + (marker - a.meters) / (b.meters - a.meters) * (b.time - a.time)
                }
                return nil
            }
        }
    }

    static let gridStep = 0.1
    /// The path may begin from 1 m before the first marker to 0.5 m past it.
    static let before = 1.0
    static let startReach = 0.5
    /// Metres either side of a position whose columns count for it [tuned on one real clip].
    static let halfWindow = 0.44
    static let blobHalfWindow = 1.23
    /// A sample with less movement than this (log of the changed samples) costs score.
    static let movementCost = 2.0
    static let speeds = 2.0...12.0
    /// Of the path, at least this share must show movement, and no still stretch may be longer [Inferred].
    static let minimumMoving = 0.75
    static let longestStill = 3.0

    /// `nil` when nobody ran the whole lane from `start` to `end` metres.
    public static func find(_ samples: [Sample], band: LaneBand, from start: Double, to end: Double) -> Run? {
        let count = Int(((end - start + before + 1) / gridStep).rounded()) + 1
        guard samples.count > 2, end > start else { return nil }
        let gaps = zip(samples, samples.dropFirst()).map { $1.time - $0.time }.sorted()
        let dt = gaps[gaps.count / 2]
        guard dt > 0 else { return nil }
        let slowest = max(1, Int((speeds.lowerBound * dt / gridStep).rounded()))
        let fastest = max(slowest, Int((speeds.upperBound * dt / gridStep).rounded(.up)))
        func meters(_ k: Int) -> Double { start - before + Double(k) * gridStep }
        let startCells = Int(((before + startReach) / gridStep).rounded())
        let endCell = Int(((end - start + before) / gridStep).rounded())
        let centres = (0..<count).map { band.column(meters: meters($0)) }
        let reach = halfWindow * band.columnsPerMeter

        var movement: [[Double]] = []
        movement.reserveCapacity(samples.count)
        for sample in samples {
            var sums = [0]
            sums.reserveCapacity(sample.columns.count + 1)
            for value in sample.columns { sums.append(sums[sums.count - 1] + value) }
            let width = sample.columns.count
            movement.append(centres.map { x in
                let a = max(0, Int(x - reach)), b = min(width, Int(x + reach + 1))
                return b > a ? log1p(Double(sums[b] - sums[a])) : 0
            })
        }

        var score = [[Double]](repeating: [Double](repeating: 0, count: count), count: samples.count)
        var back = [[Int]](repeating: [Int](repeating: -1, count: count), count: samples.count)
        var best: (score: Double, sample: Int, cell: Int)?
        for t in samples.indices {
            for k in 0..<count {
                var value = k <= startCells ? 0 : -1e9
                var from = -1
                if t > 0 {
                    for s in slowest...fastest where k - s >= 0 && score[t - 1][k - s] > value {
                        value = score[t - 1][k - s]
                        from = k - s
                    }
                }
                score[t][k] = value + movement[t][k] - movementCost
                back[t][k] = from
                if k >= endCell, score[t][k] > (best?.score ?? 0) { best = (score[t][k], t, k) }
            }
        }
        guard let best else { return nil }

        var cells: [(sample: Int, cell: Int)] = []
        var t = best.sample, k = best.cell
        while t >= 0, k >= 0 {
            cells.append((t, k))
            k = back[t][k]
            t -= 1
        }
        cells.reverse()

        var moving = 0
        var stillFrom: Double?
        for cell in cells {
            if movement[cell.sample][cell.cell] >= movementCost {
                moving += 1
                stillFrom = nil
            } else {
                let here = meters(cell.cell)
                if here - (stillFrom ?? here) > longestStill { return nil }
                stillFrom = stillFrom ?? here
            }
        }
        guard Double(moving) >= minimumMoving * Double(cells.count) else { return nil }

        let path = cells.map { Position(time: samples[$0.sample].time, meters: meters($0.cell)) }
        guard let arrival = path.firstIndex(where: { $0.meters >= end - 1e-9 }),
              let departure = path[..<arrival].lastIndex(where: { $0.meters <= start + 1 }) else { return nil }
        let duration = path[arrival].time - path[departure].time
        guard duration > 0, (path[arrival].meters - path[departure].meters) / duration >= speeds.lowerBound else { return nil }

        let blobReach = blobHalfWindow * band.columnsPerMeter
        let blob = cells.compactMap { cell -> Position? in
            let columns = samples[cell.sample].columns
            let x = centres[cell.cell]
            let a = max(0, Int(x - blobReach)), b = min(columns.count, Int(x + blobReach + 1))
            guard b > a else { return nil }
            var sum = 0, weighted = 0
            for c in a..<b {
                sum += columns[c]
                weighted += c * columns[c]
            }
            guard sum > 0 else { return nil }
            return Position(time: samples[cell.sample].time, meters: band.meters(column: Double(weighted) / Double(sum)))
        }
        return Run(path: path, blob: blob, window: path[departure].time...path[arrival].time)
    }

    static func interpolate(_ positions: [Position], at time: Double, maxGap: Double = .infinity) -> Double? {
        guard let next = positions.firstIndex(where: { $0.time >= time }) else { return nil }
        let b = positions[next]
        if b.time == time { return b.meters }
        guard next > 0 else { return nil }
        let a = positions[next - 1]
        guard b.time - a.time <= maxGap else { return nil }
        return a.meters + (time - a.time) / (b.time - a.time) * (b.meters - a.meters)
    }
}

// MARK: The body on the path

extension PersonTracker {
    /// The torso stands about this high above the marker line, metres [Inferred].
    public static let torsoHeight = 0.9

    /// Where the runner's torso should be at `time`.
    public static func expectedTorso(_ run: LaneMotion.Run, lane: LaneMapping, at time: Double) -> ImagePoint {
        let foot = lane.point(meters: run.position(at: time))
        return ImagePoint(x: foot.x, y: foot.y - torsoHeight * lane.pixelsPerMeter)
    }

    /// The runner among the people Vision found: the one on the motion path.
    public static func track(_ frames: [[ImagePoint]], times: [Double], run: LaneMotion.Run, lane: LaneMapping, fps: Double)
        -> [ImagePoint?] {
        guard frames.count == times.count, let first = run.path.first?.meters, let last = run.path.last?.meters else {
            return [ImagePoint?](repeating: nil, count: frames.count)
        }
        let ppm = lane.pixelsPerMeter
        // Seeded where the runner is a third of the way down or further, away from anybody at the start.
        let far = first + (last - first) / 3
        let seedStart = times.firstIndex { run.window.contains($0) && run.position(at: $0) >= far } ?? 0
        let seedEnd = times.lastIndex { run.window.contains($0) }.map { $0 + 1 } ?? frames.count
        return follow(frames, expected: times.map { expectedTorso(run, lane: lane, at: $0) }, running: times.map(run.window.contains),
                      seedFrames: seedStart..<max(seedStart, seedEnd), reach: 1.5 * ppm, maxStep: 12 / max(1, fps) * ppm * 1.5 + 10)
    }
}

// MARK: Crossing times

extension SprintTest {
    /// Takes each marker's time from the body where it was found, else from the moving shape. With
    /// fewer than two body times, or when the mixture is not a plausible run, the shape times all of
    /// them. `approximateTiming` says the shape was used.
    public mutating func setGates(distances: [Double], body: [Double?], motion: [Double?]) {
        func gates(_ times: [Double?]) -> [SprintGateTime] {
            zip(distances, times).map { SprintGateTime(distance: $0, time: $1) }
        }
        if body.compactMap({ $0 }).count >= 2 {
            let mixed = zip(body, motion).map { $0 ?? $1 }
            self.gates = gates(mixed)
            approximateTiming = mixed != body
            if result != nil { return }
        }
        self.gates = gates(motion)
        approximateTiming = true
        if result == nil, body.compactMap({ $0 }).count >= 2 {
            // Neither is plausible: keep what the body says.
            self.gates = gates(body)
            approximateTiming = false
        }
    }
}
