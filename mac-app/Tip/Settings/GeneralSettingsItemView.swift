import SwiftUI

struct GeneralSettingsItemView: View {

    @ObservedObject
    private var presenter: SettingsPresenter = SettingsPresenter()

    var body: some View {
        ConfigurationTableView(
            configurations: presenter.configurations,
            onCheckChangedListener: { configuration, isEnabled in
                presenter.update(configuration: configuration, isEnabled: isEnabled)
            }
        )
    }
}
