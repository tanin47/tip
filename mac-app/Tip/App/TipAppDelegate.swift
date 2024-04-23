import SwiftUI
import os

class TipAppDelegate: NSObject {

    private let tipper: ExternalTipper
    private let tipReceiver: Receiver
    private let statusItem: NSStatusItem
    private let logger = Logger(subsystem: "tanin.tip", category: "TipAppDelegate")

    private var settingsWindow: NSWindow?
    private var logWindow: NSWindow?

    override init() {
        func createProviderPath() -> String {
            let scriptDirectory = try! FileManager.default.url(for: .applicationScriptsDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
            return "\(scriptDirectory.path)/provider.script"
        }

        let path = UserDefaults.standard.string(forKey: "provider") ?? createProviderPath()

        self.tipper = ExternalTipper(provider: path)
        self.tipper.tipTableController = TipTableController(receiver: self.tipper)
        self.tipReceiver = Receiver(tipper: self.tipper)

        // Setup menu
        self.statusItem = NSStatusBar.system.statusItem(withLength: CGFloat(NSStatusItem.variableLength))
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
        if logWindow == nil {
            
            let window = NSWindow(
                contentRect: NSRect.zero,
                styleMask: [.titled, .closable, .fullSizeContentView],
                backing: .buffered,
                defer: false
            )
            window.center()
            window.isReleasedWhenClosed = false
            window.title = "Log - Tip"
            
            let contentView =  LogView(onHideButtonTapped: {
                window.close()
            })

            window.contentView = NSHostingView(rootView: contentView)
            window.makeKeyAndOrderFront(nil)
            logWindow = window
        } else {
            if logWindow?.canBecomeKey ?? false {
                logWindow?.makeKeyAndOrderFront(nil)
            } else {
                logWindow?.orderFront(nil)
            }
        }
    }

    @objc
    func hideStatusItem() {
        statusItem.isVisible = false
    }

    @objc
    func openSettingsItem() {
        if settingsWindow == nil {
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 300, height: 400),
                styleMask: [.titled, .closable, .fullSizeContentView],
                backing: .buffered,
                defer: false
            )
            window.center()
            window.isReleasedWhenClosed = false
            window.title = "Settings"
            window.contentView = NSHostingView(rootView: SettingsView())
            window.makeKeyAndOrderFront(nil)
            settingsWindow = window
        } else {
            if settingsWindow?.canBecomeKey ?? false {
                settingsWindow?.makeKeyAndOrderFront(nil)
            } else {
                settingsWindow?.orderFront(nil)
            }
        }
        if #available(macOS 14.0, *) {
            NSApp.activate()
        } else {
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    @objc
    func terminate() {
        NSApp.terminate(nil)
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

        let userDefaults = UserDefaults.standard
        let testInput = userDefaults.string(forKey: "test")
        if let testInput {
            let pboard = NSPasteboard.withUniqueName()
            pboard.setString(testInput, forType: .string)
            var error: NSString?
            self.tipReceiver.openTips(pboard, userData: "", error: &error)
        }
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        if NSApp.orderedWindows.isEmpty {
            statusItem.isVisible = true
        }
    }

    private func createMenuItems() {
        let menu = NSMenu(title: "Tip")
        menu.delegate = self
        menu.addItem(withTitle: "How to setup Tip", action: #selector(howToSetupTip), keyEquivalent: "")
        menu.addItem(withTitle: "Help & Documentation", action:#selector(openGithubProject), keyEquivalent:"")
        menu.addItem(NSMenuItem.separator())
        menu.addItem(withTitle: "Hide this menu", action:#selector(hideStatusItem), keyEquivalent:"")
        menu.addItem(NSMenuItem.separator())
        menu.addItem(withTitle: "Settings...", action:#selector(openSettingsItem), keyEquivalent:",")
        menu.addItem(withTitle: "Show log", action: #selector(openLog), keyEquivalent: "l")
        menu.addItem(NSMenuItem.separator())
        menu.addItem(withTitle:"Quit", action:#selector(terminate), keyEquivalent:"q")
        statusItem.menu = menu
    }
}

extension ProcessInfo {
    var isUITesting: Bool {
        return arguments.contains("TestInput")
    }
}
