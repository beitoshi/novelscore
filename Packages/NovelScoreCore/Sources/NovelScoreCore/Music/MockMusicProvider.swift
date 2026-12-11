import Foundation

public actor MockMusicProvider: MusicProvider {
    public nonisolated let id = "demo"
    public nonisolated let displayName = "Demo Soundtrack"

    private var state = MusicPlaybackState()
    private var catalog: [MusicTrack] = [
        MusicTrack(id: "demo-cozy-1", uri: "spotify:track:demo-cozy-1", title: "Rain on Cedar Glass", artist: "Clara & The Felt Piano", album: "Bookshop Ambience", durationMs: 198_000, providerID: "demo"),
        MusicTrack(id: "demo-cozy-2", uri: "spotify:track:demo-cozy-2", title: "Kettle & Hearth", artist: "Nordic Lo-Fi Ensemble", album: "Warm Evenings", durationMs: 176_000, providerID: "demo"),
        MusicTrack(id: "demo-myst-1", uri: "spotify:track:demo-myst-1", title: "Gaslight in the Fog", artist: "Noir Cello Quartet", album: "Midnight Alleys", durationMs: 214_000, providerID: "demo"),
        MusicTrack(id: "demo-myst-2", uri: "spotify:track:demo-myst-2", title: "Footsteps on Cobblestone", artist: "Shadow & Strings", album: "The Ledger", durationMs: 205_000, providerID: "demo"),
        MusicTrack(id: "demo-epic-1", uri: "spotify:track:demo-epic-1", title: "Beacon at Iron Point", artist: "North Sea Orchestra", album: "Tempest Score", durationMs: 242_000, providerID: "demo"),
        MusicTrack(id: "demo-epic-2", uri: "spotify:track:demo-epic-2", title: "Granite & Thunder", artist: "Cinematic Brass", album: "Stormfront", durationMs: 229_000, providerID: "demo"),
        MusicTrack(id: "demo-serene-1", uri: "spotify:track:demo-serene-1", title: "Stillness at Dawn", artist: "Ambient Horizon", album: "Quiet Pages", durationMs: 185_000, providerID: "demo"),
        MusicTrack(id: "demo-rom-1", uri: "spotify:track:demo-rom-1", title: "Letters by Candlelight", artist: "String Serenade", album: "Tender Chapters", durationMs: 195_000, providerID: "demo")
    ]

    public init() {}

    public func isAuthenticated() async -> Bool { true }

    public func searchTracks(query: String, instrumentalPreferred: Bool, limit: Int) async throws -> [MusicTrack] {
        let lower = query.lowercased()
        let matched = catalog.filter { track in
            if lower.contains("cozy") || lower.contains("rain") || lower.contains("hearth") {
                return track.id.contains("cozy")
            }
            if lower.contains("mysterious") || lower.contains("fog") || lower.contains("noir") || lower.contains("tense") {
                return track.id.contains("myst")
            }
            if lower.contains("epic") || lower.contains("storm") || lower.contains("ominous") || lower.contains("orchestral") {
                return track.id.contains("epic")
            }
            if lower.contains("romantic") {
                return track.id.contains("rom")
            }
            return true
        }
        let pool = matched.isEmpty ? catalog : matched
        return Array(pool.prefix(max(1, limit)))
    }

    public func play(trackURIs: [String], loopContext: Bool) async throws {
        guard let firstURI = trackURIs.first else { return }
        let track = catalog.first(where: { $0.uri == firstURI }) ?? catalog.first
        state.isPlaying = true
        state.currentTrack = track
        state.durationMs = track?.durationMs ?? 180_000
        state.progressMs = 0
        state.activeDeviceName = "Demo Mode (Simulated)"
    }

    public func pause() async throws {
        state.isPlaying = false
    }

    public func resume() async throws {
        state.isPlaying = true
    }

    public func skipToNext() async throws {
        guard let current = state.currentTrack,
              let idx = catalog.firstIndex(where: { $0.id == current.id }) else {
            state.currentTrack = catalog.first
            return
        }
        let next = catalog[(idx + 1) % catalog.count]
        state.currentTrack = next
        state.durationMs = next.durationMs
        state.progressMs = 0
    }

    public func fetchPlaybackState() async throws -> MusicPlaybackState {
        state
    }

    public func createPlaylist(
        name: String,
        description: String,
        trackURIs: [String],
        isPublic: Bool
    ) async throws -> CreatedPlaylist {
        CreatedPlaylist(
            id: "demo-playlist-\(UUID().uuidString.prefix(8))",
            name: name,
            uri: "spotify:playlist:demo",
            externalURL: URL(string: "https://open.spotify.com"),
            trackCount: trackURIs.count
        )
    }

    public nonisolated func wakeUpURL(for trackURI: String) -> URL? {
        URL(string: trackURI)
    }
}
