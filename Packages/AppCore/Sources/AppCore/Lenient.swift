import Foundation

/// One list element; `value` is `nil` when it does not decode, so the rest of the list still does. Decoded through
/// the container, so a bare `Date` still gets the decoder's date strategy.
public struct Lenient<Value: Decodable>: Decodable {
    public let value: Value?

    public init(from decoder: Decoder) throws {
        value = try? decoder.singleValueContainer().decode(Value.self)
    }
}

/// Counts what tolerant decoding left out; put one in `JSONDecoder.userInfo[.droppedCounter]` to read the number.
public final class DroppedCounter: @unchecked Sendable {
    public private(set) var count = 0
    public init() {}
    func add(_ n: Int = 1) { count += n }
}

public extension CodingUserInfoKey {
    static let droppedCounter = CodingUserInfoKey(rawValue: "footballBuddy.droppedCounter")!
}

public extension Decoder {
    /// Reports a value or entry that was left out because this version cannot read it.
    func noteDropped(_ n: Int = 1) {
        (userInfo[.droppedCounter] as? DroppedCounter)?.add(n)
    }

    /// `key` read tolerantly: a value this version cannot read is `nil` and counted as dropped.
    func tolerant<T: Decodable, K: CodingKey>(_ type: T.Type, _ container: KeyedDecodingContainer<K>, _ key: K) -> T? {
        do { return try container.decodeIfPresent(type, forKey: key) } catch {
            noteDropped()
            return nil
        }
    }
}

public extension KeyedDecodingContainer {
    /// A stored list read element by element: an entry this version cannot read (a newer one wrote it) is left out
    /// and counted, the rest stays. A missing or unreadable list is empty.
    func decodeLenientList<T: Decodable>(_ type: T.Type, forKey key: Key, in decoder: Decoder) -> [T] {
        guard contains(key) else { return [] }
        guard let items = try? decode([Lenient<T>].self, forKey: key) else {
            decoder.noteDropped()
            return []
        }
        let values = items.compactMap(\.value)
        decoder.noteDropped(items.count - values.count)
        return values
    }
}

public enum LenientPayload {
    /// A stored list read element by element. `nil` when the payload is not a list at all; otherwise the readable
    /// entries and how many were left out.
    public static func decodeList<T: Decodable>(_ type: T.Type, from data: Data, decoder: JSONDecoder = JSONDecoder())
        -> (values: [T], dropped: Int)? {
        guard let items = try? decoder.decode([Lenient<T>].self, from: data) else { return nil }
        let values = items.compactMap(\.value)
        return (values, items.count - values.count)
    }
}
