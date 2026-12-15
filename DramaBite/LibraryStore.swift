import Foundation

/// Everything the viewer owns locally: favorites, likes, ad-unlocked
/// episodes and Continue Watching progress. Persisted as Codable JSON in
/// UserDefaults so it survives relaunch (the blueprint lost all of this).
/// Declared in PrivacyInfo.xcprivacy (UserDefaults, reason CA92.1).
@MainActor
@Observable
final class LibraryStore {
    private(set) var favoriteSeriesIDs: Set<String> = []
    private(set) var likedEpisodeIDs: Set<String> = []
    private(set) var unlockedEpisodeIDs: Set<String> = []
    /// Keyed by series ID; one resume point per series.
    private(set) var progressBySeriesID: [String: WatchProgress] = [:]

    private let defaults = UserDefaults.standard
    private enum Key {
        static let favorites = "dramabite.favorites.v1"
        static let likes = "dramabite.likes.v1"
        static let unlocked = "dramabite.unlockedEpisodes.v1"
        static let progress = "dramabite.watchProgress.v1"
    }

    init() {
        favoriteSeriesIDs = load(Set<String>.self, forKey: Key.favorites) ?? []
        likedEpisodeIDs = load(Set<String>.self, forKey: Key.likes) ?? []
        unlockedEpisodeIDs = load(Set<String>.self, forKey: Key.unlocked) ?? []
        progressBySeriesID = load([String: WatchProgress].self, forKey: Key.progress) ?? [:]
    }

    // MARK: Favorites & likes

    func isFavorite(_ series: DramaSeries) -> Bool { favoriteSeriesIDs.contains(series.id) }

    func toggleFavorite(_ series: DramaSeries) {
        if favoriteSeriesIDs.contains(series.id) {
            favoriteSeriesIDs.remove(series.id)
        } else {
            favoriteSeriesIDs.insert(series.id)
        }
        save(favoriteSeriesIDs, forKey: Key.favorites)
    }

    func isLiked(_ episode: Episode) -> Bool { likedEpisodeIDs.contains(episode.id) }

    func toggleLike(_ episode: Episode) {
        if likedEpisodeIDs.contains(episode.id) {
            likedEpisodeIDs.remove(episode.id)
        } else {
            likedEpisodeIDs.insert(episode.id)
        }
        save(likedEpisodeIDs, forKey: Key.likes)
    }

    // MARK: Unlocks

    func unlock(episodeID: String) {
        unlockedEpisodeIDs.insert(episodeID)
        save(unlockedEpisodeIDs, forKey: Key.unlocked)
    }

    // MARK: Progress

    func recordProgress(series: DramaSeries, episode: Episode,
                        positionSeconds: Double, durationSeconds: Double) {
        guard durationSeconds > 0, positionSeconds >= 0 else { return }
        progressBySeriesID[series.id] = WatchProgress(
            seriesID: series.id,
            episodeID: episode.id,
            episodeNumber: episode.number,
            positionSeconds: positionSeconds,
            durationSeconds: durationSeconds,
            updatedAt: Date()
        )
        save(progressBySeriesID, forKey: Key.progress)
    }

    func progress(for series: DramaSeries) -> WatchProgress? {
        progressBySeriesID[series.id]
    }

    /// Most recently watched first, finished series excluded.
    var continueWatching: [WatchProgress] {
        progressBySeriesID.values
            .filter { !$0.isFinished && $0.positionSeconds > 3 }
            .sorted { $0.updatedAt > $1.updatedAt }
    }

    func clearWatchHistory() {
        progressBySeriesID = [:]
        save(progressBySeriesID, forKey: Key.progress)
    }

    // MARK: Persistence helpers

    private func load<T: Decodable>(_ type: T.Type, forKey key: String) -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    private func save<T: Encodable>(_ value: T, forKey key: String) {
        if let data = try? JSONEncoder().encode(value) {
            defaults.set(data, forKey: key)
        }
    }
}
