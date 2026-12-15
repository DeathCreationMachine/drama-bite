import Foundation

/// Rewarded-ad abstraction. The free unlock path ("watch one short ad,
/// unlock one episode, forever") is a core product promise, so the ad SDK
/// sits behind this protocol and can be swapped without touching the UI.
///
/// TODO(launch): implement with Google AdMob (`GADRewardedAd`) or
/// AppLovin MAX, add the SDK via Swift Package Manager, put the AdMob app
/// ID in Info.plist (GADApplicationIdentifier), add the SKAdNetwork IDs,
/// and show the App Tracking Transparency prompt before requesting ads.
/// See PUBLISHING.md. Until then the simulated provider below stands in so
/// the full unlock flow is testable in TestFlight.
@MainActor
protocol RewardedAdProvider {
    /// Returns true only if the viewer watched to the reward point.
    func showRewardedAd() async -> Bool
}

/// Placeholder provider: simulates a 3-second rewarded ad. The feed shows
/// a clearly-labelled simulated-ad overlay while this runs. This must be
/// replaced before App Store submission — shipping a fake ad that grants
/// unlocks would misrepresent the monetization model in review.
@MainActor
final class SimulatedRewardedAdProvider: RewardedAdProvider {
    func showRewardedAd() async -> Bool {
        try? await Task.sleep(for: .seconds(3))
        return !Task.isCancelled
    }
}

@MainActor
@Observable
final class AdService {
    private let provider: RewardedAdProvider
    private(set) var isShowingAd = false

    init(provider: RewardedAdProvider? = nil) {
        self.provider = provider ?? SimulatedRewardedAdProvider()
    }

    /// Shows a rewarded ad and, on reward, permanently unlocks the episode.
    func unlockWithAd(episodeID: String, library: LibraryStore) async -> Bool {
        guard !isShowingAd else { return false }
        isShowingAd = true
        defer { isShowingAd = false }
        let rewarded = await provider.showRewardedAd()
        if rewarded {
            library.unlock(episodeID: episodeID)
            Haptics.success()
        }
        return rewarded
    }
}
