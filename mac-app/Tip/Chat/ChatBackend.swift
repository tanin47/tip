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

/// Claude Code's permission modes, which decide what it may do without asking you.
enum ChatPermissionMode: String, CaseIterable, Identifiable {
    case ask = "default"
    case acceptEdits
    case plan
    case auto
    case bypassPermissions

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .ask: return R.string.localizable.chatPermissionModeAsk()
        case .acceptEdits: return R.string.localizable.chatPermissionModeAcceptEdits()
        case .plan: return R.string.localizable.chatPermissionModePlan()
        case .auto: return R.string.localizable.chatPermissionModeAuto()
        case .bypassPermissions: return R.string.localizable.chatPermissionModeBypass()
        }
    }

    var explanation: String {
        switch self {
        case .ask: return R.string.localizable.chatPermissionModeAskExplanation()
        case .acceptEdits: return R.string.localizable.chatPermissionModeAcceptEditsExplanation()
        case .plan: return R.string.localizable.chatPermissionModePlanExplanation()
        case .auto: return R.string.localizable.chatPermissionModeAutoExplanation()
        case .bypassPermissions: return R.string.localizable.chatPermissionModeBypassExplanation()
        }
    }

    var systemImage: String {
        switch self {
        case .ask: return "hand.raised"
        case .acceptEdits: return "pencil"
        case .plan: return "list.bullet.clipboard"
        case .auto: return "wand.and.stars"
        case .bypassPermissions: return "exclamationmark.shield"
        }
    }
}

/// What the agent may do in a turn.
struct ChatPermissions: Equatable {
    var mode: ChatPermissionMode = .ask
    /// Claude Code permission rules you allowed in this chat, e.g. `Bash(git status)`.
    var allowedRules: [String] = []
}

/// Runs the turns of one chat.
protocol ChatBackend {
    /// The message shown as the first one in the chat, before its reply.
    var firstMessage: String? { get }

    /// Runs one turn and streams what happens. `message` is nil for the first turn. `session` is the last `session`
    /// event of the previous turns. `permissions` only matter when `supportsPermissions` is true.
    func runTurn(message: String?, session: String?, permissions: ChatPermissions) -> ChatTurn

    /// Whether the agent can use tools that need your permission, so the chat offers permission modes and asks you to
    /// allow what the agent was refused.
    var supportsPermissions: Bool { get }

    /// The permission mode the chat starts in.
    var permissionMode: ChatPermissionMode { get }

    /// The agent to log in to when a turn fails because you aren't logged in. Nil when Tip can't log in for this chat.
    var loginAgent: ChatAgent? { get }

    /// Runs the agent's login, which opens the browser, and streams what it prints as text.
    func runLogin() -> ChatTurn

    /// The model the chat asks for, or "" for the agent's default.
    var model: String { get }

    /// Whether the chat asks for the agent's fast mode.
    var fast: Bool { get }
}

extension ChatBackend {
    var loginAgent: ChatAgent? { nil }

    var supportsPermissions: Bool { false }

    var permissionMode: ChatPermissionMode { .ask }

    var model: String { "" }

    var fast: Bool { false }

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
                            case .text, .error, .permissionRequests: true
                            case .session, .activity, .model, .fastModeOff, .toolCall, .toolResult: false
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

    func runTurn(message: String?, session: String?, permissions: ChatPermissions) -> ChatTurn {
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
    /// The model to use, or "" for the agent's default.
    let model: String
    /// Whether to ask for the agent's fast mode.
    let fast: Bool
    /// The permission mode the chat starts in, for Claude Code.
    let permissionMode: ChatPermissionMode

    var firstMessage: String? { prompt }

    var loginAgent: ChatAgent? { agent }

    /// Only Claude Code can use tools that need your permission. Codex runs in its read-only sandbox.
    var supportsPermissions: Bool {
        return agent == .claude
    }

    func runLogin() -> ChatTurn {
        guard let script = AgentChatScript.install() else {
            return ChatTurn.failed(R.string.localizable.chatErrorNoPermission(ExternalTipper.Constants.scriptDir.path))
        }
        return ChatTurn.run(
            script: script,
            arguments: [agent.rawValue, "--login"],
            parser: PlainTextOutputParser(),
            reportsExitFailure: true
        )
    }

    func runTurn(message: String?, session: String?, permissions: ChatPermissions) -> ChatTurn {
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
            arguments: Self.arguments(
                agent: agent,
                folder: folder,
                model: model,
                fast: fast,
                permissions: supportsPermissions ? permissions : nil,
                session: session,
                message: message ?? prompt
            ),
            parser: parser
        )
    }

    static func arguments(
        agent: ChatAgent,
        folder: String,
        model: String,
        fast: Bool,
        permissions: ChatPermissions?,
        session: String?,
        message: String
    ) -> [String] {
        var arguments = [agent.rawValue]
        if !folder.isEmpty {
            arguments += ["--folder", folder]
        }
        if !model.isEmpty {
            arguments += ["--model", model]
        }
        if fast {
            arguments.append("--fast")
        }
        if let permissions {
            arguments += ["--permission-mode", permissions.mode.rawValue]
            for rule in permissions.allowedRules {
                arguments += ["--allow", rule]
            }
        }
        if let session, !session.isEmpty {
            arguments += ["--session", session]
        }
        arguments += ["--", message]
        return arguments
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

    static let content = #"""
        #!/bin/bash
        # Written by Programmable Tooltip to chat with Claude Code or Codex. Tip rewrites it, so don't edit it.
        # Usage:
        #   tip-agent-chat.script <claude|codex> [--folder <folder>] [--model <model>] [--fast] [--session <ID>]
        #     [--permission-mode <mode>] [--allow <rule>]... -- <message>
        #   tip-agent-chat.script <claude|codex> --login     Logs in through the browser.
        #   tip-agent-chat.script <claude|codex> --account   Prints the account the agent is logged in with.
        #   tip-agent-chat.script codex --models             Prints Codex's cache of the models you can use.
        # Without --folder, the agent runs in Tip's own chat folder. Without --session, a new chat starts.
        # --permission-mode and --allow are for Claude Code: its permission mode, and permission rules to allow, e.g.
        # "Bash(git status)".

        agent="$1"
        shift
        mode="chat"
        folder=""
        model=""
        fast=""
        session=""
        permission_mode=""
        allow=()
        message=""
        while [ $# -gt 0 ]; do
          case "$1" in
            --folder) folder="$2"; shift 2 ;;
            --model) model="$2"; shift 2 ;;
            --fast) fast=1; shift ;;
            --session) session="$2"; shift 2 ;;
            --permission-mode) permission_mode="$2"; shift 2 ;;
            --allow) allow+=("$2"); shift 2 ;;
            --login) mode="login"; shift ;;
            --account) mode="account"; shift ;;
            --models) mode="models"; shift ;;
            --) message="$2"; break ;;
            *) echo "Unknown option: $1" >&2; exit 1 ;;
          esac
        done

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

        case "$agent" in
          claude)
            bin="$(find_agent claude)"
            if [ -z "$bin" ]; then
              echo "Claude Code isn't installed, or Tip can't find it. Install it from https://claude.com/claude-code" >&2
              exit 1
            fi
            ;;
          codex)
            bin="$(find_agent codex)"
            if [ -z "$bin" ]; then
              echo "Codex isn't installed, or Tip can't find it. Install it from https://developers.openai.com/codex" >&2
              exit 1
            fi
            codex_home="${CODEX_HOME:-$HOME/.codex}"
            ;;
          *)
            echo "Unknown agent: $agent" >&2
            exit 1
            ;;
        esac

        case "$mode" in
          login)
            if [ "$agent" = claude ]; then login "$bin" auth login; else login "$bin" login; fi
            ;;
          account)
            if [ "$agent" = claude ]; then
              exec "$bin" auth status --json </dev/null
            fi
            "$bin" login status </dev/null 2>&1
            # Only the claims of the ID token, which hold the email and the plan. Never the tokens themselves.
            payload="$(sed -n 's/.*"id_token"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$codex_home/auth.json" 2>/dev/null \
              | head -n 1 | cut -d . -f 2)"
            [ -n "$payload" ] && echo "id_token_payload: $payload"
            exit 0
            ;;
          models)
            [ "$agent" = codex ] && cat "$codex_home/models_cache.json" 2>/dev/null
            exit 0
            ;;
        esac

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
        else
          dir="$HOME/Library/Application Support/Programmable Tooltip/chat"
          mkdir -p "$dir" && cd "$dir" || exit 1
        fi

        if [ "$agent" = claude ]; then
          # Claude Code reads files, searches and uses skills without asking. It needs your permission to run commands,
          # change files and open web pages.
          args=(-p --output-format stream-json --verbose --include-partial-messages)
          args+=(--tools "Read,Grep,Glob,Skill,Bash,Edit,Write,WebFetch,WebSearch")
          [ -n "$model" ] && args+=(--model "$model")
          [ -n "$fast" ] && args+=(--settings '{"fastMode":true}')
          [ -n "$session" ] && args+=(--resume "$session")
          # Nobody can answer a permission prompt here, so Claude Code refuses what needs one and lists it in its result.
          # Tip asks you, and runs the next turn with what you allowed. Plan mode saves its plan in ~/.claude/plans.
          args+=(--permission-mode "${permission_mode:-default}")
          args+=(--allowedTools "Read,Grep,Glob,Skill" "Edit(~/.claude/plans/**)" "${allow[@]}")
          exec "$bin" "${args[@]}" -- "$message" </dev/null
        fi

        args=(--json --skip-git-repo-check)
        [ -n "$model" ] && args+=(--model "$model")
        [ -n "$fast" ] && args+=(-c 'service_tier="fast"')
        if [ -n "$session" ]; then
          exec "$bin" exec resume "${args[@]}" -c 'sandbox_mode="read-only"' -- "$session" "$message" </dev/null
        fi
        exec "$bin" exec "${args[@]}" --sandbox read-only -- "$message" </dev/null
        """#
}
