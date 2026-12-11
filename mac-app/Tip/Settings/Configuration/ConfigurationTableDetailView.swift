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
                                Label(R.string.localizable.commonDelete(), systemImage: "trash")
                            }
                        }
                    }

                    if presenter.configuration.isBuiltInConfig {
                        Text(presenter.titleEditing.wrappedValue)
                    } else {
                        TextField("", text: presenter.titleEditing)
                            .border(.gray)
                    }
                }

                Divider()

                if let explanation = presenter.configuration.explanation {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(R.string.localizable.configurationExplanationTitle())
                            .bold()

                        Text(explanation)
                            .lineSpacing(5.0)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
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

                    if presenter.configuration.type == 8 {
                        Text(R.string.localizable.settingsConfigurationDetailAgent())
                            .font(.body)
                            .bold()

                        Picker(selection: presenter.agentEditing, label: EmptyView()) {
                            ForEach(ChatAgent.allCases) { agent in
                                Text(agent.displayName).tag(agent)
                            }
                        }
                        .pickerStyle(.menu)
                        .padding([.vertical], 4)

                        ChatAccountRow(
                            agent: presenter.agentEditing.wrappedValue,
                            canCheck: !presenter.shouldAskForScriptDirPermission
                        )

                        Text(R.string.localizable.settingsConfigurationDetailAgentExplanation())
                            .font(.footnote)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding([.bottom], 4)

                        Text(R.string.localizable.settingsConfigurationDetailModel())
                            .font(.body)
                            .bold()

                        ChatModelPicker(
                            agent: presenter.agentEditing.wrappedValue,
                            canCheck: !presenter.shouldAskForScriptDirPermission,
                            selection: presenter.modelEditing
                        )
                        .padding([.vertical], 4)

                        Toggle(R.string.localizable.settingsConfigurationDetailFastMode(), isOn: presenter.fastEditing)
                            .accessibilityIdentifier("chat-fast-mode-toggle")

                        Text(R.string.localizable.settingsConfigurationDetailFastModeExplanation())
                            .font(.footnote)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding([.bottom], 4)

                        if presenter.agentEditing.wrappedValue == .claude {
                            Text(R.string.localizable.settingsConfigurationDetailPermissionMode())
                                .font(.body)
                                .bold()

                            Picker(selection: presenter.permissionModeEditing, label: EmptyView()) {
                                ForEach(ChatPermissionMode.allCases) { mode in
                                    Text(mode.displayName).tag(mode)
                                }
                            }
                            .pickerStyle(.menu)
                            .padding([.vertical], 4)
                            .accessibilityIdentifier("chat-permission-mode-picker")

                            Text(
                                R.string.localizable.settingsConfigurationDetailPermissionModeExplanation(
                                    presenter.permissionModeEditing.wrappedValue.explanation
                                )
                            )
                            .font(.footnote)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding([.bottom], 4)
                        }

                        Text(R.string.localizable.settingsConfigurationDetailFolder())
                            .font(.body)
                            .bold()

                        HStack(spacing: 8) {
                            Text(
                                presenter.folder.isEmpty
                                    ? R.string.localizable.settingsConfigurationDetailFolderDefault()
                                    : presenter.folder
                            )
                            .foregroundColor(presenter.folder.isEmpty ? .secondary : .primary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .accessibilityIdentifier("chat-folder")

                            Button(R.string.localizable.settingsConfigurationDetailFolderChoose()) {
                                presenter.chooseFolder()
                            }

                            if !presenter.folder.isEmpty {
                                Button(R.string.localizable.settingsConfigurationDetailFolderUseDefault()) {
                                    presenter.useDefaultFolder()
                                }
                            }
                        }
                        .padding([.vertical], 4)

                        Text(
                            presenter.folder.isEmpty
                                ? R.string.localizable.settingsConfigurationDetailFolderExplanationDefault()
                                : R.string.localizable.settingsConfigurationDetailFolderExplanation()
                        )
                        .font(.footnote)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding([.bottom], 4)
                    }

                    if let commandDescription = presenter.configuration.commandDescription {
                        Text(commandDescription)
                            .font(.body)
                            .bold()

                        if presenter.configuration.type == 8 {
                            TextEditor(text: presenter.commandEditing)
                                .font(.body)
                                .frame(minHeight: 80)
                                .border(.gray)
                        } else {
                            TextField(
                                "",
                                text: presenter.commandEditing
                            )
                            .lineLimit(1)
                            .border(.gray)
                        }

                        Text(LocalizedStringKey(R.string.localizable.settingsConfigurationDetailCommandExplanation()))
                            .font(.footnote)
                            .padding([.vertical], 4)

                        if let commandWarning = presenter.configuration.commandWarning {
                            Label {
                                Text(LocalizedStringKey(commandWarning))
                                    .fixedSize(horizontal: false, vertical: true)
                            } icon: {
                                Image(systemName: "exclamationmark.triangle.fill")
                            }
                            .font(.footnote)
                            .foregroundColor(.orange)
                            .padding([.bottom], 4)
                        }
                    }

                    if presenter.shouldAskForScriptDirPermission {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(presenter.configuration.openFolderExplanation)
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
                                    presenter.updateDirPermission()
                                }
                            },
                            message: {
                                Text(presenter.configuration.openFolderSuccessMessage)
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
                                        ExternalTipper.Constants.scriptDir.path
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
    /// Why the tip needs write access to the script folder, and how to give it.
    var openFolderExplanation: String {
        return type == 8
            ? R.string.localizable.settingsConfigurationDetailOpenFolderExplanationChat()
            : R.string.localizable.settingsConfigurationDetailOpenFolderExplanation()
    }

    var openFolderSuccessMessage: String {
        return type == 8
            ? R.string.localizable.settingsConfigurationDetailAlertSuccessMessageChat()
            : R.string.localizable.settingsConfigurationDetailAlertSuccessMessage()
    }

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
        case .regex(let value):
            return value.value
        case .everyText(let value):
            return value.value
        case .startWith(let value):
            return value.value
        case .contains(let value):
            return value.value
        }
    }
}

/// Shows which account an AI chat tip's agent is logged in with.
private struct ChatAccountRow: View {
    let agent: ChatAgent
    /// Whether Tip can run its chat script, which needs write access to the script folder.
    let canCheck: Bool

    @State private var account: ChatAccountStatus?
    @State private var reload = 0

    var body: some View {
        HStack(spacing: 6) {
            Text(R.string.localizable.settingsConfigurationDetailAccount())
                .foregroundColor(.secondary)

            if !canCheck {
                Text(R.string.localizable.chatAccountNoPermission())
                    .foregroundColor(.secondary)
            } else if let account {
                Text(account.summary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .textSelection(.enabled)
                    .accessibilityIdentifier("chat-account")
            } else {
                ProgressView()
                    .controlSize(.small)
                Text(R.string.localizable.chatAccountChecking())
                    .foregroundColor(.secondary)
            }

            Spacer()

            if canCheck {
                Button(R.string.localizable.settingsConfigurationDetailAccountRefresh()) {
                    reload += 1
                }
                .disabled(account == nil)
            }
        }
        .padding([.vertical], 4)
        .task(id: "\(agent.rawValue) \(canCheck) \(reload)") {
            guard canCheck else { return }
            account = nil
            account = await ChatAgentInfo.account(for: agent)
        }
    }
}

/// Picks the model of an AI chat tip from the models its agent offers.
private struct ChatModelPicker: View {
    let agent: ChatAgent
    let canCheck: Bool
    @Binding var selection: String

    @State private var models: [ChatModel] = []

    /// The models to pick from. Keeps the chosen one, even if the agent no longer lists it.
    private var options: [ChatModel] {
        var options = models.isEmpty ? [ChatModel.defaultModel] : models
        if !options.contains(where: { $0.id == selection }) {
            options.append(ChatModel(id: selection, name: selection))
        }
        return options
    }

    var body: some View {
        Picker(selection: $selection, label: EmptyView()) {
            ForEach(options) { model in
                Text(model.name).tag(model.id)
            }
        }
        .pickerStyle(.menu)
        .accessibilityIdentifier("chat-model-picker")
        .task(id: "\(agent.rawValue) \(canCheck)") {
            models = []
            guard canCheck || agent == .claude else { return }
            models = await ChatAgentInfo.models(for: agent)
        }
    }
}
