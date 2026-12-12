import Foundation

public struct TrackAttribution: Codable, Sendable, Equatable, Hashable {
    public let composer: String
    public let sourceName: String
    public let sourceURL: URL
    public let licenseName: String
    public let licenseURL: URL
    public let noticeText: String

    public init(
        composer: String,
        sourceName: String,
        sourceURL: URL,
        licenseName: String,
        licenseURL: URL,
        noticeText: String
    ) {
        self.composer = composer
        self.sourceName = sourceName
        self.sourceURL = sourceURL
        self.licenseName = licenseName
        self.licenseURL = licenseURL
        self.noticeText = noticeText
    }
}

public struct MusicTrack: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let uri: String
    public let title: String
    public let artist: String
    public let album: String
    public let artworkURL: URL?
    public let durationMs: Int
    public let providerID: String
    public let attribution: TrackAttribution?

    public init(
        id: String,
        uri: String,
        title: String,
        artist: String,
        album: String,
        artworkURL: URL? = nil,
        durationMs: Int,
        providerID: String,
        attribution: TrackAttribution? = nil
    ) {
        self.id = id
        self.uri = uri
        self.title = title
        self.artist = artist
        self.album = album
        self.artworkURL = artworkURL
        self.durationMs = durationMs
        self.providerID = providerID
        self.attribution = attribution
    }
}

public struct ChapterSoundtrack: Codable, Sendable, Equatable {
    public let chapterID: String
    public var mood: ChapterMoodAnalysis
    public var tracks: [MusicTrack]
    public var selectedTrackIndex: Int
    public var isUserPinned: Bool
    public var generatedAt: Date

    public init(
        chapterID: String,
        mood: ChapterMoodAnalysis,
        tracks: [MusicTrack],
        selectedTrackIndex: Int = 0,
        isUserPinned: Bool = false,
        generatedAt: Date = Date()
    ) {
        self.chapterID = chapterID
        self.mood = mood
        self.tracks = tracks
        self.selectedTrackIndex = selectedTrackIndex
        self.isUserPinned = isUserPinned
        self.generatedAt = generatedAt
    }

    public var selectedTrack: MusicTrack? {
        guard tracks.indices.contains(selectedTrackIndex) else {
            return tracks.first
        }
        return tracks[selectedTrackIndex]
    }

    public func matchesProvider(_ providerID: String) -> Bool {
        guard !tracks.isEmpty else { return false }
        return tracks.allSatisfy { $0.providerID == providerID }
    }
}

public struct MusicPlaybackState: Sendable, Equatable {
    public var isPlaying: Bool
    public var currentTrack: MusicTrack?
    public var progressMs: Int
    public var durationMs: Int
    public var activeDeviceName: String?

    public init(
        isPlaying: Bool = false,
        currentTrack: MusicTrack? = nil,
        progressMs: Int = 0,
        durationMs: Int = 0,
        activeDeviceName: String? = nil
    ) {
        self.isPlaying = isPlaying
        self.currentTrack = currentTrack
        self.progressMs = progressMs
        self.durationMs = durationMs
        self.activeDeviceName = activeDeviceName
    }
}

public struct CreatedPlaylist: Codable, Sendable, Equatable {
    public let id: String
    public let name: String
    public let uri: String
    public let externalURL: URL?
    public let trackCount: Int

    public init(
        id: String,
        name: String,
        uri: String,
        externalURL: URL? = nil,
        trackCount: Int
    ) {
        self.id = id
        self.name = name
        self.uri = uri
        self.externalURL = externalURL
        self.trackCount = trackCount
    }
}

public enum MusicProviderError: Error, LocalizedError, Sendable, Equatable {
    case notAuthenticated
    case missingClientID
    case noActiveDevice(wakeTrackURI: String?)
    case premiumRequired
    case rateLimited(retryAfterSeconds: Int?)
    case apiError(statusCode: Int, message: String)
    case invalidResponse
    case cancelled
    case playbackFailed(String)
    case unsupported(String)

    public var errorDescription: String? {
        switch self {
        case .notAuthenticated:
            "Not connected to Spotify. Connect your account in Settings."
        case .missingClientID:
            "Spotify Client ID is missing. Add it in Settings to connect."
        case .noActiveDevice:
            "No active Spotify device found. Tap Wake Spotify to start playback."
        case .premiumRequired:
            "Spotify Premium is required to control playback."
        case .rateLimited(let retry):
            if let retry {
                "Spotify rate limit reached. Try again in \(retry)s."
            } else {
                "Spotify rate limit reached. Please wait a moment."
            }
        case .apiError(let statusCode, let message):
            "Spotify API error (\(statusCode)): \(message)"
        case .invalidResponse:
            "Received an unexpected response from the music provider."
        case .cancelled:
            "Operation was cancelled."
        case .playbackFailed(let message), .unsupported(let message):
            message
        }
    }
}
