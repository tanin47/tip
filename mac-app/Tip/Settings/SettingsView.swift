import RswiftResources
import StoreHelper
import SwiftUI

struct SettingsView: View {

    @Environment(\.storeHelper)
    private var storeHelper: StoreHelper

    @Environment(\.db)
    private var database: TipDatabase

    @State
    private var selectedTab: Int = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            GeneralSettingsItemView(GeneralSettingsPresenter(database: database))
                .tabItem {
                    self.tabbarItem(text: R.string.localizable.settingsGeneralHeading(), image: "gearshape")
                }
                .tag(0)

            BuySettingsItemView()
                .tabItem {
                    self.tabbarItem(text: "Buy", image: "gearshape")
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
