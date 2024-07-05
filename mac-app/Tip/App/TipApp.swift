import StoreHelper
import SwiftUI

@main
struct TipApp: App {

    @NSApplicationDelegateAdaptor(TipAppDelegate.self)
    var delegate: TipAppDelegate

    var body: some Scene {
        Settings {
            SettingsView(SettingsPresenter())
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
