import Compression
import Foundation

public enum ZIPError: Error, LocalizedError, Sendable, Equatable {
    case invalidArchive
    case entryNotFound(String)
    case unsupportedCompressionMethod(UInt16)
    case decompressionFailed

    public var errorDescription: String? {
        switch self {
        case .invalidArchive:
            "The file is not a valid ZIP/EPUB archive."
        case .entryNotFound(let name):
            "Missing archive entry: \(name)"
        case .unsupportedCompressionMethod(let method):
            "Unsupported ZIP compression method: \(method)"
        case .decompressionFailed:
            "Failed to decompress archive entry."
        }
    }
}

public struct ZIPEntry: Sendable, Equatable {
    public let path: String
    public let compressionMethod: UInt16
    public let compressedSize: Int
    public let uncompressedSize: Int
    public let localHeaderOffset: Int
}

public struct ZIPArchive: Sendable {
    private let data: Data
    public let entries: [ZIPEntry]
    private let entriesByPath: [String: ZIPEntry]

    public init(data: Data) throws {
        self.data = data
        let parsedEntries = try Self.parseCentralDirectory(in: data)
        self.entries = parsedEntries
        var lookup: [String: ZIPEntry] = [:]
        for entry in parsedEntries {
            lookup[entry.path] = entry
        }
        self.entriesByPath = lookup
    }

    public func contains(path: String) -> Bool {
        resolveEntry(named: path) != nil
    }

    public func extractEntry(named path: String) throws -> Data {
        guard let entry = resolveEntry(named: path) else {
            throw ZIPError.entryNotFound(path)
        }
        return try extract(entry)
    }

    private func resolveEntry(named rawPath: String) -> ZIPEntry? {
        let normalized = Self.normalizePath(rawPath)
        if let exact = entriesByPath[normalized] {
            return exact
        }
        if let decoded = normalized.removingPercentEncoding, let match = entriesByPath[decoded] {
            return match
        }
        let lower = normalized.lowercased()
        return entries.first { $0.path.lowercased() == lower }
    }

    private func extract(_ entry: ZIPEntry) throws -> Data {
        let offset = entry.localHeaderOffset
        guard offset + 30 <= data.count else {
            throw ZIPError.invalidArchive
        }
        let signature = data.readUInt32LE(at: offset)
        guard signature == 0x04034b50 else {
            throw ZIPError.invalidArchive
        }

        let fileNameLength = Int(data.readUInt16LE(at: offset + 26))
        let extraFieldLength = Int(data.readUInt16LE(at: offset + 28))
        let payloadStart = offset + 30 + fileNameLength + extraFieldLength
        let payloadEnd = payloadStart + entry.compressedSize

        guard payloadStart >= 0, payloadEnd <= data.count else {
            throw ZIPError.invalidArchive
        }

        if entry.uncompressedSize == 0 {
            return Data()
        }

        let compressedSlice = data.subdata(in: payloadStart..<payloadEnd)

        switch entry.compressionMethod {
        case 0:
            return compressedSlice
        case 8:
            return try Self.inflateRawDeflate(compressedSlice, expectedSize: entry.uncompressedSize)
        default:
            throw ZIPError.unsupportedCompressionMethod(entry.compressionMethod)
        }
    }

    private static func inflateRawDeflate(_ compressed: Data, expectedSize: Int) throws -> Data {
        let capacity = max(expectedSize, 64)
        var destination = Data(count: capacity)

        let decodedCount = compressed.withUnsafeBytes { srcBuffer -> Int in
            guard let srcPtr = srcBuffer.bindMemory(to: UInt8.self).baseAddress else { return 0 }
            return destination.withUnsafeMutableBytes { dstBuffer -> Int in
                guard let dstPtr = dstBuffer.bindMemory(to: UInt8.self).baseAddress else { return 0 }
                return compression_decode_buffer(
                    dstPtr,
                    capacity,
                    srcPtr,
                    compressed.count,
                    nil,
                    COMPRESSION_ZLIB
                )
            }
        }

        guard decodedCount > 0 else {
            throw ZIPError.decompressionFailed
        }
        if decodedCount < destination.count {
            destination.removeSubrange(decodedCount..<destination.count)
        }
        return destination
    }

    private static func parseCentralDirectory(in data: Data) throws -> [ZIPEntry] {
        guard data.count >= 22 else {
            throw ZIPError.invalidArchive
        }

        let minOffset = max(0, data.count - 65_557)
        var eocdOffset: Int?
        var cursor = data.count - 22
        while cursor >= minOffset {
            if data.readUInt32LE(at: cursor) == 0x06054b50 {
                eocdOffset = cursor
                break
            }
            cursor -= 1
        }

        guard let eocd = eocdOffset else {
            throw ZIPError.invalidArchive
        }

        let totalEntries = Int(data.readUInt16LE(at: eocd + 10))
        let centralDirectorySize = Int(data.readUInt32LE(at: eocd + 12))
        let centralDirectoryOffset = Int(data.readUInt32LE(at: eocd + 16))

        guard centralDirectoryOffset >= 0,
              centralDirectoryOffset + centralDirectorySize <= data.count else {
            throw ZIPError.invalidArchive
        }

        var entries: [ZIPEntry] = []
        entries.reserveCapacity(totalEntries)

        var pos = centralDirectoryOffset
        for _ in 0..<totalEntries {
            guard pos + 46 <= data.count, data.readUInt32LE(at: pos) == 0x02014b50 else {
                throw ZIPError.invalidArchive
            }

            let method = data.readUInt16LE(at: pos + 10)
            let compressedSize = Int(data.readUInt32LE(at: pos + 20))
            let uncompressedSize = Int(data.readUInt32LE(at: pos + 24))
            let fileNameLen = Int(data.readUInt16LE(at: pos + 28))
            let extraLen = Int(data.readUInt16LE(at: pos + 30))
            let commentLen = Int(data.readUInt16LE(at: pos + 32))
            let localOffset = Int(data.readUInt32LE(at: pos + 42))

            let nameStart = pos + 46
            let nameEnd = nameStart + fileNameLen
            guard nameEnd <= data.count else {
                throw ZIPError.invalidArchive
            }

            let nameData = data.subdata(in: nameStart..<nameEnd)
            let path = normalizePath(String(data: nameData, encoding: .utf8) ?? "")

            entries.append(
                ZIPEntry(
                    path: path,
                    compressionMethod: method,
                    compressedSize: compressedSize,
                    uncompressedSize: uncompressedSize,
                    localHeaderOffset: localOffset
                )
            )

            pos = nameEnd + extraLen + commentLen
        }

        return entries
    }

    static func normalizePath(_ path: String) -> String {
        var components: [String] = []
        for part in path.split(separator: "/") {
            if part == "." || part.isEmpty {
                continue
            } else if part == ".." {
                if !components.isEmpty {
                    components.removeLast()
                }
            } else {
                components.append(String(part))
            }
        }
        return components.joined(separator: "/")
    }
}

public enum ZIPBuilder {
    public struct InputEntry: Sendable {
        public let path: String
        public let data: Data
        public let compress: Bool

        public init(path: String, data: Data, compress: Bool = true) {
            self.path = path
            self.data = data
            self.compress = compress
        }
    }

    public static func build(entries: [InputEntry]) -> Data {
        var archive = Data()
        var centralDirectory = Data()

        for entry in entries {
            let nameData = Data(entry.path.utf8)
            let crc = crc32(entry.data)
            let uncompressedSize = UInt32(entry.data.count)

            var method: UInt16 = 0
            var payload = entry.data

            if entry.compress, !entry.data.isEmpty, let deflated = deflateRaw(entry.data), deflated.count < entry.data.count {
                method = 8
                payload = deflated
            }

            let compressedSize = UInt32(payload.count)
            let localOffset = UInt32(archive.count)

            // Local file header
            archive.appendUInt32LE(0x04034b50)
            archive.appendUInt16LE(20) // version needed
            archive.appendUInt16LE(0)  // flags
            archive.appendUInt16LE(method)
            archive.appendUInt16LE(0)  // mod time
            archive.appendUInt16LE(0)  // mod date
            archive.appendUInt32LE(crc)
            archive.appendUInt32LE(compressedSize)
            archive.appendUInt32LE(uncompressedSize)
            archive.appendUInt16LE(UInt16(nameData.count))
            archive.appendUInt16LE(0)  // extra length
            archive.append(nameData)
            archive.append(payload)

            // Central directory header
            centralDirectory.appendUInt32LE(0x02014b50)
            centralDirectory.appendUInt16LE(20) // version made by
            centralDirectory.appendUInt16LE(20) // version needed
            centralDirectory.appendUInt16LE(0)  // flags
            centralDirectory.appendUInt16LE(method)
            centralDirectory.appendUInt16LE(0)  // mod time
            centralDirectory.appendUInt16LE(0)  // mod date
            centralDirectory.appendUInt32LE(crc)
            centralDirectory.appendUInt32LE(compressedSize)
            centralDirectory.appendUInt32LE(uncompressedSize)
            centralDirectory.appendUInt16LE(UInt16(nameData.count))
            centralDirectory.appendUInt16LE(0)  // extra length
            centralDirectory.appendUInt16LE(0)  // comment length
            centralDirectory.appendUInt16LE(0)  // disk number
            centralDirectory.appendUInt16LE(0)  // internal attrs
            centralDirectory.appendUInt32LE(0)  // external attrs
            centralDirectory.appendUInt32LE(localOffset)
            centralDirectory.append(nameData)
        }

        let cdOffset = UInt32(archive.count)
        let cdSize = UInt32(centralDirectory.count)
        archive.append(centralDirectory)

        // End of central directory
        archive.appendUInt32LE(0x06054b50)
        archive.appendUInt16LE(0) // disk
        archive.appendUInt16LE(0) // cd disk
        archive.appendUInt16LE(UInt16(entries.count))
        archive.appendUInt16LE(UInt16(entries.count))
        archive.appendUInt32LE(cdSize)
        archive.appendUInt32LE(cdOffset)
        archive.appendUInt16LE(0) // comment length

        return archive
    }

    private static func deflateRaw(_ data: Data) -> Data? {
        let capacity = max(data.count + 64, 128)
        var destination = Data(count: capacity)

        let encodedCount = data.withUnsafeBytes { srcBuffer -> Int in
            guard let srcPtr = srcBuffer.bindMemory(to: UInt8.self).baseAddress else { return 0 }
            return destination.withUnsafeMutableBytes { dstBuffer -> Int in
                guard let dstPtr = dstBuffer.bindMemory(to: UInt8.self).baseAddress else { return 0 }
                return compression_encode_buffer(
                    dstPtr,
                    capacity,
                    srcPtr,
                    data.count,
                    nil,
                    COMPRESSION_ZLIB
                )
            }
        }

        guard encodedCount > 0 else { return nil }
        destination.removeSubrange(encodedCount..<destination.count)
        return destination
    }

    private static func crc32(_ data: Data) -> UInt32 {
        var crc: UInt32 = 0xFFFF_FFFF
        for byte in data {
            crc ^= UInt32(byte)
            for _ in 0..<8 {
                let mask = (crc & 1) != 0 ? UInt32(0xEDB8_8320) : 0
                crc = (crc >> 1) ^ mask
            }
        }
        return ~crc
    }
}

private extension Data {
    func readUInt16LE(at offset: Int) -> UInt16 {
        UInt16(self[offset]) | (UInt16(self[offset + 1]) << 8)
    }

    func readUInt32LE(at offset: Int) -> UInt32 {
        UInt32(self[offset])
            | (UInt32(self[offset + 1]) << 8)
            | (UInt32(self[offset + 2]) << 16)
            | (UInt32(self[offset + 3]) << 24)
    }

    mutating func appendUInt16LE(_ value: UInt16) {
        append(UInt8(value & 0xFF))
        append(UInt8((value >> 8) & 0xFF))
    }

    mutating func appendUInt32LE(_ value: UInt32) {
        append(UInt8(value & 0xFF))
        append(UInt8((value >> 8) & 0xFF))
        append(UInt8((value >> 16) & 0xFF))
        append(UInt8((value >> 24) & 0xFF))
    }
}
