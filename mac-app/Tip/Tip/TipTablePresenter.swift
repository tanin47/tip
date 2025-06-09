import Aptabase
import Carbon.HIToolbox
import Combine
import Foundation
import OSLog
import Settings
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
        case let .done(imageSystemName: image):
            return image
        default:
            return "info.circle"
        }
    }
}

class TipTableViewPresenter: ObservableObject {

    private enum Constants {
        static let IconSize: CGFloat = 48
        static let MaxAllowWidth: CGFloat = 350

        static let ShowPurchaseReminderDialogDateKey = "__show_purchase_reminder_dialog_date"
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
    var sizeThatFits: CGSize = CGSize(width: Constants.MaxAllowWidth, height: 100)
    @Published
    var actionState: ActionState = .idle

    @Published
    private var _shouldShowPurchaseReminderDialog: Bool = false
    var shouldShowPurchaseReminderDialog: Binding<Bool> {
        Binding(
            get: {
                self._shouldShowPurchaseReminderDialog
            },
            set: { value in
                self._shouldShowPurchaseReminderDialog = value
            }
        )
    }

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

        showPurchaseReminderDialogIfNeeded()
    }

    func checkLockState(for idx: Int) -> Bool {
        return false  // Always unlocked
        //        guard !TipAppDelegate.isPurchased else { return false }
        //        return idx >= 2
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
            sizeThatFits = CGSize(width: Constants.MaxAllowWidth, height: 100)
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
            let width = calculateSize(for: item.label as NSString, font: font).width + Constants.IconSize
            return max(accum, min(width, Constants.MaxAllowWidth))
        }

        sizeThatFits = CGSize(width: widthThatFits, height: heightThatFits + 1)  // + 1 for border
    }

    private func keyDown(with keyEvent: NSEvent) -> Bool {
        if !isShown { return false }
        guard let tips else { return false }

        var handled = false
        switch Int(keyEvent.keyCode) {
        case kVK_Return, kVK_ANSI_KeypadEnter:
            committedIndex = selectedIndex
            handled = true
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
        if checkLockState(for: index) {
            NotificationCenter.default.post(
                name: TipAppDelegate.Constants.OpenSettingsNotification,
                object: nil,
                userInfo: [
                    "tab": AppSettings.PaneIdentifier.Purchase
                ]
            )
            return
        }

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
            with: CGSize(width: Constants.MaxAllowWidth, height: .infinity),
            options: drawingOptions,
            attributes: textAttributes
        ).size
    }

    private func showPurchaseReminderDialogIfNeeded() {
        guard !TipAppDelegate.isPurchased else { return }

        if let showDate = UserDefaults.standard.object(forKey: Constants.ShowPurchaseReminderDialogDateKey) as? Date {
            let todayDate = Date.now
            if todayDate > showDate {
                Aptabase.shared.trackEvent("tip_purchase_reminder_dialog_show")
                _shouldShowPurchaseReminderDialog = true

                let next2WeeksDate = Calendar.current.date(
                    byAdding: .day,
                    value: 14,
                    to: todayDate
                )!
                setPurchaseReminderDialogShowDate(next2WeeksDate)
            }
        } else {
            // First time, show dialog tomorrow
            let tomorrowDate = Calendar.current.date(
                byAdding: .day,
                value: 1,
                to: Date.now
            )!
            setPurchaseReminderDialogShowDate(tomorrowDate)
        }
    }

    private func setPurchaseReminderDialogShowDate(_ date: Date) {
        UserDefaults.standard.set(date, forKey: Constants.ShowPurchaseReminderDialogDateKey)
    }

    deinit {
        if let eventMonitoring {
            NSEvent.removeMonitor(eventMonitoring)
        }
    }
}
