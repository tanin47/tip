import RswiftResources
import SwiftUI

extension Text {
    func tipItemFont() -> Text {
        font(R.font.robotoMonoRegular(14))
    }
}

extension FontResource {

    func callAsFunction(_ size: CGFloat) -> NSFont {
        return NSFont(name: name, size: size)!
    }

    func callAsFunction(_ size: CGFloat) -> Font {
        return .custom(self, size: size)
    }
}
