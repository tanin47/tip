import Aptabase
import OSLog
import RswiftResources
import Settings
import SwiftUI

class TipAppDelegate: NSObject {

    enum Constants {
        static let PopoverDidShowNotification = NSNotification.Name("popoverDidShowNotification")
        static let PopoverShouldCloseNotification = NSNotification.Name("popoverShouldCloseNotification")
        static let OpenSettingsNotification = NSNotification.Name("openSettingsNotification")
        static let OpenLogNotification = NSNotification.Name("openLogNotification")

        static let PurchasedStateChangedNotification = NSNotification.Name("purchaseStateChanged")

        static let ProductKey = "__key"
        static let UserEmail = "__email"
        static let ProductPurchasedDate = "__purchased_date"
    }

    private lazy var statusItem: NSStatusItem = {
        var statusItem = NSStatusBar.system.statusItem(withLength: CGFloat(NSStatusItem.variableLength))
        statusItem.isVisible = true
        return statusItem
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
        window.delegate = self
        return window
    }()

    private lazy var tipWindow: NSWindow = {
        let loc = NSEvent.mouseLocation
        let window = NSWindow(
            contentRect: NSMakeRect(loc.x, loc.y, 1, 1),
            styleMask: .borderless,
            backing: .buffered,
            defer: false
        )
        window.backgroundColor = NSColor.clear
        window.makeKeyAndOrderFront(self)
        window.delegate = self
        return window
    }()

    private lazy var panes: [SettingsPane] = [
        GeneralSettingsViewController(),
        ConfigurationSettingsViewController(TipDatabase()),
        PurchaseSettingsViewController(),
    ]

    private lazy var settingsWindowController = {
        let windowController = SettingsWindowController(
            panes: self.panes,
            style: .toolbarItems,
            animated: true,
            hidesToolbarForSingleItem: false
        )
        windowController.window?.delegate = self
        return windowController
    }()

    private let logger = Logger(subsystem: "tanin.tip", category: "TipAppDelegate")
    private let tipDatabase = TipDatabase()

    private var tipper: Tipper = CompositeTipper()
    private var tipReceiver: TipReceiver?
    private var tipPopover: NSPopover?
    private var tipTableViewController: TipTableViewController?

    private var suppressStatusItemShowing: Int = 0

    static var isPurchased: Bool = false

    override init() {
        if let savedKey = UserDefaults.standard.string(forKey: Constants.ProductKey),
            let savedEmail = UserDefaults.standard.string(forKey: Constants.UserEmail)
        {
            TipAppDelegate.isPurchased = Key.validate(savedKey, with: savedEmail)
        } else if let trialPurchasedDate = UserDefaults.standard.object(forKey: Product.trialPurchasedDate) as? Date {
            TipAppDelegate.isPurchased = Product.isTrialValid(from: trialPurchasedDate)
        }
    }

    @objc
    func openHelpUrl() {
        NSWorkspace.shared.open(URL(string: "https://programmabletooltip.com/help")!)
    }

    @objc
    func updatePurchaseState(_ notification: NSNotification) {
        if let state = notification.userInfo?["purchase_state"] as? Bool {
            TipAppDelegate.isPurchased = state
        } else {
            TipAppDelegate.isPurchased = true
        }
    }

    @objc
    func openLog() {
        showWindow(logWindow)
    }

    @objc
    func hideStatusItem() {
        statusItem.isVisible = false
        NSApp.hide(self)  // Unfocus the whole app.
    }

    @objc
    func openSettingsItemFromMenuItem() {
        NSApp.setActivationPolicy(.regular)
        settingsWindowController.show()
    }

    @objc
    func openSettingsItem(_ notification: NSNotification) {
        NSApp.setActivationPolicy(.regular)
        let tab = notification.userInfo?["tab"] as? AppSettings.PaneIdentifier
        settingsWindowController.show(pane: tab)
    }

    @objc
    func openPurchaseSettingsItem() {
        settingsWindowController.show(pane: .Purchase)
    }

    @objc
    func terminate() {
        NSApp.terminate(nil)
    }

    @objc
    func deleteDatabase() {
        tipDatabase.delete(Configuration.table)
    }

    @objc
    func enableDiscountButton() {
        UserDefaults.standard.setValue(true, forKey: "personal_discount_button_enabled")
    }

    @objc
    func deletePurchaseState() {
        UserDefaults.standard.removeObject(forKey: Constants.ProductKey)
        UserDefaults.standard.removeObject(forKey: Constants.UserEmail)
        UserDefaults.standard.removeObject(forKey: Constants.ProductPurchasedDate)
        UserDefaults.standard.removeObject(forKey: Product.trialPurchasedDate)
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

        let loc = NSEvent.mouseLocation
        tipWindow.setFrameOrigin(NSPoint(x: loc.x, y: loc.y))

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

extension TipAppDelegate: NSWindowDelegate {

    func windowWillClose(_ notification: Notification) {
        var isSettingsVisible = settingsWindowController.window?.isVisible ?? false
        var isLogVisible = logWindow.isVisible

        if let obj = notification.object as? NSWindow {
            if obj == settingsWindowController.window {
                isSettingsVisible = false
            } else if obj == logWindow {
                isLogVisible = false
            }

        }

        if !isSettingsVisible && !isLogVisible {
            NSApp.setActivationPolicy(.accessory)
        }
    }
}

extension TipAppDelegate: NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        Aptabase.shared.initialize(appKey: "A-US-4306002659")
        Aptabase.shared.trackEvent("tip_started")

        tipReceiver = TipReceiver(tipper: self.tipper, listener: self)
        tipTableViewController = TipTableViewController(receiver: tipReceiver!)

        NSApp.servicesProvider = self.tipReceiver
        NSUpdateDynamicServices()

        createMenuItems()

        if let button = statusItem.button {
            button.cell?.font = R.font.fontAwesome5FreeSolid(14)
            button.title = "\u{f05a}"
            button.isEnabled = true
        }

        if ProcessInfo.processInfo.isUITesting {
            customForTest()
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
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(updatePurchaseState),
            name: TipAppDelegate.Constants.PurchasedStateChangedNotification,
            object: nil
        )
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        // There's no elegant way to detect the NSService activation and the closing of the popover.
        // Therefore, we increase the counter when NSService is activated and decrease it when we skip showing the status item.
        // It should work correctly most of the times and be able to recover if it is stuck in an odd state.
        // An example of an odd state: NSService is activated, so we increment the suppress counter. Then, the app crashes.
        // Using a counter instead of a boolean would recover when a user repeatedly double-click on the app executable.
        if suppressStatusItemShowing > 0 {
            suppressStatusItemShowing -= 1
            // The app is activated because the tooltip is activated. We don't resurrect the status item in this case.
            // We only resurrect the status item when the app is activated.
            return
        }

        statusItem.isVisible = true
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
            withTitle: R.string.localizable.menuItemSettings(),
            action: #selector(openSettingsItemFromMenuItem),
            keyEquivalent: ","
        )
        menu.addItem(withTitle: R.string.localizable.menuItemLog(), action: #selector(openLog), keyEquivalent: "l")
        menu.addItem(
            withTitle: R.string.localizable.menuItemHide(),
            action: #selector(hideStatusItem),
            keyEquivalent: "d"
        )
        menu.addItem(NSMenuItem.separator())
        menu.addItem(
            withTitle: R.string.localizable.menuItemHelp(),
            action: #selector(openHelpUrl),
            keyEquivalent: "h"
        )
        menu.addItem(NSMenuItem.separator())
        menu.addItem(withTitle: R.string.localizable.menuItemQuit(), action: #selector(terminate), keyEquivalent: "q")

        #if DEBUG
            menu.addItem(NSMenuItem.separator())
            menu.addItem(withTitle: "Delete Database", action: #selector(deleteDatabase), keyEquivalent: "")

            menu.addItem(withTitle: "Enable Discount", action: #selector(enableDiscountButton), keyEquivalent: "")

            menu.addItem(withTitle: "Delete Purchase State", action: #selector(deletePurchaseState), keyEquivalent: "")
        #endif

        statusItem.menu = menu
    }

    func applicationWillTerminate(_ notification: Notification) {
    }
}

extension TipAppDelegate: TipReceiverListener {
    func onTipNSServiceReceived() {
        suppressStatusItemShowing += 1
    }

    func onTipProcessStarted() {
        Aptabase.shared.trackEvent("tip_process_started")
        let popover = NSPopover()
        popover.behavior = .transient
        popover.animates = true
        popover.delegate = self.tipTableViewController
        popover.contentViewController = self.tipTableViewController

        self.tipTableViewController?.setLoading()

        self.tipPopover = popover
        self.showPopover(popover)
    }

    func onTipProcessEndedWithSuccess(from: TipReceiver, tips: [Tip]) {
        Aptabase.shared.trackEvent("tip_process_succeeded", with: ["items": tips.count])
        if tips.isEmpty && tipper.continuous {
            tipper.continuous = false
            // TODO: Solve the flicker when using the execute tip that doesn't have futher items.
            tipPopover?.close()
        } else {
            tipTableViewController!.update(with: tips)
        }
    }

    func onTipProcessEndedWithFailure(error: any Error) {
        Aptabase.shared.trackEvent("tip_process_failed")
    }
}

extension ProcessInfo {
    var isUITesting: Bool {
        return arguments.contains("TestInput")
    }
}
