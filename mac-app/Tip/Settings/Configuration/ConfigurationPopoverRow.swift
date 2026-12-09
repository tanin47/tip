import RswiftResources
import SwiftUI

struct ConfigurationPopoverRow: View {

    private let configurationType: ConfigurationSelectedType
    private let onTapListener: () -> Void

    @State
    private var focus: Bool = false

    init(configurationType: ConfigurationSelectedType, onTapListener: @escaping () -> Void) {
        self.configurationType = configurationType
        self.onTapListener = onTapListener
    }

    var body: some View {
        Button(action: onTapListener) {
            Text(configurationType.title)
                .tipItemFont()
                .foregroundColor(focus ? .white : Color(light: .black, dark: .white))
                .padding([.vertical], 6)
                .padding([.horizontal], 10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background(focus ? Color.blue : Color.clear)
        .onHover { hovering in
            focus = hovering
        }
    }
}

extension ConfigurationSelectedType {
    var title: String {
        return switch self {
        case .url:
            R.string.localizable.settingsConfigurationCreateURLTitle()
        case .execute:
            R.string.localizable.settingsConfigurationCreateExecuteTitle()
        case .chat:
            R.string.localizable.settingsConfigurationCreateChatTitle()
        default:
            fatalError("Do not support this configuration selected type")
        }
    }
}
