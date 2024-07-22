import Settings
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
            ScrollViewReader { reader in
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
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
                                    },
                                    onHoverListener: { isHovering in
                                        if isHovering {
                                            presenter.selectedIndex = idx
                                        }
                                    }
                                )
                                .id(idx)
                                .background(presenter.selectedIndex == idx ? Color.blue : Color.clear)
                                .simultaneousGesture(
                                    DragGesture(minimumDistance: 0)
                                        .onChanged { _ in
                                            presenter.selectedIndex = idx
                                        }
                                )
                            }
                        }
                    }
                }
                .frame(
                    width: presenter.sizeThatFits.width,
                    height: presenter.sizeThatFits.height,
                    alignment: .topLeading
                )
                .onReceive(storeHelper.$purchasedProducts) { purchasedProductIds in
                    Task {
                        if Task.isCancelled { return }
                        await presenter.updatePurchaseState(with: storeHelper)
                    }
                }
                .onReceive(presenter.selectedIndexDidChanged) { newSelectedIndex in
                    reader.scrollTo(newSelectedIndex)
                }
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
                .padding([.trailing], 2)

            Text(R.string.localizable.commonLoading())
                .padding([.trailing], 4)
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
        let labelSize = CGSize(width: textSize.width + TipRow.IconWidth, height: textSize.height)

        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Image(systemName: "exclamationmark.triangle")
                    .font(R.font.robotoMonoRegular(11))
                    .frame(width: TipRow.IconWidth, height: TipRow.IconHeight)

                Text(text)
                    .tipItemFont()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .lineLimit(nil)
            }
            .frame(width: labelSize.width, height: labelSize.height)

            switch cta {
            case .none:
                EmptyView()
            case .openSettings:
                Button(action: {
                    NotificationCenter.default.post(
                        name: TipAppDelegate.Constants.OpenSettingsNotification,
                        object: nil,
                        userInfo: [
                            "tab": AppSettings.PaneIdentifier.Configuration
                        ]
                    )
                }) {
                    Spacer()
                    Text(R.string.localizable.commonOpenSettings())
                    Spacer()
                }
            case .openLog:
                Button(action: {
                    NotificationCenter.default.post(
                        name: TipAppDelegate.Constants.OpenLogNotification,
                        object: nil
                    )
                }) {
                    Spacer()
                    Text(R.string.localizable.commonShowLog())
                    Spacer()
                }
            }
        }
        .padding([.all], 8)
    }
}
