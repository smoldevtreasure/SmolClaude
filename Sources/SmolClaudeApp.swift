import SwiftUI

@main
struct SmolClaudeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var chatStore = ChatStore()
    @StateObject private var authStore = AuthStore()
    @StateObject private var workspaceStore = WorkspaceStore()
    @StateObject private var recipeStore = RecipeStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(chatStore)
                .environmentObject(authStore)
                .environmentObject(workspaceStore)
                .environmentObject(recipeStore)
                .onAppear {
                    workspaceStore.loadSavedWorkspace()
                }
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .defaultPosition(.bottomTrailing)
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Configure window after launch
        DispatchQueue.main.async {
            if let window = NSApplication.shared.windows.first {
                self.configureWindow(window)
            }
        }
    }

    func configureWindow(_ window: NSWindow) {
        // Transparent background
        window.isOpaque = false
        window.backgroundColor = .clear

        // Always on top (floating)
        window.level = .floating

        // Remove standard window buttons but keep functionality
        window.standardWindowButton(.closeButton)?.isHidden = false
        window.standardWindowButton(.miniaturizeButton)?.isHidden = false
        window.standardWindowButton(.zoomButton)?.isHidden = true

        // Allow window to be moved by dragging anywhere
        window.isMovableByWindowBackground = true

        // Set size constraints
        window.minSize = NSSize(width: 320, height: 500)
        window.maxSize = NSSize(width: 500, height: 900)
        window.setContentSize(NSSize(width: 380, height: 650))

        // Position in bottom right
        if let screen = NSScreen.main {
            let screenFrame = screen.visibleFrame
            let windowFrame = window.frame
            let x = screenFrame.maxX - windowFrame.width - 20
            let y = screenFrame.minY + 20
            window.setFrameOrigin(NSPoint(x: x, y: y))
        }

        // Show on all spaces
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        self.window = window
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }
}
