import Foundation

public final class SpotifyWebAPIClient: MusicProvider, @unchecked Sendable {
    public let id = "spotify"
    public let displayName = "Spotify"

    private let authManager: SpotifyAuthManager
    private let httpClient: HTTPClient

    public init(authManager: SpotifyAuthManager, httpClient: HTTPClient = URLSessionHTTPClient()) {
        self.authManager = authManager
        self.httpClient = httpClient
    }

    public func isAuthenticated() async -> Bool {
        await authManager.isAuthenticated()
    }

    public func searchTracks(query: String, instrumentalPreferred: Bool, limit: Int) async throws -> [MusicTrack] {
        let clampedLimit = min(max(limit, 1), 10) // Feb 2026 Spotify Dev Mode cap
        var components = URLComponents(string: "https://api.spotify.com/v1/search")!
        components.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "type", value: "track"),
            URLQueryItem(name: "limit", value: String(clampedLimit))
        ]

        let data = try await authorizedRequest(url: components.url!, method: "GET")
        let decoded = try JSONDecoder().decode(SearchResponse.self, from: data)
        let tracks = decoded.tracks.items.map { item in
            MusicTrack(
                id: item.id,
                uri: item.uri,
                title: item.name,
                artist: item.artists.map(\.name).joined(separator: ", "),
                album: item.album.name,
                artworkURL: item.album.images.first.flatMap { URL(string: $0.url) },
                durationMs: item.durationMs,
                providerID: id
            )
        }

        if instrumentalPreferred {
            return tracks.sorted { scoreInstrumental($0) > scoreInstrumental($1) }
        }
        return tracks
    }

    public func play(trackURIs: [String], loopContext: Bool) async throws {
        guard !trackURIs.isEmpty else { return }
        let deviceID = try? await preferredDeviceID()

        var components = URLComponents(string: "https://api.spotify.com/v1/me/player/play")!
        if let deviceID {
            components.queryItems = [URLQueryItem(name: "device_id", value: deviceID)]
        }

        let body = try JSONEncoder().encode(["uris": trackURIs])
        do {
            _ = try await authorizedRequest(url: components.url!, method: "PUT", body: body)
        } catch let error as MusicProviderError {
            if case .noActiveDevice = error {
                throw MusicProviderError.noActiveDevice(wakeTrackURI: trackURIs.first)
            }
            throw error
        }

        if loopContext {
            var repeatComponents = URLComponents(string: "https://api.spotify.com/v1/me/player/repeat")!
            var items = [URLQueryItem(name: "state", value: "context")]
            if let deviceID {
                items.append(URLQueryItem(name: "device_id", value: deviceID))
            }
            repeatComponents.queryItems = items
            _ = try? await authorizedRequest(url: repeatComponents.url!, method: "PUT")
        }
    }

    public func pause() async throws {
        let deviceID = try? await preferredDeviceID()
        var components = URLComponents(string: "https://api.spotify.com/v1/me/player/pause")!
        if let deviceID {
            components.queryItems = [URLQueryItem(name: "device_id", value: deviceID)]
        }
        _ = try await authorizedRequest(url: components.url!, method: "PUT")
    }

    public func resume() async throws {
        let deviceID = try? await preferredDeviceID()
        var components = URLComponents(string: "https://api.spotify.com/v1/me/player/play")!
        if let deviceID {
            components.queryItems = [URLQueryItem(name: "device_id", value: deviceID)]
        }
        _ = try await authorizedRequest(url: components.url!, method: "PUT")
    }

    public func skipToNext() async throws {
        let url = URL(string: "https://api.spotify.com/v1/me/player/next")!
        _ = try await authorizedRequest(url: url, method: "POST")
    }

    public func fetchPlaybackState() async throws -> MusicPlaybackState {
        let url = URL(string: "https://api.spotify.com/v1/me/player")!
        let data = try await authorizedRequest(url: url, method: "GET", allowEmpty204: true)
        if data.isEmpty {
            return MusicPlaybackState()
        }

        let decoded = try JSONDecoder().decode(PlayerStateResponse.self, from: data)
        let track: MusicTrack? = decoded.item.flatMap { item in
            guard let itemID = item.id,
                  let uri = item.uri,
                  let title = item.name else {
                return nil
            }
            return MusicTrack(
                id: itemID,
                uri: uri,
                title: title,
                artist: (item.artists ?? []).map(\.name).joined(separator: ", "),
                album: item.album?.name ?? "",
                artworkURL: item.album?.images.first.flatMap { URL(string: $0.url) },
                durationMs: item.durationMs ?? 0,
                providerID: id
            )
        }

        return MusicPlaybackState(
            isPlaying: decoded.isPlaying,
            currentTrack: track,
            progressMs: decoded.progressMs ?? 0,
            durationMs: track?.durationMs ?? 0,
            activeDeviceName: decoded.device?.name
        )
    }

    public func createPlaylist(
        name: String,
        description: String,
        trackURIs: [String],
        isPublic: Bool
    ) async throws -> CreatedPlaylist {
        // Feb 2026: POST /v1/me/playlists
        let createURL = URL(string: "https://api.spotify.com/v1/me/playlists")!
        let createPayload = CreatePlaylistPayload(name: name, description: description, public: isPublic)
        let createData = try await authorizedRequest(
            url: createURL,
            method: "POST",
            body: try JSONEncoder().encode(createPayload)
        )
        let playlist = try JSONDecoder().decode(CreatePlaylistResponse.self, from: createData)

        // Feb 2026: POST /v1/playlists/{id}/items (max 100 URIs per request)
        var index = 0
        while index < trackURIs.count {
            let end = min(index + 100, trackURIs.count)
            let batch = Array(trackURIs[index..<end])
            let itemsURL = URL(string: "https://api.spotify.com/v1/playlists/\(playlist.id)/items")!
            let itemsBody = try JSONEncoder().encode(["uris": batch])
            _ = try await authorizedRequest(url: itemsURL, method: "POST", body: itemsBody)
            index = end
        }

        return CreatedPlaylist(
            id: playlist.id,
            name: playlist.name,
            uri: playlist.uri,
            externalURL: playlist.externalUrls?.spotify.flatMap { URL(string: $0) },
            trackCount: trackURIs.count
        )
    }

    public func wakeUpURL(for trackURI: String) -> URL? {
        URL(string: trackURI)
    }

    // MARK: - Helpers

    private func preferredDeviceID() async throws -> String? {
        let url = URL(string: "https://api.spotify.com/v1/me/player/devices")!
        let data = try await authorizedRequest(url: url, method: "GET")
        let decoded = try JSONDecoder().decode(DevicesResponse.self, from: data)
        if let active = decoded.devices.first(where: { $0.isActive }) {
            return active.id
        }
        if let smartphone = decoded.devices.first(where: { $0.type.lowercased() == "smartphone" }) {
            return smartphone.id
        }
        return decoded.devices.first?.id
    }

    private func authorizedRequest(
        url: URL,
        method: String,
        body: Data? = nil,
        allowEmpty204: Bool = false,
        didRetryAuth: Bool = false
    ) async throws -> Data {
        let token = try await authManager.validAccessToken()
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        if let body {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = body
        }

        let (data, response) = try await httpClient.data(for: request)

        if response.statusCode == 401 && !didRetryAuth {
            _ = try await authManager.refreshAccessToken()
            return try await authorizedRequest(
                url: url,
                method: method,
                body: body,
                allowEmpty204: allowEmpty204,
                didRetryAuth: true
            )
        }

        if allowEmpty204 && response.statusCode == 204 {
            return Data()
        }

        guard (200...299).contains(response.statusCode) else {
            throw mapAPIError(statusCode: response.statusCode, data: data, response: response)
        }

        return data
    }

    private func mapAPIError(statusCode: Int, data: Data, response: HTTPURLResponse) -> MusicProviderError {
        let bodyString = String(data: data, encoding: .utf8) ?? ""
        if statusCode == 429 {
            let retryAfter = response.value(forHTTPHeaderField: "Retry-After").flatMap(Int.init)
            return .rateLimited(retryAfterSeconds: retryAfter)
        }
        if statusCode == 404 || bodyString.contains("NO_ACTIVE_DEVICE") {
            return .noActiveDevice(wakeTrackURI: nil)
        }
        if statusCode == 403 && bodyString.contains("PREMIUM_REQUIRED") {
            return .premiumRequired
        }
        return .apiError(statusCode: statusCode, message: bodyString.isEmpty ? "HTTP \(statusCode)" : bodyString)
    }

    private func scoreInstrumental(_ track: MusicTrack) -> Int {
        let combined = "\(track.title) \(track.album) \(track.artist)".lowercased()
        var score = 0
        let positives = ["instrumental", "score", "soundtrack", "ambient", "piano", "cello", "strings", "orchestra", "cinematic", "lo-fi", "lofi", "chill", "calm", "soft", "study"]
        let negatives = ["karaoke", "ringtone", "8-bit", "tribute", "acapella", "sped up"]
        for word in positives where combined.contains(word) { score += 2 }
        for word in negatives where combined.contains(word) { score -= 5 }
        return score
    }

    // MARK: - DTOs

    private struct SearchResponse: Decodable {
        let tracks: TrackPage
        struct TrackPage: Decodable {
            let items: [TrackItem]
        }
    }

    private struct TrackItem: Decodable {
        let id: String
        let uri: String
        let name: String
        let durationMs: Int
        let artists: [Artist]
        let album: Album

        enum CodingKeys: String, CodingKey {
            case id, uri, name, artists, album
            case durationMs = "duration_ms"
        }

        struct Artist: Decodable { let name: String }
        struct Album: Decodable {
            let name: String
            let images: [Image]
            struct Image: Decodable { let url: String }
        }
    }

    private struct DevicesResponse: Decodable {
        let devices: [Device]
        struct Device: Decodable {
            let id: String?
            let name: String
            let type: String
            let isActive: Bool
            enum CodingKeys: String, CodingKey {
                case id, name, type
                case isActive = "is_active"
            }
        }
    }

    private struct PlayerStateResponse: Decodable {
        let isPlaying: Bool
        let progressMs: Int?
        let item: PlayerItem?
        let device: DevicesResponse.Device?

        enum CodingKeys: String, CodingKey {
            case isPlaying = "is_playing"
            case progressMs = "progress_ms"
            case item, device
        }

        struct PlayerItem: Decodable {
            let id: String?
            let uri: String?
            let name: String?
            let durationMs: Int?
            let artists: [TrackItem.Artist]?
            let album: TrackItem.Album?

            enum CodingKeys: String, CodingKey {
                case id, uri, name, artists, album
                case durationMs = "duration_ms"
            }
        }
    }

    private struct CreatePlaylistPayload: Encodable {
        let name: String
        let description: String
        let `public`: Bool
    }

    private struct CreatePlaylistResponse: Decodable {
        let id: String
        let name: String
        let uri: String
        let externalUrls: ExternalURLs?

        enum CodingKeys: String, CodingKey {
            case id, name, uri
            case externalUrls = "external_urls"
        }

        struct ExternalURLs: Decodable {
            let spotify: String?
        }
    }
}
