import Foundation
import NovelScoreCore

public struct StoredBook: Codable, Identifiable, Sendable, Equatable {
    public let id: UUID
    public var metadata: BookMetadata
    public var epubFileName: String
    public var lastChapterIndex: Int
    public var lastChapterProgress: Double
    public var bookTone: BookToneProfile?
    public var musicPreference: BookMusicPreference
    public var cachedSoundtracks: [String: ChapterSoundtrack]
    public var exportedPlaylist: CreatedPlaylist?

    public init(
        id: UUID = UUID(),
        metadata: BookMetadata,
        epubFileName: String,
        lastChapterIndex: Int = 0,
        lastChapterProgress: Double = 0.0,
        bookTone: BookToneProfile? = nil,
        musicPreference: BookMusicPreference = BookMusicPreference(),
        cachedSoundtracks: [String: ChapterSoundtrack] = [:],
        exportedPlaylist: CreatedPlaylist? = nil
    ) {
        self.id = id
        self.metadata = metadata
        self.epubFileName = epubFileName
        self.lastChapterIndex = lastChapterIndex
        self.lastChapterProgress = lastChapterProgress
        self.bookTone = bookTone
        self.musicPreference = musicPreference
        self.cachedSoundtracks = cachedSoundtracks
        self.exportedPlaylist = exportedPlaylist
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        metadata = try container.decode(BookMetadata.self, forKey: .metadata)
        epubFileName = try container.decode(String.self, forKey: .epubFileName)
        lastChapterIndex = try container.decodeIfPresent(Int.self, forKey: .lastChapterIndex) ?? 0
        lastChapterProgress = try container.decodeIfPresent(Double.self, forKey: .lastChapterProgress) ?? 0.0
        bookTone = try container.decodeIfPresent(BookToneProfile.self, forKey: .bookTone)
        musicPreference = try container.decodeIfPresent(BookMusicPreference.self, forKey: .musicPreference) ?? BookMusicPreference()
        cachedSoundtracks = try container.decodeIfPresent([String: ChapterSoundtrack].self, forKey: .cachedSoundtracks) ?? [:]
        exportedPlaylist = try container.decodeIfPresent(CreatedPlaylist.self, forKey: .exportedPlaylist)
    }
}

public actor LibraryStore {
    private let fileManager = FileManager.default
    private let rootURL: URL
    private let booksDirectoryURL: URL
    private let indexURL: URL
    private let parser = EPUBParser()

    public init() {
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        self.rootURL = appSupport.appendingPathComponent("NovelScore", isDirectory: true)
        self.booksDirectoryURL = rootURL.appendingPathComponent("Books", isDirectory: true)
        self.indexURL = rootURL.appendingPathComponent("library.json")
        try? fileManager.createDirectory(at: booksDirectoryURL, withIntermediateDirectories: true)
    }

    public func loadBooks() -> [StoredBook] {
        guard let data = try? Data(contentsOf: indexURL),
              let decoded = try? JSONDecoder().decode([StoredBook].self, from: data) else {
            return []
        }
        return decoded.sorted { $0.metadata.importedAt > $1.metadata.importedAt }
    }

    public func saveBooks(_ books: [StoredBook]) {
        try? fileManager.createDirectory(at: rootURL, withIntermediateDirectories: true)
        if let data = try? JSONEncoder().encode(books) {
            try? data.write(to: indexURL, options: .atomic)
        }
    }

    public func importEPUB(from securityScopedURL: URL) throws -> (StoredBook, ParsedBook) {
        let didStart = securityScopedURL.startAccessingSecurityScopedResource()
        defer {
            if didStart {
                securityScopedURL.stopAccessingSecurityScopedResource()
            }
        }

        let data = try Data(contentsOf: securityScopedURL)
        return try importEPUBData(data, fallbackTitle: securityScopedURL.deletingPathExtension().lastPathComponent)
    }

    public func importSampleBook() throws -> (StoredBook, ParsedBook) {
        let data = SampleBookFactory.makeSampleEPUBData()
        return try importEPUBData(data, fallbackTitle: "The Lantern Keeper's Ledger")
    }

    private func importEPUBData(_ data: Data, fallbackTitle: String) throws -> (StoredBook, ParsedBook) {
        let parsed = try parser.parse(data: data, fallbackTitle: fallbackTitle)
        let fileName = "\(parsed.metadata.id.uuidString).epub"
        let destination = booksDirectoryURL.appendingPathComponent(fileName)
        try fileManager.createDirectory(at: booksDirectoryURL, withIntermediateDirectories: true)
        try data.write(to: destination, options: .atomic)

        let stored = StoredBook(
            id: parsed.metadata.id,
            metadata: parsed.metadata,
            epubFileName: fileName
        )
        return (stored, parsed)
    }

    public func loadParsedBook(for stored: StoredBook) throws -> ParsedBook {
        let fileURL = booksDirectoryURL.appendingPathComponent(stored.epubFileName)
        return try parser.parse(url: fileURL)
    }

    public func deleteBook(_ stored: StoredBook) {
        let fileURL = booksDirectoryURL.appendingPathComponent(stored.epubFileName)
        try? fileManager.removeItem(at: fileURL)
    }
}
