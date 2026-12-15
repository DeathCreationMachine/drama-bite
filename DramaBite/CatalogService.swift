import Foundation

/// Loads the series catalog.
///
/// Today: the bundled `catalog.json` (placeholder sample content).
/// Production: set `remoteCatalogURL` to a static JSON file with the exact
/// same schema (e.g. on Cloudflare R2 / a CDN) whose episode URLs are HLS
/// playlists from Cloudflare Stream. The bundled copy stays as an offline
/// fallback, and a failed remote fetch never leaves the app empty.
@MainActor
@Observable
final class CatalogService {
    private(set) var series: [DramaSeries] = []
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    /// TODO(launch): point this at the production catalog JSON.
    /// Example: URL(string: "https://cdn.example.com/dramabite/catalog.json")
    var remoteCatalogURL: URL? = nil

    var genres: [String] {
        ["All"] + Array(Set(series.map(\.genre))).sorted()
    }

    func series(withID id: String?) -> DramaSeries? {
        guard let id else { return series.first }
        return series.first { $0.id == id } ?? series.first
    }

    func load() async {
        guard series.isEmpty, !isLoading else { return }
        isLoading = true
        defer { isLoading = false }

        if let remoteCatalogURL,
           let remote = await fetchCatalog(from: remoteCatalogURL),
           !remote.series.isEmpty {
            series = remote.series
            return
        }

        if let bundled = loadBundledCatalog() {
            series = bundled.series
        } else {
            errorMessage = "The catalog could not be loaded. Please reinstall the app."
        }
    }

    private func fetchCatalog(from url: URL) async -> Catalog? {
        do {
            var request = URLRequest(url: url)
            request.cachePolicy = .reloadRevalidatingCacheData
            request.timeoutInterval = 10
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else { return nil }
            return try JSONDecoder().decode(Catalog.self, from: data)
        } catch {
            return nil // fall through to bundled catalog
        }
    }

    private func loadBundledCatalog() -> Catalog? {
        guard let url = Bundle.main.url(forResource: "catalog", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(Catalog.self, from: data)
    }
}
