import AppKit
import SwiftUI

/// A window with one chat. Closing it stops the turn that's running.
final class ChatWindowController: NSWindowController, NSWindowDelegate {

    static let didCloseNotification = NSNotification.Name("chatWindowDidCloseNotification")

    /// The open chats. A window controller isn't kept alive by its window, so keep it here until its window closes.
    private static var openControllers: Set<ChatWindowController> = []

    static var hasOpenChats: Bool {
        return !openControllers.isEmpty
    }

    private let presenter: ChatPresenter

    /// Opens a chat for an `ai_chat` tip, near the mouse pointer.
    @MainActor
    static func open(for tip: Tip) {
        let backend: ChatBackend
        if let agentName = tip.agent {
            if let agent = ChatAgent(rawValue: agentName) {
                backend = AgentChatBackend(
                    agent: agent,
                    prompt: tip.value ?? "",
                    folder: tip.folder ?? "",
                    model: tip.model ?? "",
                    fast: tip.fast ?? false,
                    permissionMode: tip.permissionMode.flatMap(ChatPermissionMode.init(rawValue:)) ?? .ask
                )
            } else {
                backend = UnknownAgentChatBackend(agent: agentName)
            }
        } else {
            let firstMessage = tip.value?.isEmpty == false ? tip.value : nil
            backend = ProviderScriptChatBackend(args: tip.args ?? [], firstMessage: firstMessage)
        }
        show(ChatWindowController(title: tip.label, backend: backend))
    }

    @MainActor
    private static func show(_ controller: ChatWindowController) {
        openControllers.insert(controller)
        NSApp.activate(ignoringOtherApps: true)
        controller.showWindow(nil)
        controller.window?.makeKeyAndOrderFront(nil)
    }

    @MainActor
    private init(title: String, backend: ChatBackend) {
        presenter = ChatPresenter(title: title, backend: backend)

        let size = NSSize(width: 480, height: 520)
        let window = NSWindow(
            contentRect: NSRect(origin: Self.origin(for: size), size: size),
            styleMask: [.titled, .closable, .resizable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = title
        window.isReleasedWhenClosed = false
        window.collectionBehavior = [.moveToActiveSpace]
        window.setAccessibilityIdentifier("chat-window")

        super.init(window: window)

        window.delegate = self
        window.contentView = NSHostingView(
            rootView: ChatView(presenter: presenter, onClose: { [weak window] in window?.performClose(nil) })
        )
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// Puts the window's top-left corner at the mouse pointer, moved inside the screen it's on.
    private static func origin(for size: NSSize) -> NSPoint {
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
        guard let visible = screen?.visibleFrame else { return mouse }

        let x = min(max(mouse.x, visible.minX), visible.maxX - size.width)
        let y = min(max(mouse.y - size.height, visible.minY), visible.maxY - size.height)
        return NSPoint(x: x, y: y)
    }

    func windowWillClose(_ notification: Notification) {
        MainActor.assumeIsolated {
            presenter.stop()
        }
        Self.openControllers.remove(self)
        NotificationCenter.default.post(name: Self.didCloseNotification, object: nil)
    }
}

/// An `ai_chat` item whose `agent` Tip doesn't know.
private struct UnknownAgentChatBackend: ChatBackend {
    let agent: String
    var firstMessage: String? { nil }

    func runTurn(message: String?, session: String?, permissions: ChatPermissions) -> ChatTurn {
        return ChatTurn.failed(R.string.localizable.chatErrorUnknownAgent(agent))
    }
}
