import SwiftUI

@objc
final class SettingsViewBridging: NSObject {
    
    @objc
    static func createSettingsViewController() -> NSViewController {
        let settingsView = SettingsView()
        return NSHostingController(rootView: settingsView)
    }
}
