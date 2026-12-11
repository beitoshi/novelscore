import AuthenticationServices
import Foundation
import NovelScoreCore
import UIKit

@MainActor
final class SpotifyAuthSessionManager: NSObject, ASWebAuthenticationPresentationContextProviding {
    private var activeSession: ASWebAuthenticationSession?

    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first(where: \.isKeyWindow) ?? ASPresentationAnchor()
    }

    func signIn(using authManager: SpotifyAuthManager) async throws -> SpotifyTokens {
        let state = UUID().uuidString
        let verifier = PKCEGenerator.generateCodeVerifier()
        let authURL = try await authManager.buildAuthorizeURL(state: state, codeVerifier: verifier)

        let callbackURL: URL = try await withCheckedThrowingContinuation { continuation in
            let session = ASWebAuthenticationSession(
                url: authURL,
                callbackURLScheme: "novelscore"
            ) { url, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                guard let url else {
                    continuation.resume(throwing: MusicProviderError.cancelled)
                    return
                }
                continuation.resume(returning: url)
            }
            session.presentationContextProvider = self
            session.prefersEphemeralWebBrowserSession = false
            self.activeSession = session
            if !session.start() {
                continuation.resume(throwing: MusicProviderError.cancelled)
            }
        }

        let components = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false)
        let queryItems = Dictionary(
            uniqueKeysWithValues: (components?.queryItems ?? []).map { ($0.name, $0.value ?? "") }
        )

        if queryItems["state"] != state {
            throw MusicProviderError.invalidResponse
        }
        guard let code = queryItems["code"], !code.isEmpty else {
            throw MusicProviderError.cancelled
        }

        return try await authManager.exchangeCode(code, codeVerifier: verifier)
    }
}
