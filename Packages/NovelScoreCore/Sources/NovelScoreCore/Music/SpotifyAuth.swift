import CryptoKit
import Foundation
import Security

public struct SpotifyConfiguration: Codable, Sendable, Equatable {
    public var clientID: String
    public var redirectURI: String
    public var scopes: [String]

    public static let defaultScopes: [String] = [
        "user-read-playback-state",
        "user-modify-playback-state",
        "user-read-currently-playing",
        "playlist-modify-private",
        "playlist-modify-public",
        "user-read-private"
    ]

    public init(
        clientID: String,
        redirectURI: String = "novelscore://spotify-callback",
        scopes: [String] = SpotifyConfiguration.defaultScopes
    ) {
        self.clientID = clientID
        self.redirectURI = redirectURI
        self.scopes = scopes
    }
}

public enum PKCEGenerator {
    public static func generateCodeVerifier(length: Int = 64) -> String {
        let charset = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
        var bytes = [UInt8](repeating: 0, count: length)
        _ = SecRandomCopyBytes(kSecRandomDefault, length, &bytes)
        return String(bytes.map { charset[Int($0) % charset.count] })
    }

    public static func codeChallenge(for verifier: String) -> String {
        let hash = SHA256.hash(data: Data(verifier.utf8))
        return base64URLEncode(Data(hash))
    }

    public static func base64URLEncode(_ data: Data) -> String {
        data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}

public struct SpotifyTokens: Codable, Sendable, Equatable {
    public var accessToken: String
    public var refreshToken: String?
    public var expiresAt: Date

    public init(accessToken: String, refreshToken: String?, expiresAt: Date) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.expiresAt = expiresAt
    }

    public func isExpired(leeway: TimeInterval = 60) -> Bool {
        Date().addingTimeInterval(leeway) >= expiresAt
    }
}

public protocol TokenStoring: Sendable {
    func load() throws -> SpotifyTokens?
    func save(_ tokens: SpotifyTokens) throws
    func clear() throws
}

public final class InMemoryTokenStore: TokenStoring, @unchecked Sendable {
    private var tokens: SpotifyTokens?
    private let lock = NSLock()

    public init(tokens: SpotifyTokens? = nil) {
        self.tokens = tokens
    }

    public func load() throws -> SpotifyTokens? {
        lock.lock()
        defer { lock.unlock() }
        return tokens
    }

    public func save(_ tokens: SpotifyTokens) throws {
        lock.lock()
        defer { lock.unlock() }
        self.tokens = tokens
    }

    public func clear() throws {
        lock.lock()
        defer { lock.unlock() }
        tokens = nil
    }
}

public struct KeychainTokenStore: TokenStoring, Sendable {
    private let service: String
    private let account: String

    public init(service: String = "com.novelscore.app.spotify", account: String = "oauth_tokens") {
        self.service = service
        self.account = account
    }

    public func load() throws -> SpotifyTokens? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        if status == errSecItemNotFound {
            return nil
        }
        guard status == errSecSuccess, let data = item as? Data else {
            return nil
        }
        return try JSONDecoder().decode(SpotifyTokens.self, from: data)
    }

    public func save(_ tokens: SpotifyTokens) throws {
        let data = try JSONEncoder().encode(tokens)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)

        var addQuery = query
        addQuery[kSecValueData as String] = data
        SecItemAdd(addQuery as CFDictionary, nil)
    }

    public func clear() throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
    }
}

public actor SpotifyAuthManager: Sendable {
    private var configuration: SpotifyConfiguration
    private let tokenStore: TokenStoring
    private let httpClient: HTTPClient

    public init(
        configuration: SpotifyConfiguration,
        tokenStore: TokenStoring = KeychainTokenStore(),
        httpClient: HTTPClient = URLSessionHTTPClient()
    ) {
        self.configuration = configuration
        self.tokenStore = tokenStore
        self.httpClient = httpClient
    }

    public func updateClientID(_ clientID: String) {
        configuration.clientID = clientID.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public func currentConfiguration() -> SpotifyConfiguration {
        configuration
    }

    public func isAuthenticated() -> Bool {
        (try? tokenStore.load()) != nil
    }

    public func buildAuthorizeURL(state: String, codeVerifier: String) throws -> URL {
        guard !configuration.clientID.isEmpty else {
            throw MusicProviderError.missingClientID
        }
        let challenge = PKCEGenerator.codeChallenge(for: codeVerifier)
        var components = URLComponents(string: "https://accounts.spotify.com/authorize")!
        components.queryItems = [
            URLQueryItem(name: "client_id", value: configuration.clientID),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "redirect_uri", value: configuration.redirectURI),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
            URLQueryItem(name: "code_challenge", value: challenge),
            URLQueryItem(name: "state", value: state),
            URLQueryItem(name: "scope", value: configuration.scopes.joined(separator: " "))
        ]
        return components.url!
    }

    public func exchangeCode(_ code: String, codeVerifier: String) async throws -> SpotifyTokens {
        guard !configuration.clientID.isEmpty else {
            throw MusicProviderError.missingClientID
        }
        return try await requestToken(params: [
            "grant_type": "authorization_code",
            "code": code,
            "redirect_uri": configuration.redirectURI,
            "client_id": configuration.clientID,
            "code_verifier": codeVerifier
        ], fallbackRefreshToken: nil)
    }

    public func refreshAccessToken() async throws -> SpotifyTokens {
        guard !configuration.clientID.isEmpty else {
            throw MusicProviderError.missingClientID
        }
        guard let existing = try tokenStore.load(), let refreshToken = existing.refreshToken else {
            throw MusicProviderError.notAuthenticated
        }
        return try await requestToken(params: [
            "grant_type": "refresh_token",
            "refresh_token": refreshToken,
            "client_id": configuration.clientID
        ], fallbackRefreshToken: refreshToken)
    }

    public func validAccessToken() async throws -> String {
        guard let tokens = try tokenStore.load() else {
            throw MusicProviderError.notAuthenticated
        }
        if tokens.isExpired() {
            let refreshed = try await refreshAccessToken()
            return refreshed.accessToken
        }
        return tokens.accessToken
    }

    public func signOut() throws {
        try tokenStore.clear()
    }

    private func requestToken(params: [String: String], fallbackRefreshToken: String?) async throws -> SpotifyTokens {
        var request = URLRequest(url: URL(string: "https://accounts.spotify.com/api/token")!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        var bodyComponents = URLComponents()
        bodyComponents.queryItems = params.map { URLQueryItem(name: $0.key, value: $0.value) }
        request.httpBody = Data((bodyComponents.percentEncodedQuery ?? "").utf8)

        let (data, response) = try await httpClient.data(for: request)
        guard (200...299).contains(response.statusCode) else {
            let message = String(data: data, encoding: .utf8) ?? "Token exchange failed"
            throw MusicProviderError.apiError(statusCode: response.statusCode, message: message)
        }

        let decoded = try JSONDecoder().decode(TokenResponse.self, from: data)
        let tokens = SpotifyTokens(
            accessToken: decoded.accessToken,
            refreshToken: decoded.refreshToken ?? fallbackRefreshToken,
            expiresAt: Date().addingTimeInterval(TimeInterval(decoded.expiresIn))
        )
        try tokenStore.save(tokens)
        return tokens
    }

    private struct TokenResponse: Decodable {
        let accessToken: String
        let refreshToken: String?
        let expiresIn: Int

        enum CodingKeys: String, CodingKey {
            case accessToken = "access_token"
            case refreshToken = "refresh_token"
            case expiresIn = "expires_in"
        }
    }
}
