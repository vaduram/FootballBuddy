@testable import AppCore
import Foundation
import Testing

struct ControlRequestTests {
    private let fired = Date(timeIntervalSince1970: 1_796_022_000)

    @Test func opensTheScreenWhileTheAppComesUp() {
        let request = ControlRequest(screen: .addTraining, date: fired)
        let screen = request.screen(at: fired.addingTimeInterval(8))
        #expect(screen == .addTraining)
    }

    @Test func leavesTimeToUnlockThePhone() {
        let request = ControlRequest(screen: .checkIn, date: fired)
        let screen = request.screen(at: fired.addingTimeInterval(ControlRequest.lifetime))
        #expect(screen == .checkIn)
    }

    @Test func dropsARequestTheAppNeverPickedUp() {
        let request = ControlRequest(screen: .checkIn, date: fired)
        let screen = request.screen(at: fired.addingTimeInterval(ControlRequest.lifetime + 1))
        #expect(screen == nil)
    }

    @Test func dropsARequestFromTheFutureAfterAClockChange() {
        let request = ControlRequest(screen: .checkIn, date: fired)
        let screen = request.screen(at: fired.addingTimeInterval(-(ControlRequest.lifetime + 1)))
        #expect(screen == nil)
    }

    @Test func roundTripsThroughTheAppGroup() throws {
        let request = ControlRequest(screen: .addTraining, date: fired)
        let data = try request.encoded()
        let decoded = ControlRequest.decode(data)
        #expect(decoded == request)
    }

    @Test func ignoresUnknownData() {
        let decoded = ControlRequest.decode(Data("{\"screen\":\"settings\",\"date\":0}".utf8))
        #expect(decoded == nil)
    }
}
