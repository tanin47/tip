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

    @ObservedObject
    private var presenter: SettingsPresenter

    init(_ presenter: SettingsPresenter) {
        self.presenter = presenter
    }

    var body: some View {
        TabView(selection: presenter.selectedTab) {
            GeneralSettingsItemView(GeneralSettingsPresenter(database: database))
                .tabItem {
                    self.tabbarItem(
                        text: R.string.localizable.settingsGeneralHeading(),
                        image: presenter.selectedTab.wrappedValue == Tab.General.rawValue
                            ? "gearshape.fill" : "gearshape"
                    )
                }
                .tag(Tab.General.rawValue)

            PurchaseSettingsItemView(storeHelper)
                .tabItem {
                    self.tabbarItem(
                        text: R.string.localizable.settingsPurchaseHeading(),
                        image: presenter.selectedTab.wrappedValue == Tab.Buy.rawValue ? "cart.fill" : "cart"
                    )
                }
                .tag(Tab.Buy.rawValue)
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
