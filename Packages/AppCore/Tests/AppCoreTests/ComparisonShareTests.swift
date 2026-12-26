import Testing
@testable import AppCore

struct ComparisonShareTests {
    func row(_ a: Double, _ b: Double, digits: Int = 0) -> ComparisonRow {
        ComparisonRow(title: "t", a: a, b: b, unit: "", digits: digits)
    }

    @Test func moreGoesRightAndLessLeft() {
        #expect(row(115, 100).differenceShare > 0)
        #expect(row(85, 100).differenceShare < 0)
        let half = row(85, 100).differenceShare
        #expect(abs(half + 0.5) < 0.001)
    }

    @Test func aBigDifferenceFillsOneSide() {
        let up = row(10, 1).differenceShare, down = row(0, 8).differenceShare
        #expect(up == 1)
        #expect(down == -1)
    }

    @Test func whatReadsTheSameDrawsNothing() {
        #expect(row(10.001, 10.002, digits: 2).isSame)
        let same = row(10.001, 10.002, digits: 2).differenceShare, zero = row(0, 0).differenceShare
        #expect(same == 0)
        #expect(zero == 0)
    }
}
