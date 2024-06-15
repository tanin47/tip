import SwiftUI

struct ConfigurationTableDetailView: View {
    let configuration: Configuration
    private let onConfigurationItemChanged: (ConfigurationDetail) -> Void

    init(configuration: Configuration, onConfigurationItemChanged: @escaping (ConfigurationDetail) -> Void) {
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
                    ForEach(configuration.details) { detail in
                        Text(detail.label)
                            .font(.body)
                            .bold()

                        TextField(
                            "",
                            text: Binding(
                                get: { detail.value },
                                set: { newValue in
                                    if newValue != detail.value {
                                        //                                            let newItem = ConfigurationItemValue(
                                        //                                                label: configValue.label,
                                        //                                                value: newValue,
                                        //                                                args: configValue.args
                                        //                                            )
                                        //                                        onConfigurationItemChanged(newValue)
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
