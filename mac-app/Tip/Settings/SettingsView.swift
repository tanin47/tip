import StoreHelper
import SwiftUI

struct SettingsView: View {

    @State
    private var selectedTab: Int = 0

    @Environment(\.storeHelper)
    var storeHelper

    var body: some View {
        TabView(selection: $selectedTab) {
            GeneralSettingsItemView()
                .tabItem {
                    self.tabbarItem(text: R.string.localizable.settingsGeneralHeading(), image: "gearshape")
                }
                .tag(0)

            AboutSettingsItemView()
                .tabItem {
                    self.tabbarItem(text: R.string.localizable.settingsAboutHeading(), image: "info.circle.fill")
                }
                .tag(1)
        }
        .frame(width: 800, height: 600)
        .onAppear {
            storeHelper.start()
        }
    }

    func tabbarItem(text: String, image: String) -> some View {
        VStack {
            Image(systemName: image)
                .imageScale(.large)
                .frame(width: 24, height: 24)
            Text(text)
        }
    }
}
