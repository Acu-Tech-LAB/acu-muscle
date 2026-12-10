import StoreKit
import SwiftUI

struct PremiumOfferView: View {
    @Environment(PurchaseManager.self) private var purchases
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List {
            Section {
                Label("Liteは無料です。上腕の5筋3Dモデルと上肢の起始・停止クイズを利用できます。有料教材は4,980円の買い切りで解放され、定期課金はありません。", systemImage: "sparkles")
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if purchases.hasAccess {
                Section {
                    Label("すべての機能を利用できます", systemImage: "checkmark.seal.fill")
                        .foregroundStyle(.green)
                }
            } else {
                Section("買い切り") {
                    offer(id: PurchaseManager.lifetimeProductID,
                          title: "買い切り", detail: "一度の購入でAcu-Muscleの有料教材を解放")
                }
            }

            Section {
                Button("購入を復元") { Task { await purchases.restorePurchases() } }
                    .disabled(purchases.isLoading)
                Link("利用規約（Apple標準EULA）", destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
            }

            if let message = purchases.message {
                Section { Text(message).font(.footnote).foregroundStyle(.secondary) }
            }

        }
        .navigationTitle("買い切り")
        .navigationBarTitleDisplayMode(.inline)
        .task { await purchases.loadProducts() }
        .onChange(of: purchases.hasAccess) { _, hasAccess in
            if hasAccess { dismiss() }
        }
    }

    @ViewBuilder
    private func offer(id: String, title: String, detail: String) -> some View {
        if let product = purchases.product(for: id) {
            Button { Task { await purchases.purchase(product) } } label: {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(title).font(.headline)
                        Text(detail).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 8)
                    Text(product.displayPrice).font(.headline).foregroundStyle(.tint)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(purchases.isLoading)
        } else {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.headline)
                    Text(detail).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if purchases.isLoading { ProgressView() }
                else { Text("読み込み中").font(.caption).foregroundStyle(.secondary) }
            }
        }
    }
}

struct PremiumLockedView: View {
    let feature: String

    var body: some View {
        NavigationStack {
            ContentUnavailableView {
                Label("購入後に利用できます", systemImage: "lock.fill")
            } description: {
                Text("\(feature)を含むすべての機能は、買い切り購入後に利用できます。")
            } actions: {
                NavigationLink("買い切りを見る") { PremiumOfferView() }
                    .buttonStyle(.borderedProminent)
            }
        }
        .environment(PurchaseManager.shared)
    }
}

/// Keeps the destination screen visible to free users while blocking its controls.
/// The preview communicates what the purchase unlocks without replacing the tab.
struct PremiumLockOverlay: View {
    let feature: String
    let onOpenPlans: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Label("購入後に利用できます", systemImage: "lock.fill")
                .font(.headline.weight(.semibold))
            Text(feature)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button("買い切りを見る", action: onOpenPlans)
                .buttonStyle(.borderedProminent)
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.ultraThinMaterial)
        .accessibilityElement(children: .contain)
    }
}
