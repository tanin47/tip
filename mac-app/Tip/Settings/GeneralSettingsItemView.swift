import SwiftUI

struct GeneralSettingsItemView: View {

    @ObservedObject
    private var presenter: GeneralSettingsPresenter

    init(_ persenter: GeneralSettingsPresenter) {
        self.presenter = persenter
    }

    var body: some View {
        NavigationView {
            ConfigurationTableView(
                configurations: presenter.filteredConfigurations,
                selection: presenter.selection,
                selectedType: presenter.configurationType,
                onCheckChangedListener: { configuration, isEnabled in
                    presenter.update(configuration: configuration, with: isEnabled)
                },
                onNewConfigurationCreatedListener: { itemType in
                    presenter.addDefaultConfiguration(for: itemType)
                },
                onUpdateConfigurationListener: { configuration in
                    presenter.update(configuration: configuration, with: configuration.name)
                },
                onRemoveConfigurationListener: { id in
                    presenter.deleteConfiguration(for: id)
                }
            )
            .frame(minWidth: 370)

            if let selectedConfiguration = presenter.selectedConfiguration {
                ConfigurationTableDetailView(
                    configuration: selectedConfiguration,
                    onConfigurationItemChanged: { newValue in
                        //                        presenter.update(
                        //                            configuration: selectedConfiguration
                        //                        )
                    }
                )
            }
        }
    }
}
