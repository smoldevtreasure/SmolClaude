import SwiftUI

struct ChatView: View {
    @EnvironmentObject var chatStore: ChatStore
    @EnvironmentObject var authStore: AuthStore
    @EnvironmentObject var workspaceStore: WorkspaceStore
    @Binding var animationState: AnimationState
    @Binding var pendingRecipe: Recipe?
    @Binding var pendingRecipeInput: String?

    @State private var inputText = ""
    @State private var loopEnabled = false
    @State private var maxIterations = 10
    @State private var completionPromise = "DONE"
    @State private var showLoopSettings = false
    @State private var activeRecipeName: String?

    var body: some View {
        VStack(spacing: 0) {
            // Active recipe indicator
            if let recipeName = activeRecipeName {
                HStack(spacing: 6) {
                    Image(systemName: "square.grid.2x2.fill")
                        .font(.system(size: 10))
                    Text(recipeName)
                        .font(.system(size: 11, weight: .medium))
                    Spacer()
                    Button {
                        activeRecipeName = nil
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 9, weight: .bold))
                    }
                    .buttonStyle(.plain)
                }
                .foregroundColor(.smolOrange)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.smolOrange.opacity(0.1))
            }

            // Messages list
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(chatStore.messages) { message in
                            MessageBubble(message: message)
                                .id(message.id)
                        }
                    }
                    .padding()
                }
                .onChange(of: chatStore.messages.count) { _ in
                    if let lastMessage = chatStore.messages.last {
                        withAnimation {
                            proxy.scrollTo(lastMessage.id, anchor: .bottom)
                        }
                    }
                }
            }
            .background(Color.smolCream)

            // Loop status bar
            if chatStore.loopStatus == .running {
                LoopStatusBar()
            }

            // Loop completion status
            if chatStore.loopStatus == .completed || chatStore.loopStatus == .maxReached || chatStore.loopStatus == .cancelled {
                LoopCompletionBar()
            }

            // Input area
            InputArea(
                inputText: $inputText,
                loopEnabled: $loopEnabled,
                maxIterations: $maxIterations,
                completionPromise: $completionPromise,
                showLoopSettings: $showLoopSettings,
                animationState: $animationState
            )
        }
        .onChange(of: pendingRecipe?.id) { _ in
            if let recipe = pendingRecipe {
                executeRecipe(recipe)
                pendingRecipe = nil
                pendingRecipeInput = nil
            }
        }
    }

    private func executeRecipe(_ recipe: Recipe) {
        // Build the prompt from template
        var prompt = recipe.promptTemplate
        if let input = pendingRecipeInput {
            prompt = prompt.replacingOccurrences(of: "{{INPUT}}", with: input)
        }

        // Set up loop mode if enabled
        if recipe.loopEnabled {
            loopEnabled = true
            maxIterations = recipe.maxIterations
            completionPromise = recipe.completionPromise
        }

        // Set the active recipe name
        activeRecipeName = recipe.name

        // Set the input text and trigger send
        inputText = prompt

        // Small delay then send
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            sendRecipeMessage()
        }
    }

    private func sendRecipeMessage() {
        let trimmedInput = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedInput.isEmpty else { return }

        let _ = chatStore.addMessage(role: .user, content: trimmedInput)
        inputText = ""

        if loopEnabled {
            chatStore.startLoop(maxIterations: maxIterations, completionPromise: completionPromise)
            loopEnabled = false
        }

        Task {
            await sendToClaudeAPIFromRecipe()
        }
    }

    private func sendToClaudeAPIFromRecipe() async {
        guard let apiKey = authStore.getApiKey() else { return }

        let api = ClaudeAPI(apiKey: apiKey)

        if workspaceStore.hasWorkspace {
            api.fileSystemService = workspaceStore.fileSystemService
        }

        let messages: [[String: Any]] = chatStore.messages.map { msg in
            ["role": msg.role.rawValue, "content": msg.content]
        }

        animationState = .thinking

        await api.sendMessage(
            messages: messages,
            systemPrompt: nil,
            onStart: {
                let _ = chatStore.startStreaming()
            },
            onChunk: { chunk in
                chatStore.appendToStream(chunk)
                animationState = .speaking
            },
            onToolUse: { toolName, status in
                print("Tool: \(toolName) - \(status)")
            },
            onComplete: {
                let content = chatStore.getStreamContent()
                chatStore.finalizeStream()
                handleRecipeLoopContinuation(content: content)
            },
            onError: { error in
                print("Error: \(error)")
                chatStore.finalizeStream()
                chatStore.cancelLoop()
                animationState = .idle
            }
        )
    }

    private func handleRecipeLoopContinuation(content: String) {
        guard chatStore.loopEnabled, chatStore.loopStatus == .running else {
            animationState = .idle
            return
        }

        if chatStore.checkCompletionPromise(content) {
            chatStore.completeLoop(.completed)
            animationState = .idle
            return
        }

        if chatStore.currentIteration >= chatStore.maxIterations {
            chatStore.completeLoop(.maxReached)
            animationState = .idle
            return
        }

        chatStore.incrementIteration()

        Task {
            try? await Task.sleep(nanoseconds: 500_000_000)

            let continuePrompt = "Continue working on the task. Remember to output <promise>\(chatStore.completionPromise)</promise> when completely done.\n\nIteration \(chatStore.currentIteration)/\(chatStore.maxIterations)"
            let _ = chatStore.addMessage(role: .user, content: continuePrompt)

            await sendToClaudeAPIFromRecipe()
        }
    }
}

struct MessageBubble: View {
    let message: ChatMessage

    var body: some View {
        HStack {
            if message.role == .user {
                Spacer(minLength: 40)
            }

            VStack(alignment: message.role == .user ? .trailing : .leading, spacing: 4) {
                Text(message.content)
                    .font(.system(size: 13))
                    .foregroundColor(message.role == .user ? .white : .smolBrown)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 18)
                            .fill(message.role == .user ? Color.smolOrange : Color.smolBeige)
                    )
                    .textSelection(.enabled)
            }

            if message.role == .assistant {
                Spacer(minLength: 40)
            }
        }
    }
}

struct LoopStatusBar: View {
    @EnvironmentObject var chatStore: ChatStore

    var body: some View {
        HStack {
            HStack(spacing: 8) {
                Circle()
                    .fill(Color.smolYellow)
                    .frame(width: 8, height: 8)
                    .overlay(
                        Circle()
                            .fill(Color.smolYellow)
                            .frame(width: 8, height: 8)
                            .scaleEffect(1.5)
                            .opacity(0.5)
                            .animation(.easeInOut(duration: 1).repeatForever(), value: true)
                    )

                Text("Loop Mode")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.smolBrown)

                Text("\(chatStore.currentIteration)/\(chatStore.maxIterations)")
                    .font(.system(size: 11))
                    .foregroundColor(.smolBrownLight)
            }

            Spacer()

            Button("Stop") {
                chatStore.cancelLoop()
            }
            .font(.system(size: 11, weight: .medium))
            .foregroundColor(.smolOrange)
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
            .background(Color.smolOrange.opacity(0.15))
            .clipShape(Capsule())
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.smolYellow.opacity(0.2))
    }
}

struct LoopCompletionBar: View {
    @EnvironmentObject var chatStore: ChatStore

    var statusEmoji: String {
        switch chatStore.loopStatus {
        case .completed: return "🎉"
        case .maxReached: return "⏰"
        case .cancelled: return "⏹️"
        default: return ""
        }
    }

    var statusText: String {
        switch chatStore.loopStatus {
        case .completed: return "Done!"
        case .maxReached: return "Max iterations"
        case .cancelled: return "Stopped"
        default: return ""
        }
    }

    var statusColor: Color {
        switch chatStore.loopStatus {
        case .completed: return .smolGreen
        case .maxReached: return .smolBrown
        default: return .smolBrownLight
        }
    }

    var body: some View {
        HStack {
            HStack(spacing: 8) {
                Text(statusEmoji)
                    .font(.system(size: 14))

                Text(statusText)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(statusColor)

                Text("(\(chatStore.currentIteration) iterations)")
                    .font(.system(size: 11))
                    .foregroundColor(.smolBrownLight)
            }

            Spacer()

            Button("OK") {
                chatStore.resetLoop()
            }
            .font(.system(size: 11, weight: .medium))
            .foregroundColor(.smolBrown)
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
            .background(Color.smolTan.opacity(0.5))
            .clipShape(Capsule())
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            chatStore.loopStatus == .completed ? Color.smolGreen.opacity(0.1) :
            chatStore.loopStatus == .maxReached ? Color.smolYellow.opacity(0.2) :
            Color.smolTan.opacity(0.3)
        )
    }
}

struct InputArea: View {
    @EnvironmentObject var chatStore: ChatStore
    @EnvironmentObject var authStore: AuthStore
    @EnvironmentObject var workspaceStore: WorkspaceStore

    @Binding var inputText: String
    @Binding var loopEnabled: Bool
    @Binding var maxIterations: Int
    @Binding var completionPromise: String
    @Binding var showLoopSettings: Bool
    @Binding var animationState: AnimationState

    var body: some View {
        VStack(spacing: 0) {
            // Loop mode toggle
            if chatStore.loopStatus == .idle {
                VStack(alignment: .leading, spacing: 8) {
                    Button {
                        withAnimation {
                            showLoopSettings.toggle()
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 10))
                                .rotationEffect(.degrees(showLoopSettings ? 90 : 0))

                            Text("↻ Loop Mode")
                                .font(.system(size: 12))

                            if loopEnabled {
                                Text("✓")
                                    .foregroundColor(.smolOrange)
                            }
                        }
                        .foregroundColor(loopEnabled ? .smolOrange : .smolBrownLight)
                    }
                    .buttonStyle(.plain)

                    if showLoopSettings {
                        VStack(alignment: .leading, spacing: 10) {
                            Toggle("Enable for next message", isOn: $loopEnabled)
                                .font(.system(size: 12))
                                .foregroundColor(.smolBrown)
                                .toggleStyle(.checkbox)

                            if loopEnabled {
                                HStack(spacing: 12) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Max Loops")
                                            .font(.system(size: 10))
                                            .foregroundColor(.smolBrownLight)
                                        TextField("10", value: $maxIterations, format: .number)
                                            .textFieldStyle(.roundedBorder)
                                            .frame(width: 60)
                                    }

                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Stop Word")
                                            .font(.system(size: 10))
                                            .foregroundColor(.smolBrownLight)
                                        TextField("DONE", text: $completionPromise)
                                            .textFieldStyle(.roundedBorder)
                                            .frame(width: 80)
                                    }
                                }

                                Text("💡 Tell me to say \(completionPromise) when finished")
                                    .font(.system(size: 10))
                                    .foregroundColor(.smolBrownLight)
                            }
                        }
                        .padding(10)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
                .padding(.horizontal, 12)
                .padding(.top, 8)
            }

            // Input field
            HStack(spacing: 8) {
                TextField(loopEnabled ? "What should I work on? 🔄" : "Ask me anything...", text: $inputText, axis: .vertical)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13))
                    .foregroundColor(.smolBrown)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(loopEnabled ? Color.smolOrange.opacity(0.5) : Color.smolTan, lineWidth: 2)
                    )
                    .lineLimit(1...4)
                    .disabled(chatStore.isStreaming || chatStore.loopStatus == .running)
                    .onSubmit {
                        sendMessage()
                    }

                Button {
                    sendMessage()
                } label: {
                    Image(systemName: "paperplane.fill")
                        .font(.system(size: 14))
                        .foregroundColor(.white)
                        .frame(width: 36, height: 36)
                        .background(
                            inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || chatStore.isStreaming
                            ? Color.smolTan
                            : Color.smolOrange
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || chatStore.isStreaming || chatStore.loopStatus == .running)
            }
            .padding(12)
            .background(Color.smolBeige.opacity(0.5))
        }
    }

    private func sendMessage() {
        let trimmedInput = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedInput.isEmpty else { return }

        let _ = chatStore.addMessage(role: .user, content: trimmedInput)
        inputText = ""

        if loopEnabled {
            chatStore.startLoop(maxIterations: maxIterations, completionPromise: completionPromise)
            loopEnabled = false
        }

        Task {
            await sendToClaudeAPI()
        }
    }

    private func sendToClaudeAPI() async {
        guard let apiKey = authStore.getApiKey() else { return }

        let api = ClaudeAPI(apiKey: apiKey)

        // Wire up file system service if workspace is set
        if workspaceStore.hasWorkspace {
            api.fileSystemService = workspaceStore.fileSystemService
        }

        // Build messages array for the API
        let messages: [[String: Any]] = chatStore.messages.map { msg in
            ["role": msg.role.rawValue, "content": msg.content]
        }

        animationState = .thinking

        await api.sendMessage(
            messages: messages,
            systemPrompt: nil,
            onStart: {
                let _ = chatStore.startStreaming()
            },
            onChunk: { chunk in
                chatStore.appendToStream(chunk)
                animationState = .speaking
            },
            onToolUse: { toolName, status in
                // Could show tool use in UI here
                print("Tool: \(toolName) - \(status)")
            },
            onComplete: {
                let content = chatStore.getStreamContent()
                chatStore.finalizeStream()
                handleLoopContinuation(content: content)
            },
            onError: { error in
                print("Error: \(error)")
                chatStore.finalizeStream()
                chatStore.cancelLoop()
                animationState = .idle
            }
        )
    }

    private func handleLoopContinuation(content: String) {
        guard chatStore.loopEnabled, chatStore.loopStatus == .running else {
            animationState = .idle
            return
        }

        if chatStore.checkCompletionPromise(content) {
            chatStore.completeLoop(.completed)
            animationState = .idle
            return
        }

        if chatStore.currentIteration >= chatStore.maxIterations {
            chatStore.completeLoop(.maxReached)
            animationState = .idle
            return
        }

        chatStore.incrementIteration()

        // Continue with next iteration
        Task {
            try? await Task.sleep(nanoseconds: 500_000_000) // 0.5 second delay

            let continuePrompt = "Continue working on the task. Remember to output <promise>\(chatStore.completionPromise)</promise> when completely done.\n\nIteration \(chatStore.currentIteration)/\(chatStore.maxIterations)"
            let _ = chatStore.addMessage(role: .user, content: continuePrompt)

            await sendToClaudeAPI()
        }
    }
}

#Preview {
    ChatView(animationState: .constant(.idle), pendingRecipe: .constant(nil), pendingRecipeInput: .constant(nil))
        .environmentObject(ChatStore())
        .environmentObject(AuthStore())
        .environmentObject(WorkspaceStore())
        .frame(width: 380, height: 400)
}
