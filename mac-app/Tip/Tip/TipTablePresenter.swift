import Carbon.HIToolbox
import Combine
import Foundation
import OSLog
import SwiftUI

enum ActionState {
    case idle
    case loading
    case done(imageSystemName: String)

    var isLoading: Bool {
        switch self {
        case .idle, .done:
            return false
        case .loading:
            return true
        }
    }

    var imageSystemName: String {
        switch self {
        case .done(imageSystemName: let image):
            return image
        default:
            return "info.circle"
        }
    }
}

class TipTableViewPresenter: ObservableObject {

    private enum Constants {
        static let iconSize: CGFloat = 48
        static let maxAllowWidth: CGFloat = 350
    }

    @Published
    var tips: [Tip]? = nil {
        didSet {
            actionState = .idle
            calculateSizeThatFits()
            updateHandlers()
            selectedIndex = 0
            committedIndex = -1
        }
    }
    @Published
    var isLoading: Bool = false

    var isShown: Bool = false

    let selectedIndexDidChanged: CurrentValueSubject<Int, Never> = CurrentValueSubject(0)
    @Published
    var selectedIndex = 0 {
        didSet {
            selectedIndexDidChanged.send(selectedIndex)
        }
    }

    @Published
    var sizeThatFits: CGSize = CGSize(width: Constants.maxAllowWidth, height: 100)
    @Published
    var actionState: ActionState = .idle

    var committedIndex = -1 {
        didSet {
            if committedIndex != -1 {
                dispatchCommitAction(with: committedIndex)
            }
        }
    }
    private var handlers: [Tip: any TipHandler] = [:]
    private let handlerList: [any TipHandler]
    private var onDismissListener: () -> Void
    private var eventMonitoring: Any?
    private var cancellable: Set<AnyCancellable> = []

    private let logger = Logger(subsystem: "tanin.tip", category: "TipTableViewPresenter")

    init(
        tips: [Tip]? = nil,
        handlers: [TipHandler],
        onDismissListener: @escaping () -> Void
    ) {
        self.tips = tips
        self.handlerList = handlers
        self.onDismissListener = onDismissListener
        self.eventMonitoring = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] in
            guard let self else { return $0 }
            if self.keyDown(with: $0) {
                return nil
            } else {
                return $0
            }
        }
        updateHandlers()
    }

    func startLoading() {
        self.isLoading = true
        self.tips = nil
    }

    func update(with tipItems: [Tip]) {
        self.isLoading = false
        self.tips = tipItems
    }

    private func updateHandlers() {
        guard let tips else { return }

        handlers = tips.reduce(
            into: [:],
            { partialResult, item in
                partialResult[item] = handlerList.first(where: { service in
                    service.shouldHandle(item)
                })
            }
        )

        // auto execute if it is command from the data
        if !tips.isEmpty && tips.first?.autoExecuteIfFirst ?? false {
            dispatchCommitAction(with: 0)
        }
    }

    private func calculateSizeThatFits() {
        guard let tips else {
            sizeThatFits = CGSize(width: Constants.maxAllowWidth, height: 100)
            return
        }

        let font: NSFont = R.font.robotoMonoRegular(12)

        var heightThatFits: CGFloat = 0
        let lineLimit: Int = 7

        for (index, tip) in tips.enumerated() {
            if index > lineLimit { break }

            let textSize = calculateSize(
                for: tip.label as NSString,
                font: font
            )
            var height: CGFloat = textSize.height + 8  // + 8 for padding

            if index == lineLimit { height = height / 2 }

            heightThatFits += height
        }

        let widthThatFits = tips.reduce(0) { accum, item in
            let width = calculateSize(for: item.label as NSString, font: font).width + Constants.iconSize
            return max(accum, min(width, Constants.maxAllowWidth))
        }

        sizeThatFits = CGSize(width: widthThatFits, height: heightThatFits + 1)  // + 1 for border
    }

    private enum Movement {
        case up
        case down
    }

    private func keyDown(with keyEvent: NSEvent) -> Bool {
        if !isShown { return false }
        guard let tips else { return false }

        switch Int(keyEvent.keyCode) {
        case kVK_Return, kVK_ANSI_KeypadEnter:
            committedIndex = selectedIndex
            return true
        case kVK_Escape:
            onDismissListener()
            return true
        case kVK_UpArrow:
            return moveSelection(.up, in: tips)
        case kVK_DownArrow:
            return moveSelection(.down, in: tips)
        default:
            break
        }

        guard let movement = movement(for: keyEvent) else { return false }
        return moveSelection(movement, in: tips)
    }

    /// Emacs-style (Ctrl-P / Ctrl-N) and Vim-style (K / J) keys that move the selection.
    private func movement(for keyEvent: NSEvent) -> Movement? {
        let modifiers = keyEvent.modifierFlags
            .intersection(.deviceIndependentFlagsMask)
            .subtracting([.capsLock, .numericPad, .function])
        let key = keyEvent.charactersIgnoringModifiers?.lowercased()

        switch (modifiers, key) {
        case (.control, "p"), ([], "k"):
            return .up
        case (.control, "n"), ([], "j"):
            return .down
        default:
            return nil
        }
    }

    private func moveSelection(_ movement: Movement, in tips: [Tip]) -> Bool {
        switch movement {
        case .up:
            guard selectedIndex > 0 else { return false }
            selectedIndex -= 1
        case .down:
            guard selectedIndex < tips.endIndex - 1 else { return false }
            selectedIndex += 1
        }
        return true
    }

    private func dispatchCommitAction(with index: Int) {
        let tip = tips![index]
        guard let handler = handlers[tip] else {
            logger.error("Cannot find handler for this tip: \([tip])")
            return
        }

        actionState = .loading

        Task {
            if Task.isCancelled { return }
            for await handledResult in handler.handle(for: tip) {

                await MainActor.run {
                    if let icon = handledResult.iconName {
                        // TODO: Using actionState isn't quite correct. It doesn't change the icon of the row. The icon follows the hovered row.
                        // To reproduce, try clicking on a text tip to copy and move mouse to a different row.
                        // The copied icon would follow the mouse cursor to the next row.
                        self.actionState = .done(imageSystemName: icon)
                    } else {
                        self.actionState = .done(imageSystemName: tip.type.imageSystemName)
                    }

                    if handledResult.handled {
                        self.onDismissListener()
                    }
                }
            }
        }
    }

    private func calculateSize(for string: NSString, font: NSFont) -> CGSize {
        let paragraphStyle = NSMutableParagraphStyle()
        let textAttributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .paragraphStyle: paragraphStyle,
        ]
        let drawingOptions: NSString.DrawingOptions = [
            .usesLineFragmentOrigin, .usesFontLeading,
        ]
        paragraphStyle.alignment = .left
        paragraphStyle.lineHeightMultiple = 1.0
        paragraphStyle.lineBreakMode = .byWordWrapping

        return string.boundingRect(
            with: CGSize(width: Constants.maxAllowWidth, height: .infinity),
            options: drawingOptions,
            attributes: textAttributes
        ).size
    }

    deinit {
        if let eventMonitoring {
            NSEvent.removeMonitor(eventMonitoring)
        }
    }
}
