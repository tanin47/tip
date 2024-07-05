import RswiftResources
import StoreHelper
import SwiftUI

struct SettingsView: View {

    enum Tab: Int {
        case General = 0
        case Buy = 1
    }

    @Environment(\.db)
    private var database: TipDatabase

    @Environment(\.storeHelper)
    private var storeHelper: StoreHelper

    @State
    var selectedTab: Int = Tab.General.rawValue

    var body: some View {
        TabView(selection: $selectedTab) {
            GeneralSettingsItemView(GeneralSettingsPresenter(database: database))
                .tabItem {
                    self.tabbarItem(
                        text: R.string.localizable.settingsGeneralHeading(),
                        image: selectedTab == Tab.General.rawValue ? "gearshape.fill" : "gearshape"
                    )
                }
                .tag(0)

            PurchaseSettingsItemView(storeHelper)
                .tabItem {
                    self.tabbarItem(
                        text: R.string.localizable.settingsPurchaseHeading(),
                        image: selectedTab == Tab.Buy.rawValue ? "cart.fill" : "cart"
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
