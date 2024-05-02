import Carbon.HIToolbox
import Combine
import Foundation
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
    }

    @Published
    var tips: [TipItem] = [] {
        didSet {
            actionState = .idle
            calculateSizeThatFits()
            updateHandlers()
            selectedIndex = 0
            committedIndex = -1
        }
    }
    @Published
    var selectedIndex = 0
    @Published
    var sizeThatFits: CGSize = .zero
    @Published
    var actionState: ActionState = .idle

    var committedIndex = -1 {
        didSet {
            if committedIndex != -1 {
                dispatchCommitAction(with: committedIndex)
            }
        }
    }
    private var handlers: [TipItem: any TipService] = [:]
    private let services: [any TipService]
    private var onDismissListener: () -> Void
    private var eventMonitoring: Any?
    private var cancellable: Set<AnyCancellable> = []

    init(
        tips: [TipItem] = [],
        services: [TipService],
        onDismissListener: @escaping () -> Void
    ) {
        self.tips = tips
        self.services = services
        self.onDismissListener = onDismissListener
        self.eventMonitoring = NSEvent.addLocalMonitorForEvents(matching: .keyDown) {
            if self.keyDown(with: $0) {
                return nil
            } else {
                return $0
            }
        }
        updateHandlers()
    }

    func update(with tipItems: [TipItem]) {
        tips = tipItems
    }

    private func updateHandlers() {
        handlers = tips.reduce(
            into: [:],
            { partialResult, item in
                partialResult[item] = services.first(where: { service in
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
        let heightThatFits = tips.reduce(0) { accum, item in
            let height =
                (item.label as NSString).size(withAttributes: [.font: NSFont.systemFont(ofSize: 18)]).height
                + Constants.verticalMarginBetweenRows
            return accum + height
        }

        let widthThatFits = tips.reduce(0) { accum, item in
            let width =
                (item.label as NSString).size(withAttributes: [.font: NSFont.systemFont(ofSize: 18)]).width
                + Constants.horizontalMarginAroundIcon
                + Constants.iconSize
            return max(accum, width)
        }

        sizeThatFits = CGSize(width: widthThatFits, height: heightThatFits)
    }

    private func keyDown(with keyEvent: NSEvent) -> Bool {
        var handled = false
        switch Int(keyEvent.keyCode) {
        case kVK_Return, kVK_ANSI_KeypadEnter:
            committedIndex = selectedIndex
            handled = true
        case kVK_Escape:
            onDismissListener()
            handled = true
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
        let tip = tips[index]
        let service = handlers[tip] ?? EmptyTipService()

        actionState = .loading
        let publisher = service.handle(for: tip)
        publisher.receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { completion in },
                receiveValue: { value in
                    if let icon = value.iconName {
                        self.actionState = .done(imageSystemName: icon)
                    }
                    if value.handled {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                            self.onDismissListener()
                        }
                    }
                }
            )
            .store(in: &cancellable)
    }

    deinit {
        if let eventMonitoring {
            NSEvent.removeMonitor(eventMonitoring)
        }
    }
}
