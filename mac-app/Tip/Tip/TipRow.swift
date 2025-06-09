import Combine
import SwiftUI

struct TipRow: View {

    static let IconWidth: CGFloat = 22
    static let IconHeight: CGFloat = 16

    @FocusState
    private var isFocused: Bool

    let focus: Bool
    let locked: Bool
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
                if locked {
                    Image(systemName: "lock")
                        .foregroundColor(focus ? .white : Color(light: .black, dark: .white))
                        .font(R.font.robotoMonoRegular(11))
                        .frame(width: TipRow.IconWidth, height: TipRow.IconHeight)
                        .blur(radius: 1)
                } else {
                    if loading {
                        ProgressView()
                            .scaleEffect(0.4)
                            .tint(.white)
                            .frame(width: TipRow.IconWidth, height: TipRow.IconHeight)
                    } else {
                        Image(systemName: leadingImageSystemName)
                            .foregroundColor(focus ? .white : Color(light: .black, dark: .white))
                            .font(R.font.robotoMonoRegular(11))
                            .frame(width: TipRow.IconWidth, height: TipRow.IconHeight)
                    }
                }

                Text(label)
                    .tipItemFont()
                    .foregroundColor(focus ? .white : Color(light: .black, dark: .white))
                    .fixedSize(horizontal: false, vertical: true)
                    .blur(radius: locked ? 2 : 0)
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
        case .specialNotice:
            imageName = "exclamationmark.triangle"
        }
        return imageName
    }
}
