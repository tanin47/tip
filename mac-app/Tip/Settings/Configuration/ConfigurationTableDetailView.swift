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

                    Text("Description")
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
                            Text("Match Rule")
                                .font(.body)
                                .bold()

                            Picker("", selection: presenter.matchStyle) {
                                ForEach(
                                    MatchStyle.allCases,
                                    content: { style in
                                        Text(style.rawValue)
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

                        Text(
                            "Configure how Tip is executed, **{input}** represents the hightlighted text..."
                        )
                        .font(.footnote)
                        .padding([.vertical], 4)
                    }

                    if !presenter.configuration.isBuiltInConfig {
                        Text("Shown Label")
                            .font(.body)
                            .bold()

                        TextField(
                            "",
                            text: presenter.labelEditing
                        )
                        .lineLimit(1)
                        .border(.gray)

                        Text(
                            "Configure how Tip is shown, **{input}** represents the hightlighted text, **{output}** is the result of execution..."
                        )
                        .font(.footnote)
                        .padding([.vertical], 4)
                    }

                    if presenter.shouldAskForScriptDirPermission {
                        HStack(spacing: 4) {
                            Text(
                                "For execute tip to work properly, you must give the write access to the application script folder from button below"
                            )
                            .foregroundColor(.orange)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding([.vertical], 8)

                            Button("Open folder") {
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
                            "You are all set!",
                            isPresented: $shouldShowPermissionAlert,
                            actions: {
                                Button("OK") {
                                }
                            },
                            message: {
                                Text(
                                    "Execute Tip should work properly. Try to highlight scriptable text and run tip again"
                                )
                                .font(.body)
                            }
                        )
                        .alert(
                            "Error",
                            isPresented: $shouldShowErrorAlert,
                            actions: {
                                Button("OK") {
                                }
                            },
                            message: {
                                Text(
                                    "You must select the folder: \(ExternalTipper.Constants.ScriptDir.path)"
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
    case everyText = "Every Text"
    case startWith = "Start With"
    case contains = "Contains"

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

extension Configuration.Detail {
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
