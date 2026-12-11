import Foundation
import Testing
@testable import NovelScoreCore

private final class MockHTTPClient: HTTPClient, @unchecked Sendable {
    var recordedRequests: [URLRequest] = []
    var handler: @Sendable (URLRequest) throws -> (Data, HTTPURLResponse)

    init(handler: @escaping @Sendable (URLRequest) throws -> (Data, HTTPURLResponse)) {
        self.handler = handler
    }

    func data(for request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        recordedRequests.append(request)
        return try handler(request)
    }
}

@Suite("Spotify Client & PKCE Tests")
struct SpotifyClientTests {
    @Test("PKCE code challenge and authorize URL generation")
    func pkceAndAuthorizeURL() async throws {
        let verifier = PKCEGenerator.generateCodeVerifier()
        #expect(verifier.count == 64)
        let challenge = PKCEGenerator.codeChallenge(for: verifier)
        #expect(!challenge.contains("="))
        #expect(!challenge.contains("+"))
        #expect(!challenge.contains("/"))

        let authManager = SpotifyAuthManager(
            configuration: SpotifyConfiguration(clientID: "test-client-id"),
            tokenStore: InMemoryTokenStore()
        )
        let url = try await authManager.buildAuthorizeURL(state: "state123", codeVerifier: verifier)
        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        let items = Dictionary(uniqueKeysWithValues: (components?.queryItems ?? []).map { ($0.name, $0.value ?? "") })
        #expect(items["client_id"] == "test-client-id")
        #expect(items["code_challenge_method"] == "S256")
        #expect(items["state"] == "state123")
    }

    @Test("Search clamps limit to 10 and ranks instrumental tracks higher")
    func searchClampsAndRanks() async throws {
        let tokenStore = InMemoryTokenStore(
            tokens: SpotifyTokens(accessToken: "valid-token", refreshToken: "ref", expiresAt: Date().addingTimeInterval(3600))
        )
        let json = """
        {
          "tracks": {
            "items": [
              {
                "id": "t1",
                "uri": "spotify:track:t1",
                "name": "Song (Karaoke Version)",
                "duration_ms": 180000,
                "artists": [{"name": "Cover Band"}],
                "album": {"name": "Karaoke Hits", "images": []}
              },
              {
                "id": "t2",
                "uri": "spotify:track:t2",
                "name": "Rainy Piano",
                "duration_ms": 200000,
                "artists": [{"name": "Composer"}],
                "album": {"name": "Ambient Soundtrack", "images": []}
              }
            ]
          }
        }
        """

        let mockHTTP = MockHTTPClient { req in
            let response = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (Data(json.utf8), response)
        }

        let auth = SpotifyAuthManager(
            configuration: SpotifyConfiguration(clientID: "cid"),
            tokenStore: tokenStore,
            httpClient: mockHTTP
        )
        let client = SpotifyWebAPIClient(authManager: auth, httpClient: mockHTTP)
        let tracks = try await client.searchTracks(query: "rainy piano", instrumentalPreferred: true, limit: 25)

        #expect(tracks.count == 2)
        #expect(tracks.first?.id == "t2")
        let query = mockHTTP.recordedRequests.first?.url?.query ?? ""
        #expect(query.contains("limit=10"))
    }

    @Test("Create playlist uses Feb 2026 /me/playlists and /playlists/{id}/items endpoints")
    func createPlaylistUsesUpdatedEndpoints() async throws {
        let tokenStore = InMemoryTokenStore(
            tokens: SpotifyTokens(accessToken: "valid-token", refreshToken: "ref", expiresAt: Date().addingTimeInterval(3600))
        )
        let mockHTTP = MockHTTPClient { req in
            let path = req.url?.path ?? ""
            let response = HTTPURLResponse(url: req.url!, statusCode: 201, httpVersion: nil, headerFields: nil)!
            if path == "/v1/me/playlists" {
                let body = #"{"id":"pl123","name":"Book Score","uri":"spotify:playlist:pl123","external_urls":{"spotify":"https://open.spotify.com/playlist/pl123"}}"#
                return (Data(body.utf8), response)
            } else {
                return (Data(#"{"snapshot_id":"snap1"}"#.utf8), response)
            }
        }

        let auth = SpotifyAuthManager(
            configuration: SpotifyConfiguration(clientID: "cid"),
            tokenStore: tokenStore,
            httpClient: mockHTTP
        )
        let client = SpotifyWebAPIClient(authManager: auth, httpClient: mockHTTP)
        let playlist = try await client.createPlaylist(
            name: "Book Score",
            description: "Soundtrack",
            trackURIs: ["spotify:track:1", "spotify:track:2"],
            isPublic: false
        )

        #expect(playlist.id == "pl123")
        #expect(playlist.trackCount == 2)
        let paths = mockHTTP.recordedRequests.compactMap { $0.url?.path }
        #expect(paths == ["/v1/me/playlists", "/v1/playlists/pl123/items"])
    }

    @Test("fetchPlaybackState decodes live player state and resume sends PUT /me/player/play without restarting URIs")
    func fetchPlaybackStateAndResume() async throws {
        let tokenStore = InMemoryTokenStore(
            tokens: SpotifyTokens(accessToken: "valid-token", refreshToken: "ref", expiresAt: Date().addingTimeInterval(3600))
        )
        let mockHTTP = MockHTTPClient { req in
            let path = req.url?.path ?? ""
            let response = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            if path == "/v1/me/player" {
                let body = """
                {
                  "is_playing": true,
                  "progress_ms": 42000,
                  "device": { "id": null, "name": "iPhone", "type": "Smartphone", "is_active": true },
                  "item": {
                    "id": "track-99",
                    "uri": "spotify:track:track-99",
                    "name": "Midnight Rain",
                    "duration_ms": 185000,
                    "artists": [{"name": "Ambient Artist"}],
                    "album": {"name": "Nightfall", "images": []}
                  }
                }
                """
                return (Data(body.utf8), response)
            } else if path == "/v1/me/player/devices" {
                let body = #"{"devices":[{"id":"dev-1","name":"iPhone","type":"Smartphone","is_active":true}]}"#
                return (Data(body.utf8), response)
            } else {
                let empty = HTTPURLResponse(url: req.url!, statusCode: 204, httpVersion: nil, headerFields: nil)!
                return (Data(), empty)
            }
        }

        let auth = SpotifyAuthManager(
            configuration: SpotifyConfiguration(clientID: "cid"),
            tokenStore: tokenStore,
            httpClient: mockHTTP
        )
        let client = SpotifyWebAPIClient(authManager: auth, httpClient: mockHTTP)
        let state = try await client.fetchPlaybackState()

        #expect(state.isPlaying == true)
        #expect(state.progressMs == 42000)
        #expect(state.currentTrack?.id == "track-99")
        #expect(state.activeDeviceName == "iPhone")

        try await client.resume()
        let resumeRequest = mockHTTP.recordedRequests.last
        #expect(resumeRequest?.url?.path == "/v1/me/player/play")
        #expect(resumeRequest?.httpMethod == "PUT")
        #expect(resumeRequest?.httpBody == nil)
    }
}
