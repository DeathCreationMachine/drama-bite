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
                    NavigationLink {
                        CreditsView()
                    } label: {
                        Label("Credits & Licenses", systemImage: "text.book.closed.fill")
                    }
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
                    Text("Starter catalog: openly licensed and public-domain classics, re-edited into vertical episodes. See Credits & Licenses.")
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

/// Attribution for every series in the starter catalog. CC BY titles are
/// credited with license links and a note of the changes made (vertical
/// crop, episode splitting, transcode); public-domain titles credit the
/// studio, year and source archive. No endorsement is implied.
struct CreditsView: View {
    private struct Credit: Identifiable {
        let id = UUID()
        let title: String
        let credit: String
        let license: String
        let licenseURL: URL?
        let sourceURL: URL?
    }

    private let credits: [Credit] = [
        Credit(
            title: "Sintel (2010)",
            credit: "© Blender Foundation | durian.blender.org. Directed by Colin Levy. Full credits scroll retained in the final episode. Changes: cropped to vertical, split into episodes, transcoded.",
            license: "Creative Commons Attribution 3.0 (CC BY 3.0)",
            licenseURL: URL(string: "https://creativecommons.org/licenses/by/3.0/"),
            sourceURL: URL(string: "https://commons.wikimedia.org/wiki/File:Sintel_movie_4K.webm")
        ),
        Credit(
            title: "Tears of Steel (2012)",
            credit: "(CC) Blender Foundation | mango.blender.org. Directed by Ian Hubert. Changes: cropped to vertical, split into episodes, transcoded.",
            license: "Creative Commons Attribution 3.0 (CC BY 3.0)",
            licenseURL: URL(string: "https://creativecommons.org/licenses/by/3.0/"),
            sourceURL: URL(string: "https://commons.wikimedia.org/wiki/File:Tears_of_Steel_1080p.webm")
        ),
        Credit(
            title: "Big Buck Bunny (2008)",
            credit: "(c) Blender Foundation | www.bigbuckbunny.org. Full credits scroll retained in the final episode. Changes: cropped to vertical, split into episodes, transcoded.",
            license: "Creative Commons Attribution 3.0 (CC BY 3.0)",
            licenseURL: URL(string: "https://creativecommons.org/licenses/by/3.0/"),
            sourceURL: URL(string: "https://commons.wikimedia.org/wiki/File:Big_Buck_Bunny_4K.webm")
        ),
        Credit(
            title: "Spring (2019)",
            credit: "© Blender Foundation | cloud.blender.org/spring. Directed by Andy Goralczyk. Changes: cropped to vertical, split into episodes, transcoded.",
            license: "Creative Commons Attribution 4.0 (CC BY 4.0)",
            licenseURL: URL(string: "https://creativecommons.org/licenses/by/4.0/"),
            sourceURL: URL(string: "https://commons.wikimedia.org/wiki/File:Spring_-_Blender_Open_Movie.webm")
        ),
        Credit(
            title: "The Phantom Empire (1935)",
            credit: "Mascot Pictures, 1935. Public domain in the United States (copyright not renewed). Source print via Internet Archive. Changes: cropped to vertical, split into episodes, transcoded.",
            license: "Public domain (United States)",
            licenseURL: nil,
            sourceURL: URL(string: "https://archive.org/details/10PhantomEmpireChap10GeneAutry")
        ),
        Credit(
            title: "The Mad Scientist / The Mechanical Monsters (1941)",
            credit: "Fleischer Studios for Paramount Pictures, 1941. Public domain in the United States (copyrights not renewed). Source prints via Internet Archive. Changes: cropped to vertical, split into episodes, transcoded. Character trademarks belong to their respective owners; no endorsement is implied.",
            license: "Public domain (United States)",
            licenseURL: nil,
            sourceURL: URL(string: "https://archive.org/details/superman-fleischer-brothers-animated-series-1941-1943")
        ),
    ]

    var body: some View {
        List {
            Section {
                Text("Every series in this catalog is openly licensed or public domain in the United States. Episodes were cropped to vertical, split into short episodes and transcoded for streaming. Credits below satisfy the attribution terms of each license.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            ForEach(credits) { credit in
                Section(credit.title) {
                    Text(credit.credit)
                        .font(.footnote)
                    if let licenseURL = credit.licenseURL {
                        Link(credit.license, destination: licenseURL)
                            .font(.footnote)
                    } else {
                        Text(credit.license)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    if let sourceURL = credit.sourceURL {
                        Link("Source", destination: sourceURL)
                            .font(.footnote)
                    }
                }
            }
        }
        .navigationTitle("Credits & Licenses")
        .navigationBarTitleDisplayMode(.inline)
    }
}
