@testable import AppCore
import Testing

struct PainFigureTests {
    @Test func everyRegionButOtherHasASpotOnOneSide() {
        for region in BodyRegion.allCases {
            let sides = PainFigure.Side.allCases.filter { side in PainFigure.spots(side).contains { $0.region == region } }
            #expect(sides.count == (region == .other ? 0 : 1), "\(region)")
            #expect(PainFigure.side(of: region) == sides.first)
        }
    }

    @Test func aTapAnywhereInASpotPicksItsRegion() {
        for side in PainFigure.Side.allCases {
            for spot in PainFigure.spots(side) {
                for (dx, dy) in [(0.0, 0.0), (0.9, 0), (-0.9, 0), (0, 0.9), (0, -0.9)] {
                    #expect(PainFigure.region(x: spot.x + dx * spot.radiusX, y: spot.y + dy * spot.radiusY, side: side) == spot.region,
                            "\(spot.region) \(dx) \(dy)")
                }
                #expect(spot.x - spot.radiusX >= 0 && spot.x + spot.radiusX <= PainFigure.width)
                #expect(spot.y + spot.radiusY <= PainFigure.height)
            }
        }
    }

    @Test func aTapNextToASpotCountsAndOneFarAwayDoesNot() {
        #expect(PainFigure.region(x: 32, y: 290, side: .front) == .ankle)
        #expect(PainFigure.region(x: 70, y: 24, side: .front) == nil)
        #expect(PainFigure.region(x: 70, y: 24, side: .back) == nil)
        #expect(PainFigure.region(x: 70, y: 70, side: .front) == nil)
    }
}
