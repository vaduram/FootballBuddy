@testable import AppCore
import Foundation
import Testing

/// The gym screen's lines, with literal texts (the examples in `GymFormat`'s own comments) in English and Czech.
struct GymFormatTests {
    func suggestion(load: Double? = nil, reps: Int? = nil, seconds: Int? = nil, reason: GymLoadReason = .calibration,
                    change: Double? = nil, estimate: Double? = nil) -> GymSuggestion {
        GymSuggestion(load: load, reps: reps, seconds: seconds, reason: reason, change: change, estimate: estimate)
    }

    @Test func aLoggedSetNamesItsLoadRepsAndRating() {
        #expect(GymFormat.set(GymSetLog(load: 72.5, reps: 4, rating: .right), language: .en) == "72.5 kg × 4 · Right")
        #expect(GymFormat.set(GymSetLog(seconds: 30, rating: .easy), language: .en) == "30 s · Easy")
        #expect(GymFormat.set(GymSetLog(reps: 8, rating: .hard), language: .en) == "× 8 · Hard")
        #expect(GymFormat.set(GymSetLog(load: 72.5, reps: 4, rating: .right), language: .cs) == "72,5 kg × 4 · Akorát")
    }

    /// No rating: reaching the target reps is "Right", falling short or a missed set is "Hard".
    @Test func anUnratedSetIsJudgedByItsReps() {
        #expect(GymFormat.set(GymSetLog(load: 60, reps: 8, target: 8), language: .en) == "60 kg × 8 · Right")
        #expect(GymFormat.set(GymSetLog(load: 60, reps: 6, target: 8), language: .en) == "60 kg × 6 · Hard")
        #expect(GymFormat.set(GymSetLog(load: 60, reps: 0, target: 8), language: .en) == "60 kg × 0 · Hard")
    }

    @Test func theColumnsOfASession() {
        let weighted = GymFormat.columns([GymSetLog(load: 50, reps: 4, rating: .right), GymSetLog(load: 52.5, reps: 3, rating: .hard),
                                          GymSetLog(load: 20, reps: 4, rating: .easy)], language: .en)
        #expect(weighted.map(\.top) == ["50", "52.5", "20"] && weighted.map(\.bottom) == ["4×", "3×", "4×"])
        #expect(weighted.map(\.rating) == [.right, .hard, .easy])
        #expect(weighted[1].share == 1 && weighted[0].share > 0.9 && weighted[0].share < 1 && weighted[2].share == 0.15)
        let timed = GymFormat.columns([GymSetLog(seconds: 30), GymSetLog(seconds: 20)], language: .en)
        #expect(timed.map(\.top) == ["30 s", "20 s"] && timed.allSatisfy(\.bottom.isEmpty))
        #expect(timed[0].share == 1 && timed[1].share < 0.5)
        #expect(GymFormat.columns([]).isEmpty)
    }

    @Test func nextTimeQuotesTheLoadThenSecondsThenReps() {
        #expect(GymFormat.nextTime(suggestion(load: 72.5), language: .en) == "Next time: 72.5 kg")
        #expect(GymFormat.nextTime(suggestion(load: 80), language: .en) == "Next time: 80 kg")
        #expect(GymFormat.nextTime(suggestion(seconds: 35), language: .en) == "Next time: 35 s")
        #expect(GymFormat.nextTime(suggestion(reps: 9), language: .en) == "Next time: 9 reps")
        #expect(GymFormat.nextTime(suggestion(reps: 1), language: .en) == "Next time: 1 rep")
        #expect(GymFormat.nextTime(suggestion(reps: 9), language: .cs) == "Příště: 9 opakování")
        #expect(GymFormat.nextTime(suggestion(), language: .en) == nil)
    }

    @Test func theDaysBestIsTheLoadThenSecondsThenReps() {
        let day = Date(timeIntervalSince1970: 1_795_000_000)
        func point(top: Double? = nil, seconds: Int? = nil, reps: Int? = nil, range: ClosedRange<Double>? = nil) -> GymExercisePoint {
            GymExercisePoint(date: day, sets: [], topLoad: top, estimate: nil, estimateRange: range, bestReps: reps, bestSeconds: seconds)
        }
        #expect(GymFormat.best(point(top: 75, reps: 8), language: .en) == "75 kg")
        #expect(GymFormat.best(point(seconds: 45), language: .en) == "45 s")
        #expect(GymFormat.best(point(reps: 12), language: .en) == "× 12")
        #expect(GymFormat.best(point(), language: .en) == "")
        #expect(GymFormat.estimate(point(range: 82.4...90.2), language: .en)
            == "Estimated max 82–90 kg: a guess from your sets, not a tested max.")
        #expect(GymFormat.estimate(point(range: 82.4...90.2), language: .cs)
            == "Odhad maxima 82–90 kg: odhad z tvých sérií, ne změřené maximum.")
        #expect(GymFormat.estimate(point(), language: .en) == nil)
    }

    @Test func theWeightReasonQuotesTheSignedChange() {
        #expect(GymFormat.reason(suggestion(reason: .afterSet(.easy), change: 2.5), language: .en) == "+2.5 kg: the last set was easy.")
        #expect(GymFormat.reason(suggestion(reason: .afterSet(.hard), change: -5), language: .en) == "−5 kg: the last set was hard.")
        #expect(GymFormat.reason(suggestion(reason: .afterSet(.right), change: 0), language: .en) == "Same weight: the last set was right.")
        #expect(GymFormat.reason(suggestion(reason: .afterSet(.right), change: 2.5), language: .en) == "+2.5 kg")
        #expect(GymFormat.reason(suggestion(reason: .fromEstimate, estimate: 82.6), language: .en)
            == "Built on last time (estimated max about 83 kg).")
        #expect(GymFormat.reason(suggestion(reason: .fromEstimate), language: .en) == nil)
        #expect(GymFormat.reason(suggestion(reason: .noLoad), language: .en) == nil)
    }
}
