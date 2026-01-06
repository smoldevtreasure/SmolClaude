import SwiftUI

struct AuthModal: View {
    @EnvironmentObject var authStore: AuthStore
    @State private var apiKey = ""
    @State private var isValidating = false

    var body: some View {
        ZStack {
            // Semi-transparent backdrop
            Color.black.opacity(0.4)
                .ignoresSafeArea()

            // Modal content
            VStack(spacing: 20) {
                // Header
                VStack(spacing: 8) {
                    Text("🔑")
                        .font(.system(size: 40))

                    Text("Welcome to Smol Claude!")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.smolBrown)

                    Text("Enter your Anthropic API key to get started")
                        .font(.system(size: 12))
                        .foregroundColor(.smolBrownLight)
                        .multilineTextAlignment(.center)
                }

                // API Key input
                VStack(alignment: .leading, spacing: 8) {
                    Text("API Key")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.smolBrown)

                    SecureField("sk-ant-...", text: $apiKey)
                        .textFieldStyle(.plain)
                        .font(.system(size: 13, design: .monospaced))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color.smolTan, lineWidth: 1)
                        )
                }

                // Error message
                if let error = authStore.error {
                    HStack {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.red)
                        Text(error)
                            .font(.system(size: 11))
                            .foregroundColor(.red)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.red.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }

                // Submit button
                Button {
                    Task {
                        isValidating = true
                        let _ = await authStore.saveApiKey(apiKey)
                        isValidating = false
                    }
                } label: {
                    HStack {
                        if isValidating {
                            ProgressView()
                                .scaleEffect(0.8)
                                .progressViewStyle(.circular)
                        }
                        Text(isValidating ? "Validating..." : "Connect")
                            .font(.system(size: 14, weight: .semibold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(
                        apiKey.isEmpty || isValidating
                        ? Color.smolTan
                        : Color.smolOrange
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .disabled(apiKey.isEmpty || isValidating)

                // Help text
                VStack(spacing: 4) {
                    Text("Get your API key at")
                        .font(.system(size: 11))
                        .foregroundColor(.smolBrownLight)

                    Link("console.anthropic.com", destination: URL(string: "https://console.anthropic.com/settings/keys")!)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.smolOrange)
                }
            }
            .padding(24)
            .frame(width: 300)
            .background(Color.smolCream)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .shadow(color: .black.opacity(0.2), radius: 20, x: 0, y: 10)
        }
    }
}

#Preview {
    AuthModal()
        .environmentObject(AuthStore())
        .frame(width: 380, height: 650)
}
