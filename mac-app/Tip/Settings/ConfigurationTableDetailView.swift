import SwiftUI

struct ConfigurationTableDetailView: View {
    let configuration: Configuration
    private let onConfigurationItemChanged: (ConfigurationItemValue) -> Void
    @State var string: String = ""

    init(configuration: Configuration, onConfigurationItemChanged: @escaping (ConfigurationItemValue) -> Void) {
        self.configuration = configuration
        self.onConfigurationItemChanged = onConfigurationItemChanged
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading) {
                HStack(spacing: 8) {
                    Image(systemName: configuration.icon)
                        .frame(width: 64, height: 64)

                    Text(configuration.name)
                }

                Divider()

                VStack(alignment: .leading, spacing: 8) {
                    Text("Description")
                        .font(.body)
                        .bold()

                    Text(configuration.description)
                        .font(.body)
                        .foregroundColor(Color(light: .black, dark: .white))
                }

                Divider()

                LazyVStack(alignment: .leading) {
                    if let configValues = configuration.item.configValue as? [ConfigurationItemValue] {
                        ForEach(configValues, id: \.label) { configValue in
                            Text(configValue.label)
                                .font(.body)
                                .bold()

                            TextField(
                                "",
                                text: Binding(
                                    get: { configValue.value },
                                    set: { newValue in
                                        if newValue != configValue.value {
                                            let newItem = ConfigurationItemValue(
                                                label: configValue.label,
                                                value: newValue,
                                                args: configValue.args
                                            )
                                            onConfigurationItemChanged(newItem)
                                        }
                                    }
                                )
                            )
                            .border(.gray)
                        }
                    } else if let configValue = configuration.item.configValue as? ConfigurationItemValue {
                        Text(configValue.label)
                            .font(.body)
                            .bold()

                        TextField(
                            "",
                            text: Binding(
                                get: { configValue.value },
                                set: { newValue in
                                    if newValue != configValue.value {
                                        let newItem = ConfigurationItemValue(
                                            label: configValue.label,
                                            value: newValue,
                                            args: configValue.args
                                        )
                                        onConfigurationItemChanged(newItem)
                                    }
                                }
                            )
                        )
                        .border(.gray)
                    }
                }
            }
            .padding([.horizontal], 16)
        }
    }
}
