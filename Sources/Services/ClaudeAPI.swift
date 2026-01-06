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
    private let baseURL = "https://openrouter.ai/api/v1/chat/completions"
    private let model = "anthropic/claude-sonnet-4-20250514"

    var fileSystemService: FileSystemService?

    init(apiKey: String) {
        self.apiKey = apiKey
    }

    func testConnection() async throws -> Bool {
        var request = URLRequest(url: URL(string: baseURL)!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("SmolClaude/1.0", forHTTPHeaderField: "HTTP-Referer")
        request.setValue("Smol Claude", forHTTPHeaderField: "X-Title")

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
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("SmolClaude/1.0", forHTTPHeaderField: "HTTP-Referer")
        request.setValue("Smol Claude", forHTTPHeaderField: "X-Title")

        // Build messages with system prompt
        var allMessages: [[String: Any]] = []

        // Add system message if workspace is set
        if let fs = fileSystemService, let workDir = fs.workingDirectory {
            let systemContent = """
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
            allMessages.append(["role": "system", "content": systemPrompt ?? systemContent])
        } else if let system = systemPrompt {
            allMessages.append(["role": "system", "content": system])
        }

        allMessages.append(contentsOf: messages)

        var body: [String: Any] = [
            "model": model,
            "max_tokens": 8096,
            "messages": allMessages,
            "stream": true
        ]

        // Add tools if workspace is set
        if fileSystemService?.workingDirectory != nil {
            body["tools"] = convertToolsToOpenAIFormat(FileSystemService.toolDefinitions)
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

            var currentToolCall: (id: String, name: String, arguments: String)? = nil
            var pendingToolCalls: [(id: String, name: String, arguments: [String: Any])] = []
            var fullText = ""

            for try await line in bytes.lines {
                if line.hasPrefix("data: ") {
                    let jsonString = String(line.dropFirst(6))

                    if jsonString == "[DONE]" {
                        break
                    }

                    guard let data = jsonString.data(using: .utf8),
                          let event = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                          let choices = event["choices"] as? [[String: Any]],
                          let delta = choices.first?["delta"] as? [String: Any] else {
                        continue
                    }

                    // Handle text content
                    if let content = delta["content"] as? String {
                        fullText += content
                        await MainActor.run { onChunk(content) }
                    }

                    // Handle tool calls (OpenAI format)
                    if let toolCalls = delta["tool_calls"] as? [[String: Any]] {
                        for toolCall in toolCalls {
                            if let function = toolCall["function"] as? [String: Any] {
                                if let name = function["name"] as? String {
                                    // New tool call starting
                                    let id = (toolCall["id"] as? String) ?? UUID().uuidString
                                    currentToolCall = (id, name, "")
                                    await MainActor.run { onToolUse(name, "Starting...") }
                                }
                                if let args = function["arguments"] as? String {
                                    currentToolCall?.arguments += args
                                }
                            }
                        }
                    }

                    // Check if message is complete
                    if let finishReason = choices.first?["finish_reason"] as? String {
                        if finishReason == "tool_calls", let toolCall = currentToolCall {
                            // Parse and store the tool call
                            if let argsData = toolCall.arguments.data(using: .utf8),
                               let args = try? JSONSerialization.jsonObject(with: argsData) as? [String: Any] {
                                pendingToolCalls.append((toolCall.id, toolCall.name, args))
                            }
                            currentToolCall = nil
                        }
                    }
                }
            }

            // Execute any pending tool calls
            if !pendingToolCalls.isEmpty, let fs = fileSystemService {
                var toolResults: [[String: Any]] = []
                var assistantMessage: [String: Any] = ["role": "assistant"]

                // Build assistant message with tool calls
                var toolCallsForMessage: [[String: Any]] = []
                for toolCall in pendingToolCalls {
                    await MainActor.run { onToolUse(toolCall.name, "Executing...") }

                    let result = fs.executeTool(name: toolCall.name, input: toolCall.arguments)
                    let resultJson = (try? JSONSerialization.data(withJSONObject: result))
                        .flatMap { String(data: $0, encoding: .utf8) } ?? "{}"

                    toolCallsForMessage.append([
                        "id": toolCall.id,
                        "type": "function",
                        "function": [
                            "name": toolCall.name,
                            "arguments": (try? JSONSerialization.data(withJSONObject: toolCall.arguments))
                                .flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
                        ]
                    ])

                    toolResults.append([
                        "role": "tool",
                        "tool_call_id": toolCall.id,
                        "content": resultJson
                    ])

                    await MainActor.run { onToolUse(toolCall.name, "Done") }
                }

                if !fullText.isEmpty {
                    assistantMessage["content"] = fullText
                }
                assistantMessage["tool_calls"] = toolCallsForMessage

                // Continue conversation with tool results
                var newMessages = messages
                newMessages.append(assistantMessage)
                newMessages.append(contentsOf: toolResults)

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

            await MainActor.run { onComplete() }
        } catch {
            await MainActor.run { onError(error.localizedDescription) }
        }
    }

    // Convert Anthropic tool format to OpenAI format
    private func convertToolsToOpenAIFormat(_ tools: [[String: Any]]) -> [[String: Any]] {
        return tools.map { tool -> [String: Any] in
            [
                "type": "function",
                "function": [
                    "name": tool["name"] ?? "",
                    "description": tool["description"] ?? "",
                    "parameters": tool["input_schema"] ?? [:]
                ]
            ]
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
