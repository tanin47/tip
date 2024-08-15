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
        HStack {
            Text(configurationType.title)
                .tipItemFont()
                .padding([.vertical], 6)
                .padding([.horizontal], 8)
                .foregroundColor(focus ? .white : Color(light: .black, dark: .white))

            Spacer()
        }
        .padding([.all], 0)
        .background(focus ? Color.blue : Color.clear)
        .onHover { hovering in
            focus = hovering
        }
        .onTapGesture {
            onTapListener()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension ConfigurationSelectedType {
    var title: String {
        return switch self {
        case .url:
            R.string.localizable.settingsConfigurationCreateURLTitle()
        case .execute:
            R.string.localizable.settingsConfigurationCreateExecuteTitle()
        default:
            fatalError("Do not support this configuration selected type")
        }
    }
}
