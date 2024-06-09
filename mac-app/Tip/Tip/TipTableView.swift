import Combine
import SwiftUI

struct TipTableView: View {
    @ObservedObject
    var presenter: TipTableViewPresenter

    init(presenter: TipTableViewPresenter) {
        self.presenter = presenter
    }

    var body: some View {
        ZStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 4) {
                    if let tips = presenter.tips {
                        ForEach(Array(tips.enumerated()), id: \.element.label) { idx, tip in
                            TipRow(
                                focus: idx == presenter.selectedIndex,
                                locked: presenter.checkLockState(for: idx),
                                actionState: (idx == presenter.selectedIndex) ? presenter.actionState : .idle,
                                tip: tip,
                                onTapListener: {
                                    presenter.selectedIndex = idx
                                    presenter.committedIndex = idx
                                }
                            )
                            .padding([.horizontal], 4)
                            .background(presenter.selectedIndex == idx ? Color.blue : Color.clear)
                        }
                    }
                }
                .padding([.top], 8)
            }

            TipTableProgressIndicator(isShown: presenter.isLoading)
                .padding([.all], 8)
        }
        .frame(width: presenter.sizeThatFits.width, height: presenter.sizeThatFits.height, alignment: .topLeading)
    }
}

struct TipTableProgressIndicator: View {
    let isShown: Bool

    var body: some View {
        if isShown {
            HStack {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: Color.gray))
                    .controlSize(.large)
                    .frame(width: 48, height: 48)

                Text(R.string.localizable.commonLoading())
                    .font(.title3)
            }
        }
    }
}
