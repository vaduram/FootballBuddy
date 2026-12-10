import Foundation
import Testing
@testable import AppCore

struct SprintRoutesTests {
    func record(kind: SessionKind, flipped: Bool? = nil) -> SessionRecord {
        var record = SessionRecord(kind: kind, startDate: Date(timeIntervalSince1970: 0))
        record.intervals = [ActiveInterval(period: 0, start: 0, end: 100), ActiveInterval(period: 1, start: 200, end: 300)]
        record.details.attackingDirectionFlipped = flipped
        return record
    }

    @Test func secondHalfOfAMatchIsMirrored() {
        let match = record(kind: .match)
        #expect(!match.isPitchMirrored(at: 50))
        #expect(match.isPitchMirrored(at: 250))
    }

    @Test func trainingKeepsItsSidesAndTheFlipSwapsThem() {
        let training = record(kind: .training)
        #expect(!training.isPitchMirrored(at: 250))
        #expect(record(kind: .training, flipped: true).isPitchMirrored(at: 250))
        #expect(!record(kind: .match, flipped: true).isPitchMirrored(at: 250))
        #expect(record(kind: .match, flipped: true).isPitchMirrored(at: 50))
    }
}
