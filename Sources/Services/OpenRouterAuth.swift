import Foundation
import CryptoKit
import AuthenticationServices

class OpenRouterAuth: NSObject, ObservableObject {
    private var codeVerifier: String?
    private var authSession: ASWebAuthenticationSession?

    // OpenRouter OAuth endpoints
    private let authURL = "https://openrouter.ai/auth"
    private let callbackScheme = "smolclaude"

    func startAuth(completion: @escaping (Result<String, Error>) -> Void) {
        // Generate PKCE code verifier and challenge
        let verifier = generateCodeVerifier()
        self.codeVerifier = verifier
        let challenge = generateCodeChallenge(from: verifier)

        // Build auth URL
        var components = URLComponents(string: authURL)!
        components.queryItems = [
            URLQueryItem(name: "callback_url", value: "\(callbackScheme)://auth/callback"),
            URLQueryItem(name: "code_challenge", value: challenge),
            URLQueryItem(name: "code_challenge_method", value: "S256")
        ]

        guard let url = components.url else {
            completion(.failure(AuthError.invalidURL))
            return
        }

        // Start web auth session
        authSession = ASWebAuthenticationSession(
            url: url,
            callbackURLScheme: callbackScheme
        ) { [weak self] callbackURL, error in
            if let error = error {
                if (error as NSError).code == ASWebAuthenticationSessionError.canceledLogin.rawValue {
                    completion(.failure(AuthError.cancelled))
                } else {
                    completion(.failure(error))
                }
                return
            }

            guard let callbackURL = callbackURL,
                  let code = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false)?
                    .queryItems?.first(where: { $0.name == "code" })?.value else {
                completion(.failure(AuthError.noCodeReturned))
                return
            }

            // Exchange code for API key
            self?.exchangeCodeForKey(code: code, completion: completion)
        }

        authSession?.presentationContextProvider = self
        authSession?.prefersEphemeralWebBrowserSession = false
        authSession?.start()
    }

    private func exchangeCodeForKey(code: String, completion: @escaping (Result<String, Error>) -> Void) {
        guard let verifier = codeVerifier else {
            completion(.failure(AuthError.noCodeVerifier))
            return
        }

        // OpenRouter returns the API key directly in the callback as the 'code' parameter
        // The code IS the API key for OpenRouter's OAuth flow
        completion(.success(code))
    }

    // PKCE helpers
    private func generateCodeVerifier() -> String {
        var bytes = [UInt8](repeating: 0, count: 32)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        return Data(bytes).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    private func generateCodeChallenge(from verifier: String) -> String {
        let data = Data(verifier.utf8)
        let hash = SHA256.hash(data: data)
        return Data(hash).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    enum AuthError: LocalizedError {
        case invalidURL
        case cancelled
        case noCodeReturned
        case noCodeVerifier
        case exchangeFailed

        var errorDescription: String? {
            switch self {
            case .invalidURL: return "Invalid authentication URL"
            case .cancelled: return "Authentication was cancelled"
            case .noCodeReturned: return "No authentication code returned"
            case .noCodeVerifier: return "Missing code verifier"
            case .exchangeFailed: return "Failed to exchange code for API key"
            }
        }
    }
}

extension OpenRouterAuth: ASWebAuthenticationPresentationContextProviding {
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        return NSApplication.shared.windows.first ?? ASPresentationAnchor()
    }
}
