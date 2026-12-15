import SwiftUI

/// Continue Watching (with progress) + favorited series.
struct MyListView: View {
    @Environment(CatalogService.self) private var catalog
    @Environment(LibraryStore.self) private var library
    @Environment(AppState.self) private var appState

    private var favorites: [DramaSeries] {
        catalog.series.filter { library.favoriteSeriesIDs.contains($0.id) }
    }

    private var continueItems: [(series: DramaSeries, progress: WatchProgress)] {
        library.continueWatching.compactMap { progress in
            guard let series = catalog.series.first(where: { $0.id == progress.seriesID })
            else { return nil }
            return (series, progress)
        }
    }

    private let columns = [GridItem(.flexible(), spacing: 14),
                           GridItem(.flexible(), spacing: 14),
                           GridItem(.flexible(), spacing: 14)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    if continueItems.isEmpty && favorites.isEmpty {
                        ContentUnavailableView {
                            Label("Nothing here yet", systemImage: "bookmark")
                        } description: {
                            Text("Tap the bookmark on any drama and it will wait for you here. Episodes you start show up under Continue Watching.")
                        } actions: {
                            Button("Browse dramas") { appState.selectedTab = 1 }
                                .buttonStyle(.borderedProminent)
                        }
                        .padding(.top, 80)
                    }

                    if !continueItems.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Continue Watching")
                                .font(.title3.bold())
                                .padding(.horizontal, 16)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 14) {
                                    ForEach(continueItems, id: \.series.id) { item in
                                        continueCard(series: item.series, progress: item.progress)
                                    }
                                }
                                .padding(.horizontal, 16)
                            }
                        }
                    }

                    if !favorites.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("My List")
                                .font(.title3.bold())
                                .padding(.horizontal, 16)
                            LazyVGrid(columns: columns, spacing: 18) {
                                ForEach(favorites) { series in
                                    Button {
                                        let resume = library.progress(for: series)
                                            .flatMap { series.episode(withID: $0.episodeID) }
                                        appState.openInFeed(series: series, episode: resume)
                                    } label: {
                                        PosterView(series: series)
                                            .aspectRatio(3 / 4, contentMode: .fit)
                                            .clipShape(RoundedRectangle(cornerRadius: 12))
                                    }
                                    .buttonStyle(.plain)
                                    .contextMenu {
                                        Button(role: .destructive) {
                                            library.toggleFavorite(series)
                                        } label: {
                                            Label("Remove from My List", systemImage: "bookmark.slash")
                                        }
                                    }
                                }
                            }
                            .padding(.horizontal, 16)
                        }
                    }
                }
                .padding(.vertical, 16)
            }
            .background(Color.black)
            .navigationTitle("My List")
        }
    }

    private func continueCard(series: DramaSeries, progress: WatchProgress) -> some View {
        Button {
            appState.openInFeed(series: series,
                                episode: series.episode(withID: progress.episodeID))
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                ZStack(alignment: .bottomLeading) {
                    PosterView(series: series, showsTitle: false)
                        .frame(width: 220, height: 124)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    Image(systemName: "play.circle.fill")
                        .font(.title)
                        .foregroundStyle(.white)
                        .shadow(radius: 6)
                        .padding(10)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(series.title)
                        .font(.subheadline.bold())
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text("Episode \(progress.episodeNumber) · \(Theme.durationLabel(Int(progress.durationSeconds - progress.positionSeconds))) left")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    ProgressView(value: progress.fraction)
                        .tint(Theme.accent)
                }
                .frame(width: 220, alignment: .leading)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Continue \(series.title), episode \(progress.episodeNumber), \(Int(progress.fraction * 100)) percent watched")
    }
}
