import Foundation
import OSLog

/// An AI agent that Tip can chat with through its own chat script.
enum ChatAgent: String, CaseIterable, Identifiable, Codable {
    case claude
    case codex

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .claude:
            return "Claude Code"
        case .codex:
            return "Codex"
        }
    }

    /// Whether an error from this agent means you need to log in.
    func isLoginError(_ message: String) -> Bool {
        let text = message.lowercased()
        let hints = [
            "not logged in", "/login", "log in", "login", "invalid api key", "oauth token", "authentication_error",
            "unauthorized", "401",
        ]
        return hints.contains { text.contains($0) }
    }
}

/// Runs the turns of one chat.
protocol ChatBackend {
    /// The message shown as the first one in the chat, before its reply.
    var firstMessage: String? { get }

    /// Runs one turn and streams what happens. `message` is nil for the first turn. `session` is the last `session`
    /// event of the previous turns.
    func runTurn(message: String?, session: String?) -> ChatTurn

    /// The agent to log in to when a turn fails because you aren't logged in. Nil when Tip can't log in for this chat.
    var loginAgent: ChatAgent? { get }

    /// Runs the agent's login, which opens the browser, and streams what it prints as text.
    func runLogin() -> ChatTurn
}

extension ChatBackend {
    var loginAgent: ChatAgent? { nil }

    func runLogin() -> ChatTurn {
        return ChatTurn.failed(R.string.localizable.chatErrorNoReply())
    }
}

/// One running turn of a chat.
final class ChatTurn {
    let events: AsyncStream<ChatEvent>
    private let onCancel: () -> Void

    init(events: AsyncStream<ChatEvent>, onCancel: @escaping () -> Void) {
        self.events = events
        self.onCancel = onCancel
    }

    func cancel() {
        onCancel()
    }

    /// Runs `script` and turns what it prints into events. With `reportsExitFailure`, a script that exits with an
    /// error status always ends with an error event, even after it printed something.
    static func run(
        script: URL,
        arguments: [String],
        parser: ChatOutputParser,
        reportsExitFailure: Bool = false
    ) -> ChatTurn {
        let logger = Logger(subsystem: "tanin.tip", category: "ChatTurn")
        let runner = StreamingScriptRunner(script: script, arguments: arguments)

        let events = AsyncStream<ChatEvent> { continuation in
            let task = Task {
                logger.info("Run: \(script.path, privacy: .public) with args: \(arguments, privacy: .public)")

                let lock = NSLock()
                var parser = parser
                var sawOutput = false

                do {
                    let result = try await runner.run { line in
                        lock.lock()
                        let events = parser.parse(line: line)
                        let showsSomething = events.contains {
                            switch $0 {
                            case .text, .error: true
                            case .session, .activity: false
                            }
                        }
                        if showsSomething {
                            sawOutput = true
                        }
                        lock.unlock()
                        for event in events {
                            continuation.yield(event)
                        }
                    }

                    let stderr = String(decoding: result.stderr, as: UTF8.self)
                    logger.info("stderr: \(stderr, privacy: .public)")

                    let hadOutput = lock.withLock { sawOutput }

                    if !result.cancelled && reportsExitFailure && hadOutput, let error = result.error {
                        let detail = stderr.trimmingCharacters(in: .whitespacesAndNewlines)
                        continuation.yield(
                            .error(detail.isEmpty ? error.localizedDescription : String(detail.suffix(2000)))
                        )
                    } else if !result.cancelled && !hadOutput {
                        // Nothing was shown, so explain why.
                        let detail = stderr.trimmingCharacters(in: .whitespacesAndNewlines)
                        if !detail.isEmpty {
                            continuation.yield(.error(String(detail.suffix(2000))))
                        } else if let error = result.error {
                            continuation.yield(.error(error.localizedDescription))
                        } else {
                            continuation.yield(.error(R.string.localizable.chatErrorNoReply()))
                        }
                    }
                } catch {
                    logger.error("Cannot run \(script.path, privacy: .public): \(error, privacy: .public)")
                    continuation.yield(.error(error.localizedDescription))
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in
                task.cancel()
            }
        }

        return ChatTurn(events: events, onCancel: { runner.cancel() })
    }

    /// A turn that fails right away.
    static func failed(_ message: String) -> ChatTurn {
        let events = AsyncStream<ChatEvent> { continuation in
            continuation.yield(.error(message))
            continuation.finish()
        }
        return ChatTurn(events: events, onCancel: {})
    }
}

/// A chat whose every turn is run by the provider script.
///
/// The first turn runs `provider.script <args...>`. Each later turn runs
/// `provider.script <args...> --chat-session <session> --chat-message <message>`.
struct ProviderScriptChatBackend: ChatBackend {
    let args: [String]
    let firstMessage: String?

    func runTurn(message: String?, session: String?) -> ChatTurn {
        var arguments = args
        if let message {
            arguments += ["--chat-session", session ?? "", "--chat-message", message]
        }
        return ChatTurn.run(
            script: ExternalTipper.Constants.providerPath,
            arguments: arguments,
            parser: ProviderChatOutputParser()
        )
    }
}

/// A chat with Claude Code or Codex, run by Tip's own chat script.
struct AgentChatBackend: ChatBackend {
    let agent: ChatAgent
    let prompt: String
    /// The folder to run the agent in, or "" for Tip's own chat folder.
    let folder: String

    var firstMessage: String? { prompt }

    var loginAgent: ChatAgent? { agent }

    func runLogin() -> ChatTurn {
        guard let script = AgentChatScript.install() else {
            return ChatTurn.failed(R.string.localizable.chatErrorNoPermission(ExternalTipper.Constants.scriptDir.path))
        }
        return ChatTurn.run(
            script: script,
            arguments: [agent.rawValue, folder, "--login"],
            parser: PlainTextOutputParser(),
            reportsExitFailure: true
        )
    }

    func runTurn(message: String?, session: String?) -> ChatTurn {
        guard let script = AgentChatScript.install() else {
            return ChatTurn.failed(R.string.localizable.chatErrorNoPermission(ExternalTipper.Constants.scriptDir.path))
        }

        let parser: ChatOutputParser =
            switch agent {
            case .claude: ClaudeChatOutputParser()
            case .codex: CodexChatOutputParser()
            }

        return ChatTurn.run(
            script: script,
            arguments: [agent.rawValue, folder, session ?? "", message ?? prompt],
            parser: parser
        )
    }
}

/// The script that Tip writes into its script folder to run Claude Code or Codex, because the sandboxed app can only
/// run scripts from that folder.
enum AgentChatScript {

    static let url = ExternalTipper.Constants.scriptDir.appendingPathComponent("tip-agent-chat.script")

    private static let logger = Logger(subsystem: "tanin.tip", category: "AgentChatScript")

    /// Writes the script if it's missing or out of date. Returns nil when Tip isn't allowed to write into the folder.
    static func install() -> URL? {
        let fileManager = FileManager.default
        if let existing = try? String(contentsOf: url, encoding: .utf8), existing == content,
            fileManager.isExecutableFile(atPath: url.path)
        {
            return url
        }

        guard ScriptFolderAccess.hasAccess else {
            logger.error("No write access to \(ExternalTipper.Constants.scriptDir.path, privacy: .public)")
            return nil
        }

        try? fileManager.removeItem(at: url)
        let created = fileManager.createFile(
            atPath: url.path,
            contents: content.data(using: .utf8),
            attributes: [FileAttributeKey.posixPermissions: NSNumber(value: 0o755)]
        )
        if !created {
            logger.error("Cannot write \(url.path, privacy: .public)")
            return nil
        }
        return url
    }

    /// Arguments: `<claude|codex> <session ID, or empty for a new chat> <message>`.
    static let content = #"""
        #!/bin/bash
        # Written by Programmable Tooltip to chat with Claude Code or Codex. Tip rewrites it, so don't edit it.
        # Usage: tip-agent-chat.script <claude|codex> <folder> <session ID, or empty for a new chat> <message>
        #        tip-agent-chat.script <claude|codex> <folder> --login
        # <folder> is the folder to run the agent in, or empty for Tip's own chat folder.

        agent="$1"
        folder="$2"
        session="$3"
        message="$4"

        # Tip doesn't start this script from a login shell, so find the real home folder and the usual install folders.
        # Claude Code needs USER to find its login in the Keychain.
        USER="$(/usr/bin/id -un)"
        LOGNAME="$USER"
        HOME="$(eval echo "~$USER")"
        export USER LOGNAME HOME
        export PATH="$HOME/.local/bin:$HOME/.claude/local:/opt/homebrew/bin:/usr/local/bin:$HOME/.npm-global/bin:$HOME/.bun/bin:$HOME/.volta/bin:$PATH:/usr/bin:/bin"

        find_agent() {
          local found
          found="$(command -v "$1")"
          if [ -z "$found" ]; then
            # Fall back to the PATH of the user's login shell, e.g. for a version manager.
            found="$("${SHELL:-/bin/zsh}" -lc "command -v $1" 2>/dev/null </dev/null | tail -n 1)"
          fi
          echo "$found"
        }

        # Logs in through the browser. Stops waiting after 5 minutes, because nothing tells the login that the chat window
        # was closed while it waits for the browser.
        login() {
          "$@" </dev/null 2>&1 &
          local pid=$!
          (
            sleep 300 &
            local timer=$!
            trap 'kill "$timer" 2>/dev/null; exit 0' TERM
            wait "$timer"
            echo "Stopped waiting for the login after 5 minutes." >&2
            kill "$pid" 2>/dev/null
          ) >/dev/null &
          local watcher=$!
          wait "$pid"
          local status=$?
          kill "$watcher" 2>/dev/null
          exit "$status"
        }

        # Both agents look up a session by the folder it was started in, so a chat always runs in the same one.
        if [ -n "$folder" ]; then
          case "$folder" in
            "~") folder="$HOME" ;;
            "~/"*) folder="$HOME/${folder#\~/}" ;;
          esac
          if [ ! -d "$folder" ]; then
            echo "The folder $folder doesn't exist. Choose another one in Settings > Built-in Tips." >&2
            exit 1
          fi
          cd "$folder" || exit 1
          # In a folder you chose, Claude Code can read its files and use its skills, but not change files or run commands.
          claude_tools="Read,Grep,Glob,Skill"
        else
          dir="$HOME/Library/Application Support/Programmable Tooltip/chat"
          mkdir -p "$dir" && cd "$dir" || exit 1
          claude_tools=""
        fi

        case "$agent" in
          claude)
            bin="$(find_agent claude)"
            if [ -z "$bin" ]; then
              echo "Claude Code isn't installed, or Tip can't find it. Install it from https://claude.com/claude-code" >&2
              exit 1
            fi
            if [ "$session" = "--login" ]; then
              login "$bin" auth login
            elif [ -n "$session" ]; then
              exec "$bin" -p --output-format stream-json --verbose --include-partial-messages --tools "$claude_tools" \
                --resume "$session" -- "$message" </dev/null
            else
              exec "$bin" -p --output-format stream-json --verbose --include-partial-messages --tools "$claude_tools" \
                -- "$message" </dev/null
            fi
            ;;
          codex)
            bin="$(find_agent codex)"
            if [ -z "$bin" ]; then
              echo "Codex isn't installed, or Tip can't find it. Install it from https://developers.openai.com/codex" >&2
              exit 1
            fi
            if [ "$session" = "--login" ]; then
              login "$bin" login
            elif [ -n "$session" ]; then
              exec "$bin" exec resume --json --skip-git-repo-check -c 'sandbox_mode="read-only"' \
                -- "$session" "$message" </dev/null
            else
              exec "$bin" exec --json --skip-git-repo-check --sandbox read-only -- "$message" </dev/null
            fi
            ;;
          *)
            echo "Unknown agent: $agent" >&2
            exit 1
            ;;
        esac
        """#
}
