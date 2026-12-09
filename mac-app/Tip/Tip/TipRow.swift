import Combine
import SwiftUI

struct TipRow: View {

    static let iconWidth: CGFloat = 22
    static let iconHeight: CGFloat = 16

    @FocusState
    private var isFocused: Bool

    let focus: Bool
    let loading: Bool
    let leadingImageSystemName: String
    let label: String
    let onTapListener: () -> Void
    let onHoverListener: (Bool) -> Void

    var body: some View {
        Button(action: {
            onTapListener()
        }) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                if loading {
                    ProgressView()
                        .scaleEffect(0.4)
                        .tint(.white)
                        .frame(width: TipRow.iconWidth, height: TipRow.iconHeight)
                } else {
                    TipIcon(name: leadingImageSystemName)
                        .foregroundColor(focus ? .white : Color(light: .black, dark: .white))
                        .font(R.font.robotoMonoRegular(11))
                        .frame(width: TipRow.iconWidth, height: TipRow.iconHeight)
                }

                Text(label)
                    .tipItemFont()
                    .foregroundColor(focus ? .white : Color(light: .black, dark: .white))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding([.vertical], 4)
                    .lineLimit(nil)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Spacer()
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .focused($isFocused)
        .onReceive(Just(focus)) { focus in
            isFocused = focus
        }
        .onHover { onHover in
            onHoverListener(onHover)
        }
        .frame(maxWidth: .infinity)
    }
}

extension Tip.ItemType {
    var imageSystemName: String {
        let imageName: String
        switch self {
        case .text:
            imageName = "doc.on.doc"
        case .url:
            imageName = "rectangle.portrait.and.arrow.forward"
        case .execute:
            imageName = "play.circle"
        case .aiChat:
            imageName = TipIcon.robot
        case .specialNotice:
            imageName = "exclamationmark.triangle"
        }
        return imageName
    }
}
