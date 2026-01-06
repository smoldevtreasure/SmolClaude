import Foundation
import SwiftUI

@MainActor
class AuthStore: ObservableObject {
    @Published var isAuthenticated = false
    @Published var isLoading = true
    @Published var error: String?

    private let keychainService = KeychainService()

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

    func saveApiKey(_ key: String) async -> Bool {
        error = nil

        // Validate first
        let isValid = await validateApiKey(key)
        if !isValid {
            return false
        }

        // Save to keychain
        let success = keychainService.saveApiKey(key)
        if success {
            isAuthenticated = true
        } else {
            error = "Failed to save API key"
        }
        return success
    }

    func validateApiKey(_ key: String) async -> Bool {
        // Quick format check
        guard key.hasPrefix("sk-ant-") else {
            error = "Invalid API key format"
            return false
        }

        // Test with a simple API call
        do {
            let api = ClaudeAPI(apiKey: key)
            let _ = try await api.testConnection()
            return true
        } catch {
            self.error = "Invalid API key: \(error.localizedDescription)"
            return false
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
