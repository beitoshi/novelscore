import Foundation

public protocol MusicProvider: Sendable {
    var id: String { get }
    var displayName: String { get }

    func isAuthenticated() async -> Bool
    func searchTracks(query: String, instrumentalPreferred: Bool, limit: Int) async throws -> [MusicTrack]
    func play(trackURIs: [String], loopContext: Bool) async throws
    func pause() async throws
    func resume() async throws
    func skipToNext() async throws
    func fetchPlaybackState() async throws -> MusicPlaybackState
    func createPlaylist(
        name: String,
        description: String,
        trackURIs: [String],
        isPublic: Bool
    ) async throws -> CreatedPlaylist
    func wakeUpURL(for trackURI: String) -> URL?
}
