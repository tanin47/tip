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
    var tips: [TipItem]? = nil {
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
    var sizeThatFits: CGSize = CGSize(width: 200, height: 100)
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
        tips: [TipItem]? = nil,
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
        
        if tips == nil {
            self.isLoading = true
        }
    }
    
    func startLoading() {
        isLoading = true
    }

    func update(with tipItems: [TipItem]) {
        self.isLoading = false
        self.tips = tipItems
    }

    private func updateHandlers() {
        guard let tips else { return }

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
        guard let tips else { return }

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
        guard let tips else { return false }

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
        guard let tips else { return }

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
