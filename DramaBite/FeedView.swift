import SwiftUI

/// "For You" vertical paging feed: swipe up/down through the episodes of
/// the current series, TikTok-style. Switch series from the top menu,
/// Discover, or My List. Only the current page plays; opening any sheet
/// (or the simulated ad) pauses playback.
struct FeedView: View {
    @Environment(CatalogService.self) private var catalog
    @Environment(LibraryStore.self) private var library
    @Environment(StoreManager.self) private var store
    @Environment(AdService.self) private var ads
    @Environment(AppState.self) private var appState

    @State private var showEpisodeDrawer = false
    @State private var showPaywall = false
    @State private var isMuted = false
    @State private var toast: String?

    private var series: DramaSeries? { catalog.series(withID: appState.feedSeriesID) }
    private var anySheetOpen: Bool { showEpisodeDrawer || showPaywall || ads.isShowingAd }

    var body: some View {
        @Bindable var appState = appState
        ZStack {
            Color.black.ignoresSafeArea()

            if let series {
                ScrollView(.vertical) {
                    LazyVStack(spacing: 0) {
                        ForEach(series.episodes) { episode in
                            EpisodePageView(
                                series: series,
                                episode: episode,
                                isCurrentPage: appState.feedEpisodeID == episode.id,
                                isSheetOpen: anySheetOpen,
                                isMuted: isMuted,
                                nextEpisode: series.episode(after: episode),
                                onOpenEpisodes: { showEpisodeDrawer = true },
                                onOpenPaywall: { showPaywall = true },
                                onAdvance: { next in
                                    withAnimation { appState.feedEpisodeID = next.id }
                                    showToast("Up next: Episode \(next.number)")
                                }
                            )
                            .containerRelativeFrame([.horizontal, .vertical])
                            .id(episode.id)
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollTargetBehavior(.paging)
                .scrollPosition(id: $appState.feedEpisodeID)
                .scrollIndicators(.hidden)
                .ignoresSafeArea(edges: .top)

                topBar(series: series)
            } else if let error = catalog.errorMessage {
                ContentUnavailableView("Catalog unavailable",
                                       systemImage: "wifi.exclamationmark",
                                       description: Text(error))
            } else {
                ProgressView("Loading dramas…")
                    .tint(.white)
                    .foregroundStyle(.white)
            }

            if ads.isShowingAd {
                SimulatedAdOverlay()
            }

            if let toast {
                VStack {
                    Spacer()
                    Text(toast)
                        .font(.subheadline.bold())
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(.ultraThinMaterial, in: Capsule())
                        .foregroundStyle(.white)
                        .padding(.bottom, 90)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .accessibilityLabel(toast)
            }
        }
        .onChange(of: catalog.series.count) { _, _ in ensureValidSelection() }
        .onAppear { ensureValidSelection() }
        .sheet(isPresented: $showEpisodeDrawer) {
            if let series {
                EpisodeDrawerView(series: series) { episode in
                    appState.feedEpisodeID = episode.id
                    showEpisodeDrawer = false
                }
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
            }
        }
        .sheet(isPresented: $showPaywall) {
            PaywallView()
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
    }

    private func ensureValidSelection() {
        guard let series else { return }
        if appState.feedSeriesID == nil { appState.feedSeriesID = series.id }
        if appState.feedEpisodeID == nil || series.episode(withID: appState.feedEpisodeID ?? "") == nil {
            // Resume where the viewer left this series, else episode 1.
            if let progress = library.progress(for: series),
               series.episode(withID: progress.episodeID) != nil {
                appState.feedEpisodeID = progress.episodeID
            } else {
                appState.feedEpisodeID = series.episodes.first?.id
            }
        }
    }

    private func showToast(_ message: String) {
        withAnimation { toast = message }
        Task {
            try? await Task.sleep(for: .seconds(2.5))
            withAnimation { if toast == message { toast = nil } }
        }
    }

    @ViewBuilder
    private func topBar(series: DramaSeries) -> some View {
        VStack {
            HStack(spacing: 12) {
                Menu {
                    ForEach(catalog.series) { candidate in
                        Button {
                            Haptics.tap()
                            let resume = library.progress(for: candidate)
                                .flatMap { candidate.episode(withID: $0.episodeID) }
                            appState.openInFeed(series: candidate, episode: resume)
                        } label: {
                            Label(candidate.title,
                                  systemImage: candidate.id == series.id ? "checkmark" : candidate.symbolName)
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text(series.title)
                            .font(.headline)
                            .lineLimit(1)
                        Image(systemName: "chevron.down")
                            .font(.caption.bold())
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(.black.opacity(0.35), in: Capsule())
                }
                .accessibilityLabel("Switch series, currently \(series.title)")

                Spacer()

                Button {
                    isMuted.toggle()
                    Haptics.tap()
                } label: {
                    Image(systemName: isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                        .font(.body)
                        .foregroundStyle(.white)
                        .padding(10)
                        .background(.black.opacity(0.35), in: Circle())
                }
                .accessibilityLabel(isMuted ? "Unmute" : "Mute")

                if !store.isVIP {
                    Button {
                        showPaywall = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "crown.fill")
                            Text("VIP").font(.subheadline.bold())
                        }
                        .foregroundStyle(.black)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Theme.gold, in: Capsule())
                    }
                    .accessibilityLabel("Get VIP, unlock all episodes")
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            Spacer()
        }
    }
}

/// Clearly-labelled stand-in shown while the simulated rewarded ad runs.
/// Replaced by the real AdMob/AppLovin full-screen ad before launch.
struct SimulatedAdOverlay: View {
    @State private var secondsLeft = 3

    var body: some View {
        ZStack {
            Color.black.opacity(0.92).ignoresSafeArea()
            VStack(spacing: 16) {
                Image(systemName: "play.rectangle.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(Theme.accent)
                Text("Simulated rewarded ad")
                    .font(.title3.bold())
                    .foregroundStyle(.white)
                Text("Placeholder for AdMob / AppLovin.\nYour episode unlocks in \(secondsLeft)…")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.75))
                    .multilineTextAlignment(.center)
                ProgressView()
                    .tint(.white)
            }
            .padding(32)
        }
        .task {
            while secondsLeft > 0 {
                try? await Task.sleep(for: .seconds(1))
                secondsLeft -= 1
            }
        }
        .accessibilityLabel("Simulated rewarded ad playing, episode unlocking")
    }
}

struct EpisodePageView: View {
    let series: DramaSeries
    let episode: Episode
    let isCurrentPage: Bool
    let isSheetOpen: Bool
    let isMuted: Bool
    let nextEpisode: Episode?
    let onOpenEpisodes: () -> Void
    let onOpenPaywall: () -> Void
    let onAdvance: (Episode) -> Void

    @Environment(LibraryStore.self) private var library
    @Environment(StoreManager.self) private var store
    @Environment(AdService.self) private var ads

    @State private var controller = VideoPlayerController()
    @State private var userPaused = false
    @State private var indicatorIcon: String?
    @State private var indicatorTask: Task<Void, Never>?

    private var access: EpisodeAccess {
        store.access(for: episode, unlockedEpisodeIDs: library.unlockedEpisodeIDs)
    }
    private var canWatch: Bool { access != .locked }

    var body: some View {
        ZStack {
            if canWatch {
                VideoPlayerView(player: controller.player)
                    .ignoresSafeArea(edges: .top)
                    .contentShape(Rectangle())
                    .onTapGesture { togglePlayback() }
                    .accessibilityLabel("\(series.title), episode \(episode.number), \(episode.title). Tap to \(controller.isPlaying ? "pause" : "play").")
                    .accessibilityAddTraits(.isButton)
            } else {
                PosterView(series: series, showsTitle: false)
                    .ignoresSafeArea(edges: .top)
                    .overlay(Color.black.opacity(0.45))
                lockedOverlay
            }

            if canWatch, controller.isBuffering, isCurrentPage {
                ProgressView().tint(.white).scaleEffect(1.4)
                    .accessibilityLabel("Loading video")
            }

            if canWatch, controller.loadFailed, isCurrentPage {
                Text("Couldn't load this episode.\nCheck your connection and try again.")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }

            if let indicatorIcon {
                Image(systemName: indicatorIcon)
                    .font(.system(size: 64, weight: .bold))
                    .foregroundStyle(.white.opacity(0.9))
                    .shadow(radius: 12)
                    .transition(.scale.combined(with: .opacity))
                    .accessibilityHidden(true)
            }

            hud
        }
        .onAppear { configureController(); updatePlayback() }
        .onDisappear { controller.teardown() }
        .onChange(of: isCurrentPage) { _, current in
            if current { userPaused = false }
            updatePlayback()
        }
        .onChange(of: isSheetOpen) { _, _ in updatePlayback() }
        .onChange(of: canWatch) { _, _ in updatePlayback() }
        .onChange(of: isMuted) { _, muted in controller.isMuted = muted }
    }

    // MARK: Playback wiring

    private func configureController() {
        controller.isMuted = isMuted
        // Bind locals so the escaping closures never capture the view struct.
        let library = library
        let series = series
        let episode = episode
        let nextEpisode = nextEpisode
        let onAdvance = onAdvance
        let controller = controller
        controller.onProgress = { position, duration in
            library.recordProgress(series: series, episode: episode,
                                   positionSeconds: position, durationSeconds: duration)
        }
        controller.onFinished = {
            let autoplayNext = UserDefaults.standard.object(forKey: "dramabite.autoplayNext") as? Bool ?? true
            if autoplayNext, let nextEpisode {
                onAdvance(nextEpisode)
            } else {
                controller.restartAndPlay() // loop final episode / autoplay off
            }
        }
    }

    private func updatePlayback() {
        guard canWatch, let url = episode.videoURL else {
            controller.pause()
            return
        }
        if isCurrentPage, !isSheetOpen, !userPaused {
            let resume = library.progress(for: series)
            let startAt = (resume?.episodeID == episode.id && resume?.isFinished == false)
                ? (resume?.positionSeconds ?? 0) : 0
            controller.load(url: url, startAtSeconds: startAt)
            controller.play()
        } else {
            controller.pause()
        }
    }

    private func togglePlayback() {
        guard canWatch else { return }
        userPaused.toggle()
        Haptics.tap()
        if userPaused {
            controller.pause()
            flashIndicator("pause.fill")
        } else {
            controller.play()
            flashIndicator("play.fill")
        }
    }

    private func flashIndicator(_ icon: String) {
        indicatorTask?.cancel()
        withAnimation(.easeOut(duration: 0.15)) { indicatorIcon = icon }
        indicatorTask = Task {
            try? await Task.sleep(for: .milliseconds(650))
            withAnimation(.easeIn(duration: 0.25)) { indicatorIcon = nil }
        }
    }

    // MARK: Locked state

    private var lockedOverlay: some View {
        VStack(spacing: 18) {
            Image(systemName: "lock.circle.fill")
                .font(.system(size: 64))
                .foregroundStyle(Theme.accent)
                .accessibilityHidden(true)
            Text("Episode \(episode.number): \(episode.title)")
                .font(.title2.bold())
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
            Text("Watch one short ad to unlock this episode forever — or go VIP for everything, ad-free.")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.8))
                .multilineTextAlignment(.center)

            Button {
                Task { _ = await ads.unlockWithAd(episodeID: episode.id, library: library) }
            } label: {
                HStack {
                    if ads.isShowingAd {
                        ProgressView().tint(.black)
                    } else {
                        Image(systemName: "play.rectangle.fill")
                    }
                    Text(ads.isShowingAd ? "Playing ad…" : "Watch free · 1 short ad")
                        .bold()
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 14))
                .foregroundStyle(.black)
            }
            .disabled(ads.isShowingAd)
            .accessibilityLabel("Watch a short ad to unlock episode \(episode.number) for free")

            Button(action: onOpenPaywall) {
                HStack(spacing: 6) {
                    Image(systemName: "crown.fill")
                    Text("Unlock all with VIP · $4.99/mo").bold()
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Theme.brandGradient, in: RoundedRectangle(cornerRadius: 14))
                .foregroundStyle(.white)
            }
            .accessibilityLabel("Unlock all episodes with VIP, 4 dollars 99 per month")
        }
        .padding(.horizontal, 32)
        .padding(.bottom, 120)
    }

    // MARK: HUD

    private var hud: some View {
        VStack {
            Spacer()
            HStack(alignment: .bottom, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Text(series.title)
                            .font(.headline)
                            .foregroundStyle(.white)
                        AccessPill(access: access)
                    }
                    Text("Ep \(episode.number) of \(series.episodes.count) · \(episode.title)")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.9))
                    Text(series.synopsis)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.7))
                        .lineLimit(2)
                }
                .accessibilityElement(children: .combine)

                Spacer(minLength: 0)

                VStack(spacing: 20) {
                    actionButton(
                        icon: library.isLiked(episode) ? "heart.fill" : "heart",
                        label: Theme.compactCount(series.baseLikes + (library.isLiked(episode) ? 1 : 0)),
                        tint: library.isLiked(episode) ? Theme.accent : .white,
                        accessibility: library.isLiked(episode) ? "Unlike this episode" : "Like this episode"
                    ) {
                        library.toggleLike(episode)
                        Haptics.tap()
                    }

                    actionButton(
                        icon: library.isFavorite(series) ? "bookmark.fill" : "bookmark",
                        label: "My List",
                        tint: library.isFavorite(series) ? Theme.gold : .white,
                        accessibility: library.isFavorite(series)
                            ? "Remove \(series.title) from My List"
                            : "Add \(series.title) to My List"
                    ) {
                        library.toggleFavorite(series)
                        Haptics.tap()
                    }

                    actionButton(icon: "list.bullet.rectangle.portrait.fill",
                                 label: "Episodes",
                                 accessibility: "Open episode list") {
                        onOpenEpisodes()
                    }

                    ShareLink(item: "I'm watching \"\(series.title)\" on DramaBite — episode \(episode.number) just hooked me.") {
                        VStack(spacing: 4) {
                            Image(systemName: "arrowshape.turn.up.right.fill").font(.title2)
                            Text("Share").font(.caption2)
                        }
                        .foregroundStyle(.white)
                        .shadow(radius: 6)
                    }
                    .accessibilityLabel("Share this series")

                    if let nextEpisode {
                        actionButton(icon: "forward.end.fill",
                                     label: "Ep \(nextEpisode.number)",
                                     accessibility: "Go to episode \(nextEpisode.number)") {
                            onAdvance(nextEpisode)
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 10)
            .background(
                LinearGradient(colors: [.clear, .black.opacity(0.75)],
                               startPoint: .top, endPoint: .bottom)
                    .allowsHitTesting(false)
            )

            if canWatch {
                progressBar
                    .padding(.horizontal, 16)
                    .padding(.bottom, 6)
            }
        }
    }

    private var progressBar: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.3)).frame(height: 4)
                Capsule().fill(Theme.accent)
                    .frame(width: geometry.size.width * controller.progress, height: 4)
            }
            .frame(height: 20)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onEnded { value in
                        controller.seek(toFraction: value.location.x / geometry.size.width)
                    }
            )
        }
        .frame(height: 20)
        .accessibilityLabel("Playback progress")
        .accessibilityValue("\(Int(controller.progress * 100)) percent")
    }

    private func actionButton(icon: String, label: String, tint: Color = .white,
                              accessibility: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon).font(.title2)
                Text(label).font(.caption2)
            }
            .foregroundStyle(tint)
            .shadow(radius: 6)
        }
        .accessibilityLabel(accessibility)
    }
}
