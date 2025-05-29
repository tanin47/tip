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
    static let General = Self(R.string.localizable.settingsGeneralHeading())
    static let Configuration = Self(R.string.localizable.settingsConfigurationHeading())
    static let Purchase = Self(R.string.localizable.settingsPurchaseHeading())
}
