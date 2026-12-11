import Foundation

public struct BookMetadata: Codable, Sendable, Equatable, Identifiable {
    public let id: UUID
    public var title: String
    public var author: String
    public var language: String?
    public var synopsis: String?
    public var coverImageData: Data?
    public var importedAt: Date

    public init(
        id: UUID = UUID(),
        title: String,
        author: String,
        language: String? = nil,
        synopsis: String? = nil,
        coverImageData: Data? = nil,
        importedAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.author = author
        self.language = language
        self.synopsis = synopsis
        self.coverImageData = coverImageData
        self.importedAt = importedAt
    }
}

public struct StyledRun: Codable, Sendable, Equatable {
    public var text: String
    public var isItalic: Bool
    public var isBold: Bool

    public init(text: String, isItalic: Bool = false, isBold: Bool = false) {
        self.text = text
        self.isItalic = isItalic
        self.isBold = isBold
    }
}

public struct ReaderBlock: Codable, Sendable, Equatable, Identifiable {
    public enum Kind: Codable, Sendable, Equatable {
        case heading(level: Int, text: String)
        case paragraph(runs: [StyledRun])
        case quote(runs: [StyledRun])
        case sceneBreak
    }

    public let id: UUID
    public let kind: Kind

    public init(id: UUID = UUID(), kind: Kind) {
        self.id = id
        self.kind = kind
    }
}

public struct Chapter: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let index: Int
    public let title: String
    public let href: String
    public let blocks: [ReaderBlock]
    public let plainText: String
    public let wordCount: Int

    public init(
        id: String,
        index: Int,
        title: String,
        href: String,
        blocks: [ReaderBlock],
        plainText: String,
        wordCount: Int
    ) {
        self.id = id
        self.index = index
        self.title = title
        self.href = href
        self.blocks = blocks
        self.plainText = plainText
        self.wordCount = wordCount
    }
}

public struct ParsedBook: Sendable, Equatable {
    public let metadata: BookMetadata
    public let chapters: [Chapter]

    public init(metadata: BookMetadata, chapters: [Chapter]) {
        self.metadata = metadata
        self.chapters = chapters
    }
}

public enum MusicVibeMode: String, Codable, Sendable, CaseIterable, Identifiable {
    case dynamic
    case chillLoFi
    case calmAmbient
    case cinematic

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .dynamic: "Dynamic"
        case .chillLoFi: "Chill & Lo-Fi"
        case .calmAmbient: "Calm Ambient"
        case .cinematic: "Cinematic Score"
        }
    }

    public var subtitle: String {
        switch self {
        case .dynamic: "Matches each chapter's full mood and drama"
        case .chillLoFi: "Always mellow with lo-fi beats, soft piano, and warm jazz"
        case .calmAmbient: "Ultra-soft beatless soundscapes and pads for deep focus"
        case .cinematic: "Orchestral film and game soundtracks matched to the story"
        }
    }

    public var sfSymbol: String {
        switch self {
        case .dynamic: "waveform.path.ecg"
        case .chillLoFi: "headphones"
        case .calmAmbient: "cloud.fill"
        case .cinematic: "film.fill"
        }
    }

    public var maxEnergyCap: Double {
        switch self {
        case .dynamic: 1.0
        case .chillLoFi: 0.45
        case .calmAmbient: 0.30
        case .cinematic: 1.0
        }
    }

    public var llmGuidance: String {
        switch self {
        case .dynamic:
            "Match the chapter's natural emotional intensity, from quiet calm to dramatic peaks."
        case .chillLoFi:
            "Keep the music strictly mellow and low-energy at all times (energy <= 45). Even during tense or dramatic scenes, choose chill lo-fi beats, soft felt piano, or moody warm chillhop tinted to the chapter's mood—never loud, harsh, or intense."
        case .calmAmbient:
            "Keep the music ultra-soft, beatless, and peaceful at all times (energy <= 30). Suggest gentle ambient soundscapes, soft pads, or quiet solo piano/strings tinted to the chapter's mood for distraction-free reading."
        case .cinematic:
            "Favor evocative orchestral, film, and video game soundtrack scores that bring the chapter's setting and drama to life."
        }
    }
}

public struct BookMusicPreference: Codable, Sendable, Equatable {
    public var instrumentalOnly: Bool
    public var autoSwitchOnChapterChange: Bool
    public var loopChapterMusic: Bool
    public var styleOverride: String?
    public var vibeMode: MusicVibeMode

    public init(
        instrumentalOnly: Bool = true,
        autoSwitchOnChapterChange: Bool = true,
        loopChapterMusic: Bool = true,
        styleOverride: String? = nil,
        vibeMode: MusicVibeMode = .dynamic
    ) {
        self.instrumentalOnly = instrumentalOnly
        self.autoSwitchOnChapterChange = autoSwitchOnChapterChange
        self.loopChapterMusic = loopChapterMusic
        self.styleOverride = styleOverride
        self.vibeMode = vibeMode
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        instrumentalOnly = try container.decodeIfPresent(Bool.self, forKey: .instrumentalOnly) ?? true
        autoSwitchOnChapterChange = try container.decodeIfPresent(Bool.self, forKey: .autoSwitchOnChapterChange) ?? true
        loopChapterMusic = try container.decodeIfPresent(Bool.self, forKey: .loopChapterMusic) ?? true
        styleOverride = try container.decodeIfPresent(String.self, forKey: .styleOverride)
        vibeMode = try container.decodeIfPresent(MusicVibeMode.self, forKey: .vibeMode) ?? .dynamic
    }
}
