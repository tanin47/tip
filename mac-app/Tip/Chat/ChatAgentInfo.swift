import Foundation
import OSLog

/// The account an agent is logged in with.
struct ChatAccount: Equatable {
    /// The email of the account, when the agent knows it.
    let email: String?
    /// The plan, e.g. "Pro".
    let plan: String?
    /// How the agent logs in when there's no email to show, e.g. "API key".
    let method: String?

    /// E.g. "you@example.com · Pro".
    var summary: String {
        let parts = [email ?? method, plan].compactMap { $0 }.filter { !$0.isEmpty }
        return parts.isEmpty ? R.string.localizable.chatAccountLoggedIn() : parts.joined(separator: " · ")
    }
}

/// Whether an agent is logged in, and with which account.
enum ChatAccountStatus: Equatable {
    case loggedIn(ChatAccount)
    case loggedOut
    /// Tip can't tell, e.g. because the agent isn't installed. The message says why.
    case unknown(String)

    /// E.g. "you@example.com · Pro", or "Not logged in".
    var summary: String {
        switch self {
        case .loggedIn(let account):
            return account.summary
        case .loggedOut:
            return R.string.localizable.chatAccountLoggedOut()
        case .unknown(let message):
            return message
        }
    }
}

/// A model you can pick for an AI chat tip.
struct ChatModel: Equatable, Identifiable, Hashable {
    /// What Tip passes to the agent's `--model`. "" for the agent's default model.
    let id: String
    let name: String

    static let defaultModel = ChatModel(id: "", name: R.string.localizable.chatModelDefault())
}

/// Asks the agents which account they're logged in with and which models they offer.
enum ChatAgentInfo {

    private static let logger = Logger(subsystem: "tanin.tip", category: "ChatAgentInfo")

    /// The models to pick from for `agent`, starting with the agent's default.
    static func models(for agent: ChatAgent) async -> [ChatModel] {
        switch agent {
        case .claude:
            // Claude Code's aliases always pick the latest model of each kind.
            return [
                .defaultModel,
                ChatModel(id: "fable", name: "Fable"),
                ChatModel(id: "opus", name: "Opus"),
                ChatModel(id: "sonnet", name: "Sonnet"),
                ChatModel(id: "haiku", name: "Haiku"),
            ]
        case .codex:
            guard let output = await runScript(agent: agent, mode: "--models") else { return [.defaultModel] }
            return [.defaultModel] + parseCodexModels(output.stdout)
        }
    }

    /// Which account `agent` is logged in with.
    static func account(for agent: ChatAgent) async -> ChatAccountStatus {
        guard let output = await runScript(agent: agent, mode: "--account") else {
            return .unknown(R.string.localizable.chatAccountNoPermission())
        }
        let status: ChatAccountStatus? =
            switch agent {
            case .claude: parseClaudeAccount(output.stdout)
            case .codex: parseCodexAccount(output.stdout)
            }
        if let status {
            return status
        }
        let detail = output.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
        return .unknown(detail.isEmpty ? R.string.localizable.chatAccountUnknown() : detail)
    }

    /// `claude auth status --json`
    static func parseClaudeAccount(_ output: String) -> ChatAccountStatus? {
        guard let data = output.data(using: .utf8),
            let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let loggedIn = object["loggedIn"] as? Bool
        else { return nil }
        guard loggedIn else { return .loggedOut }

        let email = (object["email"] as? String).flatMap { $0.isEmpty ? nil : $0 }
        let plan = (object["subscriptionType"] as? String).flatMap { $0.isEmpty ? nil : $0.capitalized }
        var method: String? = nil
        if email == nil {
            switch object["authMethod"] as? String {
            case "claude.ai":
                method = "Claude.ai"
            case .some(let other) where !other.isEmpty:
                method =
                    other.lowercased().contains("key") ? R.string.localizable.chatAccountApiKey() : other
            default:
                method = nil
            }
        }
        return .loggedIn(ChatAccount(email: email, plan: plan, method: method))
    }

    /// What the chat script prints for Codex: the output of `codex login status`, then a `id_token_payload: ...` line
    /// with the claims of the login's ID token, which hold the email and the plan.
    static func parseCodexAccount(_ output: String) -> ChatAccountStatus? {
        var statusLines: [String] = []
        var claims: [String: Any] = [:]
        for line in output.split(separator: "\n", omittingEmptySubsequences: true).map(String.init) {
            if line.hasPrefix("id_token_payload:") {
                let payload = line.dropFirst("id_token_payload:".count).trimmingCharacters(in: .whitespaces)
                claims = decodeJWTPayload(payload) ?? [:]
            } else {
                statusLines.append(line)
            }
        }
        let status = statusLines.joined(separator: "\n").lowercased()
        if status.contains("not logged in") {
            return .loggedOut
        }
        guard status.contains("logged in") else { return nil }

        let email = (claims["email"] as? String).flatMap { $0.isEmpty ? nil : $0 }
        let auth = claims["https://api.openai.com/auth"] as? [String: Any]
        let plan = (auth?["chatgpt_plan_type"] as? String).flatMap { $0.isEmpty ? nil : $0.capitalized }
        var method: String? = nil
        if email == nil {
            method = status.contains("api key") ? R.string.localizable.chatAccountApiKey() : "ChatGPT"
        }
        return .loggedIn(ChatAccount(email: email, plan: plan, method: method))
    }

    /// The models in Codex's cache of the models your account can use, in Codex's order.
    static func parseCodexModels(_ output: String) -> [ChatModel] {
        guard let data = output.data(using: .utf8),
            let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let models = object["models"] as? [[String: Any]]
        else { return [] }

        return
            models
            .filter { ($0["visibility"] as? String ?? "list") == "list" }
            .sorted { ($0["priority"] as? Int ?? Int.max) < ($1["priority"] as? Int ?? Int.max) }
            .compactMap { model in
                guard let slug = model["slug"] as? String, !slug.isEmpty else { return nil }
                return ChatModel(id: slug, name: model["display_name"] as? String ?? slug)
            }
    }

    private static func decodeJWTPayload(_ payload: String) -> [String: Any]? {
        var base64 = payload.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        base64 += String(repeating: "=", count: (4 - base64.count % 4) % 4)
        guard let data = Data(base64Encoded: base64) else { return nil }
        return try? JSONSerialization.jsonObject(with: data) as? [String: Any]
    }

    /// Runs the chat script in `mode` and collects what it prints. Nil when Tip can't write the script.
    private static func runScript(agent: ChatAgent, mode: String) async -> (stdout: String, stderr: String)? {
        guard let script = AgentChatScript.install() else { return nil }
        let runner = StreamingScriptRunner(script: script, arguments: [agent.rawValue, mode])
        let lock = NSLock()
        var lines: [String] = []
        do {
            let result = try await runner.run { line in
                lock.withLock { lines.append(line) }
            }
            let stdout = lock.withLock { lines.joined(separator: "\n") }
            return (stdout, String(decoding: result.stderr, as: UTF8.self))
        } catch {
            logger.error("Cannot run the chat script: \(error, privacy: .public)")
            return ("", error.localizedDescription)
        }
    }
}
