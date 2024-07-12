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

    init(_ configuration: Configuration, onUpdateConfigurationListener: @escaping (Configuration) -> Void) {
        self.presenter = ConfigurationTableDetailPresenter(
            configuration: configuration,
            onUpdateConfigurationListener: onUpdateConfigurationListener
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading) {
                HStack(spacing: 8) {
                    Image(systemName: presenter.configuration.icon)

                    Text(presenter.configuration.name)
                }
                .font(.headline)
                .padding([.top], 8)
                .padding([.vertical], 12)

                Divider()

                VStack(alignment: .leading, spacing: 8) {

                    Text(R.string.localizable.settingsConfigurationDetailDescription())
                        .font(.body)
                        .bold()

                    if presenter.configuration.isBuiltInConfig {
                        Text(presenter.descriptionEditing.wrappedValue)
                            .font(.callout)
                    } else {
                        TextField(
                            "",
                            text: presenter.descriptionEditing
                        )
                        .lineLimit(5)
                        .border(.gray)
                    }

                    Divider()

                    if !presenter.configuration.isBuiltInConfig {
                        if presenter.matchStyle.wrappedValue != .none {
                            Text(R.string.localizable.settingsConfigurationDetailMatch())
                                .font(.body)
                                .bold()

                            Picker("", selection: presenter.matchStyle) {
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

                    if !presenter.configuration.isBuiltInConfig {
                        Text(R.string.localizable.settingsConfigurationDetailLabel())
                            .font(.body)
                            .bold()

                        TextField(
                            "",
                            text: presenter.labelEditing
                        )
                        .lineLimit(1)
                        .border(.gray)

                        Text(LocalizedStringKey(R.string.localizable.settingsConfigurationDetailLabelExplanation()))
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
            .padding([.horizontal], 16)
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
