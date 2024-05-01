import AppKit
import SwiftUI

@objc
class TipTableViewController: NSViewController {

    private let presenter: TipTableViewPresenter

    @objc
    init(tipper: Tipper) {
        presenter = TipTableViewPresenter(
            onCommittedListener: { idx, tipItem in
                switch tipItem.type {
                case .url:
                    guard let url = URL(string: tipItem.value) else { return false }
                    NSWorkspace.shared.open(url)
                    return true
                case .text:
                    let pb = NSPasteboard.general
                    pb.clearContents()
                    pb.setString(tipItem.value, forType: .string)
                    return true
                case .execute:
                    DispatchQueue.global().async {
                        tipper.activateTip(tipItem.args)
                    }
                    return true
                @unknown default:
                    fatalError("Item Type \(tipItem.type) is not supported")
                }
                return false
            },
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
