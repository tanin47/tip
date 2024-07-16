import Combine
import RswiftResources
import SwiftUI

struct ConfigurationTableDetailView: View {

    @ObservedObject
    private var presenter: ConfigurationTableDetailPresenter

    @State
    private var shouldShowPermissionAlert: Bool = false

    @State
    private var shouldShowErrorAlert: Bool = false

    private let onRemoveConfigurationListener: (Configuration.ID) -> Void

    init(
        _ configuration: Configuration,
        onUpdateConfigurationListener: @escaping (Configuration) -> Void,
        onRemoveConfigurationListener: @escaping (Configuration.ID) -> Void
    ) {
        self.presenter = ConfigurationTableDetailPresenter(
            configuration: configuration,
            onUpdateConfigurationListener: onUpdateConfigurationListener
        )

        self.onRemoveConfigurationListener = onRemoveConfigurationListener
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 4) {
                        Text(R.string.localizable.configurationNameTitle())
                            .bold()

                        Spacer()

                        if !presenter.configuration.isBuiltInConfig {
                            Button(action: {
                                onRemoveConfigurationListener(presenter.configuration.id)
                            }) {
                                Image(systemName: "trash")
                            }
                        }
                    }

                    if presenter.configuration.isBuiltInConfig {
                        Text(presenter.titleEditing.wrappedValue)
                    } else {
                        TextField("", text: presenter.titleEditing)
                            .border(.gray)
                            .disabled(presenter.configuration.isBuiltInConfig)
                    }
                }

                Divider()

                VStack(alignment: .leading, spacing: 8) {
                    Text(R.string.localizable.configurationExplanationTitle())
                        .bold()

                    let explanation =
                        if presenter.configuration.typeName == "URL" {
                            R.string.localizable.configurationExplanationUrl()
                        } else if presenter.configuration.id == Configuration.Constants.default1 {
                            R.string.localizable.configurationExplanationUnixTimestamp()
                        } else if presenter.configuration.id == Configuration.Constants.default3 {
                            R.string.localizable.configurationExplanationTextLength()
                        } else {
                            R.string.localizable.configurationExplanationError()
                        }

                    Text(explanation)
                        .lineSpacing(5.0)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Divider()

                VStack(alignment: .leading, spacing: 8) {
                    if !presenter.configuration.isBuiltInConfig {
                        if presenter.matchStyle.wrappedValue != .none {
                            Text(R.string.localizable.settingsConfigurationDetailMatch())
                                .font(.body)
                                .bold()

                            Picker(selection: presenter.matchStyle, label: EmptyView()) {
                                ForEach(
                                    MatchStyle.allCases,
                                    content: { style in
                                        Text(style.text)
                                            .font(.body)
                                    }
                                )
                            }
                            .pickerStyle(.menu)
                            .padding([.vertical], 4)
                            .padding([.horizontal], 0)
                        }

                        if presenter.matchStyle.wrappedValue.needsEditText {
                            TextField(
                                "",
                                text: presenter.matchEditing
                            )
                            .lineLimit(1)
                            .border(.gray)
                            .padding([.vertical], 4)
                        }
                    }

                    if let commandDescription = presenter.configuration.commandDescription {
                        Text(commandDescription)
                            .font(.body)
                            .bold()

                        TextField(
                            "",
                            text: presenter.commandEditing
                        )
                        .lineLimit(1)
                        .border(.gray)

                        Text(LocalizedStringKey(R.string.localizable.settingsConfigurationDetailCommandExplanation()))
                            .font(.footnote)
                            .padding([.vertical], 4)
                    }

                    if presenter.shouldAskForScriptDirPermission {
                        HStack(spacing: 4) {
                            Text(R.string.localizable.settingsConfigurationDetailOpenFolderExplanation())
                                .foregroundColor(.orange)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                                .padding([.vertical], 8)

                            Button(R.string.localizable.settingsConfigurationDetailOpenFolder()) {
                                beginOpenPanel(
                                    onResultOK: { openPanel in
                                        shouldShowPermissionAlert = true
                                    },
                                    onError: { openPanel in
                                        shouldShowErrorAlert = true
                                    }
                                )
                            }
                            .controlSize(.small)
                            .buttonStyle(.borderedProminent)
                            .tint(.orange)
                        }
                        .alert(
                            R.string.localizable.commonSuccess(),
                            isPresented: $shouldShowPermissionAlert,
                            actions: {
                                Button(R.string.localizable.commonOk()) {
                                }
                            },
                            message: {
                                Text(R.string.localizable.settingsConfigurationDetailAlertSuccessMessage())
                                    .font(.body)
                            }
                        )
                        .alert(
                            R.string.localizable.commonError(),
                            isPresented: $shouldShowErrorAlert,
                            actions: {
                                Button(R.string.localizable.commonOk()) {
                                }
                            },
                            message: {
                                Text(
                                    R.string.localizable.settingsConfigurationDetailAlertErrorMessage(
                                        ExternalTipper.Constants.ScriptDir.path
                                    )
                                )
                                .font(.body)
                            }
                        )
                    }
                }
            }
            .padding([.all], 16)
        }
    }
}

enum MatchStyle: String, Equatable, CaseIterable, Identifiable {
    static var allCases: [MatchStyle] {
        return [.everyText, .startWith, .contains]
    }

    case none
    case everyText
    case startWith
    case contains

    var needsEditText: Bool {
        switch self {
        case .none:
            return false
        case .everyText:
            return false
        case .startWith:
            return true
        case .contains:
            return true
        }
    }

    var text: String {
        switch self {
        case .everyText: return R.string.localizable.settingsConfigurationDetailMatchStyleEvery()
        case .startWith: return R.string.localizable.settingsConfigurationDetailMatchStyleStartWith()
        case .contains: return R.string.localizable.settingsConfigurationDetailMatchStyleContains()
        case .none: return ""
        }
    }

    var id: MatchStyle { self }

    func matches(_ value: String) -> Configuration.Match {
        switch self {
        case .none:
            fatalError("Cannot support this type")
        case .everyText:
            return .everyText(Configuration.Match.EveryTextMatching())
        case .startWith:
            return .startWith(Configuration.Match.StartWithMatching(value))
        case .contains:
            return .contains(Configuration.Match.ContainsMatching(value))
        }
    }
}

extension Configuration {
    var matchStyle: MatchStyle {
        switch matches {
        case .regex:
            return .none
        case .everyText:
            return .everyText
        case .startWith:
            return .startWith
        case .contains:
            return .contains
        }
    }

    var matchValue: Configuration.Match.Value {
        switch matches {
        case let .regex(value):
            return value.value
        case let .everyText(value):
            return value.value
        case let .startWith(value):
            return value.value
        case let .contains(value):
            return value.value
        }
    }
}
