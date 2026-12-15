import StoreKit
import SwiftUI

/// Profile & settings: VIP status, one-tap manage/cancel via the native
/// StoreKit sheet, restore, playback preferences, legal links.
struct ProfileView: View {
    @Environment(StoreManager.self) private var store
    @Environment(LibraryStore.self) private var library

    @State private var showManageSubscriptions = false
    @State private var showPaywall = false
    @State private var showClearHistoryConfirm = false
    @State private var showError = false

    @AppStorage("dramabite.autoplayNext") private var autoplayNext = true
    @AppStorage("dramabite.hapticsEnabled") private var hapticsEnabled = true

    // TODO(launch): replace with the real hosted URLs (see PUBLISHING.md).
    private let termsURL = URL(string: "https://example.com/dramabite/terms")!
    private let privacyURL = URL(string: "https://example.com/dramabite/privacy")!

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Membership") {
                    HStack {
                        Label(store.isVIP ? "VIP Active" : "Free Tier",
                              systemImage: store.isVIP ? "crown.fill" : "person.fill")
                            .foregroundStyle(store.isVIP ? Theme.gold : .primary)
                        Spacer()
                        Text(store.isVIP ? "All episodes unlocked" : "Ads unlock episodes")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    if !store.isVIP {
                        Button {
                            showPaywall = true
                        } label: {
                            Label("Get VIP — $4.99/mo or $39.99/yr", systemImage: "crown.fill")
                        }
                    }

                    // One-tap cancellation, no hunting through iOS Settings.
                    Button {
                        showManageSubscriptions = true
                    } label: {
                        Label("Manage or Cancel Subscription", systemImage: "creditcard.fill")
                    }

                    Button {
                        Task {
                            await store.restorePurchases()
                            if !store.isVIP { showError = store.errorMessage != nil }
                        }
                    } label: {
                        Label("Restore Purchases", systemImage: "arrow.clockwise")
                    }
                }

                Section("Playback") {
                    Toggle("Autoplay next episode", isOn: $autoplayNext)
                    Toggle("Haptics", isOn: $hapticsEnabled)
                }

                Section("Your Library") {
                    HStack {
                        Text("Episodes unlocked with ads")
                        Spacer()
                        Text("\(library.unlockedEpisodeIDs.count)")
                            .foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("Series in My List")
                        Spacer()
                        Text("\(library.favoriteSeriesIDs.count)")
                            .foregroundStyle(.secondary)
                    }
                    Button(role: .destructive) {
                        showClearHistoryConfirm = true
                    } label: {
                        Label("Clear Watch History", systemImage: "trash")
                    }
                }

                Section("About") {
                    Link(destination: termsURL) {
                        Label("Terms of Use", systemImage: "doc.text")
                    }
                    Link(destination: privacyURL) {
                        Label("Privacy Policy", systemImage: "hand.raised.fill")
                    }
                    HStack {
                        Text("Version")
                        Spacer()
                        Text(appVersion).foregroundStyle(.secondary)
                    }
                    Text("Preview build: series shown are placeholder sample content while the launch catalog is produced.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Profile")
            .manageSubscriptionsSheet(isPresented: $showManageSubscriptions)
            .sheet(isPresented: $showPaywall) {
                PaywallView()
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
            }
            .confirmationDialog("Clear watch history?",
                                isPresented: $showClearHistoryConfirm,
                                titleVisibility: .visible) {
                Button("Clear History", role: .destructive) {
                    library.clearWatchHistory()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Continue Watching and resume points will be removed. Unlocked episodes and My List stay.")
            }
            .alert("Something went wrong", isPresented: $showError) {
                Button("OK", role: .cancel) { store.errorMessage = nil }
            } message: {
                Text(store.errorMessage ?? "Please try again.")
            }
        }
    }
}
