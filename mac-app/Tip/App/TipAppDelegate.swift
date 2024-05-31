import SwiftUI
import os

class TipAppDelegate: NSObject {

    private let tipper: ExternalTipper
    private let tipReceiver: TipReceiver
    private lazy var statusItem: NSStatusItem = {
        return NSStatusBar.system.statusItem(withLength: CGFloat(NSStatusItem.variableLength))
    }()
    private let logger = Logger(subsystem: "tanin.tip", category: "TipAppDelegate")

    private lazy var settingsWindow: NSWindow = {
        let window = NSWindow(
            contentRect: NSRect.zero,
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = "Settings"
        window.isReleasedWhenClosed = false
        let contentView = SettingsView()
        window.contentView = NSHostingView(rootView: contentView)
        return window
    }()

    private lazy var logWindow: NSWindow = {
        let window = NSWindow(
            contentRect: NSRect.zero,
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = "Log - Tip"
        window.isReleasedWhenClosed = false
        let contentView = LogView(onHideButtonTapped: {
            window.close()
        })
        window.contentView = NSHostingView(rootView: contentView)
        return window
    }()

    override init() {
        func createProviderPath() -> String {
            let scriptDirectory = try! FileManager.default.url(
                for: .applicationScriptsDirectory,
                in: .userDomainMask,
                appropriateFor: nil,
                create: true
            )
            return "\(scriptDirectory.path)/provider.script"
        }

        let path = UserDefaults.standard.string(forKey: "provider") ?? createProviderPath()

        self.tipper = ExternalTipper(provider: path)
        self.tipper.contentViewController = TipTableViewController(tipper: self.tipper)
        //        self.tipReceiver = Receiver(tipper: self.tipper)
        self.tipReceiver = TipReceiver(tipper: self.tipper)
    }

    @objc
    func howToSetupTip() {
        NSWorkspace.shared.open(URL(string: "https://github.com/tanin47/tip#installation")!)
    }

    @objc
    func openGithubProject() {
        NSWorkspace.shared.open(URL(string: "https://github.com/tanin47/")!)
    }

    @objc
    func openLog() {
        showWindow(logWindow)
    }

    @objc
    func hideStatusItem() {
        statusItem.isVisible = false
    }

    @objc
    func openSettingsItem() {
        showWindow(settingsWindow)
    }

    @objc
    func terminate() {
        NSApp.terminate(nil)
    }

    func showWindow(_ window: NSWindow) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        window.center()
        if window.canBecomeKey {
            window.makeKeyAndOrderFront(self)
        } else {
            window.orderFront(self)
        }
        window.setIsVisible(true)
    }
}

extension TipAppDelegate: NSMenuDelegate {
}

extension TipAppDelegate: NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.servicesProvider = self.tipReceiver

        createMenuItems()

        if let button = statusItem.button {
            button.cell?.font = NSFont(name: "Font Awesome 5 Free", size: 14)
            button.title = "\u{f05a}"
            button.isEnabled = true
        }

        if ProcessInfo.processInfo.isUITesting {
            customForTest()
        }
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        if NSApp.orderedWindows.isEmpty {
            statusItem.isVisible = true
        }
    }

    private func customForTest() {
        let userDefaults = UserDefaults.standard
        let testInput = userDefaults.string(forKey: "test")
        if let testInput {
            let pboard = NSPasteboard.withUniqueName()
            pboard.setString(testInput, forType: .string)
            tipReceiver.openTips(pboard, userData: "", error: nil)
        }

        NSAppleEventManager.shared().setEventHandler(
            self,
            andSelector: #selector(handleAppleEvent(_:withReplyEvent:)),
            forEventClass: AEEventClass(kInternetEventClass),
            andEventID: AEEventID(kAEGetURL)
        )
    }

    @objc
    private func handleAppleEvent(_ event: NSAppleEventDescriptor?, withReplyEvent replyEvent: NSAppleEventDescriptor?)
    {
        let pboard = NSPasteboard.general
        pboard.declareTypes([.string], owner: self)
        pboard.setString(
            event?.paramDescriptor(forKeyword: AEKeyword(keyDirectObject))?.stringValue ?? "",
            forType: .string
        )
    }

    private func createMenuItems() {
        let menu = NSMenu(title: "Tip")
        menu.delegate = self
        menu.addItem(withTitle: "How to setup Tip", action: #selector(howToSetupTip), keyEquivalent: "")
        menu.addItem(withTitle: "Help & Documentation", action: #selector(openGithubProject), keyEquivalent: "")
        menu.addItem(NSMenuItem.separator())
        menu.addItem(withTitle: "Hide this menu", action: #selector(hideStatusItem), keyEquivalent: "")
        menu.addItem(NSMenuItem.separator())
        menu.addItem(withTitle: "Settings...", action: #selector(openSettingsItem), keyEquivalent: ",")
        menu.addItem(withTitle: "Show log", action: #selector(openLog), keyEquivalent: "l")
        menu.addItem(NSMenuItem.separator())
        menu.addItem(withTitle: "Quit", action: #selector(terminate), keyEquivalent: "q")
        statusItem.menu = menu
    }
}

extension ProcessInfo {
    var isUITesting: Bool {
        return arguments.contains("TestInput")
    }
}
