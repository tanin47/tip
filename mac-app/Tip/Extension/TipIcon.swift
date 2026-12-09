import SwiftUI

/// An icon by name: an SF Symbol, or `TipIcon.robot`, which SF Symbols doesn't have, from the bundled Font Awesome.
struct TipIcon: View {

    static let robot = "fontawesome.robot"

    let name: String

    var body: some View {
        if name == Self.robot {
            Text("\u{f544}")
                .font(Font(R.font.fontAwesome5FreeSolid(10)))
                // The glyph is a private-use character, which would otherwise be read as part of the row's label.
                .accessibilityHidden(true)
        } else {
            Image(systemName: name)
        }
    }
}
