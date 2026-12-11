import Foundation

/// Something that happened during one turn of a chat.
enum ChatEvent: Equatable {
    /// More of the reply. It's added to what has arrived so far.
    case text(String)
    /// What identifies the conversation, to be passed back on the next turn.
    case session(String)
    /// The turn failed.
    case error(String)
    /// What the agent is doing, e.g. reading a file, shown until more of the reply arrives.
    case activity(String)
    /// The model the agent runs, e.g. "claude-opus-5-5".
    case model(String)
    /// The agent didn't use fast mode. The reason is the agent's own, e.g. "extra_usage_disabled".
    case fastModeOff(reason: String)
    /// The agent wanted to use tools that need your permission, and was refused because nobody could answer.
    case permissionRequests([ChatPermissionRequest])
    /// The agent called a tool, e.g. ran a command.
    case toolCall(ChatToolCall)
    /// What a tool call returned. `id` is the tool call's.
    case toolResult(id: String, output: String, isError: Bool)
}

/// A tool call the agent made, shown in the chat.
struct ChatToolCall: Equatable, Identifiable {
    let id: String
    /// What the agent did, e.g. "Running git status".
    let summary: String
    /// The tool's input, e.g. the command, or the input as JSON.
    let input: String
    /// What the tool returned, or nil while it runs.
    var output: String?
    var isError = false

    /// The most of a tool's output to keep, so a huge file read doesn't slow the chat down.
    static let maxOutputLength = 20_000

    init(id: String, summary: String, input: String) {
        self.id = id
        self.summary = summary
        self.input = input
    }

    /// From a Claude Code `tool_use` block.
    init(id: String, tool: String, input: [String: Any]) {
        let text: String
        if tool == "Bash", let command = input["command"] as? String {
            text = command
        } else if let data = try? JSONSerialization.data(
            withJSONObject: input,
            options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        ) {
            text = String(decoding: data, as: UTF8.self)
        } else {
            text = ""
        }
        self.init(id: id, summary: ChatActivity.describe(tool: tool, input: input), input: text)
    }

    static func truncated(_ output: String) -> String {
        guard output.count > maxOutputLength else { return output }
        return String(output.prefix(maxOutputLength)) + "\n…"
    }
}

/// A tool call that Claude Code refused because it needs your permission, e.g. running a command.
struct ChatPermissionRequest: Equatable, Identifiable {
    /// What the agent wants to do, e.g. "Run this command".
    let summary: String
    /// The command, file or web page, or "" when there's nothing more to show.
    let detail: String
    /// The Claude Code permission rule that allows this call, e.g. `Bash(git status)`.
    let rule: String

    var id: String { rule }

    init(summary: String, detail: String, rule: String) {
        self.summary = summary
        self.detail = detail
        self.rule = rule
    }

    /// From an entry of `permission_denials` in Claude Code's `result` event.
    init(tool: String, input: [String: Any]) {
        func string(_ key: String) -> String? {
            return (input[key] as? String).flatMap { $0.isEmpty ? nil : $0 }
        }
        switch tool {
        case "Bash":
            let command = string("command") ?? ""
            self.init(summary: R.string.localizable.chatPermissionRun(), detail: command, rule: "Bash(\(command))")
        case "Edit", "Write", "MultiEdit", "NotebookEdit":
            let path = string("file_path") ?? string("notebook_path") ?? ""
            // Claude Code's rules for changing files are all `Edit(...)`. An absolute path starts with `//` there.
            let rule = path.hasPrefix("/") ? "Edit(/\(path))" : tool
            self.init(summary: R.string.localizable.chatPermissionEdit(), detail: path, rule: rule)
        case "WebFetch":
            let url = string("url") ?? ""
            let rule = URL(string: url)?.host.map { "WebFetch(domain:\($0))" } ?? tool
            self.init(summary: R.string.localizable.chatPermissionFetch(), detail: url, rule: rule)
        default:
            self.init(summary: R.string.localizable.chatPermissionTool(tool), detail: "", rule: tool)
        }
    }
}

/// Describes a tool call for the chat's activity line, e.g. "Reading notes.txt".
enum ChatActivity {
    static func describe(tool: String, input: [String: Any]) -> String {
        func string(_ key: String) -> String? {
            return (input[key] as? String).flatMap { $0.isEmpty ? nil : $0 }
        }
        switch tool {
        case "Read":
            let file = string("file_path").map { ($0 as NSString).lastPathComponent } ?? ""
            return R.string.localizable.chatActivityRead(file)
        case "Grep":
            return R.string.localizable.chatActivitySearch(string("pattern") ?? "")
        case "Glob":
            return R.string.localizable.chatActivityFind(string("pattern") ?? "")
        case "Skill":
            return R.string.localizable.chatActivitySkill(string("skill") ?? string("name") ?? "")
        default:
            return R.string.localizable.chatActivityTool(tool)
        }
    }
}

/// Turns the lines a chat script prints into chat events.
protocol ChatOutputParser {
    mutating func parse(line: String) -> [ChatEvent]
}

extension ChatOutputParser {
    fileprivate func json(_ line: String) -> [String: Any]? {
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let data = trimmed.data(using: .utf8) else { return nil }
        return (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
    }
}

/// The format a provider script prints for a chat: one JSON object per line.
///
/// ```
/// {"type": "text", "value": "Part of the reply"}
/// {"type": "session", "value": "an ID to get back on the next turn"}
/// {"type": "error", "value": "What went wrong"}
/// {"type": "activity", "value": "Reading notes.txt"}
/// ```
struct ProviderChatOutputParser: ChatOutputParser {
    mutating func parse(line: String) -> [ChatEvent] {
        guard let object = json(line) else {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            // Show what isn't JSON instead of dropping it, so a script that prints plain text still shows something.
            return trimmed.isEmpty ? [] : [.text(line + "\n")]
        }
        let value = object["value"] as? String ?? ""

        switch object["type"] as? String {
        case "text":
            return [.text(value)]
        case "session":
            return [.session(value)]
        case "error":
            return [.error(value)]
        case "activity":
            return [.activity(value)]
        default:
            return []
        }
    }
}

/// Shows each line as it is, e.g. what a login prints.
struct PlainTextOutputParser: ChatOutputParser {
    mutating func parse(line: String) -> [ChatEvent] {
        return [.text(line + "\n")]
    }
}

/// `claude -p --output-format stream-json --verbose --include-partial-messages`
struct ClaudeChatOutputParser: ChatOutputParser {
    private var hasText = false
    /// Whether text deltas arrived for the current message. If they did, its full text in the `assistant` event is
    /// already shown.
    private var hasDeltasInMessage = false

    mutating func parse(line: String) -> [ChatEvent] {
        guard let object = json(line) else { return [] }
        var events: [ChatEvent] = []

        if object["type"] as? String == "system", object["subtype"] as? String == "init" {
            if let sessionID = object["session_id"] as? String {
                events.append(.session(sessionID))
            }
            if let model = object["model"] as? String, !model.isEmpty {
                events.append(.model(model))
            }
        }

        switch object["type"] as? String {
        case "stream_event":
            guard let event = object["event"] as? [String: Any] else { break }
            switch event["type"] as? String {
            case "message_start":
                hasDeltasInMessage = false
            case "content_block_start":
                if let block = event["content_block"] as? [String: Any], block["type"] as? String == "text",
                    hasText
                {
                    events.append(.text("\n\n"))
                }
            case "content_block_delta":
                if let delta = event["delta"] as? [String: Any], delta["type"] as? String == "text_delta",
                    let text = delta["text"] as? String
                {
                    hasText = true
                    hasDeltasInMessage = true
                    events.append(.text(text))
                }
            default:
                break
            }
        case "assistant":
            guard let message = object["message"] as? [String: Any],
                let content = message["content"] as? [[String: Any]]
            else { break }
            for block in content where block["type"] as? String == "tool_use" {
                if let name = block["name"] as? String {
                    let input = block["input"] as? [String: Any] ?? [:]
                    events.append(.activity(ChatActivity.describe(tool: name, input: input)))
                    if let id = block["id"] as? String {
                        events.append(.toolCall(ChatToolCall(id: id, tool: name, input: input)))
                    }
                }
            }
            // An older Claude Code that doesn't stream partial messages.
            guard !hasDeltasInMessage else { break }
            for block in content where block["type"] as? String == "text" {
                if let text = block["text"] as? String, !text.isEmpty {
                    events.append(.text(hasText ? "\n\n" + text : text))
                    hasText = true
                }
            }
        case "user":
            // The results of tool calls.
            guard let message = object["message"] as? [String: Any],
                let content = message["content"] as? [[String: Any]]
            else { break }
            for block in content where block["type"] as? String == "tool_result" {
                guard let id = block["tool_use_id"] as? String else { continue }
                let output: String
                if let text = block["content"] as? String {
                    output = text
                } else if let parts = block["content"] as? [[String: Any]] {
                    output = parts.compactMap { $0["text"] as? String }.joined(separator: "\n")
                } else {
                    output = ""
                }
                events.append(
                    .toolResult(
                        id: id,
                        output: ChatToolCall.truncated(output),
                        isError: block["is_error"] as? Bool ?? false
                    )
                )
            }
        case "result":
            if let sessionID = object["session_id"] as? String {
                events.append(.session(sessionID))
            }
            // The init event says fast mode is on when it's asked for. Only the result says whether it was used.
            if object["fast_mode_state"] as? String == "off",
                let reason = object["fast_mode_disabled_reason"] as? String
            {
                events.append(.fastModeOff(reason: reason))
            }
            if let denials = object["permission_denials"] as? [[String: Any]] {
                var requests: [ChatPermissionRequest] = []
                for denial in denials {
                    guard let tool = denial["tool_name"] as? String else { continue }
                    let request = ChatPermissionRequest(
                        tool: tool,
                        input: denial["tool_input"] as? [String: Any] ?? [:]
                    )
                    // The agent may have tried the same thing more than once.
                    if !requests.contains(where: { $0.rule == request.rule }) {
                        requests.append(request)
                    }
                }
                if !requests.isEmpty {
                    events.append(.permissionRequests(requests))
                }
            }
            if object["is_error"] as? Bool == true {
                let message =
                    object["result"] as? String
                    ?? (object["errors"] as? [String])?.joined(separator: "\n")
                    ?? object["subtype"] as? String
                    ?? "Claude Code failed."
                events.append(.error(message))
            }
        default:
            break
        }

        return events
    }
}

/// `codex exec --json`
struct CodexChatOutputParser: ChatOutputParser {
    private var hasText = false

    mutating func parse(line: String) -> [ChatEvent] {
        guard let object = json(line) else { return [] }

        switch object["type"] as? String {
        case "thread.started":
            if let threadID = object["thread_id"] as? String {
                return [.session(threadID)]
            }
        case "item.started":
            if let item = object["item"] as? [String: Any], item["type"] as? String == "command_execution",
                let command = item["command"] as? String
            {
                let summary = R.string.localizable.chatActivityRun(command)
                var events: [ChatEvent] = [.activity(summary)]
                if let id = item["id"] as? String {
                    events.append(.toolCall(ChatToolCall(id: id, summary: summary, input: command)))
                }
                return events
            }
        case "item.completed":
            guard let item = object["item"] as? [String: Any] else { break }
            switch item["type"] as? String {
            case "agent_message":
                if let text = item["text"] as? String {
                    defer { hasText = true }
                    return [.text(hasText ? "\n\n" + text : text)]
                }
            case "command_execution":
                if let id = item["id"] as? String {
                    let exitCode = item["exit_code"] as? Int ?? 0
                    let failed = exitCode != 0 || item["status"] as? String == "failed"
                    return [
                        .toolResult(
                            id: id,
                            output: ChatToolCall.truncated(item["aggregated_output"] as? String ?? ""),
                            isError: failed
                        )
                    ]
                }
            default:
                break
            }
        case "turn.failed":
            let error = object["error"] as? [String: Any]
            return [.error(error?["message"] as? String ?? "Codex failed.")]
        case "error":
            return [.error(object["message"] as? String ?? "Codex failed.")]
        default:
            break
        }
        return []
    }
}
