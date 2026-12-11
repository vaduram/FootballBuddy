import Foundation

/// Decides which outbox files the watch queues again. A file whose transfer ended without error has been handed
/// to the phone's system and waits for the app's confirmation; queueing it at every foreground costs radio and
/// battery for a copy the phone processes in full. Pure value type: the caller persists `queuedAt` per id.
public struct OutboxResend: Equatable, Sendable {
    /// Design choice (no source gives a value): a delivered file is queued again after this wait.
    public static let wait: TimeInterval = 6 * 3600

    public private(set) var queuedAt: [String: Date]

    public init(queuedAt: [String: Date] = [:]) {
        self.queuedAt = queuedAt
    }

    /// The ids to queue now, out of the outbox files that are not in flight; remembers their queue time.
    public mutating func idsToQueue(outbox: [String], inFlight: Set<String>, now: Date) -> [String] {
        let ids = outbox.filter { id in
            guard !inFlight.contains(id) else { return false }
            guard let last = queuedAt[id] else { return true }
            return now.timeIntervalSince(last) >= Self.wait || last > now
        }
        for id in ids { queuedAt[id] = now }
        return ids
    }

    /// A transfer that ended with an error is queued again at the next opportunity.
    public mutating func transferFailed(_ id: String) {
        queuedAt[id] = nil
    }

    /// The file left the outbox (the phone confirmed it).
    public mutating func confirmed(_ id: String) {
        queuedAt[id] = nil
    }

    /// Forgets ids that are no longer in the outbox.
    public mutating func prune(keeping outbox: [String]) {
        let keep = Set(outbox)
        queuedAt = queuedAt.filter { keep.contains($0.key) }
    }
}
