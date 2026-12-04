import AppKit
import Foundation
import SwiftUI

class TipTableViewController: NSViewController, NSPopoverDelegate {

    private let presenter: TipTableViewPresenter

    var isShown: Bool {
        set {
            presenter.isShown = newValue
        }
        get {
            return presenter.isShown
        }
    }

    init(receiver: TipReceiver) {
        presenter = TipTableViewPresenter(
            handlers: [URLTipHandler(), TextTipHandler(), ExecuteTipHandler(tipReceiver: receiver)],
            onDismissListener: {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                    NotificationCenter.default.post(
                        name: TipAppDelegate.Constants.popoverShouldCloseNotification,
                        object: nil
                    )
                }
            }
        )
        super.init(nibName: nil, bundle: nil)
    }

    override func loadView() {
        view = NSHostingView(rootView: TipTableView(presenter: presenter))
        view.identifier = TooltipPopoverCornerRadius.contentIdentifier
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func setLoading() {
        presenter.startLoading()
    }

    func update(with tipItems: [Tip]) {
        presenter.update(with: tipItems)
    }

    func popoverWillShow(_ notification: Notification) {
        presenter.isShown = true
    }

    func popoverDidShow(_ notification: Notification) {
        NotificationCenter.default.post(Notification(name: TipAppDelegate.Constants.popoverDidShowNotification))
    }

    func popoverWillClose(_ notification: Notification) {
        presenter.isShown = false
    }
}
