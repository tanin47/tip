import Combine
import RswiftResources
import SwiftUI

struct ConfigurationTableDetailView: View {

    private let configuration: Configuration?
    private let onUpdateConfigurationListener: (Configuration) -> Void
    private let onConfigurationItemChanged: (Configuration.Detail) -> Void

    @State
    private var descriptionEditingValue: String = ""
    @FocusState
    private var descriptionTextFieldFocused: Bool

    init(
        configuration: Configuration?,
        onUpdateConfigurationListener: @escaping (Configuration) -> Void,
        onConfigurationItemChanged: @escaping (Configuration.Detail) -> Void
    ) {
        self.configuration = configuration
        self.onUpdateConfigurationListener = onUpdateConfigurationListener
        self.onConfigurationItemChanged = onConfigurationItemChanged
    }

    var body: some View {
        if let configuration {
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

                        TextField(
                            "",
                            text: $descriptionEditingValue
                        )
                        .lineLimit(5)
                        .onSubmit(of: .text) {
                            if descriptionTextFieldFocused {
                                descriptionTextFieldFocused.toggle()
                            }
                            onUpdateConfigurationListener(configuration.copy(description: descriptionEditingValue))
                        }
                        .focused($descriptionTextFieldFocused)
                        .border(.gray)
                    }

                    Divider()

                    LazyVStack(alignment: .leading) {
                        //                        ForEach(configuration.details) { detail in
                        //                            Text(detail.label)
                        //                                .font(.body)
                        //                                .bold()
                        //
                        //                            TextField(
                        //                                "",
                        //                                text: Binding(
                        //                                    get: { detail.value },
                        //                                    set: { newValue in
                        //                                        if newValue != detail.value {
                        //                                            //                                            let newItem = ConfigurationItemValue(
                        //                                            //                                                label: configValue.label,
                        //                                            //                                                value: newValue,
                        //                                            //                                                args: configValue.args
                        //                                            //                                            )
                        //                                            //                                        onConfigurationItemChanged(newValue)
                        //                                        }
                        //                                    }
                        //                                )
                        //                            )
                        //                            .border(.gray)
                        //                        }
                    }
                }
                .padding([.horizontal], 16)
            }
            .onReceive(Just(configuration)) { newConfiguration in
                if !descriptionTextFieldFocused {
                    descriptionEditingValue = configuration.description
                }
            }
        } else {
            ZStack(alignment: .center) {
                Text(R.string.localizable.settingsConfigurationEmptyText())
                    .font(.title2)
            }
        }
    }
}
