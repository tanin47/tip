import Combine
import SwiftUI

struct TipRow: View {

    @FocusState
    private var isFocused: Bool

    private let focus: Bool
    private let tip: TipItem
    private let actionState: ActionState
    private let onTapListener: () -> Void

    init(focus: Bool = false, actionState: ActionState, tip: TipItem, onTapListener: @escaping () -> Void) {
        self.focus = focus
        self.actionState = actionState
        self.tip = tip
        self.onTapListener = onTapListener
    }

    var body: some View {
        HStack(alignment: .center) {
            Button(action: {
                onTapListener()
            }) {
                Label(
                    title: {
                        Text(tip.label)
                            .font(.body)
                            .foregroundColor(focus ? .white : Color(light: .black, dark: .white))
                            .lineLimit(nil)
                    },
                    icon: {
                        switch actionState {
                        case .idle:
                            Image(systemName: tip.type.imageSystemName)
                                .foregroundColor(focus ? .white : Color(light: .black, dark: .white))
                        case .loading:
                            ProgressView()
                                .scaleEffect(0.2)
                                .tint(.white)
                        case let .done(imageSystemName):
                            Image(systemName: imageSystemName)
                                .foregroundColor(focus ? .white : Color(light: .black, dark: .white))
                        }
                    }
                )
            }
            .buttonStyle(.plain)

            Spacer()
        }
        .focused($isFocused)
        .onReceive(Just(focus)) { focus in
            isFocused = focus
        }
    }
}

extension TipItemType {
    var imageSystemName: String {
        let imageName: String
        switch self {
        case .text:
            imageName = "doc.on.doc"
        case .url:
            imageName = "rectangle.portrait.and.arrow.forward"
        case .execute:
            imageName = "play.circle"
        @unknown default:
            imageName = "play.circle"
        }
        return imageName
    }
}
