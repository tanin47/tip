import Combine
import SwiftUI

struct TipRow: View {

    @FocusState
    private var isFocused: Bool

    private let focus: Bool
    private let locked: Bool
    private let tip: Tip
    private let actionState: ActionState
    private let onTapListener: () -> Void

    init(
        focus: Bool = false,
        locked: Bool = false,
        actionState: ActionState,
        tip: Tip,
        onTapListener: @escaping () -> Void
    ) {
        self.focus = focus
        self.locked = locked
        self.actionState = actionState
        self.tip = tip
        self.onTapListener = onTapListener
    }

    var body: some View {
        Button(action: {
            onTapListener()
        }) {
            Label(
                title: {
                    Text(tip.label)
                        .tipItemFont()
                        .foregroundColor(focus ? .white : Color(light: .black, dark: .white))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .blur(radius: locked ? 2 : 0)
                },
                icon: {
                    if locked {
                        Image(systemName: "lock")
                            .foregroundColor(focus ? .white : Color(light: .black, dark: .white))
                    } else {
                        switch actionState {
                        case .idle:
                            Image(systemName: tip.type.imageSystemName)
                                .foregroundColor(focus ? .white : Color(light: .black, dark: .white))
                        case .loading:
                            ProgressView()
                                .scaleEffect(0.4)
                                .tint(.white)
                        case let .done(imageSystemName):
                            Image(systemName: imageSystemName)
                                .foregroundColor(focus ? .white : Color(light: .black, dark: .white))
                        }
                    }
                }
            )
        }
        .buttonStyle(.plain)
        .focused($isFocused)
        .onReceive(Just(focus)) { focus in
            isFocused = focus
        }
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
