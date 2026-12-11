import Testing
import Foundation
@testable import AppCore

struct OutboxResendTests {
    private let t0 = Date(timeIntervalSince1970: 1_800_000_000)

    @Test func deliveredButUnconfirmedFileIsQueuedOnce() {
        var policy = OutboxResend()
        #expect(policy.idsToQueue(outbox: ["a"], inFlight: [], now: t0) == ["a"])
        #expect(policy.idsToQueue(outbox: ["a"], inFlight: [], now: t0 + 60) == [])
        #expect(policy.idsToQueue(outbox: ["a"], inFlight: [], now: t0 + 3600) == [])
    }

    @Test func failedTransferIsQueuedAgain() {
        var policy = OutboxResend()
        _ = policy.idsToQueue(outbox: ["a"], inFlight: [], now: t0)
        policy.transferFailed("a")
        #expect(policy.idsToQueue(outbox: ["a"], inFlight: [], now: t0 + 60) == ["a"])
    }

    @Test func queuedAgainAfterTheWait() {
        var policy = OutboxResend()
        _ = policy.idsToQueue(outbox: ["a"], inFlight: [], now: t0)
        #expect(policy.idsToQueue(outbox: ["a"], inFlight: [], now: t0 + OutboxResend.wait - 1) == [])
        #expect(policy.idsToQueue(outbox: ["a"], inFlight: [], now: t0 + OutboxResend.wait) == ["a"])
    }

    @Test func inFlightFileIsSkippedAndNewFileQueued() {
        var policy = OutboxResend()
        #expect(policy.idsToQueue(outbox: ["a", "b"], inFlight: ["a"], now: t0) == ["b"])
        #expect(policy.idsToQueue(outbox: ["a", "b"], inFlight: [], now: t0 + 1) == ["a"])
    }

    @Test func clockMovedBackQueuesAgain() {
        var policy = OutboxResend()
        _ = policy.idsToQueue(outbox: ["a"], inFlight: [], now: t0)
        #expect(policy.idsToQueue(outbox: ["a"], inFlight: [], now: t0 - 100) == ["a"])
    }

    @Test func confirmedAndPrunedIdsAreForgotten() {
        var policy = OutboxResend()
        _ = policy.idsToQueue(outbox: ["a", "b"], inFlight: [], now: t0)
        policy.confirmed("a")
        policy.prune(keeping: [])
        #expect(policy.queuedAt.isEmpty)
    }
}
