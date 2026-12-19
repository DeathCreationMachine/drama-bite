import AVFoundation
import SwiftUI
import UIKit

/// Owns one AVPlayer for one feed page, with correct lifecycle:
/// observers are removed in `teardown()`, playback pauses when the page
/// leaves the screen or a sheet opens (driven by the feed), and progress
/// is reported for Continue Watching. The blueprint leaked a
/// NotificationCenter observer per page and never paused off-screen pages.
@MainActor
@Observable
final class VideoPlayerController {
    let player = AVPlayer()
    private(set) var isPlaying = false
    private(set) var isBuffering = true
    private(set) var loadFailed = false
    private(set) var progress: Double = 0          // 0...1
    private(set) var currentSeconds: Double = 0
    private(set) var durationSeconds: Double = 0
    var isMuted = false {
        didSet { player.isMuted = isMuted }
    }

    /// Called roughly every 2 seconds while playing (position, duration).
    var onProgress: ((Double, Double) -> Void)?
    /// Called when the item plays to the end (feed decides loop vs. next).
    var onFinished: (() -> Void)?

    private var loadedURL: URL?
    private var timeObserver: Any?
    private var endObserver: NSObjectProtocol?
    private var statusObservation: NSKeyValueObservation?
    private var lastReportedSecond: Double = -10

    init() {
        player.isMuted = false
        player.automaticallyWaitsToMinimizeStalling = true
        // Short-form video should be audible even with the ring switch off,
        // like every app in this genre.
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    func load(url: URL, startAtSeconds: Double = 0) {
        guard loadedURL != url else { return }
        teardownObservers()
        loadedURL = url
        progress = 0
        currentSeconds = 0
        durationSeconds = 0
        isBuffering = true
        loadFailed = false
        lastReportedSecond = -10

        let item = AVPlayerItem(url: url)
        // Cap the buffer: episodes are short, fast start matters more.
        item.preferredForwardBufferDuration = 8
        player.replaceCurrentItem(with: item)

        statusObservation = item.observe(\.status, options: [.new]) { [weak self] item, _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                if item.status == .readyToPlay {
                    self.isBuffering = false
                    let seconds = CMTimeGetSeconds(item.duration)
                    if seconds.isFinite, seconds > 0 { self.durationSeconds = seconds }
                    if startAtSeconds > 3, startAtSeconds < seconds - 5 {
                        await self.player.seek(to: CMTime(seconds: startAtSeconds, preferredTimescale: 600))
                    }
                } else if item.status == .failed {
                    self.isBuffering = false
                    self.loadFailed = true
                }
            }
        }

        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.isPlaying = false
                if self.durationSeconds > 0 {
                    self.onProgress?(self.durationSeconds, self.durationSeconds)
                }
                self.onFinished?()
            }
        }

        timeObserver = player.addPeriodicTimeObserver(
            forInterval: CMTime(seconds: 0.25, preferredTimescale: 600),
            queue: .main
        ) { [weak self] time in
            Task { @MainActor [weak self] in
                guard let self, self.durationSeconds > 0 else { return }
                self.currentSeconds = CMTimeGetSeconds(time)
                self.progress = min(max(self.currentSeconds / self.durationSeconds, 0), 1)
                if self.currentSeconds - self.lastReportedSecond >= 2 {
                    self.lastReportedSecond = self.currentSeconds
                    self.onProgress?(self.currentSeconds, self.durationSeconds)
                }
            }
        }
    }

    func play() {
        guard loadedURL != nil else { return }
        player.play()
        isPlaying = true
    }

    func pause() {
        player.pause()
        isPlaying = false
        if durationSeconds > 0, currentSeconds > 0 {
            onProgress?(currentSeconds, durationSeconds)
        }
    }

    func togglePlayback() {
        isPlaying ? pause() : play()
    }

    func restartAndPlay() {
        Task {
            await player.seek(to: .zero)
            play()
        }
    }

    func seek(toFraction fraction: Double) {
        guard durationSeconds > 0 else { return }
        let target = CMTime(seconds: durationSeconds * min(max(fraction, 0), 1),
                            preferredTimescale: 600)
        Task { await player.seek(to: target) }
    }

    /// Call when the page disappears for good.
    func teardown() {
        pause()
        teardownObservers()
        player.replaceCurrentItem(with: nil)
        loadedURL = nil
    }

    private func teardownObservers() {
        if let timeObserver { player.removeTimeObserver(timeObserver) }
        timeObserver = nil
        if let endObserver { NotificationCenter.default.removeObserver(endObserver) }
        endObserver = nil
        statusObservation?.invalidate()
        statusObservation = nil
    }
}

/// AVPlayerLayer-backed view (no AVPlayerViewController chrome, true
/// aspect-fill for 9:16 video, no letterboxing surprises).
struct VideoPlayerView: UIViewRepresentable {
    let player: AVPlayer

    func makeUIView(context: Context) -> PlayerLayerUIView {
        let view = PlayerLayerUIView()
        view.backgroundColor = .black
        view.playerLayer.player = player
        view.playerLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PlayerLayerUIView, context: Context) {
        if uiView.playerLayer.player !== player {
            uiView.playerLayer.player = player
        }
    }

    final class PlayerLayerUIView: UIView {
        override class var layerClass: AnyClass { AVPlayerLayer.self }
        var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
    }
}
