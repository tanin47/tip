import SwiftUI

@main
struct TipApp: App {

    @NSApplicationDelegateAdaptor(TipAppDelegate.self)
    var delegate: TipAppDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}
