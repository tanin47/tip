import Foundation
import SwiftUI

class SettingsPresenter: ObservableObject {

    private var tab: Int = SettingsView.Tab.General.rawValue
    var selectedTab: Binding<Int> {
        Binding(
            get: {
                self.tab
            },
            set: { value in
                self.tab = value
            }
        )
    }

    func select(tab selected: SettingsView.Tab) {
        tab = selected.rawValue
    }

    func selectGeneralTab() {
        tab = SettingsView.Tab.General.rawValue
    }

    func selectConfigurationTab() {
        tab = SettingsView.Tab.Configuration.rawValue
    }

    func selectBuyTab() {
        tab = SettingsView.Tab.Buy.rawValue
    }
}
