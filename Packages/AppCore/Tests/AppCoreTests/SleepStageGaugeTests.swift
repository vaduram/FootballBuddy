import Testing
@testable import AppCore

struct SleepStageGaugeTests {
    private func row(_ minutes: Int, _ usual: ClosedRange<Int>?) -> SleepStageRow {
        SleepStageRow(stage: .deep, name: "Deep", minutes: minutes, value: "", usualMinutes: usual)
    }

    @Test func noBandWithoutAUsualRange() {
        #expect(row(70, nil).gauge == nil)
    }

    @Test func theRangeSitsInTheMiddleOfItsOwnScale() throws {
        let gauge = try #require(row(75, 60...90).gauge)
        #expect(isNear(gauge.bandStart, 1.0 / 3))
        #expect(isNear(gauge.bandEnd, 2.0 / 3))
        #expect(isNear(gauge.dot, 0.5))
    }

    @Test func aNarrowRangeKeepsRoomAroundIt() throws {
        let gauge = try #require(row(70, 70...72).gauge)
        #expect(isNear(gauge.bandStart, 15.0 / 32))
        #expect(isNear(gauge.bandEnd, 17.0 / 32))
    }

    @Test func aNightFarOutsideStaysOnTheScale() throws {
        for minutes in [0, 300] {
            let gauge = try #require(row(minutes, 60...90).gauge)
            #expect(gauge.dot >= 0 && gauge.dot <= 1)
            #expect(gauge.bandStart >= 0 && gauge.bandEnd <= 1 && gauge.bandStart < gauge.bandEnd)
            #expect(minutes == 0 ? gauge.dot < gauge.bandStart : gauge.dot > gauge.bandEnd)
        }
    }

    @Test func theCaptionExplainsTheBandOnlyWhereItShows() {
        let t = L10n.sleepStages(.en)
        var report = SleepStageReport(status: .ready, lastNight: nil, rows: [row(75, 60...90)], note: nil, context: nil,
                                      patterns: [], usualNights: 20, newSeries: nil)
        #expect(report.caption(rowsShown: true, language: .en) == t.estimateNote + " " + t.gaugeNote)
        #expect(report.caption(rowsShown: false, language: .en) == t.estimateNote)
        report.rows = [row(75, nil)]
        #expect(report.caption(rowsShown: true, language: .en) == t.estimateNote)
    }

    private func isNear(_ a: Double, _ b: Double) -> Bool { abs(a - b) < 1e-9 }
}
