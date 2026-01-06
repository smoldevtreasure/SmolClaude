import SwiftUI

struct AuthModal: View {
    @EnvironmentObject var authStore: AuthStore

    var body: some View {
        ZStack {
            // Semi-transparent backdrop
            Color.black.opacity(0.4)
                .ignoresSafeArea()

            // Modal content
            VStack(spacing: 24) {
                // Header
                VStack(spacing: 12) {
                    // App icon placeholder
                    ZStack {
                        Circle()
                            .fill(Color.smolOrange.opacity(0.15))
                            .frame(width: 80, height: 80)

                        Text("🧡")
                            .font(.system(size: 40))
                    }

                    Text("Welcome to Smol Claude!")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.smolBrown)

                    Text("Your friendly AI assistant for\nmanaging files and content")
                        .font(.system(size: 13))
                        .foregroundColor(.smolBrownLight)
                        .multilineTextAlignment(.center)
                        .lineSpacing(2)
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

                // Sign in button
                Button {
                    authStore.signInWithOpenRouter()
                } label: {
                    HStack(spacing: 10) {
                        if authStore.isAuthenticating {
                            ProgressView()
                                .scaleEffect(0.8)
                                .progressViewStyle(.circular)
                        } else {
                            Image(systemName: "person.crop.circle.fill")
                                .font(.system(size: 18))
                        }
                        Text(authStore.isAuthenticating ? "Signing in..." : "Sign in with OpenRouter")
                            .font(.system(size: 15, weight: .semibold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        authStore.isAuthenticating
                        ? Color.smolTan
                        : Color.smolOrange
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .disabled(authStore.isAuthenticating)

                // Info text
                VStack(spacing: 8) {
                    Text("Powered by OpenRouter")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.smolBrownLight)

                    Text("Sign in with Google, and OpenRouter\nhandles the AI connection for you")
                        .font(.system(size: 10))
                        .foregroundColor(.smolBrownLight.opacity(0.8))
                        .multilineTextAlignment(.center)
                }
            }
            .padding(28)
            .frame(width: 320)
            .background(Color.smolCream)
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .shadow(color: .black.opacity(0.2), radius: 20, x: 0, y: 10)
        }
    }
}

#Preview {
    AuthModal()
        .environmentObject(AuthStore())
        .frame(width: 380, height: 650)
}
