import RswiftResources
import StoreHelper
import SwiftUI

struct SettingsView: View {

    @Environment(\.db)
    private var database: TipDatabase

    @Environment(\.storeHelper)
    private var storeHelper: StoreHelper

    @State
    private var selectedTab: Int = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            GeneralSettingsItemView(GeneralSettingsPresenter(database: database))
                .tabItem {
                    self.tabbarItem(
                        text: R.string.localizable.settingsGeneralHeading(),
                        image: selectedTab == 0 ? "gearshape.fill" : "gearshape"
                    )
                }
                .tag(0)

            PurchaseSettingsItemView(storeHelper: storeHelper)
                .tabItem {
                    self.tabbarItem(
                        text: R.string.localizable.settingsPurchaseHeading(),
                        image: selectedTab == 1 ? "cart.fill" : "cart"
                    )
                }
                .tag(1)
        }
        .frame(width: 800, height: 600)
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
