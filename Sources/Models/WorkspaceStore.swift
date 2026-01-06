import Foundation
import SwiftUI

@MainActor
class WorkspaceStore: ObservableObject {
    @Published var workingDirectory: URL?
    @Published var isSelectingFolder = false

    let fileSystemService = FileSystemService()

    var workspaceName: String {
        workingDirectory?.lastPathComponent ?? "No workspace"
    }

    var hasWorkspace: Bool {
        workingDirectory != nil
    }

    func selectWorkspace() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.message = "Choose a folder for Smol Claude to work with"
        panel.prompt = "Select Workspace"

        if panel.runModal() == .OK, let url = panel.url {
            setWorkspace(url)
        }
    }

    func setWorkspace(_ url: URL) {
        workingDirectory = url
        fileSystemService.workingDirectory = url

        // Save to UserDefaults for persistence
        UserDefaults.standard.set(url.path, forKey: "SmolClaudeWorkspace")
    }

    func loadSavedWorkspace() {
        if let savedPath = UserDefaults.standard.string(forKey: "SmolClaudeWorkspace") {
            let url = URL(fileURLWithPath: savedPath)
            if FileManager.default.fileExists(atPath: savedPath) {
                setWorkspace(url)
            }
        }
    }

    func clearWorkspace() {
        workingDirectory = nil
        fileSystemService.workingDirectory = nil
        UserDefaults.standard.removeObject(forKey: "SmolClaudeWorkspace")
    }
}
