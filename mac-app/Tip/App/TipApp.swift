import StoreHelper
import SwiftUI

@main
struct TipApp: App {

    @NSApplicationDelegateAdaptor(TipAppDelegate.self)
    var delegate: TipAppDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
        .environment(\.storeHelper, StoreHelper())
    }
}

struct StoreHelperKey: EnvironmentKey {
    static var defaultValue: StoreHelper = StoreHelper()
}

extension EnvironmentValues {
    var storeHelper: StoreHelper {
        get { self[StoreHelperKey.self] }
        set { self[StoreHelperKey.self] = newValue }
    }
}
