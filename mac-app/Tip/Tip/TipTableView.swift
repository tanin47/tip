import Combine
import SwiftUI

struct TipTableView: View {
    @ObservedObject
    var presenter: TipTableViewPresenter

    init(presenter: TipTableViewPresenter) {
        self.presenter = presenter
    }

    var body: some View {
        ZStack(alignment: .center) {
            ScrollView {
                VStack(alignment: .leading, spacing: 4) {
                    if let tips = presenter.tips {
                        ForEach(Array(tips.enumerated()), id: \.element.label) { idx, tip in
                            TipRow(
                                focus: idx == presenter.selectedIndex,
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

            if presenter.isLoading {
                ProgressView()
                    .controlSize(.regular)
            }
        }
        .frame(width: presenter.sizeThatFits.width, height: presenter.sizeThatFits.height, alignment: .topLeading)
    }
}
