import SwiftUI

extension NSColor {
    convenience init(light: NSColor, dark: NSColor) {
        self.init(name: nil) { appearance in
            let currentApperance = appearance.bestMatch(from: [.aqua, .darkAqua])
            if currentApperance == .darkAqua {
                return dark
            } else if currentApperance == .aqua {
                return light
            } else {
                return light
            }
        }
    }
}

extension Color {
    init(light: Color, dark: Color) {
        self.init(NSColor(light: NSColor(light), dark: NSColor(dark)))
    }
}
