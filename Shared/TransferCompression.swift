import Compression
import Foundation

/// LZFSE around the compact session format for the watch → phone transfer. Apple describes
/// LZFSE as zlib-level compression that is faster and more energy-efficient on watches.
enum TransferCompression {
    static let magic = Data("FBZ1".utf8)

    /// Design choice, not from a source: a backup of two seasons (294 sessions) measured 13 MB in docs/PERFORMANCE.md,
    /// so the file may be 5x that and its content 20x. Past these a file is not a backup (an LZFSE stream of zeros
    /// gets far bigger than its file).
    static let maxFileBytes = 64 * 1024 * 1024
    static let maxDecompressedBytes = 256 * 1024 * 1024

    enum DecompressionError: Error, Equatable {
        case tooLarge
        case corrupt
    }

    static func compress(_ data: Data) throws -> Data {
        magic + (try (data as NSData).compressed(using: .lzfse) as Data)
    }

    /// Uncompressed data passes through unchanged, so older files still read. The stream is read in chunks and stops
    /// with `tooLarge` once it gives more than `limit` bytes.
    static func decompress(_ data: Data, limit: Int = maxDecompressedBytes) throws -> Data {
        guard data.prefix(magic.count) == magic else { return data }
        let source = Data(data.dropFirst(magic.count))
        let chunkSize = 256 * 1024
        let chunk = UnsafeMutablePointer<UInt8>.allocate(capacity: chunkSize)
        let stream = UnsafeMutablePointer<compression_stream>.allocate(capacity: 1)
        defer {
            chunk.deallocate()
            stream.deallocate()
        }
        guard compression_stream_init(stream, COMPRESSION_STREAM_DECODE, COMPRESSION_LZFSE) == COMPRESSION_STATUS_OK else {
            throw DecompressionError.corrupt
        }
        defer { compression_stream_destroy(stream) }
        var output = Data()
        return try source.withUnsafeBytes { (raw: UnsafeRawBufferPointer) -> Data in
            stream.pointee.src_ptr = raw.bindMemory(to: UInt8.self).baseAddress ?? UnsafePointer(chunk)
            stream.pointee.src_size = raw.count
            while true {
                stream.pointee.dst_ptr = chunk
                stream.pointee.dst_size = chunkSize
                let before = stream.pointee.src_size
                let status = compression_stream_process(stream, Int32(COMPRESSION_STREAM_FINALIZE.rawValue))
                let produced = chunkSize - stream.pointee.dst_size
                output.append(chunk, count: produced)
                guard output.count <= limit else { throw DecompressionError.tooLarge }
                if status == COMPRESSION_STATUS_END { return output }
                guard status == COMPRESSION_STATUS_OK, produced > 0 || stream.pointee.src_size < before else {
                    throw DecompressionError.corrupt
                }
            }
        }
    }
}
