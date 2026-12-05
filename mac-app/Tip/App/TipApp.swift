import Settings
import SwiftUI

@main
struct TipApp: App {

    @NSApplicationDelegateAdaptor(TipAppDelegate.self)
    var delegate: TipAppDelegate

    var body: some Scene {
        Settings {
            EmptyView()
                .frame(width: 0, height: 0)
        }
        .environment(\.db, TipDatabase())
    }
}

extension AppSettings.PaneIdentifier {
    static let general = Self(R.string.localizable.settingsGeneralHeading())
    static let builtInTips = Self("builtInTips")
    static let programmableTips = Self("programmableTips")
}
