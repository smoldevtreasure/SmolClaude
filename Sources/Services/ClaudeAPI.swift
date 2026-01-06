import Foundation

struct ClaudeMessage: Codable {
    let role: String
    let content: ClaudeContent

    enum ClaudeContent: Codable {
        case text(String)
        case blocks([ContentBlock])

        init(from decoder: Decoder) throws {
            let container = try decoder.singleValueContainer()
            if let text = try? container.decode(String.self) {
                self = .text(text)
            } else if let blocks = try? container.decode([ContentBlock].self) {
                self = .blocks(blocks)
            } else {
                throw DecodingError.typeMismatch(ClaudeContent.self, DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "Expected String or [ContentBlock]"))
            }
        }

        func encode(to encoder: Encoder) throws {
            var container = encoder.singleValueContainer()
            switch self {
            case .text(let text):
                try container.encode(text)
            case .blocks(let blocks):
                try container.encode(blocks)
            }
        }
    }
}

struct ContentBlock: Codable {
    let type: String
    let text: String?
    let id: String?
    let name: String?
    let input: [String: AnyCodable]?
    let tool_use_id: String?
    let content: String?
}

// Helper for encoding/decoding Any types
struct AnyCodable: Codable {
    let value: Any

    init(_ value: Any) {
        self.value = value
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let bool = try? container.decode(Bool.self) {
            value = bool
        } else if let int = try? container.decode(Int.self) {
            value = int
        } else if let double = try? container.decode(Double.self) {
            value = double
        } else if let string = try? container.decode(String.self) {
            value = string
        } else if let array = try? container.decode([AnyCodable].self) {
            value = array.map { $0.value }
        } else if let dict = try? container.decode([String: AnyCodable].self) {
            value = dict.mapValues { $0.value }
        } else {
            value = NSNull()
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch value {
        case let bool as Bool:
            try container.encode(bool)
        case let int as Int:
            try container.encode(int)
        case let double as Double:
            try container.encode(double)
        case let string as String:
            try container.encode(string)
        case let array as [Any]:
            try container.encode(array.map { AnyCodable($0) })
        case let dict as [String: Any]:
            try container.encode(dict.mapValues { AnyCodable($0) })
        default:
            try container.encodeNil()
        }
    }
}

class ClaudeAPI {
    private let apiKey: String
    private let baseURL = "https://api.anthropic.com/v1/messages"
    private let model = "claude-sonnet-4-20250514"

    var fileSystemService: FileSystemService?

    init(apiKey: String) {
        self.apiKey = apiKey
    }

    func testConnection() async throws -> Bool {
        var request = URLRequest(url: URL(string: baseURL)!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")

        let body: [String: Any] = [
            "model": model,
            "max_tokens": 10,
            "messages": [["role": "user", "content": "Hi"]]
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (_, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        return httpResponse.statusCode == 200
    }

    func sendMessage(
        messages: [[String: Any]],
        systemPrompt: String? = nil,
        onStart: @escaping () -> Void,
        onChunk: @escaping (String) -> Void,
        onToolUse: @escaping (String, String) -> Void,
        onComplete: @escaping () -> Void,
        onError: @escaping (String) -> Void
    ) async {
        await sendMessageInternal(
            messages: messages,
            systemPrompt: systemPrompt,
            onStart: onStart,
            onChunk: onChunk,
            onToolUse: onToolUse,
            onComplete: onComplete,
            onError: onError
        )
    }

    private func sendMessageInternal(
        messages: [[String: Any]],
        systemPrompt: String?,
        onStart: @escaping () -> Void,
        onChunk: @escaping (String) -> Void,
        onToolUse: @escaping (String, String) -> Void,
        onComplete: @escaping () -> Void,
        onError: @escaping (String) -> Void
    ) async {
        var request = URLRequest(url: URL(string: baseURL)!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")

        var body: [String: Any] = [
            "model": model,
            "max_tokens": 8096,
            "messages": messages,
            "stream": true
        ]

        // Add system prompt if workspace is set
        if let fs = fileSystemService, let workDir = fs.workingDirectory {
            let defaultSystem = """
            You are Smol Claude, a friendly assistant that helps users manage their content and files.

            You have access to a workspace folder at: \(workDir.path)

            You can use these tools to help the user:
            - list_files: See what files are in the workspace
            - read_file: Read the contents of a file
            - write_file: Create or update a file
            - create_directory: Make a new folder
            - move_file: Move or rename files
            - search_files: Find files by name or content

            When the user asks you to work with their files, use these tools. Be helpful and friendly!
            Always explain what you're doing in a conversational way.
            """
            body["system"] = systemPrompt ?? defaultSystem
            body["tools"] = FileSystemService.toolDefinitions
        } else if let system = systemPrompt {
            body["system"] = system
        }

        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        } catch {
            await MainActor.run { onError("Failed to encode request") }
            return
        }

        do {
            let (bytes, response) = try await URLSession.shared.bytes(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                await MainActor.run { onError("Invalid response") }
                return
            }

            if httpResponse.statusCode != 200 {
                await MainActor.run { onError("HTTP error: \(httpResponse.statusCode)") }
                return
            }

            await MainActor.run { onStart() }

            var currentToolUse: (id: String, name: String, inputJson: String)? = nil
            var pendingToolUses: [(id: String, name: String, input: [String: Any])] = []
            var assistantContent: [[String: Any]] = []
            var fullText = ""

            for try await line in bytes.lines {
                if line.hasPrefix("data: ") {
                    let jsonString = String(line.dropFirst(6))

                    if jsonString == "[DONE]" {
                        break
                    }

                    guard let data = jsonString.data(using: .utf8),
                          let event = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                        continue
                    }

                    let eventType = event["type"] as? String ?? ""

                    switch eventType {
                    case "content_block_start":
                        if let contentBlock = event["content_block"] as? [String: Any],
                           let blockType = contentBlock["type"] as? String {
                            if blockType == "tool_use" {
                                let id = contentBlock["id"] as? String ?? ""
                                let name = contentBlock["name"] as? String ?? ""
                                currentToolUse = (id, name, "")
                                await MainActor.run { onToolUse(name, "Starting...") }
                            }
                        }

                    case "content_block_delta":
                        if let delta = event["delta"] as? [String: Any] {
                            if let text = delta["text"] as? String {
                                fullText += text
                                await MainActor.run { onChunk(text) }
                            } else if let partialJson = delta["partial_json"] as? String {
                                currentToolUse?.inputJson += partialJson
                            }
                        }

                    case "content_block_stop":
                        if var toolUse = currentToolUse {
                            // Parse the accumulated JSON
                            if let inputData = toolUse.inputJson.data(using: .utf8),
                               let input = try? JSONSerialization.jsonObject(with: inputData) as? [String: Any] {
                                pendingToolUses.append((toolUse.id, toolUse.name, input))
                                assistantContent.append([
                                    "type": "tool_use",
                                    "id": toolUse.id,
                                    "name": toolUse.name,
                                    "input": input
                                ])
                            }
                            currentToolUse = nil
                        } else if !fullText.isEmpty {
                            assistantContent.append([
                                "type": "text",
                                "text": fullText
                            ])
                        }

                    case "message_stop":
                        // If there are tool uses, execute them and continue
                        if !pendingToolUses.isEmpty, let fs = fileSystemService {
                            var toolResults: [[String: Any]] = []

                            for toolUse in pendingToolUses {
                                await MainActor.run { onToolUse(toolUse.name, "Executing...") }
                                let result = fs.executeTool(name: toolUse.name, input: toolUse.input)
                                let resultJson = (try? JSONSerialization.data(withJSONObject: result))
                                    .flatMap { String(data: $0, encoding: .utf8) } ?? "{}"

                                toolResults.append([
                                    "type": "tool_result",
                                    "tool_use_id": toolUse.id,
                                    "content": resultJson
                                ])
                                await MainActor.run { onToolUse(toolUse.name, "Done") }
                            }

                            // Continue conversation with tool results
                            var newMessages = messages
                            newMessages.append(["role": "assistant", "content": assistantContent])
                            newMessages.append(["role": "user", "content": toolResults])

                            // Recursive call to continue
                            await sendMessageInternal(
                                messages: newMessages,
                                systemPrompt: systemPrompt,
                                onStart: { }, // Don't call onStart again
                                onChunk: onChunk,
                                onToolUse: onToolUse,
                                onComplete: onComplete,
                                onError: onError
                            )
                            return
                        }

                    default:
                        break
                    }
                }
            }

            await MainActor.run { onComplete() }
        } catch {
            await MainActor.run { onError(error.localizedDescription) }
        }
    }

    // Simplified version for backward compatibility
    func sendMessage(
        messages: [ClaudeMessage],
        onStart: @escaping () -> Void,
        onChunk: @escaping (String) -> Void,
        onComplete: @escaping () -> Void,
        onError: @escaping (String) -> Void
    ) async {
        let simpleMessages = messages.map { msg -> [String: Any] in
            switch msg.content {
            case .text(let text):
                return ["role": msg.role, "content": text]
            case .blocks(let blocks):
                let blockDicts = blocks.map { block -> [String: Any] in
                    var dict: [String: Any] = ["type": block.type]
                    if let text = block.text { dict["text"] = text }
                    return dict
                }
                return ["role": msg.role, "content": blockDicts]
            }
        }

        await sendMessage(
            messages: simpleMessages,
            systemPrompt: nil,
            onStart: onStart,
            onChunk: onChunk,
            onToolUse: { _, _ in },
            onComplete: onComplete,
            onError: onError
        )
    }

    enum APIError: Error {
        case invalidResponse
        case httpError(Int)
    }
}
