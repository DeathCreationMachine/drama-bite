import StoreKit
import SwiftUI

/// Transparent VIP paywall: real prices up front, plain-English renewal
/// terms, restore + one-tap cancellation, Terms/Privacy links
/// (App Store Guideline 3.1.2). No weekly traps, no coin packs.
struct PaywallView: View {
    @Environment(StoreManager.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var selectedProductID = StoreManager.yearlyProductID
    @State private var showError = false

    // TODO(launch): replace with the real hosted URLs (see PUBLISHING.md).
    private let termsURL = URL(string: "https://example.com/dramabite/terms")!
    private let privacyURL = URL(string: "https://example.com/dramabite/privacy")!

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                VStack(spacing: 10) {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 44))
                        .foregroundStyle(Theme.gold)
                        .accessibilityHidden(true)
                    Text("DramaBite VIP")
                        .font(.largeTitle.bold())
                    Text("Every episode of every series. No ads, no waiting, no coin packs.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 28)

                VStack(alignment: .leading, spacing: 10) {
                    benefit("Unlimited ad-free access to all series")
                    benefit("New episodes the moment they drop")
                    benefit("Fair monthly or yearly pricing — never weekly")
                    benefit("Cancel in one tap, right inside the app")
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                if store.isVIP {
                    Label("VIP is active on this Apple ID", systemImage: "checkmark.seal.fill")
                        .font(.headline)
                        .foregroundStyle(.green)
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color.green.opacity(0.15), in: RoundedRectangle(cornerRadius: 14))
                } else if store.isLoadingProducts {
                    ProgressView("Loading plans…").padding(.vertical, 24)
                } else if store.products.isEmpty {
                    // Products not configured yet (pre-launch / StoreKit
                    // config not selected). Show honest fallback pricing,
                    // disabled, instead of a broken purchase button.
                    planCard(title: "VIP Monthly", price: "$4.99", period: "per month",
                             badge: nil, selected: false, enabled: false) {}
                    planCard(title: "VIP Yearly", price: "$39.99", period: "per year · $3.33/mo",
                             badge: "SAVE 33%", selected: true, enabled: false) {}
                    Text("Plans aren't available yet. If you're testing, select DramaBite.storekit in the Xcode scheme (Run → Options → StoreKit Configuration).")
                        .font(.caption)
                        .foregroundStyle(.orange)
                        .multilineTextAlignment(.center)
                    Button("Retry loading plans") {
                        Task { await store.loadProducts() }
                    }
                    .font(.subheadline.bold())
                } else {
                    ForEach(store.products) { product in
                        planCard(
                            title: product.displayName,
                            price: product.displayPrice,
                            period: periodLabel(for: product),
                            badge: product.id == StoreManager.yearlyProductID ? "SAVE 33%" : nil,
                            selected: selectedProductID == product.id,
                            enabled: true
                        ) {
                            selectedProductID = product.id
                            Haptics.tap()
                        }
                    }

                    Button {
                        guard let product = store.products.first(where: { $0.id == selectedProductID })
                        else { return }
                        Task {
                            if await store.purchase(product) {
                                dismiss()
                            } else if store.errorMessage != nil {
                                showError = true
                            }
                        }
                    } label: {
                        HStack {
                            if store.purchasingProductID != nil {
                                ProgressView().tint(.white)
                            }
                            Text(store.purchasingProductID != nil ? "Processing…" : "Start VIP")
                                .bold()
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Theme.brandGradient, in: RoundedRectangle(cornerRadius: 16))
                        .foregroundStyle(.white)
                    }
                    .disabled(store.purchasingProductID != nil)
                    .accessibilityLabel("Start VIP subscription")
                }

                Button("Restore Purchases") {
                    Task {
                        await store.restorePurchases()
                        if store.isVIP { dismiss() } else { showError = store.errorMessage != nil }
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)

                Text("Payment is charged to your Apple ID at confirmation. Subscriptions renew automatically at the same price unless cancelled at least 24 hours before the end of the current period. Manage or cancel anytime in Profile → Manage or Cancel Subscription, or in your Apple ID settings. The free ad-unlock option always remains available — VIP is optional.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                HStack(spacing: 24) {
                    Link("Terms of Use", destination: termsURL)
                    Link("Privacy Policy", destination: privacyURL)
                }
                .font(.caption.bold())
                .padding(.bottom, 24)
            }
            .padding(.horizontal, 24)
        }
        .background(Color.black)
        .alert("Something went wrong", isPresented: $showError) {
            Button("OK", role: .cancel) { store.errorMessage = nil }
        } message: {
            Text(store.errorMessage ?? "Please try again.")
        }
    }

    private func benefit(_ text: String) -> some View {
        Label(text, systemImage: "checkmark.circle.fill")
            .font(.subheadline)
            .foregroundStyle(.primary)
            .symbolRenderingMode(.hierarchical)
    }

    private func periodLabel(for product: Product) -> String {
        guard let period = product.subscription?.subscriptionPeriod else { return "" }
        switch period.unit {
        case .month: return period.value == 1 ? "per month" : "every \(period.value) months"
        case .year: return period.value == 1 ? "per year · best value" : "every \(period.value) years"
        case .week: return "per week"
        case .day: return "per day"
        @unknown default: return ""
        }
    }

    private func planCard(title: String, price: String, period: String, badge: String?,
                          selected: Bool, enabled: Bool,
                          action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(selected ? Theme.accent : .secondary)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text(title).font(.headline)
                        if let badge {
                            Text(badge)
                                .font(.caption2.bold())
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(Theme.gold, in: Capsule())
                                .foregroundStyle(.black)
                        }
                    }
                    Text(period).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Text(price).font(.title3.bold())
            }
            .padding(16)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(selected ? Theme.accent : Color.clear, lineWidth: 2)
            )
            .opacity(enabled ? 1 : 0.55)
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel("\(title), \(price) \(period)\(selected ? ", selected" : "")")
    }
}
