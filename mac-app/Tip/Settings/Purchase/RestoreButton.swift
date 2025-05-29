import Foundation
import SwiftUI

struct RestoreButton: View {

    @State
    var loading: Bool = false

    @State
    var done: Bool = false

    var onClick: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 4) {
            if done {
                Image(systemName: "checkmark.circle")
                    .foregroundColor(.green)
                Text(R.string.localizable.settingsPurchaseProRestoreDone())
                    .foregroundStyle(.green)
            } else {
                if loading {
                    ProgressView()
                        .controlSize(.small)
                }

                Button(R.string.localizable.settingsPurchaseProRestoreTitle()) {
                    done = false

                    onClick()
                }
                .controlSize(.large)
                .disabled(loading)
            }
        }
    }
}
