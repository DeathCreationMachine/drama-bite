import SwiftUI

/// Shared navigation state so Discover / My List can open a series in the
/// For You feed at a specific episode.
@MainActor
@Observable
final class AppState {
    var selectedTab = 0
    var feedSeriesID: String?
    var feedEpisodeID: String?

    func openInFeed(series: DramaSeries, episode: Episode? = nil) {
        feedSeriesID = series.id
        feedEpisodeID = episode?.id ?? series.episodes.first?.id
        selectedTab = 0
    }
}

@main
struct DramaBiteApp: App {
    @State private var catalog = CatalogService()
    @State private var library = LibraryStore()
    @State private var store = StoreManager()
    @State private var ads = AdService()
    @State private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(catalog)
                .environment(library)
                .environment(store)
                .environment(ads)
                .environment(appState)
                .preferredColorScheme(.dark)
                .tint(Theme.accent)
                .task { await catalog.load() }
        }
    }
}

struct RootView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        @Bindable var appState = appState
        TabView(selection: $appState.selectedTab) {
            FeedView()
                .tabItem { Label("For You", systemImage: "play.rectangle.fill") }
                .tag(0)
            DiscoverView()
                .tabItem { Label("Discover", systemImage: "magnifyingglass") }
                .tag(1)
            MyListView()
                .tabItem { Label("My List", systemImage: "bookmark.fill") }
                .tag(2)
            ProfileView()
                .tabItem { Label("Profile", systemImage: "person.crop.circle.fill") }
                .tag(3)
        }
    }
}
