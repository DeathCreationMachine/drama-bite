# DramaBite

An original native iOS micro-drama app: vertical, swipeable short-form
series with a deliberately fair monetization model — the opposite of the
genre's $20/week paywall traps.

- **Platform:** iPhone, iOS 17+, portrait, dark
- **Stack:** SwiftUI + Observation, AVFoundation (AVPlayerLayer), StoreKit 2
- **Bundle ID:** `com.abdulrahman.dramabite`
- **Brand:** "DramaBite" is an original placeholder name/art direction.
  Nothing is copied from VibeShort or any other app — name, icon, poster
  art (generated gradients + SF Symbols), titles and synopses are original.

> ⚠️ **Placeholder content.** The bundled catalog (8 invented series ×
> 8 episodes) plays public Google sample MP4 test streams, and the
> rewarded ad is simulated. This build is for development/TestFlight
> validation only. It **cannot be submitted to the App Store** until real
> licensed/AI-produced content, a real ad SDK, and live subscription
> products exist. See `PUBLISHING.md`.

## The model

| | |
|---|---|
| Episodes 1–2 of every series | Free |
| Later episodes | Watch 1 short rewarded ad → unlocked forever, **or** VIP |
| VIP Monthly | $4.99/mo (`com.abdulrahman.dramabite.vip.monthly`) |
| VIP Yearly | $39.99/yr (`com.abdulrahman.dramabite.vip.yearly`) |
| Cancellation | One tap in-app (`manageSubscriptionsSheet`) |
| Transparency | Episode drawer labels FREE / UNLOCKED / Ad or VIP up front |

## Features

- **For You** — vertical paging feed, only the current page plays, pauses
  when a sheet/ad opens, tap to play/pause, mute, scrub bar, like,
  bookmark, share, episode drawer, next-episode button, auto-advance on
  finish (toggleable), loop on final episode, resume from last position.
- **Discover** — search, genre filter chips, poster grid, series detail
  with upfront episode access labels.
- **My List** — Continue Watching with progress bars + favorited series.
- **Profile** — VIP status, manage/cancel, restore purchases, playback
  settings, watch-history clearing, legal links.
- **Persistence** — favorites, likes, ad-unlocked episodes and watch
  progress survive relaunch (Codable JSON in UserDefaults).
- Accessibility labels on all icon actions, Dynamic Type-friendly text,
  haptics on key actions.

## Project layout

```
DramaBite.xcodeproj/        hand-written project + shared scheme
DramaBite/
  DramaBiteApp.swift        @main, AppState, tab root
  Models.swift              Catalog / DramaSeries / Episode / WatchProgress
  Theme.swift               colors, generated posters, haptics
  CatalogService.swift      bundled JSON now, remote-URL-ready
  catalog.json              placeholder catalog (8 series, 64 episodes)
  LibraryStore.swift        favorites/likes/unlocks/progress persistence
  StoreManager.swift        StoreKit 2 products, purchase, restore, entitlements
  RewardedAdProvider.swift  ad protocol + simulated provider (TODO: AdMob)
  VideoPlayerView.swift     AVPlayer controller + AVPlayerLayer view
  FeedView.swift            For You paging feed + episode pages + HUD
  DiscoverView.swift        search/filter/grid + series detail
  MyListView.swift          continue watching + favorites
  ProfileView.swift         VIP status, manage/cancel, settings
  PaywallView.swift         transparent VIP paywall
  EpisodeDrawerView.swift   upfront FREE/UNLOCKED/Ad-or-VIP drawer
  Assets.xcassets/          original generated 1024px icon + accent color
  PrivacyInfo.xcprivacy     no tracking, no collected data, UserDefaults declared
DramaBite.storekit          local StoreKit test configuration
codemagic.yaml              manual simulator check + signed TestFlight workflows
.github/workflows/          manual GitHub Actions simulator check (backup)
replica/                    clean-room recon, feature map, build log
```

## Running locally

1. Open `DramaBite.xcodeproj` in Xcode 15+.
2. The shared scheme already references `DramaBite.storekit` for local
   subscription testing (verify under Product → Scheme → Edit Scheme →
   Run → Options → StoreKit Configuration; re-select the file if Xcode
   shows it missing).
3. Run on an iPhone simulator (iOS 17+). Sample videos stream from
   Google's public test bucket, so the simulator needs network access.

## CI

Both Codemagic workflows and the GitHub Actions workflow are
**manual-trigger only** to protect build minutes. Start
`ios-simulator-check` first; use `ios-testflight` once signing is set up
(see `PUBLISHING.md`).

## Validation status

Built and structurally validated on Linux (JSON/plist/YAML parse,
pbxproj↔file cross-reference, icon dimensions, Swift brace balance).
**Not yet compiled in Xcode** — the first Codemagic simulator run is the
real compile check. See `replica/build-log.md`.
