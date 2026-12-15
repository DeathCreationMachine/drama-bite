import Foundation

/// Root document of the bundled (or remotely hosted) catalog JSON.
/// The same shape is used for the bundled `catalog.json` and for a future
/// remote catalog endpoint, so publishing new series will not need an
/// App Store resubmission once `CatalogService.remoteCatalogURL` is set.
struct Catalog: Codable {
    let version: Int
    let series: [DramaSeries]
}

struct DramaSeries: Identifiable, Codable, Hashable {
    let id: String
    let title: String
    let genre: String
    let tagline: String
    let synopsis: String
    let year: Int
    /// Index into `Theme.posterGradients`; poster art is generated in
    /// SwiftUI (gradient + SF Symbol) so no third-party artwork ships.
    let gradientIndex: Int
    let symbolName: String
    /// Display-only starting like count for the feed HUD.
    let baseLikes: Int
    let episodes: [Episode]

    var freeEpisodeCount: Int { episodes.filter(\.isFree).count }

    func episode(withID id: String) -> Episode? {
        episodes.first { $0.id == id }
    }

    func episode(after episode: Episode) -> Episode? {
        guard let index = episodes.firstIndex(of: episode),
              index + 1 < episodes.count else { return nil }
        return episodes[index + 1]
    }
}

struct Episode: Identifiable, Codable, Hashable {
    /// Globally unique, stable across catalog updates (e.g. "midnight-ceo-e03").
    /// Unlocks, likes and progress are keyed by this ID, so never reuse one.
    let id: String
    let number: Int
    let title: String
    /// HLS (.m3u8) in production; public sample MP4s in the placeholder catalog.
    let videoURLString: String
    let durationSeconds: Int
    /// Free episodes never need an ad or VIP. The first two episodes of
    /// every series are free so viewers get hooked before any ask.
    let isFree: Bool

    var videoURL: URL? { URL(string: videoURLString) }
}

/// Per-series resume point for Continue Watching.
struct WatchProgress: Codable, Hashable {
    let seriesID: String
    let episodeID: String
    let episodeNumber: Int
    let positionSeconds: Double
    let durationSeconds: Double
    let updatedAt: Date

    var fraction: Double {
        guard durationSeconds > 0 else { return 0 }
        return min(max(positionSeconds / durationSeconds, 0), 1)
    }

    var isFinished: Bool { fraction >= 0.95 }
}

enum EpisodeAccess {
    case free
    case unlocked
    case locked

    var label: String {
        switch self {
        case .free: return "FREE"
        case .unlocked: return "UNLOCKED"
        case .locked: return "Ad or VIP"
        }
    }
}
