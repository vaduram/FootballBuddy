import Testing
@testable import AppCore

struct DisplayGateTests {
    private func passes(_ gate: inout WholeSecondGate, _ values: [Double]) -> [Bool] {
        values.map { gate.passes($0) }
    }

    @Test func firstValuePasses() {
        var gate = WholeSecondGate()
        #expect(passes(&gate, [12.3]) == [true])
    }

    @Test func sameWholeSecondIsHeldBack() {
        var gate = WholeSecondGate()
        #expect(passes(&gate, [12.0, 12.2, 12.99, 13.0]) == [true, false, false, true])
    }

    @Test func fiveTicksASecondPassOncePerSecond() {
        var gate = WholeSecondGate()
        let results = passes(&gate, (0..<50).map { Double($0) * 0.2 })
        #expect(results.filter { $0 }.count == 10)
    }

    @Test func negativeCountdownCrossesAtWholeSeconds() {
        var gate = WholeSecondGate()
        #expect(passes(&gate, [-4.9, -4.1, -3.95, -0.1, 0.0]) == [true, false, true, true, true])
    }

    @Test func resetLetsTheNextValuePass() {
        var gate = WholeSecondGate()
        _ = gate.passes(5.0)
        gate.reset()
        #expect(passes(&gate, [5.1]) == [true])
    }

    @Test func goingBackPasses() {
        var gate = WholeSecondGate()
        _ = gate.passes(30.5)
        #expect(passes(&gate, [10.5]) == [true])
    }

    @Test func speedsAreTheSameWhenTheyReadTheSame() {
        #expect(ShownSpeed.isSame(10.31, 10.34))
        #expect(!ShownSpeed.isSame(10.31, 10.36))
        #expect(ShownSpeed.isSame(nil, nil))
        #expect(!ShownSpeed.isSame(nil, 10.3))
        #expect(!ShownSpeed.isSame(10.3, nil))
    }
}
