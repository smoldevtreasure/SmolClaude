import Foundation
import SwiftUI

enum LoopStatus {
    case idle
    case running
    case completed
    case maxReached
    case cancelled
}

struct ChatMessage: Identifiable, Equatable {
    let id: UUID
    let role: MessageRole
    var content: String
    let timestamp: Date

    init(id: UUID = UUID(), role: MessageRole, content: String) {
        self.id = id
        self.role = role
        self.content = content
        self.timestamp = Date()
    }
}

enum MessageRole: String, Codable {
    case user
    case assistant
}

@MainActor
class ChatStore: ObservableObject {
    @Published var messages: [ChatMessage] = []
    @Published var isStreaming = false
    @Published var streamingMessageId: UUID?

    // Loop mode
    @Published var loopEnabled = false
    @Published var loopStatus: LoopStatus = .idle
    @Published var currentIteration = 0
    @Published var maxIterations = 10
    @Published var completionPromise = "DONE"

    private var currentStreamContent = ""

    func addMessage(role: MessageRole, content: String) -> UUID {
        let message = ChatMessage(role: role, content: content)
        messages.append(message)
        return message.id
    }

    func startStreaming() -> UUID {
        isStreaming = true
        currentStreamContent = ""
        let message = ChatMessage(role: .assistant, content: "")
        messages.append(message)
        streamingMessageId = message.id
        return message.id
    }

    func appendToStream(_ chunk: String) {
        currentStreamContent += chunk
        if let id = streamingMessageId,
           let index = messages.firstIndex(where: { $0.id == id }) {
            messages[index].content = currentStreamContent
        }
    }

    func finalizeStream() {
        isStreaming = false
        streamingMessageId = nil
    }

    func getStreamContent() -> String {
        return currentStreamContent
    }

    // Loop mode methods
    func startLoop(maxIterations: Int, completionPromise: String) {
        self.loopEnabled = true
        self.loopStatus = .running
        self.currentIteration = 1
        self.maxIterations = maxIterations
        self.completionPromise = completionPromise
    }

    func incrementIteration() {
        currentIteration += 1
    }

    func completeLoop(_ status: LoopStatus) {
        loopStatus = status
        loopEnabled = false
    }

    func cancelLoop() {
        loopStatus = .cancelled
        loopEnabled = false
    }

    func resetLoop() {
        loopStatus = .idle
        loopEnabled = false
        currentIteration = 0
    }

    func checkCompletionPromise(_ content: String) -> Bool {
        return content.contains("<promise>\(completionPromise)</promise>")
    }

    func clearMessages() {
        messages.removeAll()
    }
}
