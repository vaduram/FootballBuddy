import Foundation
import Testing

struct TransferCompressionTests {
    @Test func roundTripAndPlainDataPassThrough() throws {
        let data = Data((0..<100_000).map { UInt8(truncatingIfNeeded: $0 &* 31) })
        let packed = try TransferCompression.compress(data)
        #expect(try TransferCompression.decompress(packed) == data)
        #expect(try TransferCompression.decompress(data) == data)
        #expect(try TransferCompression.decompress(try TransferCompression.compress(Data())) == Data())
    }

    @Test func aStreamBeyondTheLimitStopsInsteadOfFillingMemory() throws {
        let zeros = Data(count: 8 * 1024 * 1024)
        let packed = try TransferCompression.compress(zeros)
        #expect(packed.count < 1024 * 1024)
        #expect(throws: TransferCompression.DecompressionError.tooLarge) {
            try TransferCompression.decompress(packed, limit: 1024 * 1024)
        }
        #expect(try TransferCompression.decompress(packed, limit: zeros.count) == zeros)
    }

    @Test func aDamagedStreamThrows() throws {
        let packed = try TransferCompression.compress(Data((0..<50_000).map { UInt8(truncatingIfNeeded: $0 / 3) }))
        #expect(throws: (any Error).self) {
            try TransferCompression.decompress(packed.prefix(packed.count / 2))
        }
        #expect(throws: (any Error).self) {
            try TransferCompression.decompress(TransferCompression.magic + Data(repeating: 0xAB, count: 64))
        }
    }
}
