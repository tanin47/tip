import Carbon.HIToolbox
import Foundation
import SwiftUI

enum ActionState {
    case idle
    case loading
    case done(imageSystemName: String)
}

class TipTableViewPresenter: ObservableObject {

    private enum Constants {
        static let horizontalMarginAroundIcon: CGFloat = 4
        static let iconSize: CGFloat = 16
        static let verticalMarginBetweenRows: CGFloat = 1
    }

    @Published
    var tips: [TipItem] = [] {
        didSet {
            actionState = .idle
            calculateSizeThatFits()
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

    private var onCommittedListener: (Int, TipItem) -> Bool
    private var onDismissListener: () -> Void
    private var eventMonitoring: Any?

    init(
        tips: [TipItem] = [],
        onCommittedListener: @escaping ((Int, TipItem) -> Bool),
        onDismissListener: @escaping () -> Void
    ) {
        self.tips = tips
        self.onCommittedListener = onCommittedListener
        self.onDismissListener = onDismissListener
        self.eventMonitoring = NSEvent.addLocalMonitorForEvents(matching: .keyDown) {
            if self.keyDown(with: $0) {
                return nil
            } else {
                return $0
            }
        }
    }

    func update(with tipItems: [TipItem]) {
        tips = tipItems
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

        switch tip.type {
        case .url:
            onDismissListener()
            _ = onCommittedListener(index, tip)
        case .text:
            actionState = .loading
            let handled = onCommittedListener(index, tip)
            if handled {
                self.actionState = .done(imageSystemName: "checkmark.rectangle.portrait")
            }
            // Dismissed after handled
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                self.onDismissListener()
            }
        case .execute:
            actionState = .loading
            _ = onCommittedListener(index, tip)
            actionState = .done(imageSystemName: "checkmark.circle.fill")
        @unknown default:
            fatalError("Cannot handle this tip type : \(tip.type)")
        }
    }

    deinit {
        if let eventMonitoring {
            NSEvent.removeMonitor(eventMonitoring)
        }
    }
}
