import SwiftUI

/// Browse: search, genre filter chips, poster grid, series detail sheet.
struct DiscoverView: View {
    @Environment(CatalogService.self) private var catalog
    @State private var searchText = ""
    @State private var selectedGenre = "All"
    @State private var detailSeries: DramaSeries?

    private var filtered: [DramaSeries] {
        catalog.series.filter { series in
            (selectedGenre == "All" || series.genre == selectedGenre) &&
            (searchText.isEmpty ||
             series.title.localizedCaseInsensitiveContains(searchText) ||
             series.synopsis.localizedCaseInsensitiveContains(searchText) ||
             series.genre.localizedCaseInsensitiveContains(searchText))
        }
    }

    private let columns = [GridItem(.flexible(), spacing: 14),
                           GridItem(.flexible(), spacing: 14),
                           GridItem(.flexible(), spacing: 14)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    genreChips
                    if filtered.isEmpty {
                        ContentUnavailableView.search(text: searchText)
                            .padding(.top, 60)
                    } else {
                        LazyVGrid(columns: columns, spacing: 18) {
                            ForEach(filtered) { series in
                                Button {
                                    Haptics.tap()
                                    detailSeries = series
                                } label: {
                                    PosterView(series: series)
                                        .aspectRatio(3 / 4, contentMode: .fit)
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                }
                .padding(.vertical, 12)
            }
            .background(Color.black)
            .navigationTitle("Discover")
            .searchable(text: $searchText, prompt: "Search dramas, genres…")
            .sheet(item: $detailSeries) { series in
                SeriesDetailView(series: series)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
            }
        }
    }

    private var genreChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(catalog.genres, id: \.self) { genre in
                    Button {
                        selectedGenre = genre
                        Haptics.tap()
                    } label: {
                        Text(genre)
                            .font(.subheadline.bold())
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(selectedGenre == genre ? Theme.accent : Theme.card,
                                        in: Capsule())
                            .foregroundStyle(.white)
                    }
                    .accessibilityLabel("Filter by \(genre)")
                    .accessibilityAddTraits(selectedGenre == genre ? .isSelected : [])
                }
            }
            .padding(.horizontal, 16)
        }
    }
}

/// Series detail: synopsis, upfront episode access labels, Play / resume.
struct SeriesDetailView: View {
    let series: DramaSeries
    @Environment(LibraryStore.self) private var library
    @Environment(StoreManager.self) private var store
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                PosterView(series: series)
                    .aspectRatio(16 / 10, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                VStack(alignment: .leading, spacing: 8) {
                    Text(series.tagline)
                        .font(.subheadline.italic())
                        .foregroundStyle(Theme.accent)
                    Text(series.synopsis)
                        .font(.body)
                        .foregroundStyle(.primary)
                    Text("\(series.genre) · \(series.year) · \(series.episodes.count) episodes · First \(series.freeEpisodeCount) free")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 12) {
                    Button {
                        let resume = library.progress(for: series)
                            .flatMap { series.episode(withID: $0.episodeID) }
                        dismiss()
                        appState.openInFeed(series: series, episode: resume)
                    } label: {
                        Label(library.progress(for: series) == nil ? "Play Episode 1" : "Continue Watching",
                              systemImage: "play.fill")
                            .bold()
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Theme.brandGradient, in: RoundedRectangle(cornerRadius: 14))
                            .foregroundStyle(.white)
                    }

                    Button {
                        library.toggleFavorite(series)
                        Haptics.tap()
                    } label: {
                        Image(systemName: library.isFavorite(series) ? "bookmark.fill" : "bookmark")
                            .font(.title3)
                            .padding(14)
                            .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
                            .foregroundStyle(library.isFavorite(series) ? Theme.gold : .white)
                    }
                    .accessibilityLabel(library.isFavorite(series)
                        ? "Remove from My List" : "Add to My List")
                }

                Text("Episodes")
                    .font(.title3.bold())

                VStack(spacing: 0) {
                    ForEach(series.episodes) { episode in
                        Button {
                            dismiss()
                            appState.openInFeed(series: series, episode: episode)
                        } label: {
                            HStack(spacing: 12) {
                                Text("\(episode.number)")
                                    .font(.headline.monospacedDigit())
                                    .frame(width: 28)
                                    .foregroundStyle(.secondary)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(episode.title)
                                        .font(.body)
                                        .foregroundStyle(.primary)
                                        .multilineTextAlignment(.leading)
                                    Text(Theme.durationLabel(episode.durationSeconds))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                AccessPill(access: store.access(
                                    for: episode,
                                    unlockedEpisodeIDs: library.unlockedEpisodeIDs))
                            }
                            .padding(.vertical, 10)
                            .contentShape(Rectangle())
                        }
                        .accessibilityLabel("Episode \(episode.number), \(episode.title), \(store.access(for: episode, unlockedEpisodeIDs: library.unlockedEpisodeIDs).label)")
                        if episode.id != series.episodes.last?.id {
                            Divider()
                        }
                    }
                }
            }
            .padding(20)
        }
        .background(Color.black)
    }
}
