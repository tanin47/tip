import Combine
import SwiftUI

struct TipTableView: View {
    @ObservedObject
    var presenter: TipTableViewPresenter

    init(presenter: TipTableViewPresenter) {
        self.presenter = presenter
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(Array(presenter.tips.enumerated()), id: \.element.label) { idx, tip in
                    TipRow(
                        focus: idx == presenter.selectedIndex,
                        actionState: (idx == presenter.selectedIndex) ? presenter.actionState : .idle,
                        tip: tip
                    )
                    .padding([.horizontal], 4)
                    .background(presenter.selectedIndex == idx ? Color.blue : Color.clear)
                    .onTapGesture(count: 2) {
                        presenter.committedIndex = idx
                    }
                    .onTapGesture {
                        presenter.selectedIndex = idx
                    }
                }
            }
        }
        .frame(width: presenter.sizeThatFits.width, height: presenter.sizeThatFits.height, alignment: .topLeading)
    }
}
