/// The one deletion the "Undo" bar can still take back. The caller decides what an item is: usually something not yet removed
/// (hidden by its key until `commit`), so a killed app keeps it whole.
public struct PendingDelete<Item> {
    public struct Entry {
        /// Tells this deletion apart from the ones before it, so an old timer cannot end a newer one.
        public let id: Int
        public let key: String
        public let item: Item
    }

    public private(set) var pending: Entry?
    private var count = 0

    public init() {}

    /// Seconds the bar stays: long enough to reach it, longer when VoiceOver has to get there.
    public static func seconds(voiceOver: Bool) -> Int { voiceOver ? 30 : 8 }

    /// Takes a new deletion; returns the one before it, which can no longer be undone and is to be finished.
    public mutating func delete(_ item: Item, key: String) -> Item? {
        let previous = pending?.item
        count += 1
        pending = Entry(id: count, key: key, item: item)
        return previous
    }

    /// Returns the item to bring back.
    public mutating func undo() -> Item? {
        defer { pending = nil }
        return pending?.item
    }

    /// The bar's time ran out: returns the item to finish, nothing when a newer deletion took its place.
    public mutating func expire(_ id: Int) -> Item? {
        pending?.id == id ? finish() : nil
    }

    /// The app is leaving the front, or the deletion must be final now.
    public mutating func finish() -> Item? {
        defer { pending = nil }
        return pending?.item
    }

    public func hides(_ key: String) -> Bool { pending?.key == key }
}

public enum Reinsert {
    /// Puts a removed element back where it was, or at the end when the list got shorter meanwhile.
    public static func element<T>(_ element: T, at index: Int, in list: inout [T]) {
        list.insert(element, at: max(0, min(index, list.count)))
    }
}
