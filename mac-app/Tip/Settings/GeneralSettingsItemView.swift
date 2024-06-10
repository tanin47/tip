import SwiftUI

struct GeneralSettingsItemView: View {

    @ObservedObject
    private var presenter: GeneralSettingsPresenter = GeneralSettingsPresenter()

    var body: some View {
        NavigationView {
            ConfigurationTableView(
                configurations: presenter.filteredConfigurations,
                selection: presenter.selection,
                selectedType: presenter.configurationType,
                onCheckChangedListener: { configuration, isEnabled in
                    presenter.update(configuration: configuration, with: isEnabled)
                },
                rowBuilder: { configuration in
                    TableRow(configuration)
                },
                onNewConfigurationCreatedListener: { itemType in
                    presenter.addDefaultConfiguration(for: itemType)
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
