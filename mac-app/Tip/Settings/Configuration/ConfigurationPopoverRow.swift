import Combine
import RswiftResources
import SwiftUI

struct ConfigurationPopoverRow: View {

    private let type: ConfigurationSelectedType
    private let onTapListener: () -> Void

    @State
    private var focus: Bool = false

    init(type: ConfigurationSelectedType, onTapListener: @escaping () -> Void) {
        self.type = type
        self.onTapListener = onTapListener
    }

    var body: some View {
        HStack {
            Text(R.string.localizable.settingsConfigurationCreateTitle(type.name))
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
