@testable import AppCore
import Foundation
import Testing

/// Package D5b: four marked corners become the rectangle closest to them in the least-squares sense.
struct PitchFitTests {
    typealias P = PitchGeometry.Point

    /// Corners of a rectangle around the origin: its length along `degrees` (counter-clockwise from east), in order A, B, C, D.
    func rectangle(_ length: Double, _ width: Double, degrees: Double, clockwise: Bool = false, start: Int = 0) -> [P] {
        let a = degrees * .pi / 180
        let (c, s) = (cos(a), sin(a))
        let local = [(-0.5, -0.5), (0.5, -0.5), (0.5, 0.5), (-0.5, 0.5)]
        var corners = local.map { P(x: ($0.0 * length) * c - ($0.1 * width) * s, y: ($0.0 * length) * s + ($0.1 * width) * c) }
        if clockwise { corners.reverse() }
        return (0..<4).map { corners[($0 + start) % 4] }
    }

    func geo(_ points: [P], latitude: Double) -> [GeoCoordinate] {
        let projection = LocalProjection(origin: GeoCoordinate(latitude: latitude, longitude: 16.6))
        return points.map { projection.coordinate(x: $0.x, y: $0.y) }
    }

    /// A deterministic pseudo-random number in -1...1.
    struct Noise {
        var state: UInt64
        mutating func next() -> Double {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return Double(state >> 11) / Double(1 << 53) * 2 - 1
        }
    }

    func noisy(_ points: [P], meters: Double, seed: UInt64) -> [P] {
        var noise = Noise(state: seed)
        return points.map { P(x: $0.x + noise.next() * meters, y: $0.y + noise.next() * meters) }
    }

    func rms(_ a: [P], _ b: [P]) -> Double {
        (zip(a, b).map { ($0.x - $1.x) * ($0.x - $1.x) + ($0.y - $1.y) * ($0.y - $1.y) }.reduce(0, +) / 4).squareRoot()
    }

    func side(_ a: P, _ b: P) -> Double { hypot(b.x - a.x, b.y - a.y) }

    /// The same rectangle as `fit` with its five parameters changed: centre, direction, half sides.
    func moved(_ fit: [P], dx: Double = 0, dy: Double = 0, dTheta: Double = 0, dA: Double = 0, dB: Double = 0) -> [P] {
        let cx = fit.map(\.x).reduce(0, +) / 4, cy = fit.map(\.y).reduce(0, +) / 4
        let theta = atan2(fit[1].y - fit[0].y, fit[1].x - fit[0].x) + dTheta
        let a = side(fit[0], fit[1]) / 2 + dA, b = side(fit[0], fit[3]) / 2 + dB
        let handed = (fit[1].x - fit[0].x) * (fit[3].y - fit[0].y) - (fit[1].y - fit[0].y) * (fit[3].x - fit[0].x) > 0 ? 1.0 : -1.0
        let (c, s) = (cos(theta), sin(theta))
        return [(-a, -handed * b), (a, -handed * b), (a, handed * b), (-a, handed * b)].map {
            P(x: cx + dx + $0.0 * c - $0.1 * s, y: cy + dy + $0.0 * s + $0.1 * c)
        }
    }

    @Test func anExactRectangleComesBackUnchanged() throws {
        for latitude in [0.0, 50, 65] {
            for (length, width) in [(37.0, 27.0), (105, 68)] {
                for degrees in [0.0, 30, 77, 135, 200, 291] {
                    for clockwise in [false, true] {
                        for start in [0, 2] {
                            let marked = geo(rectangle(length, width, degrees: degrees, clockwise: clockwise, start: start), latitude: latitude)
                            let fit = try #require(PitchFit.rectangle(through: marked))
                            for (a, b) in zip(marked, fit.corners) {
                                #expect(Geo.distanceMeters(a, b) < 1e-4, "lat \(latitude) \(length)x\(width) \(degrees) deg")
                            }
                            #expect(fit.residualMeters < 1e-4)
                            #expect(abs(fit.lengthMeters - length) < 1e-4 && abs(fit.widthMeters - width) < 1e-4)
                        }
                    }
                }
            }
        }
    }

    @Test func noisyCornersGiveARectangleAtTheLeastResidual() throws {
        for clockwise in [false, true] {
            for seed in 1...30 as ClosedRange<UInt64> {
                let truth = rectangle(105, 68, degrees: Double(seed) * 11, clockwise: clockwise)
                let marked = noisy(truth, meters: seed % 2 == 0 ? 1.5 : 4, seed: seed)
                let fit = try #require(PitchGeometry.fitRectangle(marked))
                let corners = fit.corners

                let edges = (0..<4).map { P(x: corners[($0 + 1) % 4].x - corners[$0].x, y: corners[($0 + 1) % 4].y - corners[$0].y) }
                for i in 0..<4 {
                    let dot = edges[i].x * edges[(i + 1) % 4].x + edges[i].y * edges[(i + 1) % 4].y
                    #expect(abs(dot) < 1e-6, "right angle")
                }
                #expect(abs(side(corners[0], corners[1]) - side(corners[2], corners[3])) < 1e-9)
                #expect(abs(side(corners[1], corners[2]) - side(corners[3], corners[0])) < 1e-9)
                #expect(abs(corners.map(\.x).reduce(0, +) - marked.map(\.x).reduce(0, +)) < 1e-9)
                #expect(abs(corners.map(\.y).reduce(0, +) - marked.map(\.y).reduce(0, +)) < 1e-9)
                #expect(abs(fit.residual - rms(corners, marked)) < 1e-9)

                if seed % 2 == 0 {
                    for i in 0..<4 {
                        let nearest = (0..<4).min { side(corners[$0], marked[i]) < side(corners[$1], marked[i]) }
                        #expect(nearest == i, "order kept")
                    }
                }

                let best = rms(corners, marked)
                for step in [0.05, -0.05, 0.5, -0.5] {
                    for changed in [moved(corners, dx: step), moved(corners, dy: step), moved(corners, dTheta: step / 20),
                                    moved(corners, dA: step), moved(corners, dB: step)] {
                        #expect(rms(changed, marked) >= best - 1e-9)
                    }
                }

                let smallest = try #require(PitchGeometry.minimumAreaRectangle(marked))
                let smallestResidual = (0..<4).flatMap { shift in
                    [false, true].map { reversed -> Double in
                        var order = (0..<4).map { smallest[($0 + shift) % 4] }
                        if reversed { order = [order[0], order[3], order[2], order[1]] }
                        return rms(order, marked)
                    }
                }.min() ?? .infinity
                #expect(best <= smallestResidual + 1e-9)
            }
        }
    }

    @Test func aSharedOffsetMovesTheRectangleAndNothingElse() throws {
        let truth = rectangle(100, 64, degrees: 40)
        let marked = noisy(truth, meters: 2, seed: 7)
        let plain = try #require(PitchGeometry.fitRectangle(marked))
        let shifted = try #require(PitchGeometry.fitRectangle(marked.map { P(x: $0.x + 6, y: $0.y - 4) }))

        #expect(abs(plain.halfAlong - shifted.halfAlong) < 1e-9 && abs(plain.halfAcross - shifted.halfAcross) < 1e-9)
        #expect(abs(plain.residual - shifted.residual) < 1e-9)
        for (a, b) in zip(plain.corners, shifted.corners) {
            #expect(abs(b.x - a.x - 6) < 1e-9 && abs(b.y - a.y + 4) < 1e-9)
        }
    }

    @Test func aCornerOutwardsAndInwardsMoveTheSizeEqually() throws {
        let truth = rectangle(100, 64, degrees: 0)
        func length(_ shift: Double) throws -> Double {
            var marked = truth
            marked[2] = P(x: marked[2].x + shift, y: marked[2].y)
            return try #require(PitchFit.rectangle(through: geo(marked, latitude: 50))).lengthMeters
        }
        let outwards = try length(3) - 100, inwards = try length(-3) - 100
        #expect(outwards > 0 && inwards < 0)
        #expect(abs(outwards + inwards) < 0.05)

        func smallest(_ shift: Double) throws -> Double {
            var marked = truth
            marked[2] = P(x: marked[2].x + shift, y: marked[2].y)
            let rectangle = try #require(PitchGeometry.minimumAreaRectangle(marked))
            return side(rectangle[0], rectangle[1]) - 100
        }
        #expect(try smallest(3) > 2.9 && abs(smallest(-3)) < 0.1)
    }

    @Test func degenerateCornersGiveNilNotACrash() {
        let line = [P(x: 0, y: 0), P(x: 10, y: 0), P(x: 20, y: 0), P(x: 30, y: 0)]
        let crosswise = [P(x: 0, y: 0), P(x: 100, y: 60), P(x: 100, y: 0), P(x: 0, y: 60)]
        let same = Array(repeating: P(x: 5, y: 5), count: 4)
        for points in [line, crosswise, same] {
            #expect(PitchGeometry.fitRectangle(points) == nil)
            #expect(PitchFit.rectangle(through: geo(points, latitude: 50)) == nil)
        }
        let repeated = [P(x: 0, y: 0), P(x: 0, y: 0), P(x: 100, y: 60), P(x: 0, y: 60)]
        if let fit = PitchGeometry.fitRectangle(repeated) {
            #expect(fit.residual.isFinite && fit.corners.allSatisfy { $0.x.isFinite && $0.y.isFinite })
        }
        #expect(PitchFit.rectangle(through: geo(Array(line.prefix(3)), latitude: 50)) == nil)
        let notANumber = [GeoCoordinate(latitude: .nan, longitude: 0)] + geo(Array(rectangle(100, 60, degrees: 0).dropFirst()), latitude: 50)
        #expect(PitchFit.rectangle(through: notANumber) == nil)
    }

    @Test func squareUpUsesTheFitForFourCornersOnly() throws {
        let marked = geo(noisy(rectangle(100, 64, degrees: 20), meters: 3, seed: 3), latitude: 50)
        let squared = try #require(PitchFinder.squaredCorners(marked))
        let fit = try #require(PitchFit.rectangle(through: marked))
        #expect(squared == fit.corners)
        #expect(PitchFinder.squaredCorners(marked + [marked[0]]) == nil)
    }

    @Test func aSavedPitchIsReadBackAsItWas() throws {
        let json = """
        {"id":"7E1B2D0A-0000-4000-8000-000000000001","name":"Old","corners":[{"latitude":49.2,"longitude":16.6},\
        {"latitude":49.2,"longitude":16.601},{"latitude":49.2006,"longitude":16.601},{"latitude":49.2007,"longitude":16.6}]}
        """
        let pitch = try JSONDecoder().decode(PitchCalibration.self, from: Data(json.utf8))
        #expect(pitch.corners[3] == GeoCoordinate(latitude: 49.2007, longitude: 16.6))
        #expect(pitch.corners[2] == GeoCoordinate(latitude: 49.2006, longitude: 16.601))
        #expect(pitch.source == .watch)
    }
}
