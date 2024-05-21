import SwiftUI

struct GeneralSettingsItemView: View {

    @ObservedObject
    private var presenter: SettingsPresenter = SettingsPresenter()

    var body: some View {
        NavigationView {
            ConfigurationTableView(
                configurations: presenter.configurations,
                selection: presenter.selection,
                onCheckChangedListener: { configuration, isEnabled in
                    presenter.update(configuration: configuration, with: isEnabled)
                },
                rowBuilder: { configuration in
                    TableRow(configuration)
                }
            )
            .frame(minWidth: 350)

            if let selectedConfiguration = presenter.selectedConfiguration {
                ConfigurationTableDetailView(
                    configuration: selectedConfiguration,
                    onConfigurationItemChanged: { newValue in
                        presenter.update(
                            configuration: selectedConfiguration,
                            with: newValue
                        )
                    }
                )
            }
        }
    }
}
