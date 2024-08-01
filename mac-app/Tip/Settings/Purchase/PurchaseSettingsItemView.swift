import RswiftResources
import Settings
import StoreHelper
import StoreKit
import SwiftUI

let PurchaseSettingsViewController: (StoreHelper) -> SettingsPane = { storeHelper in

    let paneView = AppSettings.Pane(
        identifier: .Purchase,
        title: R.string.localizable.settingsPurchaseHeading(),
        toolbarIcon: NSImage(systemSymbolName: "cart", accessibilityDescription: nil)!
    ) {
        PurchaseSettingsItemView(storeHelper)
    }

    return paneView.asSettingsPane()
}

struct PurchaseSettingsItemView: View {

    @ObservedObject
    private var presenter: PurchaseSettingsItemPresenter

    @State
    private var shouldDiscountSheetPresented: Bool = false

    @State
    private var discountCodeAttempts: Int = 1

    init(_ storeHelper: StoreHelper) {
        self.presenter = PurchaseSettingsItemPresenter(storeHelper: storeHelper)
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

                PurchaseView(
                    purchase: presenter.trial,
                    purchaseSlotBuilder: { purchase in
                        if presenter.professional.purchaseState == .purchased
                            || presenter.personal.purchaseState == .purchased
                        {
                            Text(R.string.localizable.settingsPurchaseTrialPurchased())
                                .foregroundColor(.green)
                        } else {
                            Button(R.string.localizable.settingsPurchaseTrialPurchaseTitle()) {
                                Task {
                                    if Task.isCancelled { return }
                                    await presenter.purchase(purchase.product)
                                }
                            }
                            .modifier(TrialButtonModifier())
                        }
                    },
                    purchasedSuccessSlotBuilder: { transaction in
                        let trialEndDate = StoreHelper.Products.trialEndDate(from: transaction.purchaseDate)
                        let currentDate = Date()
                        if trialEndDate - currentDate > 0 {
                            Text(R.string.localizable.settingsPurchaseTrialValid(trialEndDate.formatted()))
                                .foregroundStyle(.green)
                        } else {
                            Text(R.string.localizable.settingsPurchaseTrialEnded(trialEndDate.formatted()))
                                .foregroundStyle(.red)
                        }
                    },
                    purchasedCannotVerifiedSlotBuilder: { purchase in
                        createPurchasedCannotVerifiedView(
                            with: R.string.localizable.settingsPurchaseErrorCannotVerified()
                        ) {
                            Task {
                                if Task.isCancelled { return }
                                await presenter.loadPurchaseInfo(for: purchase.product?.id)
                            }
                        }
                    },
                    cannotMakePaymentsSlotBuilder: {
                        Text(R.string.localizable.settingsPurchaseTrialErrorCannotPayment())
                            .foregroundStyle(.gray)
                    }
                )
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .border(.gray)

            VStack(alignment: .leading, spacing: 12.0) {
                HStack {
                    if presenter.isPersonalProductEnabled || presenter.personal.purchaseState == .purchased {
                        Text(
                            LocalizedStringKey(
                                R.string.localizable.settingsPurchasePersonalName(
                                    presenter.getDisplayPrice(for: StoreHelper.Products.professional),
                                    presenter.getDisplayPrice(for: StoreHelper.Products.personal)
                                )
                            )
                        )
                        .font(.title2)
                        .bold()
                    } else {
                        Text(
                            R.string.localizable.settingsPurchaseProName(
                                presenter.getDisplayPrice(for: StoreHelper.Products.professional)
                            )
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
                                onDismiss: {

                                }
                            ) {
                                VStack(spacing: 8) {
                                    Text(R.string.localizable.settingsPurchaseDiscountTitle())
                                        .font(.title2)
                                        .bold()

                                    TextField(
                                        "",
                                        text: presenter.emailEditing,
                                        prompt: Text(R.string.localizable.settingsPurchaseDiscountEmail()).font(
                                            .caption
                                        )
                                    )
                                    .border(.gray)

                                    TextField(
                                        "",
                                        text: presenter.discountKeyEditing,
                                        prompt: Text(R.string.localizable.settingsPurchaseDiscountKey()).font(.caption),
                                        axis: .vertical
                                    )
                                    .border(.gray)
                                    .frame(height: 60)
                                    .lineLimit(2...4)

                                    HStack(alignment: .center, spacing: 8) {
                                        Button(R.string.localizable.settingsPurchaseDiscountValidate()) {
                                            if presenter.validate() {
                                                shouldDiscountSheetPresented = false
                                            } else {
                                                withAnimation(.default) {
                                                    discountCodeAttempts += 1
                                                }
                                            }
                                        }
                                        .controlSize(.large)
                                        .buttonStyle(.borderedProminent)
                                        .modifier(Shake(animatableData: CGFloat(discountCodeAttempts)))

                                        Button(R.string.localizable.settingsPurchaseDiscountClose()) {
                                            shouldDiscountSheetPresented = false
                                        }
                                        .controlSize(.large)

                                    }
                                }
                                .padding()
                            }
                        }
                    }
                }

                Text(R.string.localizable.settingsPurchaseProDescription())
                    .lineSpacing(5.0)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)

                PurchaseView(
                    purchase: (presenter.isPersonalProductEnabled || presenter.personal.purchaseState == .purchased)
                        ? presenter.personal : presenter.professional,
                    purchaseSlotBuilder: { purchase in
                        HStack {
                            Button(R.string.localizable.settingsPurchaseProPurchaseTitle()) {
                                Task {
                                    if Task.isCancelled { return }
                                    await presenter.purchase(purchase.product)
                                }
                            }
                            .modifier(ProfessionalButtonModifier())

                            Spacer()

                            RestoreButton()
                        }
                    },
                    purchasedSuccessSlotBuilder: { transaction in
                        Text(R.string.localizable.settingsPurchaseSuccess(transaction.purchaseDate.formatted()))
                            .bold()
                            .foregroundStyle(.green)
                    },
                    purchasedCannotVerifiedSlotBuilder: { purchase in
                        createPurchasedCannotVerifiedView(
                            with: R.string.localizable.settingsPurchaseErrorCannotVerified()
                        ) {
                            Task {
                                if Task.isCancelled { return }
                                await presenter.loadPurchaseInfo(for: purchase.product?.id)
                            }
                        }
                    },
                    cannotMakePaymentsSlotBuilder: {
                        Text(R.string.localizable.settingsPurchaseProErrorCannotPayment())
                            .foregroundStyle(.gray)
                    }
                )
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
            await presenter.setupProduct()
        }
        .onReceive(presenter.$purchasedProducts) { newProducts in
            Task {
                if Task.isCancelled { return }
                for newProduct in newProducts {
                    await self.presenter.loadPurchaseInfo(for: newProduct)
                }
            }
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
