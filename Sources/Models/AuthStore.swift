import Foundation
import SwiftUI

@MainActor
class AuthStore: ObservableObject {
    @Published var isAuthenticated = false
    @Published var isLoading = true
    @Published var isAuthenticating = false
    @Published var error: String?

    private let keychainService = KeychainService()
    private let openRouterAuth = OpenRouterAuth()

    init() {
        checkAuth()
    }

    func checkAuth() {
        isLoading = true
        if let _ = keychainService.getApiKey() {
            isAuthenticated = true
        } else {
            isAuthenticated = false
        }
        isLoading = false
    }

    func signInWithOpenRouter() {
        error = nil
        isAuthenticating = true

        openRouterAuth.startAuth { [weak self] result in
            DispatchQueue.main.async {
                self?.isAuthenticating = false

                switch result {
                case .success(let apiKey):
                    // Save the API key
                    if self?.keychainService.saveApiKey(apiKey) == true {
                        self?.isAuthenticated = true
                    } else {
                        self?.error = "Failed to save credentials"
                    }

                case .failure(let authError):
                    if case OpenRouterAuth.AuthError.cancelled = authError {
                        // User cancelled, don't show error
                    } else {
                        self?.error = authError.localizedDescription
                    }
                }
            }
        }
    }

    func clearApiKey() {
        keychainService.deleteApiKey()
        isAuthenticated = false
    }

    func getApiKey() -> String? {
        return keychainService.getApiKey()
    }
}
