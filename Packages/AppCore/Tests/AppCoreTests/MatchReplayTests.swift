@testable import AppCore
import Foundation
import Testing

struct MatchReplayTests {
    /// A 100 × 60 m pitch lying east and north of the origin.
    let projection = LocalProjection(origin: GeoCoordinate(latitude: 50, longitude: 14))

    func projector() throws -> PitchProjector {
        let corners = [(0.0, 0.0), (100, 0), (100, 60), (0, 60)].map { projection.coordinate(x: $0.0, y: $0.1) }
        return try #require(PitchProjector(calibration: PitchCalibration(name: "P", corners: corners)))
    }

    func same(_ a: (u: Double, v: Double), _ b: (u: Double, v: Double)) -> Bool { a == b }

    /// The same run along the pitch in both halves: 60 s, a break of 100 s, 60 s.
    func record(_ kind: SessionKind = .training, marks: [SessionMark] = [], skip: ClosedRange<Double>? = nil) -> SessionRecord {
        let times = (0...60).map(Double.init) + (160...220).map(Double.init)
        let fixes = times.filter { skip?.contains($0) != true }.map { time in
            LocationSample(time: time, coordinate: projection.coordinate(x: 20 + (time < 100 ? time : time - 160), y: 30))
        }
        return SessionRecord(kind: kind, startDate: Date(timeIntervalSince1970: 1_795_870_800),
                             intervals: [ActiveInterval(period: 0, start: 0, end: 60), ActiveInterval(period: 1, start: 160, end: 220)],
                             locations: fixes, marks: marks)
    }

    @Test func theBreakTakesNoTimeAndNoLineCrossesIt() throws {
        let replay = try #require(MatchReplay(record: record(), sprints: [], projector: projector()))
        #expect(replay.duration == 120)
        #expect(replay.points.filter(\.startsAnew).map(\.time) == [0, 60])
        #expect(replay.trail(at: 70).count == 2)
        #expect(replay.trail(at: 50).count == 1)
    }

    @Test func theDotMovesEvenlyBetweenTwoFixes() throws {
        let replay = try #require(MatchReplay(record: record(), sprints: [], projector: projector()))
        let a = replay.position(at: 10), half = replay.position(at: 10.5), b = replay.position(at: 11)
        #expect(abs(half.u - (a.u + b.u) / 2) < 1e-9 && a.u != b.u)
        #expect(same(replay.position(at: -5), replay.position(at: 0)))
        #expect(same(replay.position(at: 500), replay.position(at: 120)))
        let end = try #require(replay.trail(at: 10.5).last?.last)
        #expect(same(end, half))
    }

    @Test func aHoleInTheGPSKeepsTheLastKnownPlace() throws {
        let replay = try #require(MatchReplay(record: record(skip: 20...40), sprints: [], projector: projector()))
        #expect(same(replay.position(at: 35), replay.position(at: 19)))
        #expect(replay.points.contains { $0.time == 41 && $0.startsAnew })
    }

    @Test func theSecondHalfOfAMatchIsTurnedRound() throws {
        let training = try #require(MatchReplay(record: record(), sprints: [], projector: projector()))
        let match = try #require(MatchReplay(record: record(.match), sprints: [], projector: projector()))
        #expect(abs(match.position(at: 30).u - training.position(at: 30).u) < 1e-9)
        #expect(abs(match.position(at: 90).u - (1 - training.position(at: 90).u)) < 1e-9)
    }

    @Test func theMomentsComeInOrderAndTheOnesInTheBreakAreLeftOut() throws {
        let marks = [SessionMark(time: 200, kind: .goal), SessionMark(time: 100, kind: .shot), SessionMark(time: 30, kind: .shot)]
        let replay = try #require(MatchReplay(record: record(marks: marks), sprints: [], projector: projector()))
        #expect(replay.events.map(\.time) == [30, 100])
        #expect(replay.events.map(\.kind) == [.mark(.shot), .mark(.goal)])
        #expect(replay.nextEvent(after: 0)?.time == 30)
        #expect(replay.nextEvent(after: 30)?.time == 100)
        #expect(replay.nextEvent(after: 100) == nil)
        #expect(replay.previousEvent(before: 100)?.time == 30)
        #expect(replay.previousEvent(before: 30) == nil)
        #expect(replay.event(at: 29) == nil && replay.event(at: 40)?.time == 30 && replay.event(at: 95) == nil)
        #expect(replay.minute(at: 90) == record().minute(at: 190))
    }

    @Test func withoutATrackThereIsNothingToPlay() throws {
        let empty = SessionRecord(kind: .match, startDate: Date(), intervals: [ActiveInterval(period: 0, start: 0, end: 60)])
        #expect(MatchReplay(record: empty, sprints: [], projector: try projector()) == nil)
    }

    @Test func aDemoMatchPlaysFromStartToEnd() throws {
        let record = try #require(DemoData.library(now: Date(timeIntervalSince1970: 1_795_870_800)).first { $0.kind == .match })
        let analysis = SessionAnalysis(record: record, settings: AppSettings(), context: AnalysisContext(currentYear: 2026))
        let projector = try #require(analysis.pitchProjector)
        let replay = try #require(MatchReplay(record: record, sprints: analysis.report.movement.sprints, projector: projector))
        #expect(abs(replay.duration - record.activeSeconds) < 1e-6)
        #expect(replay.points.map(\.time) == replay.points.map(\.time).sorted())
        #expect(replay.events.count >= analysis.report.movement.sprints.count)
        var minutes: [Int] = []
        for second in stride(from: 0, through: replay.duration, by: 20) {
            minutes.append(replay.minute(at: second))
            #expect(replay.trail(at: second).allSatisfy { !$0.isEmpty })
        }
        #expect(minutes == minutes.sorted() && minutes.first == 1)
    }
}

extension LocalizationAuditTests {
    static func fields(of s: MatchReplayStrings) -> [String: [String]] {
        [
            "title": [s.title], "play": [s.play], "pause": [s.pause], "next": [s.next], "previous": [s.previous],
            "position": [s.position], "sprint": [s.sprint("qxa", "qxb")], "pitchLabel": [s.pitchLabel],
        ]
    }
}
