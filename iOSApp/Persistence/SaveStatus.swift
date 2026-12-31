import Foundation
import SwiftData

/// Whether the last write to a SwiftData context reached the disk. The stores of one context share it: after a failed
/// save the changes stay pending in the context, and the next save that succeeds writes them too.
final class SaveStatus {
    private(set) var failed = false
    /// Called when `failed` changes.
    var onChange: (() -> Void)?
    private let write: (ModelContext) throws -> Void

    /// `write` is replaced only by tests, to stand in for a full disk.
    init(write: @escaping (ModelContext) throws -> Void = { try $0.save() }) {
        self.write = write
    }

    func save(_ context: ModelContext) throws {
        do {
            try write(context)
        } catch {
            set(failed: true)
            throw error
        }
        set(failed: false)
    }

    private func set(failed value: Bool) {
        guard value != failed else { return }
        failed = value
        onChange?()
    }
}
