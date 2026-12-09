import Aptabase
import OSLog
import RswiftResources
import Settings
import SwiftUI

class TipAppDelegate: NSObject {

    enum Constants {
        static let popoverShouldCloseNotification = NSNotification.Name("popoverShouldCloseNotification")
        static let openSettingsNotification = NSNotification.Name("openSettingsNotification")
        static let openLogNotification = NSNotification.Name("openLogNotification")
        static let openChatNotification = NSNotification.Name("openChatNotification")
        /// How long to wait for the tips before showing the tooltip with the loading label. Most providers finish
        /// sooner, so the tooltip appears once, already at the size of its tips, instead of resizing as it opens.
        static let loadingLabelDelay: DispatchTimeInterval = .milliseconds(300)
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
        generalSettingsViewController(),
        builtInTipsSettingsViewController(TipDatabase()),
        programmableTipsSettingsViewController(),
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
    /// Shows the tooltip with the loading label if the tips take longer than `Constants.loadingLabelDelay`.
    private var pendingPopoverShow: DispatchWorkItem?
    private var tipTableViewController: TipTableViewController?

    private var suppressStatusItemShowing: Int = 0

    @objc
    func openHelpUrl() {
        NSWorkspace.shared.open(URL(string: "https://programmabletooltip.com/help")!)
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
        showSettings()
    }

    @objc
    func openSettingsItem(_ notification: NSNotification) {
        let tab = notification.userInfo?["tab"] as? AppSettings.PaneIdentifier
        showSettings(pane: tab)
    }

    private func showSettings(pane: AppSettings.PaneIdentifier? = nil) {
        NSApp.setActivationPolicy(.regular)
        settingsWindowController.show(pane: pane)

        // On macOS 14 and later, the Settings package activates the app with NSApp.activate(), which macOS ignores
        // while another app is active. An already-open Settings window would then stay behind the other app's windows,
        // so bring it to the front ourselves.
        NSApp.unhide(nil)
        NSApp.activate(ignoringOtherApps: true)
        if let window = settingsWindowController.window {
            if window.isMiniaturized {
                window.deminiaturize(nil)
            }
            window.makeKeyAndOrderFront(nil)
        }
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
            showPopoverAtCursor(popover, anchor: contentView)
            // The below is needed. Otherwise, we would need to click 2 times to select a tip. This only happens when the tooltip is activated for the first time.

            let window = popover.contentViewController!.view.window!

            if window.canBecomeKey {
                window.makeKeyAndOrderFront(self)
            } else {
                window.orderFrontRegardless()
            }
        }
    }

    /// Sizes the popover to its current content and shows it below the anchor, or above it when it doesn't fit below.
    /// Calling this while the popover is shown moves it.
    private func showPopoverAtCursor(_ popover: NSPopover, anchor: NSView) {
        // The popover picks its position from its content size, but it doesn't know the size of content that hasn't
        // been laid out yet. On the first activation, it would use its default size (320x320), which doesn't fit below
        // the cursor, so it would appear above the cursor and then shrink, leaving it far above the cursor.
        if let contentViewController = popover.contentViewController {
            contentViewController.view.layoutSubtreeIfNeeded()
            popover.contentSize = contentViewController.view.fittingSize
        }
        popover.show(relativeTo: anchor.bounds, of: anchor, preferredEdge: .minY)
    }

    /// Moves the shown popover after its content changed size. Otherwise, a popover that grows (from the loading
    /// label to the tips) keeps the position picked for the old size and can extend past the bottom of the screen,
    /// under the Dock.
    private func repositionPopover() {
        // Let SwiftUI apply the new content before measuring it.
        DispatchQueue.main.async {
            guard let popover = self.tipPopover, popover.isShown, let anchor = self.tipWindow.contentView else {
                return
            }
            self.showPopoverAtCursor(popover, anchor: anchor)
        }
    }

    @objc
    private func hidePopover() {
        NSApp.hide(self)
    }

    @objc
    private func openChat(_ notification: NSNotification) {
        guard let tip = notification.userInfo?["tip"] as? Tip else { return }
        pendingPopoverShow?.cancel()
        pendingPopoverShow = nil
        tipPopover?.close()
        // Show the Dock icon while a chat is open, so you can switch back to the chat like to any other app.
        NSApp.setActivationPolicy(.regular)
        MainActor.assumeIsolated {
            ChatWindowController.open(for: tip)
        }
    }

    /// Once the last chat closes, unless another of Tip's windows is open, hides the Dock icon and gives the focus back
    /// to the app the text was selected in.
    @objc
    private func chatWindowDidClose() {
        DispatchQueue.main.async {
            let isSettingsVisible = self.settingsWindowController.window?.isVisible ?? false
            if !ChatWindowController.hasOpenChats && !isSettingsVisible && !self.logWindow.isVisible {
                #if DIRECT_DISTRIBUTION
                    // Sparkle's update window is still open. hideDockIconIfNoWindows() runs when it's done.
                    if AppUpdater.shared.isPresentingUpdate {
                        return
                    }
                #endif
                NSApp.setActivationPolicy(.accessory)
                NSApp.hide(self)
            }
        }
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

        // A chat window keeps the Dock icon too. It hides the icon itself when it closes. See chatWindowDidClose().
        if !isSettingsVisible && !isLogVisible && !ChatWindowController.hasOpenChats {
            #if DIRECT_DISTRIBUTION
                // Sparkle's update window is still open. hideDockIconIfNoWindows() runs when it's done.
                if AppUpdater.shared.isPresentingUpdate {
                    return
                }
            #endif
            NSApp.setActivationPolicy(.accessory)
        }
    }

    #if DIRECT_DISTRIBUTION
        private func hideDockIconIfNoWindows() {
            let isSettingsVisible = settingsWindowController.window?.isVisible ?? false
            if !isSettingsVisible && !logWindow.isVisible && !ChatWindowController.hasOpenChats {
                NSApp.setActivationPolicy(.accessory)
            }
        }
    #endif
}

extension TipAppDelegate: NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Analytics are only sent by builds made with an Aptabase app key (the APTABASE_APP_KEY environment
        // variable at build time). Without a key, Aptabase isn't initialized and every trackEvent call is a no-op.
        if let appKey = Bundle.main.object(forInfoDictionaryKey: "AptabaseAppKey") as? String, !appKey.isEmpty {
            Aptabase.shared.initialize(appKey: appKey)
        }
        Aptabase.shared.trackEvent("tip_started")

        TooltipPopoverCornerRadius.install()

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

        #if DIRECT_DISTRIBUTION
            AppUpdater.shared.onUpdateSessionFinished = { [weak self] in
                self?.hideDockIconIfNoWindows()
            }
            AppUpdater.shared.start()
        #endif

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(hidePopover),
            name: TipAppDelegate.Constants.popoverShouldCloseNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(openSettingsItem),
            name: TipAppDelegate.Constants.openSettingsNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(openLog),
            name: TipAppDelegate.Constants.openLogNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(openChat),
            name: TipAppDelegate.Constants.openChatNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(chatWindowDidClose),
            name: ChatWindowController.didCloseNotification,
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
        #if DIRECT_DISTRIBUTION
            menu.addItem(AppUpdater.shared.makeCheckForUpdatesMenuItem())
        #endif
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

        // An Execute tip runs a new activation while the tooltip is open. Keep the tooltip and its tips until the
        // new tips arrive, and switch to the loading label only if they take a while.
        if tipper.continuous, let popover = tipPopover, popover.isShown {
            pendingPopoverShow?.cancel()
            let showLoading = DispatchWorkItem { [weak self] in
                guard let self, self.tipPopover === popover else { return }
                self.pendingPopoverShow = nil
                self.tipTableViewController?.setLoading()
                self.repositionPopover()
            }
            pendingPopoverShow = showLoading
            DispatchQueue.main.asyncAfter(deadline: .now() + Constants.loadingLabelDelay, execute: showLoading)
            return
        }

        let popover = NSPopover()
        popover.behavior = .transient
        popover.animates = true
        popover.delegate = self.tipTableViewController
        popover.contentViewController = self.tipTableViewController

        self.tipTableViewController?.setLoading()

        self.tipPopover = popover

        // Anchor the tooltip where the cursor is now, even if it's shown later.
        let loc = NSEvent.mouseLocation
        tipWindow.setFrameOrigin(NSPoint(x: loc.x, y: loc.y))

        // Wait for the tips instead of showing the loading label right away. See onTipProcessEndedWithSuccess.
        pendingPopoverShow?.cancel()
        let show = DispatchWorkItem { [weak self] in
            guard let self, self.tipPopover === popover else { return }
            self.pendingPopoverShow = nil
            self.showPopover(popover)
        }
        pendingPopoverShow = show
        DispatchQueue.main.asyncAfter(deadline: .now() + Constants.loadingLabelDelay, execute: show)
    }

    func onTipProcessEndedWithSuccess(from: TipReceiver, tips: [Tip]) {
        Aptabase.shared.trackEvent("tip_process_succeeded", with: ["items": tips.count])
        if tips.isEmpty && tipper.continuous {
            tipper.continuous = false
            // If the tooltip isn't shown yet, it never appears.
            pendingPopoverShow?.cancel()
            pendingPopoverShow = nil
            tipPopover?.close()
        } else {
            let wasWaitingToShow = pendingPopoverShow != nil
            pendingPopoverShow?.cancel()
            pendingPopoverShow = nil
            tipTableViewController!.update(with: tips)

            guard let popover = tipPopover else { return }
            if popover.isShown {
                // It's showing the loading label or the previous tips, so it resizes to the new tips.
                repositionPopover()
            } else if wasWaitingToShow {
                // Show it for the first time, already at the size of its tips. Let SwiftUI apply the tips before the
                // popover measures them.
                DispatchQueue.main.async {
                    guard self.tipPopover === popover, !popover.isShown else { return }
                    self.showPopover(popover)
                }
            }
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
