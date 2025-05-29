import RswiftResources
import Settings
import SwiftUI

let PurchaseSettingsViewController: () -> SettingsPane = {

    let paneView = AppSettings.Pane(
        identifier: .Purchase,
        title: R.string.localizable.settingsPurchaseHeading(),
        toolbarIcon: NSImage(systemSymbolName: "cart", accessibilityDescription: nil)!
    ) {
        PurchaseSettingsItemView()
    }

    return paneView.asSettingsPane()
}

struct PurchaseSettingsItemView: View {

    @Environment(\.openURL)
    var openURL

    @ObservedObject
    private var presenter: PurchaseSettingsItemPresenter

    @State
    private var shouldDiscountSheetPresented: Bool = false

    @State
    private var shouldClaimPurchaseSheetPresented: Bool = false

    @State
    private var discountCodeAttempts: Int = 1

    @State
    private var shake: Bool = false

    init() {
        self.presenter = PurchaseSettingsItemPresenter()
    }

    var body: some View {
        VStack(alignment: .leading) {
            HStack(alignment: .firstTextBaseline) {
                Text(R.string.localizable.appName)
                    .font(.title2)
                    .bold()

                if let versionNumber = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String,
                    let versionBuild = Bundle.main.infoDictionary?["CFBundleVersion"]
                {
                    Text("\(versionNumber) (\(versionBuild as? String ?? ""))")
                        .font(.title)
                        .onTapGesture {
                            let pboard = NSPasteboard.general
                            pboard.clearContents()
                            pboard.setString("\(versionNumber) (\(versionBuild))", forType: .string)
                        }
                }

                Link("programmabletooltip.com", destination: URL(string: "https://programmabletooltip.com")!)

                Spacer()
            }

            VStack(alignment: .leading, spacing: 12.0) {
                Text(R.string.localizable.settingsPurchaseFreeName())
                    .font(.title2)
                    .bold()

                Text(R.string.localizable.settingsPurchaseFreeFeature())
                    .lineSpacing(5.0)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .border(.gray)

            VStack(alignment: .leading, spacing: 12.0) {
                Text(R.string.localizable.settingsPurchaseTrialName())
                    .font(.title2)
                    .bold()

                Text(LocalizedStringKey(R.string.localizable.settingsPurchaseTrialDescription()))
                    .lineSpacing(5.0)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)

                if presenter.trial.enabled {
                    PurchaseView(product: presenter.trial) { product in
                        if product.purchased {
                            Text(R.string.localizable.settingsPurchaseTrialPurchased())
                                .foregroundColor(.green)
                        } else {
                            Button(R.string.localizable.settingsPurchaseTrialPurchaseTitle()) {
                                presenter.purchaseTrial()
                            }
                            .modifier(TrialButtonModifier())
                        }
                    } purchasedSuccessSlotBuilder: { product in
                        if let purchasedDate = product.purchasedDate {
                            let trialEndDate = Product.trialEndDate(from: purchasedDate)
                            if Product.isTrialValid(from: purchasedDate) {
                                Text(R.string.localizable.settingsPurchaseTrialValid(trialEndDate.formatted()))
                                    .foregroundStyle(.green)
                            } else {
                                Text(R.string.localizable.settingsPurchaseTrialEnded(trialEndDate.formatted()))
                                    .foregroundStyle(.red)
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .border(.gray)

            VStack(alignment: .leading, spacing: 12.0) {
                HStack {
                    if presenter.isPersonalProductEnabled {
                        Text(
                            LocalizedStringKey(
                                R.string.localizable.settingsPurchasePersonalName("", "")
                            )
                        )
                        .font(.title2)
                        .bold()
                    } else {
                        Text(
                            R.string.localizable.settingsPurchaseProName("")
                        )
                        .font(.title2)
                        .bold()

                        if presenter.shouldShowDicountButton {
                            Button(R.string.localizable.settingsPurchaseDiscount()) {
                                presenter.resetEditing()
                                shouldDiscountSheetPresented = true
                            }
                            .controlSize(.small)
                            .sheet(
                                isPresented: $shouldDiscountSheetPresented,
                                onDismiss: {}
                            ) {
                                DiscountInputSheet(
                                    presenter,
                                    shouldDiscountSheetPresented: $shouldDiscountSheetPresented
                                )
                            }
                        }
                    }
                }

                Text(R.string.localizable.settingsPurchaseProDescription())
                    .lineSpacing(5.0)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)

                PurchaseView(
                    product: (presenter.isPersonalProductEnabled || presenter.personal.purchased)
                        ? presenter.personal : presenter.professional
                ) { product in
                    HStack {
                        Button(R.string.localizable.settingsPurchaseProPurchaseTitle()) {
                            guard let url = product.link else {
                                return
                            }
                            openURL(url)
                        }
                        .modifier(ProfessionalButtonModifier())

                        Spacer()

                        RestoreButton(onClick: {
                            shouldClaimPurchaseSheetPresented = true
                        })
                        .sheet(
                            isPresented: $shouldClaimPurchaseSheetPresented,
                            onDismiss: {}
                        ) {
                            ClaimPurchaseInputSheet(
                                presenter,
                                shouldClaimPurchaseSheetPresented: $shouldClaimPurchaseSheetPresented
                            )
                        }
                    }
                } purchasedSuccessSlotBuilder: { product in
                    if let purchasedDate = product.purchasedDate {
                        Text(R.string.localizable.settingsPurchaseSuccess(purchasedDate.formatted()))
                            .bold()
                            .foregroundStyle(.green)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .border(.gray)

            Spacer()
                .frame(height: 16)

            Text(LocalizedStringKey(R.string.localizable.settingsPurchaseFootnote()))
                .lineSpacing(5.0)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding()
        .task {
            presenter.setupProduct()
        }
        .frame(width: 600)
    }

    @ViewBuilder
    func createPurchasedCannotVerifiedView(with text: String, onRetryButtonClickListener: @escaping () -> Void)
        -> some View
    {
        HStack(spacing: 8) {
            Label(
                title: {
                    Text(LocalizedStringKey(text))
                },
                icon: {
                    Image(systemName: "exclamationmark.circle")
                }
            )
            .foregroundColor(.orange)

            Button(R.string.localizable.commonRetry()) {
                onRetryButtonClickListener()
            }
        }
    }
}

struct TrialButtonModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .controlSize(.large)
    }
}

struct ProfessionalButtonModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
    }
}
