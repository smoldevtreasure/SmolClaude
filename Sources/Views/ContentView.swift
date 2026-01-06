import SwiftUI
import RealityKit

struct ContentView: View {
    @EnvironmentObject var chatStore: ChatStore
    @EnvironmentObject var authStore: AuthStore
    @EnvironmentObject var workspaceStore: WorkspaceStore
    @EnvironmentObject var recipeStore: RecipeStore
    @State private var animationState: AnimationState = .idle
    @State private var showToolkit: Bool = false
    @State private var pendingRecipe: Recipe?
    @State private var pendingRecipeInput: String?

    var body: some View {
        ZStack {
            // Main content
            VStack(spacing: 0) {
                // Custom title bar
                TitleBar()

                // Workspace indicator (hide when toolkit is open)
                if !showToolkit {
                    WorkspaceBar()
                }

                if showToolkit {
                    // Toolkit view
                    ToolkitView(showToolkit: $showToolkit) { recipe, input in
                        pendingRecipe = recipe
                        pendingRecipeInput = input
                    }
                } else {
                    // Character area with toolkit button
                    ZStack(alignment: .bottomTrailing) {
                        CharacterView(animationState: $animationState, celebrationMode: chatStore.loopStatus == .completed)

                        // Toolkit button
                        Button {
                            withAnimation(.spring(response: 0.3)) {
                                showToolkit = true
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "square.grid.2x2.fill")
                                    .font(.system(size: 12))
                                Text("Toolkit")
                                    .font(.system(size: 12, weight: .medium))
                            }
                            .foregroundColor(.smolOrange)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color.white)
                            .clipShape(Capsule())
                            .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
                        }
                        .buttonStyle(.plain)
                        .padding(.trailing, 12)
                        .padding(.bottom, 12)
                    }
                    .frame(height: 180)

                    // Chat/Terminal area
                    ChatView(animationState: $animationState, pendingRecipe: $pendingRecipe, pendingRecipeInput: $pendingRecipeInput)
                }
            }
            .background(
                RoundedRectangle(cornerRadius: 24)
                    .fill(Color.smolCream)
                    .overlay(
                        RoundedRectangle(cornerRadius: 24)
                            .stroke(chatStore.loopStatus == .completed ? Color.smolYellow : Color.smolTan, lineWidth: chatStore.loopStatus == .completed ? 2 : 1)
                    )
            )
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .shadow(color: .black.opacity(0.15), radius: 20, x: 0, y: 10)

            // Auth modal overlay
            if !authStore.isAuthenticated {
                AuthModal()
            }
        }
        .frame(width: 380, height: 650)
    }
}

enum AnimationState {
    case idle
    case thinking
    case speaking
}

// MARK: - Color Extensions
extension Color {
    static let smolCream = Color(red: 253/255, green: 248/255, blue: 243/255)
    static let smolBeige = Color(red: 245/255, green: 237/255, blue: 228/255)
    static let smolTan = Color(red: 232/255, green: 221/255, blue: 208/255)
    static let smolOrange = Color(red: 212/255, green: 101/255, blue: 74/255)
    static let smolYellow = Color(red: 245/255, green: 197/255, blue: 66/255)
    static let smolGreen = Color(red: 74/255, green: 124/255, blue: 89/255)
    static let smolBrown = Color(red: 92/255, green: 64/255, blue: 51/255)
    static let smolBrownLight = Color(red: 139/255, green: 115/255, blue: 85/255)
}

// MARK: - Workspace Bar
struct WorkspaceBar: View {
    @EnvironmentObject var workspaceStore: WorkspaceStore

    var body: some View {
        HStack(spacing: 8) {
            if workspaceStore.hasWorkspace {
                Image(systemName: "folder.fill")
                    .font(.system(size: 12))
                    .foregroundColor(.smolOrange)

                Text(workspaceStore.workspaceName)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.smolBrown)
                    .lineLimit(1)
                    .truncationMode(.middle)

                Spacer()

                Button {
                    workspaceStore.selectWorkspace()
                } label: {
                    Text("Change")
                        .font(.system(size: 10))
                        .foregroundColor(.smolBrownLight)
                }
                .buttonStyle(.plain)
            } else {
                Button {
                    workspaceStore.selectWorkspace()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "folder.badge.plus")
                            .font(.system(size: 12))
                        Text("Select a workspace folder")
                            .font(.system(size: 11))
                    }
                    .foregroundColor(.smolOrange)
                }
                .buttonStyle(.plain)

                Spacer()
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.smolBeige.opacity(0.5))
    }
}

#Preview {
    ContentView()
        .environmentObject(ChatStore())
        .environmentObject(AuthStore())
        .environmentObject(WorkspaceStore())
        .environmentObject(RecipeStore())
}
