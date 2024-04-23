import SwiftUI

@main
struct TipApp: App {

    @NSApplicationDelegateAdaptor(TipAppDelegate.self)
    var delegate: TipAppDelegate

    init() {
        if ProcessInfo.processInfo.isUITesting {
            let fortest = ForTest()
            fortest.registerUrlSchemeForTest()
        }
    }

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}
