import AppKit
import SwiftUI

struct ChatView: View {

    @ObservedObject var presenter: ChatPresenter
    let onClose: () -> Void

    @State private var inputHeight: CGFloat = ChatInputView.lineHeight

    /// Whether the chat is scrolled to the bottom, so it keeps following the reply as it streams. Scrolling up stops
    /// that, e.g. to read a long message, and scrolling back to the bottom starts it again.
    @State private var isAtBottom = true

    /// How close to the bottom still counts as at the bottom.
    private static let bottomTolerance: CGFloat = 24

    /// The space between the reply box's border and its text.
    private let inputPadding = EdgeInsets(top: 7, leading: 10, bottom: 7, trailing: 10)

    /// The height of the reply box with one line, so the buttons line up with its first line.
    private var singleLineInputHeight: CGFloat {
        return ChatInputView.lineHeight + inputPadding.top + inputPadding.bottom
    }

    var body: some View {
        VStack(spacing: 0) {
            if let agent = presenter.agent {
                ChatAgentBar(
                    agent: agent,
                    account: presenter.account,
                    modelName: presenter.modelName,
                    asksForFastMode: presenter.asksForFastMode,
                    isFastModeOff: presenter.isFastModeOff,
                    permissionMode: presenter.supportsPermissions ? $presenter.permissionMode : nil
                )
                Divider()
            }

            ScrollViewReader { reader in
                ScrollView {
                    // Not lazy: a lazy stack guesses the height of rows it hasn't laid out, so the scroll bar jumps
                    // around a tall row, such as a long message that's expanded.
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(presenter.messages) { message in
                            ChatMessageRow(
                                message: message,
                                isStreaming: presenter.isRunning && message.id == presenter.messages.last?.id,
                                isRunning: presenter.isRunning,
                                loginAgent: presenter.loginAgent,
                                canAct: !presenter.isRunning,
                                onCopy: { presenter.copy(message) },
                                onLogIn: presenter.logIn,
                                onAllow: { presenter.allow(message) },
                                onDeny: { presenter.deny(message) }
                            )
                        }

                        if let loadingText = presenter.loadingText {
                            HStack(spacing: 6) {
                                ProgressView()
                                    .controlSize(.small)
                                Text(loadingText)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                                    .foregroundColor(.secondary)
                            }
                            .accessibilityIdentifier("chat-loading")
                        }

                        if presenter.isLoggingIn {
                            HStack(spacing: 6) {
                                ProgressView()
                                    .controlSize(.small)
                                Text(R.string.localizable.chatLoginWaiting())
                                    .foregroundColor(.secondary)
                            }
                            .accessibilityIdentifier("chat-login-waiting")
                        }

                        Color.clear
                            .frame(height: 1)
                            .id("bottom")
                    }
                    .padding(16)
                }
                .onScrollGeometryChange(for: ScrollPlace.self) { geometry in
                    ScrollPlace(
                        distanceFromBottom: geometry.contentSize.height - geometry.visibleRect.maxY,
                        contentHeight: geometry.contentSize.height
                    )
                } action: { old, new in
                    // When the content grows, e.g. with more of the reply, it isn't you scrolling away.
                    guard new.contentHeight == old.contentHeight || !isAtBottom else { return }
                    isAtBottom = new.distanceFromBottom <= Self.bottomTolerance
                }
                .onChange(of: presenter.messages) { old, new in
                    // Sending a message always goes to the bottom, to show it and its reply.
                    let sent = new.count > old.count && new.last?.role == .user
                    if sent || isAtBottom {
                        isAtBottom = true
                        reader.scrollTo("bottom", anchor: .bottom)
                    }
                }
            }

            Divider()

            HStack(alignment: .bottom, spacing: 8) {
                ZStack(alignment: .topLeading) {
                    if presenter.input.isEmpty {
                        Text(R.string.localizable.chatInputPlaceholder())
                            .font(Font(ChatInputView.font))
                            .foregroundColor(Color(nsColor: .placeholderTextColor))
                            .allowsHitTesting(false)
                    }
                    ChatInputView(
                        text: $presenter.input,
                        height: $inputHeight,
                        onSubmit: presenter.send,
                        onCancel: onClose
                    )
                    .frame(height: inputHeight)
                }
                .padding(inputPadding)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color(nsColor: .textBackgroundColor))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(Color(nsColor: .separatorColor))
                )

                if presenter.isRunning {
                    Button(action: presenter.stop) {
                        Image(systemName: "stop.circle.fill")
                            .font(.system(size: 20))
                    }
                    .buttonStyle(.plain)
                    .frame(height: singleLineInputHeight)
                    .help(R.string.localizable.chatStop())
                    .accessibilityIdentifier("chat-stop")
                } else {
                    Button(action: presenter.send) {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 20))
                    }
                    .buttonStyle(.plain)
                    .frame(height: singleLineInputHeight)
                    .foregroundColor(presenter.canSend ? .accentColor : .secondary)
                    .disabled(!presenter.canSend)
                    .help(R.string.localizable.chatSend())
                    .accessibilityIdentifier("chat-send")
                }
            }
            .padding(12)
        }
        .frame(minWidth: 360, minHeight: 300)
        .onAppear {
            presenter.start()
        }
        .onExitCommand(perform: onClose)
    }
}

/// Where the chat is scrolled to.
private struct ScrollPlace: Equatable {
    let distanceFromBottom: CGFloat
    let contentHeight: CGFloat
}

/// Shows which account and model the agent runs with.
private struct ChatAgentBar: View {
    let agent: ChatAgent
    let account: ChatAccountStatus?
    let modelName: String
    let asksForFastMode: Bool
    let isFastModeOff: Bool
    /// The permission mode to pick from, or nil when the agent can't use tools that need your permission.
    let permissionMode: Binding<ChatPermissionMode>?

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "person.crop.circle")
                .accessibilityHidden(true)
            Text("\(agent.displayName): \(account?.summary ?? R.string.localizable.chatAccountChecking())")
                .lineLimit(1)
                .truncationMode(.middle)
                .help(account?.summary ?? "")
                .accessibilityIdentifier("chat-account")

            Spacer(minLength: 12)

            if let permissionMode {
                Menu {
                    Picker(selection: permissionMode) {
                        ForEach(ChatPermissionMode.allCases) { mode in
                            Text(mode.displayName).tag(mode)
                        }
                    } label: {
                        EmptyView()
                    }
                    .pickerStyle(.inline)
                } label: {
                    HStack(spacing: 3) {
                        Label(
                            permissionMode.wrappedValue.displayName,
                            systemImage: permissionMode.wrappedValue.systemImage
                        )
                        Image(systemName: "chevron.down")
                            .imageScale(.small)
                            .accessibilityHidden(true)
                    }
                    .contentShape(Rectangle())
                }
                // A plain button draws the label as it is, in the bar's font. A borderless menu draws it as a
                // pop-up button in the system font, which is bigger than the rest of the bar.
                .menuStyle(.button)
                .buttonStyle(.plain)
                .menuIndicator(.hidden)
                .fixedSize()
                .help(R.string.localizable.chatPermissionModeHelp(permissionMode.wrappedValue.explanation))
                .accessibilityIdentifier("chat-permission-mode")
            }

            Text(modelName)
                .lineLimit(1)
                .truncationMode(.middle)
                .accessibilityIdentifier("chat-model")

            if asksForFastMode {
                Label(
                    isFastModeOff
                        ? R.string.localizable.chatFastModeOffShort() : R.string.localizable.chatFastMode(),
                    systemImage: isFastModeOff ? "bolt.slash" : "bolt.fill"
                )
                .lineLimit(1)
                .accessibilityIdentifier("chat-fast-mode")
            }
        }
        .font(.caption)
        .foregroundColor(.secondary)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
    }
}

private struct ChatMessageRow: View {
    let message: ChatMessage
    let isStreaming: Bool
    let isRunning: Bool
    let loginAgent: ChatAgent?
    let canAct: Bool
    let onCopy: () -> Void
    let onLogIn: () -> Void
    let onAllow: () -> Void
    let onDeny: () -> Void

    @State private var copied = false

    var body: some View {
        switch message.role {
        case .user:
            HStack {
                Spacer(minLength: 40)
                CollapsibleText(text: message.text)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color.accentColor.opacity(0.15))
                    )
            }
        case .assistant:
            VStack(alignment: .leading, spacing: 6) {
                MarkdownView(message.text)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if !isStreaming {
                    Button {
                        onCopy()
                        copied = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { copied = false }
                    } label: {
                        Label(
                            copied ? R.string.localizable.chatCopied() : R.string.localizable.chatCopy(),
                            systemImage: copied ? "checkmark" : "doc.on.doc"
                        )
                        .font(.footnote)
                    }
                    .buttonStyle(.borderless)
                    .accessibilityIdentifier("chat-copy")
                }
            }
        case .error:
            VStack(alignment: .leading, spacing: 8) {
                Label {
                    Text(Self.linked(message.text))
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: "exclamationmark.triangle.fill")
                }
                .foregroundColor(.orange)
                .accessibilityIdentifier("chat-error")

                if message.needsLogin, let loginAgent {
                    Button(R.string.localizable.chatLoginButton(loginAgent.displayName), action: onLogIn)
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                        .disabled(!canAct)
                        .accessibilityIdentifier("chat-login")
                }
            }
        case .tool:
            if let call = message.toolCall {
                ChatToolCallRow(call: call, isRunning: isRunning)
            }
        case .permission:
            VStack(alignment: .leading, spacing: 8) {
                Label(
                    R.string.localizable.chatPermissionTitle(loginAgent?.displayName ?? ""),
                    systemImage: "hand.raised.fill"
                )
                .font(.callout.weight(.semibold))

                ForEach(message.permissionRequests) { request in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(request.summary)
                            .font(.callout)
                        if !request.detail.isEmpty {
                            Text(request.detail)
                                .font(.system(.callout, design: .monospaced))
                                .lineLimit(8)
                                .truncationMode(.middle)
                                .textSelection(.enabled)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }

                switch message.permissionAnswer {
                case nil:
                    HStack(spacing: 8) {
                        Button(R.string.localizable.chatPermissionAllow(), action: onAllow)
                            .buttonStyle(.borderedProminent)
                            .accessibilityIdentifier("chat-permission-allow")
                        Button(R.string.localizable.chatPermissionDeny(), action: onDeny)
                            .accessibilityIdentifier("chat-permission-deny")
                    }
                    .controlSize(.small)
                    .disabled(!canAct)
                case .allowed:
                    Label(R.string.localizable.chatPermissionAllowed(), systemImage: "checkmark")
                        .font(.callout)
                        .foregroundColor(.secondary)
                case .denied:
                    Label(R.string.localizable.chatPermissionDenied(), systemImage: "xmark")
                        .font(.callout)
                        .foregroundColor(.secondary)
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.secondary.opacity(0.1))
            )
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("chat-permission")
        case .status:
            Text(Self.linked(message.text))
                .font(.callout)
                .foregroundColor(.secondary)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("chat-status")
        }
    }

    /// Makes the URLs in the text clickable, e.g. the login URL to open if the browser didn't open.
    private static func linked(_ text: String) -> AttributedString {
        var attributed = AttributedString(text)
        guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) else {
            return attributed
        }
        let nsText = text as NSString
        for match in detector.matches(in: text, range: NSRange(location: 0, length: nsText.length)) {
            guard let url = match.url, let range = Range(match.range, in: text),
                let lower = AttributedString.Index(range.lowerBound, within: attributed),
                let upper = AttributedString.Index(range.upperBound, within: attributed)
            else { continue }
            attributed[lower..<upper].link = url
        }
        return attributed
    }
}

/// A tool call the agent made, shown low-key: one line that expands to show the tool's input and output.
private struct ChatToolCallRow: View {
    let call: ChatToolCall
    /// Whether the turn is still running, so a call without output is still running too.
    let isRunning: Bool

    @State private var isExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Button {
                isExpanded.toggle()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "chevron.right")
                        .imageScale(.small)
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                        .accessibilityHidden(true)
                    if call.output == nil && isRunning {
                        ProgressView()
                            .controlSize(.mini)
                    } else {
                        Image(systemName: call.isError ? "exclamationmark.circle" : "wrench.and.screwdriver")
                            .imageScale(.small)
                            .accessibilityHidden(true)
                    }
                    Text(call.summary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("chat-tool-call")
            .accessibilityValue(isExpanded ? R.string.localizable.chatToolExpanded() : "")

            if isExpanded {
                VStack(alignment: .leading, spacing: 6) {
                    if !call.input.isEmpty {
                        ChatToolCallText(text: call.input)
                    }
                    if let output = call.output {
                        Divider()
                        ChatToolCallText(
                            text: output.isEmpty ? R.string.localizable.chatToolNoOutput() : output,
                            isError: call.isError
                        )
                    }
                }
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.secondary.opacity(0.08))
                )
                .padding(.leading, 16)
            }
        }
        .font(.caption)
        .foregroundColor(.secondary)
    }
}

/// The input or output of a tool call: monospaced, selectable, and scrolling when it's tall.
private struct ChatToolCallText: View {
    let text: String
    var isError = false

    var body: some View {
        ScrollView {
            Text(text)
                .font(.system(.caption, design: .monospaced))
                .foregroundColor(isError ? .orange : .secondary)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxHeight: 200)
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// Text that shows only its first lines when it's long, with a toggle to show all of it, e.g. a long first message
/// with the selected text in it.
private struct CollapsibleText: View {
    let text: String

    static let collapsedLineLimit = 8

    @State private var isExpanded = false
    /// The width the text wraps at.
    @State private var width: CGFloat = 0

    /// Whether the collapsed text doesn't show all of it. Counts the lines with AppKit instead of measuring hidden
    /// copies of the text, which some versions of macOS still show to VoiceOver.
    private var isLong: Bool {
        return width > 0 && Self.lineCount(of: text, width: width) > Self.collapsedLineLimit
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(text)
                .lineLimit(isExpanded ? nil : Self.collapsedLineLimit)
                .textSelection(.enabled)
                .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { width = $0 }

            if isLong {
                Button(isExpanded ? R.string.localizable.chatShowLess() : R.string.localizable.chatShowMore()) {
                    isExpanded.toggle()
                }
                .buttonStyle(.link)
                .font(.footnote)
                .accessibilityIdentifier("chat-expand")
            }
        }
    }

    /// How many lines `text` takes in the body font when it wraps at `width`.
    static func lineCount(of text: String, width: CGFloat) -> Int {
        let storage = NSTextStorage(
            string: text,
            attributes: [.font: NSFont.preferredFont(forTextStyle: .body)]
        )
        let layoutManager = NSLayoutManager()
        // A little extra width, so a line that just fits doesn't count as two because of rounding.
        let container = NSTextContainer(size: CGSize(width: width + 1, height: .greatestFiniteMagnitude))
        container.lineFragmentPadding = 0
        layoutManager.addTextContainer(container)
        storage.addLayoutManager(layoutManager)

        var lines = 0
        let glyphs = layoutManager.glyphRange(for: container)
        layoutManager.enumerateLineFragments(forGlyphRange: glyphs) { _, _, _, _, stop in
            lines += 1
            if lines > collapsedLineLimit {
                stop.pointee = true
            }
        }
        if layoutManager.extraLineFragmentTextContainer != nil {
            lines += 1
        }
        return lines
    }
}
