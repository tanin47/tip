import Foundation

/// Something that happened during one turn of a chat.
enum ChatEvent: Equatable {
    /// More of the reply. It's added to what has arrived so far.
    case text(String)
    /// What identifies the conversation, to be passed back on the next turn.
    case session(String)
    /// The turn failed.
    case error(String)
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

        if let sessionID = object["session_id"] as? String, object["type"] as? String == "system",
            object["subtype"] as? String == "init"
        {
            events.append(.session(sessionID))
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
            // An older Claude Code that doesn't stream partial messages.
            guard !hasDeltasInMessage,
                let message = object["message"] as? [String: Any],
                let content = message["content"] as? [[String: Any]]
            else { break }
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
