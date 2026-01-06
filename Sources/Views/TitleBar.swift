import SwiftUI

struct TitleBar: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        HStack {
            // Window controls
            HStack(spacing: 8) {
                WindowButton(color: .red) {
                    NSApplication.shared.terminate(nil)
                }
                WindowButton(color: .yellow) {
                    NSApplication.shared.windows.first?.miniaturize(nil)
                }
            }
            .padding(.leading, 12)

            Spacer()

            // Title
            Text("Smol Claude")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.smolBrown)

            Spacer()

            // Spacer for balance
            HStack(spacing: 8) {
                Color.clear.frame(width: 12, height: 12)
                Color.clear.frame(width: 12, height: 12)
            }
            .padding(.trailing, 12)
        }
        .frame(height: 40)
        .background(Color.smolBeige.opacity(0.8))
    }
}

struct WindowButton: View {
    let color: Color
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Circle()
                .fill(color)
                .frame(width: 12, height: 12)
                .overlay(
                    Circle()
                        .stroke(color.opacity(0.5), lineWidth: 0.5)
                )
                .scaleEffect(isHovered ? 1.1 : 1.0)
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                isHovered = hovering
            }
        }
    }
}

#Preview {
    TitleBar()
        .frame(width: 380)
}
