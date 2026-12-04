import Foundation
import OSLog
import SwiftUI

class GeneralSettingsItemPresenter: ObservableObject {

    @Published
    private(set) var hasFirstTipEnabled: Bool = false

    init() {
        hasFirstTipEnabled = false
    }

    func register() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(popoverDidShow),
            name: TipAppDelegate.Constants.popoverDidShowNotification,
            object: nil
        )
    }

    @objc
    func popoverDidShow() {
        hasFirstTipEnabled = true
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}
