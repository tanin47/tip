#if DIRECT_DISTRIBUTION
    import AppKit
    import Sparkle
    import SwiftUI

    /// Checks for and installs app updates with Sparkle.
    ///
    /// Only the direct-download build (the ReleaseDirect configuration) compiles this in. The Mac App Store build
    /// is updated by the App Store and must not ship an updater, so it doesn't link Sparkle at all.
    final class AppUpdater: NSObject {
        static let shared = AppUpdater()

        /// True while Sparkle is showing an update. The app keeps its Dock icon in the meantime.
        private(set) var isPresentingUpdate = false

        /// Called when Sparkle has finished showing an update.
        var onUpdateSessionFinished: (() -> Void)?

        private lazy var controller = SPUStandardUpdaterController(
            startingUpdater: false,
            updaterDelegate: self,
            userDriverDelegate: self
        )

        var updater: SPUUpdater {
            controller.updater
        }

        func start() {
            controller.startUpdater()
        }

        /// Sparkle enables and disables the item itself, e.g. while a check is already running.
        func makeCheckForUpdatesMenuItem() -> NSMenuItem {
            let item = NSMenuItem(
                title: R.string.localizable.menuItemCheckForUpdates(),
                action: #selector(SPUStandardUpdaterController.checkForUpdates(_:)),
                keyEquivalent: ""
            )
            item.target = controller
            return item
        }
    }

    // Each release has one download per architecture, and each has its own feed, so that a Mac only ever
    // downloads the build made for it. release/release-direct.sh generates the feeds with these names.
    extension AppUpdater: SPUUpdaterDelegate {
        func feedURLString(for updater: SPUUpdater) -> String? {
            #if arch(arm64)
                let arch = "arm64"
            #else
                let arch = "x64"
            #endif
            return "https://github.com/tanin47/tip/releases/latest/download/appcast-\(arch).xml"
        }
    }

    // The app has no Dock icon, so an update window that Sparkle opens on its own schedule would be easy to miss.
    // While an update is on screen, the app shows up in the Dock, with a badge if the user didn't ask for the check.
    extension AppUpdater: SPUStandardUserDriverDelegate {
        var supportsGentleScheduledUpdateReminders: Bool {
            true
        }

        func standardUserDriverWillHandleShowingUpdate(
            _ handleShowingUpdate: Bool,
            forUpdate update: SUAppcastItem,
            state: SPUUserUpdateState
        ) {
            isPresentingUpdate = true
            NSApp.setActivationPolicy(.regular)

            if !state.userInitiated {
                NSApp.dockTile.badgeLabel = "1"
            }
        }

        func standardUserDriverDidReceiveUserAttention(forUpdate update: SUAppcastItem) {
            NSApp.dockTile.badgeLabel = ""
        }

        func standardUserDriverWillFinishUpdateSession() {
            isPresentingUpdate = false
            NSApp.dockTile.badgeLabel = ""
            onUpdateSessionFinished?()
        }
    }

    struct AutomaticUpdatesToggle: View {

        @State
        private var isOn = AppUpdater.shared.updater.automaticallyChecksForUpdates

        var body: some View {
            Toggle(R.string.localizable.settingsGeneralUpdatesAutomatic(), isOn: $isOn)
                .onChange(of: isOn) { _, newValue in
                    AppUpdater.shared.updater.automaticallyChecksForUpdates = newValue
                }
                // The user can also change this in Sparkle's own dialogs.
                .onReceive(AppUpdater.shared.updater.publisher(for: \.automaticallyChecksForUpdates)) { value in
                    isOn = value
                }
        }
    }
#endif
