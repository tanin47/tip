import AppKit
import Foundation
import SwiftUI

class TipTableViewController: NSViewController {

    private let presenter: TipTableViewPresenter

    init(receiver: TipReceiver) {
        presenter = TipTableViewPresenter(
            handlers: [URLTipHandler(), TextTipHandler(), ExecuteTipHandler(tipReceiver: receiver)],
            onDismissListener: {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                    NotificationCenter.default.post(
                        name: TipAppDelegate.Constants.PopoverShouldCloseNotification,
                        object: nil
                    )
                }
            }
        )
        super.init(nibName: nil, bundle: nil)
    }

    override func loadView() {
        view = NSHostingView(rootView: TipTableView(presenter: presenter))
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
}
