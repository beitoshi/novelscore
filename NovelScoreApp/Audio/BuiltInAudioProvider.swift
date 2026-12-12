import AVFoundation
import Foundation
import MediaPlayer
import NovelScoreCore

public final class BuiltInAudioProvider: MusicProvider, @unchecked Sendable {
    public let id: String = "builtin"
    public let displayName: String = "Built-In Library"

    private let coordinator: BuiltInPlayerCoordinator

    public init() {
        self.coordinator = BuiltInPlayerCoordinator()
    }

    public func isAuthenticated() async -> Bool {
        true
    }

    public func searchTracks(query: String, instrumentalPreferred: Bool, limit: Int) async throws -> [NovelScoreCore.MusicTrack] {
        BuiltInCatalog.search(query: query, limit: limit)
    }

    public func play(trackURIs: [String], loopContext: Bool) async throws {
        try await coordinator.play(trackURIs: trackURIs, loopContext: loopContext)
    }

    public func pause() async throws {
        await coordinator.pause()
    }

    public func resume() async throws {
        try await coordinator.resume()
    }

    public func skipToNext() async throws {
        try await coordinator.skipToNext()
    }

    public func fetchPlaybackState() async throws -> MusicPlaybackState {
        await coordinator.fetchPlaybackState()
    }

    public func createPlaylist(
        name: String,
        description: String,
        trackURIs: [String],
        isPublic: Bool
    ) async throws -> CreatedPlaylist {
        throw MusicProviderError.unsupported("Built-in library plays directly on device without external playlists.")
    }

    public func wakeUpURL(for trackURI: String) -> URL? {
        nil
    }
}

@MainActor
private final class BuiltInPlayerCoordinator: NSObject, AVAudioPlayerDelegate {
    private var activePlayer: AVAudioPlayer?
    private var fadingOutPlayer: AVAudioPlayer?
    private var fadeStopTask: Task<Void, Never>?

    private var queue: [BuiltInCatalog.Entry] = []
    private var currentIndex: Int = 0
    private var loopContext: Bool = true
    private var remoteCommandsConfigured = false

    private let crossfadeDuration: TimeInterval = 1.5

    nonisolated override init() {
        super.init()
    }

    func play(trackURIs: [String], loopContext: Bool) throws {
        let resolvedQueue = trackURIs.compactMap { BuiltInCatalog.entry(forURI: $0) }
        guard let first = resolvedQueue.first else {
            throw MusicProviderError.playbackFailed("No matching built-in track found.")
        }

        // If already playing the exact same track, just ensure it's playing.
        if let activePlayer,
           let current = currentEntry,
           current.uri == first.uri {
            self.queue = resolvedQueue
            self.currentIndex = 0
            self.loopContext = loopContext
            activePlayer.numberOfLoops = (loopContext && resolvedQueue.count == 1) ? -1 : 0
            if !activePlayer.isPlaying {
                try configureAudioSession()
                activePlayer.play()
                updateNowPlayingInfo()
            }
            return
        }

        self.queue = resolvedQueue
        self.currentIndex = 0
        self.loopContext = loopContext

        try startTrack(first, shouldCrossfade: activePlayer != nil)
    }

    func pause() {
        activePlayer?.pause()
        updateNowPlayingInfo()
    }

    func resume() throws {
        guard let activePlayer else { return }
        try configureAudioSession()
        activePlayer.play()
        updateNowPlayingInfo()
    }

    func skipToNext() throws {
        guard !queue.isEmpty else { return }
        currentIndex = (currentIndex + 1) % queue.count
        try startTrack(queue[currentIndex], shouldCrossfade: activePlayer != nil)
    }

    func fetchPlaybackState() -> MusicPlaybackState {
        let track = currentEntry?.toMusicTrack()
        let isPlaying = activePlayer?.isPlaying ?? false
        let progressMs = Int((activePlayer?.currentTime ?? 0) * 1000)
        let durationMs = Int((activePlayer?.duration ?? 0) * 1000)
        return MusicPlaybackState(
            isPlaying: isPlaying,
            currentTrack: track,
            progressMs: progressMs,
            durationMs: durationMs > 0 ? durationMs : (currentEntry?.durationMs ?? 0),
            activeDeviceName: "Built-In Audio"
        )
    }

    // MARK: - AVAudioPlayerDelegate

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        guard flag else { return }
        Task { @MainActor [weak self] in
            guard let self, self.activePlayer === player, !self.queue.isEmpty else { return }
            if self.queue.count > 1 || self.loopContext {
                try? self.skipToNext()
            } else {
                self.updateNowPlayingInfo()
            }
        }
    }

    // MARK: - Private

    private var currentEntry: BuiltInCatalog.Entry? {
        guard queue.indices.contains(currentIndex) else { return nil }
        return queue[currentIndex]
    }

    private func startTrack(_ entry: BuiltInCatalog.Entry, shouldCrossfade: Bool) throws {
        try configureAudioSession()
        configureRemoteCommandsIfNeeded()

        guard let url = Bundle.main.url(forResource: entry.resourceName, withExtension: "m4a")
            ?? Bundle.main.url(forResource: entry.resourceName, withExtension: "m4a", subdirectory: "Audio")
        else {
            throw MusicProviderError.playbackFailed("Missing bundled audio resource: \(entry.resourceName).m4a")
        }

        let newPlayer = try AVAudioPlayer(contentsOf: url)
        newPlayer.delegate = self
        newPlayer.numberOfLoops = (loopContext && queue.count == 1) ? -1 : 0
        newPlayer.prepareToPlay()

        fadeStopTask?.cancel()
        fadingOutPlayer?.stop()
        fadingOutPlayer = nil

        if shouldCrossfade, let oldPlayer = activePlayer, oldPlayer.isPlaying {
            newPlayer.volume = 0.0
            newPlayer.play()
            newPlayer.setVolume(1.0, fadeDuration: crossfadeDuration)
            oldPlayer.setVolume(0.0, fadeDuration: crossfadeDuration)
            fadingOutPlayer = oldPlayer

            fadeStopTask = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(self?.crossfadeDuration ?? 1.5 + 0.1))
                guard !Task.isCancelled else { return }
                self?.fadingOutPlayer?.stop()
                self?.fadingOutPlayer = nil
            }
        } else {
            activePlayer?.stop()
            newPlayer.volume = 1.0
            newPlayer.play()
        }

        activePlayer = newPlayer
        updateNowPlayingInfo()
    }

    private func configureAudioSession() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback, mode: .default, options: [])
        try session.setActive(true)
    }

    private func configureRemoteCommandsIfNeeded() {
        guard !remoteCommandsConfigured else { return }
        remoteCommandsConfigured = true

        let commandCenter = MPRemoteCommandCenter.shared()
        commandCenter.playCommand.isEnabled = true
        commandCenter.playCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                try? self?.resume()
            }
            return .success
        }

        commandCenter.pauseCommand.isEnabled = true
        commandCenter.pauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                self?.pause()
            }
            return .success
        }

        commandCenter.nextTrackCommand.isEnabled = true
        commandCenter.nextTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                try? self?.skipToNext()
            }
            return .success
        }
    }

    private func updateNowPlayingInfo() {
        guard let entry = currentEntry else {
            MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
            return
        }

        var info: [String: Any] = [
            MPMediaItemPropertyTitle: entry.title,
            MPMediaItemPropertyArtist: entry.composer,
            MPMediaItemPropertyAlbumTitle: "NovelScore Built-In (\(entry.licenseName))",
            MPMediaItemPropertyPlaybackDuration: activePlayer?.duration ?? Double(entry.durationMs) / 1000.0,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: activePlayer?.currentTime ?? 0,
            MPNowPlayingInfoPropertyPlaybackRate: (activePlayer?.isPlaying ?? false) ? 1.0 : 0.0
        ]
        if let duration = activePlayer?.duration, duration > 0 {
            info[MPMediaItemPropertyPlaybackDuration] = duration
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }
}
