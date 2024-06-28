import Carbon.HIToolbox
import Combine
import Foundation
import OSLog
import SwiftUI

enum ActionState {
    case idle
    case loading
    case done(imageSystemName: String)
}

class TipTableViewPresenter: ObservableObject {

    private enum Constants {
        static let horizontalMarginAroundIcon: CGFloat = 6
        static let iconSize: CGFloat = 16
        static let verticalMarginBetweenRows: CGFloat = 2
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
    @Published
    var selectedIndex = 0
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

    func checkLockState(for idx: Int) -> Bool {
        // hardcoded to always return false
        return false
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

        let font: NSFont = R.font.robotoMonoRegular(14)

        let heightThatFits = tips.reduce(0) { accum, item in
            let textSize = calculateSize(
                for: item.label as NSString,
                font: font
            )
            let height = textSize.height
            return accum + height
        }

        let widthThatFits = tips.reduce(0) { accum, item in
            let width =
                calculateSize(for: item.label as NSString, font: font).width
                + Constants.horizontalMarginAroundIcon
                + Constants.iconSize
            return max(accum, min(width, Constants.maxAllowWidth))
        }

        sizeThatFits = CGSize(width: widthThatFits, height: heightThatFits + 16)  // +16 due to the top and bottom padding.
    }

    private func keyDown(with keyEvent: NSEvent) -> Bool {
        guard let tips else { return false }

        var handled = false
        switch Int(keyEvent.keyCode) {
        case kVK_Return, kVK_ANSI_KeypadEnter:
            committedIndex = selectedIndex
            handled = true
            onDismissListener()
        case kVK_Escape:
            handled = true
            onDismissListener()
        case kVK_UpArrow:
            guard selectedIndex != 0 else {
                selectedIndex = 0
                return false
            }
            selectedIndex -= 1
            handled = true
        case kVK_DownArrow:
            guard selectedIndex != tips.endIndex - 1 else {
                selectedIndex = tips.endIndex - 1
                return false
            }
            selectedIndex += 1
            handled = true
        default:
            handled = false
        }
        return handled
    }

    private func dispatchCommitAction(with index: Int) {
        guard let tips, !checkLockState(for: index) else { return }

        let tip = tips[index]
        guard let handler = handlers[tip] else {
            logger.error("Cannot find handler for this tip: \([tip])")
            return
        }

        actionState = .loading
        let publisher = handler.handle(for: tip)
        publisher.receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { _ in },
                receiveValue: { value in
                    if let icon = value.iconName {
                        self.actionState = .done(imageSystemName: icon)
                    } else {
                        self.actionState = .done(imageSystemName: tip.type.imageSystemName)
                    }

                    if value.handled {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                            self.onDismissListener()
                        }
                    }
                }
            )
            .store(in: &cancellable)

        if ProcessInfo.processInfo.isUITesting {
            dispatchForTest(with: index)
        }
    }

    private func dispatchForTest(with index: Int) {
        guard let tip = tips?[index], tip.type == .specialNotice else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(tip.infoAction.string, forType: .string)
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

extension Tip.InfoAction {
    fileprivate var string: String {
        switch self {
        case .none:
            return "None"
        case .openConsole:
            return "OpenConsole"
        case .openProviderInstruction:
            return "OpenProviderInstruction"
        }
    }
}
