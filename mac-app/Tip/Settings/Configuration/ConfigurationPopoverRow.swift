import Combine
import RswiftResources
import SwiftUI

struct ConfigurationPopoverRow: View {

    private let tipType: Tip.ItemType
    private let onTapListener: () -> Void

    @State
    private var focus: Bool = false

    init(tipType: Tip.ItemType, onTapListener: @escaping () -> Void) {
        self.tipType = tipType
        self.onTapListener = onTapListener
    }

    var body: some View {
        HStack {
            Text(R.string.localizable.settingsConfigurationCreateTitle(tipType.rawValue.capitalized))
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
