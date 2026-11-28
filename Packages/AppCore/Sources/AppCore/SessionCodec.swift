import Foundation

public enum SessionCodecError: Error, Equatable {
    case unsupportedSchema(Int)
}

/// How sessions are serialized. The phone stores readable JSON; the watch sends the compact
/// binary form (`CompactSessionCodec`). `decode` reads both.
public enum SessionCodec {
    /// JSON, as stored on the phone and exported for analysis.
    public static func encode(_ record: SessionRecord) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(record)
    }

    /// The smaller form the watch sends to the phone.
    public static func encodeForTransfer(_ record: SessionRecord) throws -> Data {
        try CompactSessionCodec.encode(record)
    }

    public static func decode(_ data: Data) throws -> SessionRecord {
        if CompactSessionCodec.isCompact(data) {
            return try CompactSessionCodec.decode(data)
        }
        return try decodeJSON(data)
    }

    static func decodeJSON(_ data: Data) throws -> SessionRecord {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        let header = try decoder.decode(SchemaHeader.self, from: data)
        guard header.schemaVersion <= SessionRecord.currentSchemaVersion else {
            throw SessionCodecError.unsupportedSchema(header.schemaVersion)
        }
        return try decoder.decode(SessionRecord.self, from: data)
    }

    private struct SchemaHeader: Decodable {
        var schemaVersion: Int
    }
}
