import Settings
import StoreHelper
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
        .environment(\.storeHelper, TipAppDelegate.storeHelper)
    }
}

struct StoreHelperKey: EnvironmentKey {
    static var defaultValue: StoreHelper = TipAppDelegate.storeHelper
}

extension EnvironmentValues {
    var storeHelper: StoreHelper {
        get { self[StoreHelperKey.self] }
        set { self[StoreHelperKey.self] = newValue }
    }
}

extension AppSettings.PaneIdentifier {
    static let General = Self(R.string.localizable.settingsGeneralHeading())
    static let Configuration = Self(R.string.localizable.settingsConfigurationHeading())
    static let Purchase = Self(R.string.localizable.settingsPurchaseHeading())
}
