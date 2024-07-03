import Combine
import StoreHelper
import SwiftUI

struct TipTableView: View {

    @Environment(\.storeHelper)
    private var storeHelper: StoreHelper

    @ObservedObject
    var presenter: TipTableViewPresenter

    init(presenter: TipTableViewPresenter) {
        self.presenter = presenter
    }

    var body: some View {
        if presenter.isLoading {
            TipProgressView()
        } else if presenter.tips?.count == 1 && presenter.tips![0].type == .specialNotice {
            TipSpecialNoticeView(
                text: presenter.tips![0].label,
                cta: presenter.tips![0].specialNoticeCta
            )
        } else {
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
                .padding([.vertical], 8)
            }
            .frame(width: presenter.sizeThatFits.width, height: presenter.sizeThatFits.height, alignment: .topLeading)
            .onReceive(storeHelper.$purchasedProducts) { purchasedProductIds in
                presenter.updatePurchaseState(productIds: purchasedProductIds)
            }
        }
    }
}

struct TipProgressView: View {
    var body: some View {
        HStack {
            ProgressView()
                .progressViewStyle(CircularProgressViewStyle(tint: Color.gray))
                .controlSize(.small)
                .padding([.trailing], 1)

            Text(R.string.localizable.commonLoading())
        }
        .padding([.all], 8)
    }
}

struct TipSpecialNoticeView: View {
    let text: String
    let cta: Tip.SpecialNoticeCta

    private func getTextSize() -> CGSize {
        let font: NSFont = R.font.robotoMonoRegular(14)

        return calculateSize(
            for: text as NSString,
            font: font,
            maxAllowWidth: 350
        )
    }

    // TODO: Make it a static func that shares with the presenter class.
    private func calculateSize(for string: NSString, font: NSFont, maxAllowWidth: Double) -> CGSize {
        let paragraphStyle = NSMutableParagraphStyle()
        let textAttributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .paragraphStyle: paragraphStyle,
        ]
        let drawingOptions: NSString.DrawingOptions = [
            .usesLineFragmentOrigin, .usesFontLeading,
        ]
        paragraphStyle.alignment = .left
        paragraphStyle.lineHeightMultiple = 1.0
        paragraphStyle.lineBreakMode = .byWordWrapping

        return string.boundingRect(
            with: CGSize(width: maxAllowWidth, height: .infinity),
            options: drawingOptions,
            attributes: textAttributes
        ).size
    }

    var body: some View {
        let textSize = getTextSize()
        let labelSize = CGSize(width: textSize.width + 4, height: textSize.height)

        VStack(alignment: .leading, spacing: 16) {
            Label(
                title: {
                    Text(text)
                        .tipItemFont()
                },
                icon: {
                    Image(systemName: "exclamationmark.triangle")
                }
            )
            .frame(width: labelSize.width, height: labelSize.height)

            if cta == .openSettings {
                Button(action: {
                    NotificationCenter.default.post(
                        name: TipAppDelegate.Constants.OpenSettingsNotification,
                        object: nil
                    )
                }) {
                    Spacer()
                    Text("Open Settings")
                    Spacer()
                }
            }
        }
        .frame(width: labelSize.width, height: labelSize.height + 16 + 24)
        .padding([.all], 8)
    }
}
