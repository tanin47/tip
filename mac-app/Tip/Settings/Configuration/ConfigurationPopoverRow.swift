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
                .font(.body)
                .foregroundColor(focus ? .white : Color(light: .black, dark: .white))
                .onHover { hovering in
                    focus = hovering
                }
                .onTapGesture {
                    onTapListener()
                }
        }
        .frame(maxWidth: .infinity)
        .padding([.all], 8)
        .background(focus ? Color.blue : Color.clear)
    }
}
