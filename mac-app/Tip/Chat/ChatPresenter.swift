import AppKit
import Foundation

struct ChatMessage: Identifiable, Equatable {
    enum Role {
        case user
        case assistant
        case error
        /// What Tip itself reports, e.g. the progress of a login.
        case status
    }

    let id = UUID()
    let role: Role
    var text: String
    /// For an error: it means you need to log in, so the chat offers a login button.
    var needsLogin = false
}

@MainActor
final class ChatPresenter: ObservableObject {

    @Published private(set) var messages: [ChatMessage] = []
    /// A turn is running.
    @Published private(set) var isRunning = false
    /// The agent's login is running, waiting for you to finish it in the browser.
    @Published private(set) var isLoggingIn = false
    @Published var input: String = ""

    let title: String

    private let backend: ChatBackend
    private var session: String?
    private var turn: ChatTurn?
    private var turnTask: Task<Void, Never>?
    /// The last turn's message and the session it started from, to run it again after a login.
    private var lastTurn: (message: String?, session: String?) = (nil, nil)

    init(title: String, backend: ChatBackend) {
        self.title = title
        self.backend = backend
    }

    /// What the agent is doing right now, e.g. "Reading notes.txt", while a turn runs.
    @Published private(set) var activity: String?

    /// The account the agent is logged in with. Nil while Tip checks it.
    @Published private(set) var account: ChatAccountStatus?
    /// The model the agent reported, e.g. "claude-opus-5-5". Nil until it reports one.
    @Published private(set) var reportedModel: String?
    /// Fast mode was asked for, but the agent didn't use it.
    @Published private(set) var isFastModeOff = false

    /// The agent this chat runs, for the bar that shows its account and model. Nil for a provider script's chat.
    var agent: ChatAgent? {
        return backend.loginAgent
    }

    /// The model to show: the one the agent reported, else the one the chat asks for.
    var modelName: String {
        if let reportedModel {
            return reportedModel
        }
        return backend.model.isEmpty ? R.string.localizable.chatModelDefault() : backend.model
    }

    /// Whether the chat asks for fast mode.
    var asksForFastMode: Bool {
        return backend.fast
    }

    /// Checks which account the agent is logged in with.
    func loadAccount() {
        guard let agent = backend.loginAgent else { return }
        account = nil
        Task { [weak self] in
            let account = await ChatAgentInfo.account(for: agent)
            self?.account = account
        }
    }

    /// Whether the reply to the last message hasn't started yet.
    var isWaitingForReply: Bool {
        return isRunning && !isLoggingIn && messages.last?.role == .user
    }

    /// The agent to log in to, for the login button.
    var loginAgent: ChatAgent? {
        return backend.loginAgent
    }

    var canSend: Bool {
        return !isRunning && !input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func start() {
        guard messages.isEmpty && !isRunning else { return }
        if let firstMessage = backend.firstMessage, !firstMessage.isEmpty {
            messages.append(ChatMessage(role: .user, text: firstMessage))
        }
        loadAccount()
        run(message: nil)
    }

    func send() {
        guard canSend else { return }
        let message = input.trimmingCharacters(in: .whitespacesAndNewlines)
        input = ""
        messages.append(ChatMessage(role: .user, text: message))
        run(message: message)
    }

    /// Runs the agent's login, then runs the turn that failed again.
    func logIn() {
        guard !isRunning, let agent = backend.loginAgent else { return }
        for index in messages.indices {
            messages[index].needsLogin = false
        }
        messages.append(ChatMessage(role: .status, text: R.string.localizable.chatLoginStarted(agent.displayName)))

        isRunning = true
        isLoggingIn = true
        let turn = backend.runLogin()
        self.turn = turn

        turnTask = Task { [weak self] in
            var failed = false
            var output = ""
            for await event in turn.events {
                guard let self else { return }
                switch event {
                case .text(let text):
                    output += text
                    self.showLoginOutput(output)
                case .error(let error):
                    failed = true
                    self.messages.append(ChatMessage(role: .error, text: error, needsLogin: true))
                case .session, .activity, .model, .fastModeOff:
                    break
                }
            }
            guard let self else { return }
            let cancelled = Task.isCancelled
            self.isLoggingIn = false
            self.isRunning = false
            self.turn = nil
            self.turnTask = nil

            if !failed && !cancelled {
                self.messages.append(
                    ChatMessage(role: .status, text: R.string.localizable.chatLoginSucceeded(agent.displayName))
                )
                self.loadAccount()
                self.session = self.lastTurn.session
                self.run(message: self.lastTurn.message)
            }
        }
    }

    /// Shows what the login prints, e.g. the URL to open if the browser didn't open, under the login's status.
    private func showLoginOutput(_ output: String) {
        let text = output.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        if let last = messages.indices.last, messages[last].role == .status, messages.count >= 2,
            messages[last - 1].role == .status
        {
            messages[last].text = text
        } else {
            messages.append(ChatMessage(role: .status, text: text))
        }
    }

    func stop() {
        turn?.cancel()
        turnTask?.cancel()
    }

    func copy(_ message: ChatMessage) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(message.text, forType: .string)
    }

    private func run(message: String?) {
        isRunning = true
        lastTurn = (message, session)
        let turn = backend.runTurn(message: message, session: session)
        self.turn = turn

        turnTask = Task { [weak self] in
            for await event in turn.events {
                guard let self else { return }
                self.apply(event)
            }
            guard let self else { return }
            self.isRunning = false
            self.activity = nil
            self.turn = nil
            self.turnTask = nil
        }
    }

    private func apply(_ event: ChatEvent) {
        switch event {
        case .activity(let activity):
            self.activity = activity
        case .model(let model):
            reportedModel = model
        case .fastModeOff(let reason):
            guard backend.fast, !isFastModeOff else { return }
            isFastModeOff = true
            let text =
                reason == "extra_usage_disabled"
                ? R.string.localizable.chatFastModeOffExtraUsage()
                : R.string.localizable.chatFastModeOff(reason)
            messages.append(ChatMessage(role: .status, text: text))
        case .session(let session):
            if !session.isEmpty {
                self.session = session
            }
        case .text(let text):
            activity = nil
            if let last = messages.indices.last, messages[last].role == .assistant {
                messages[last].text += text
            } else if !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                messages.append(ChatMessage(role: .assistant, text: text))
            }
        case .error(let error):
            // An agent can report the same failure twice, e.g. Codex's `error` and `turn.failed`.
            if messages.last?.role == .error && messages.last?.text == error { return }
            // Claude Code sends some failures, such as "Not logged in", as the reply and then again as the error.
            if let last = messages.indices.last, messages[last].role == .assistant,
                messages[last].text.trimmingCharacters(in: .whitespacesAndNewlines)
                    == error.trimmingCharacters(in: .whitespacesAndNewlines)
            {
                messages[last] = ChatMessage(role: .error, text: error, needsLogin: needsLogin(error))
                return
            }
            messages.append(ChatMessage(role: .error, text: error, needsLogin: needsLogin(error)))
        }
    }

    private func needsLogin(_ error: String) -> Bool {
        return backend.loginAgent?.isLoginError(error) ?? false
    }
}
