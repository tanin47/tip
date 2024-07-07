import Foundation
import OSLog
import SwiftUI

class GeneralSettingsItemPresenter: ObservableObject {

    @Published
    private(set) var hasFirstTipEnabled: Bool = false

    init() {
        hasFirstTipEnabled = UserDefaults.standard.bool(forKey: "hasFirstTipEnabled")
    }

    func register() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(popoverDidShow),
            name: TipAppDelegate.Constants.PopoverDidShowNotification,
            object: nil
        )
    }

    @objc
    func popoverDidShow() {
        UserDefaults.standard.setValue(true, forKey: "hasFirstTipEnabled")
        hasFirstTipEnabled = true
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}
