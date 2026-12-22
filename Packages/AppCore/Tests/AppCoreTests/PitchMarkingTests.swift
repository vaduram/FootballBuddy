import AppCore
import Foundation
import Testing

struct PitchMarkingTests {
    func fix(_ coordinate: GeoCoordinate, accuracy: Double?) -> LocationSample {
        LocationSample(time: 0, coordinate: coordinate, horizontalAccuracy: accuracy)
    }

    @Test func averagerNeedsEnoughGoodFixes() {
        var averager = CornerAverager(maxAccuracy: 10, requiredFixes: 3)
        averager.add(fix(Fixture.north(0), accuracy: 25))
        averager.add(fix(Fixture.north(0), accuracy: nil))
        averager.add(fix(Fixture.north(0), accuracy: 5))
        averager.add(fix(Fixture.north(0), accuracy: 5))

        #expect(!averager.isReady)
        averager.add(fix(Fixture.north(0), accuracy: 5))
        #expect(averager.isReady)
    }

    @Test func preciseFixesWeighMore() throws {
        var averager = CornerAverager(maxAccuracy: 10, requiredFixes: 2)
        averager.add(fix(Fixture.north(0), accuracy: 2))
        averager.add(fix(Fixture.north(10), accuracy: 6))

        let estimate = try #require(averager.estimate)
        let meters = Geo.distanceMeters(Fixture.north(0), estimate)

        // weights 1/4 and 1/36: the estimate sits 10 × (1/36) / (1/4 + 1/36) = 1 m from the precise fix
        #expect(isClose(meters, 1, tolerance: 1e-6))
    }

    @Test func fourCornersMakeAPitch() throws {
        var marking = PitchMarking()
        for corner in DemoData.pitch.corners {
            let early = marking.markCorner()
            #expect(!early)
            for _ in 0..<5 {
                marking.add(fix(corner, accuracy: 4))
            }
            let marked = marking.markCorner()
            #expect(marked)
        }

        let pitch = try #require(marking.calibration(name: "Training ground"))

        #expect(marking.isComplete)
        #expect(isClose(pitch.size.length, 105, tolerance: 0.05))
        #expect(isClose(pitch.size.width, 68, tolerance: 0.05))
    }

    @Test func pitchTravelsAsUserInfo() throws {
        let pitch = DemoData.pitch

        let received = PitchMarking.pitch(fromUserInfo: try PitchMarking.userInfo(pitch))

        #expect(received == pitch)
    }

    /// Marks the four corners of a pitch, each with `fixes` fixes of the given accuracy.
    func marked(_ corners: [GeoCoordinate], accuracies: [Double]) -> PitchMarking {
        var marking = PitchMarking()
        for (corner, accuracy) in zip(corners, accuracies) {
            for _ in 0..<5 { marking.add(fix(corner, accuracy: accuracy)) }
            marking.markCorner()
        }
        return marking
    }

    func noisyCorners() -> [GeoCoordinate] {
        let projection = LocalProjection(origin: GeoCoordinate(latitude: 49.2, longitude: 16.6))
        let offsets = [(2.0, -1.5), (-1.0, 2.5), (1.5, 1.0), (-2.5, -2.0)]
        let truth = [(0.0, 0.0), (105.0, 0.0), (105.0, 68.0), (0.0, 68.0)]
        return zip(truth, offsets).map { projection.coordinate(x: $0.0 + $1.0, y: $0.1 + $1.1) }
    }

    @Test func markedCornersFormARectangle() throws {
        let marking = marked(noisyCorners(), accuracies: [4, 4, 4, 4])
        let pitch = try #require(marking.calibration(name: "Noisy"))
        let c = pitch.corners
        let projection = LocalProjection(origin: c[0])
        let m = c.map { projection.meters($0) }
        for i in 0..<4 {
            let a = (x: m[(i + 1) % 4].x - m[i].x, y: m[(i + 1) % 4].y - m[i].y)
            let b = (x: m[(i + 2) % 4].x - m[(i + 1) % 4].x, y: m[(i + 2) % 4].y - m[(i + 1) % 4].y)
            #expect(abs(a.x * b.x + a.y * b.y) / (hypot(a.x, a.y) * hypot(b.x, b.y)) < 1e-6)
        }
        #expect(c != noisyCorners())
        #expect(isClose(pitch.size.length, 105, tolerance: 3) && isClose(pitch.size.width, 68, tolerance: 3))
    }

    @Test func theCalibrationKeepsItsWireFormat() throws {
        let pitch = try #require(marked(noisyCorners(), accuracies: [4, 4, 4, 4]).calibration(name: "Wire"))
        let object = try JSONSerialization.jsonObject(with: JSONEncoder().encode(pitch)) as? [String: Any]

        #expect(Set(object?.keys.map { $0 } ?? []) == ["id", "name", "corners", "source"])
        let received = PitchMarking.pitch(fromUserInfo: try PitchMarking.userInfo(pitch))
        #expect(received == pitch)
    }

    @Test func theResultLineGivesTwoWholeMetres() throws {
        let strings = PitchStrings.strings(.en)
        let exact = marked(DemoData.pitch.corners, accuracies: [4, 4, 4, 4])
        #expect(exact.resultLine(strings) == strings.markingResult(0, 4))

        let mixed = marked(noisyCorners(), accuracies: [3, 3, 6, 6])
        let fit = try #require(mixed.fit)
        #expect(mixed.meanReportedAccuracy == 4.5)
        #expect(mixed.resultLine(strings) == strings.markingResult(Int(fit.residualMeters.rounded()), 5))
        #expect(fit.residualMeters > 1)

        var unfinished = PitchMarking()
        for _ in 0..<5 { unfinished.add(fix(DemoData.pitch.corners[0], accuracy: 4)) }
        unfinished.markCorner()
        #expect(unfinished.resultLine(strings) == nil && unfinished.fit == nil)
    }

    @Test func theMarkingLinesNameNoPrecision() {
        let banned: [AppLanguage: [String]] = [
            .en: ["accura", "precis", "validat", "exact"], .cs: ["přesn", "ověřen", "validn"],
            .de: ["genau", "präzis", "validiert"], .fr: ["précis", "exact", "validé"],
            .es: ["precis", "exact", "validad"], .pl: ["dokładn", "precyz", "walidow"],
        ]
        for language in AppLanguage.allCases {
            let strings = PitchStrings.strings(language)
            for text in [strings.markingHint, strings.markingResult(7, 8)] {
                for word in banned[language] ?? [] {
                    #expect(!text.lowercased().contains(word), "\(language): \(text)")
                }
            }
        }
    }
}
