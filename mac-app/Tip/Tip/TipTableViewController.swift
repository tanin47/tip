import AppKit
import SwiftUI

@objc
class TipTableViewController: NSViewController {

    private let presenter: TipTableViewPresenter

    @objc
    init(tipper: Tipper) {
        presenter = TipTableViewPresenter(
            services: [URLTipService(), TextTipService(), ExecuteTipService(tipper: tipper)],
            onDismissListener: {
                NSApp.hide(nil)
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

    @objc
    func update(with tipItems: [TipItem]) {
        presenter.update(with: tipItems)
    }
}
