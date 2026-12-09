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
                    events.append(
                        .activity(ChatActivity.describe(tool: name, input: block["input"] as? [String: Any] ?? [:]))
                    )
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
                return [.activity(R.string.localizable.chatActivityRun(command))]
            }
        case "item.completed":
            if let item = object["item"] as? [String: Any], item["type"] as? String == "agent_message",
                let text = item["text"] as? String
            {
                defer { hasText = true }
                return [.text(hasText ? "\n\n" + text : text)]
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
