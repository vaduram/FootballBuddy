import Foundation

/// LZFSE around the compact session format for the watch → phone transfer. Apple describes
/// LZFSE as zlib-level compression that is faster and more energy-efficient on watches.
enum TransferCompression {
    static let magic = Data("FBZ1".utf8)

    static func compress(_ data: Data) throws -> Data {
        magic + (try (data as NSData).compressed(using: .lzfse) as Data)
    }

    /// Uncompressed data passes through unchanged, so older files still read.
    static func decompress(_ data: Data) throws -> Data {
        guard data.prefix(magic.count) == magic else { return data }
        return try (Data(data.dropFirst(magic.count)) as NSData).decompressed(using: .lzfse) as Data
    }
}
