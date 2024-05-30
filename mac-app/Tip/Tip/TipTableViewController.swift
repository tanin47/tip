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
    func setLoading() {
        presenter.startLoading()
    }

    @objc
    func update(with tipItems: [TipItem]) {
        if tipItems.isEmpty {
            let noticeTip = TipItem()
            noticeTip.type = .info
            noticeTip.label = "No tips. You can add tips through your provider script. Click to see the instruction."
            noticeTip.infoAction = .openProviderInstruction
            presenter.update(with: [noticeTip])
        } else {
            presenter.update(with: tipItems)
        }
    }

    @objc
    func updateError(_ error: NSError) {
        let noticeTip = TipItem()
        noticeTip.type = .info
        let userInfo = error.userInfo[NSDebugDescriptionErrorKey] as! [String: Any]
        if error.domain == "MalformedJsonException" {
            noticeTip.label =
                "Malformed JSON returned from provider. Click to see logs in Console. You'll need to set the filter Process=Tip."
            noticeTip.infoAction = .openConsole
        } else if error.domain == "ProviderNotExistException" {
            let message =
                "\(userInfo["provider"]!) doesn't exist. Please make a provider script. Click to see instruction."
            noticeTip.label = message
            noticeTip.infoAction = .openProviderInstruction
        } else if error.domain == "ProviderNotExecutableException" {
            let message =
                "\(userInfo["provider"]!) isn't executable. Please chmod 755."
            noticeTip.label = message
            noticeTip.infoAction = .none
        } else {
            let message = "Error occurred. Click to see logs in Console. You'll need to set the filter Process=Tip."
            noticeTip.label = message
            noticeTip.infoAction = .openConsole
        }
        presenter.update(with: [noticeTip])
    }
}
