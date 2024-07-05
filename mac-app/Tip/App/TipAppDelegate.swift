import OSLog
import RswiftResources
import StoreHelper
import SwiftUI

class TipAppDelegate: NSObject {

    enum Constants {
        static let PopoverShouldCloseNotification = NSNotification.Name("popoverShouldCloseNotification")
        static let OpenSettingsNotification = NSNotification.Name("openSettingsNotification")
        static let OpenLogNotification = NSNotification.Name("openLogNotification")
    }

    static let storeHelper: StoreHelper = StoreHelper()

    private lazy var statusItem: NSStatusItem = {
        return NSStatusBar.system.statusItem(withLength: CGFloat(NSStatusItem.variableLength))
    }()

    private lazy var settingsWindow: NSWindow = {
        let window = NSWindow(
            contentRect: NSRect.zero,
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = R.string.localizable.settingsTitle()
        window.isReleasedWhenClosed = false
        let contentView = SettingsView()
        window.contentView = NSHostingView(rootView: contentView)

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(windowClosing),
            name: NSWindow.willCloseNotification,
            object: window
        )

        return window
    }()

    private lazy var logWindow: NSWindow = {
        let window = NSWindow(
            contentRect: NSRect.zero,
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = R.string.localizable.logTitle()
        window.isReleasedWhenClosed = false
        let contentView = LogView()
        window.contentView = NSHostingView(rootView: contentView)

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(windowClosing),
            name: NSWindow.willCloseNotification,
            object: window
        )

        return window
    }()

    private var tipWindow: NSWindow {
        let loc = NSEvent.mouseLocation
        let window = NSWindow(
            contentRect: NSMakeRect(loc.x, loc.y, 1, 1),
            styleMask: .borderless,
            backing: .buffered,
            defer: false
        )
        window.isReleasedWhenClosed = true
        window.backgroundColor = NSColor.clear
        window.makeKeyAndOrderFront(self)
        return window
    }

    private let logger = Logger(subsystem: "tanin.tip", category: "TipAppDelegate")
    private let tipDatabase = TipDatabase()

    private var tipper: Tipper = CompositeTipper()
    private var tipReceiver: TipReceiver?
    private var tipPopover: NSPopover?
    private var tipTableViewController: TipTableViewController?

    @objc
    func howToSetupTip() {
        NSWorkspace.shared.open(URL(string: "https://github.com/tanin47/tip#installation")!)
    }

    @objc
    func openGithubProject() {
        NSWorkspace.shared.open(URL(string: "https://github.com/tanin47/")!)
    }

    @objc
    func windowClosing(_ notification: NSNotification) {
        var isSettingsVisible = settingsWindow.isVisible
        var isLogVisible = logWindow.isVisible

        if let obj = notification.object as? NSWindow {
            if obj == settingsWindow {
                isSettingsVisible = false
            } else if obj == logWindow {
                isLogVisible = false
            }

        }

        if !isSettingsVisible && !isLogVisible {
            NSApp.setActivationPolicy(.accessory)
        }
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
    func openSettingsItemFromMenuItem() {
        showWindow(settingsWindow)
    }

    @objc
    func openSettingsItem(_ notification: NSNotification) {
        let tab = (notification.userInfo?["tab"] as? SettingsView.Tab) ?? SettingsView.Tab.General
        let view =
            ((settingsWindow.contentView as! NSHostingView<SettingsView> as! NSHostingView).rootView as SettingsView)

        // TODO: This doesn't work. Why?
        view.selectedTab = tab.rawValue
        //        print("View: \(view.selectedTab) \(tab)")

        showWindow(settingsWindow)
    }

    @objc
    func terminate() {
        NSApp.terminate(nil)
    }

    @objc
    func deleteDatabase() {
        tipDatabase.delete(Configuration.table)
    }

    private func showWindow(_ window: NSWindow) {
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

    private func showPopover(_ popover: NSPopover) {
        if popover.isShown {
            popover.close()
        }

        if let contentView = tipWindow.contentView {
            popover.show(
                relativeTo: contentView.bounds,
                of: contentView,
                preferredEdge: .minY
            )
            // The below is needed. Otherwise, we would need to click 2 times to select a tip. This only happens when the tooltip is activated for the first time.

            let window = popover.contentViewController!.view.window!

            if window.canBecomeKey {
                window.makeKeyAndOrderFront(self)
            } else {
                window.orderFrontRegardless()
            }
        }
    }

    @objc
    private func hidePopover() {
        NSApp.hide(self)
    }
}

extension TipAppDelegate: NSMenuDelegate {
}

extension TipAppDelegate: NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        tipReceiver = TipReceiver(tipper: self.tipper, listener: self)
        tipTableViewController = TipTableViewController(receiver: tipReceiver!)

        NSApp.servicesProvider = self.tipReceiver
        NSUpdateDynamicServices()

        createMenuItems()
        statusItem.isVisible = true  // When the app runs in the sandbox, setting to true is needed for some reason.

        if let button = statusItem.button {
            button.cell?.font = R.font.fontAwesome5FreeSolid(14)
            button.title = "\u{f05a}"
            button.isEnabled = true
        }

        if ProcessInfo.processInfo.isUITesting {
            customForTest()
        }

        Task {
            TipAppDelegate.storeHelper.start()
            TipAppDelegate.storeHelper.refreshProductsFromAppStore(rebuildCaches: true)
        }

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(hidePopover),
            name: TipAppDelegate.Constants.PopoverShouldCloseNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(openSettingsItem),
            name: TipAppDelegate.Constants.OpenSettingsNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(openLog),
            name: TipAppDelegate.Constants.OpenLogNotification,
            object: nil
        )

        // DEV-TIPS: Uncomment the below line for testing.
        //        showWindow(settingsWindow)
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
            tipReceiver?.openTips(pboard, userData: "", error: nil)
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

        menu.addItem(
            withTitle: R.string.localizable.menuItemHowto(),
            action: #selector(howToSetupTip),
            keyEquivalent: "i"
        )
        menu.addItem(
            withTitle: R.string.localizable.menuItemHelp(),
            action: #selector(openGithubProject),
            keyEquivalent: "o"
        )
        menu.addItem(NSMenuItem.separator())
        menu.addItem(
            withTitle: R.string.localizable.menuItemHide(),
            action: #selector(hideStatusItem),
            keyEquivalent: "h"
        )
        menu.addItem(NSMenuItem.separator())
        menu.addItem(
            withTitle: R.string.localizable.menuItemSettings(),
            action: #selector(openSettingsItemFromMenuItem),
            keyEquivalent: ","
        )
        menu.addItem(withTitle: R.string.localizable.menuItemLog(), action: #selector(openLog), keyEquivalent: "l")
        menu.addItem(NSMenuItem.separator())
        menu.addItem(withTitle: R.string.localizable.menuItemQuit(), action: #selector(terminate), keyEquivalent: "q")

        #if DEBUG
            menu.addItem(NSMenuItem.separator())
            menu.addItem(withTitle: "Delete Database", action: #selector(deleteDatabase), keyEquivalent: "D")
        #endif

        statusItem.menu = menu
    }
}

extension TipAppDelegate: NSPopoverDelegate {
    func popoverWillClose(_ notification: Notification) {
    }
}

extension TipAppDelegate: TipReceiverListener {
    func onTipProcessStarted() {
        tipPopover?.close()

        let popover = NSPopover()
        popover.behavior = .transient
        popover.animates = true
        popover.delegate = self
        popover.contentViewController = tipTableViewController

        tipTableViewController?.setLoading()

        tipPopover = popover
        showPopover(popover)
    }

    func onTipProcessEndedWithSuccess(from: TipReceiver, tips: [Tip]) {
        if tips.isEmpty && tipper.continuous {
            tipper.continuous = false
            tipPopover?.close()
        } else {
            tipTableViewController?.update(with: tips)
        }
    }

    func onTipProcessEndedWithFailure(error: any Error) {
    }

    /*
     curl -v https://httpbin.org/get
*/
}

extension ProcessInfo {
    var isUITesting: Bool {
        return arguments.contains("TestInput")
    }
}
