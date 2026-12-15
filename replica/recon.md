# Recon — vertical micro-drama genre (clean-room)

Source material: the user-uploaded blueprint
(`vibeshort_clone_ios_app_blueprint_source_code.md`) describing the genre
and a starter implementation. No VibeShort (or any competitor) app, assets,
copy, branding, or code were inspected or reused. Everything in this
project — name, icon, poster art, series titles, synopses, code — is
original, written from the blueprint's functional description plus general
knowledge of the genre's conventions.

## Genre conventions observed (from blueprint)
- Vertical 9:16 full-screen episodes, swipe up/down to change episode
  (TikTok-style paging), minimal chrome, HUD with series/episode title
- Cliffhanger episodes of ~1–2 minutes; free opening episodes as the hook
- Monetization in the genre is typically predatory: expensive weekly
  subscriptions, coin packs, surprise paywalls mid-story
- The blueprint's differentiator: fair monthly/yearly VIP, rewarded-ad
  alternative per episode, upfront access labels, one-tap cancellation

## Blueprint flaws fixed in this build
1. One hard-coded series, 4 episodes, random UUID series IDs (unstable
   identity) → 8 series × 8 episodes, stable string IDs, bundled JSON
   catalog with a remote-URL-ready Codable schema.
2. Unlocks/likes/progress in memory only → persisted (UserDefaults,
   Codable), surviving relaunch.
3. AVPlayerViewController per page, leaked NotificationCenter observers,
   off-screen pages kept playing → AVPlayerLayer view, owned controller,
   observers removed on teardown, only current page plays, sheets pause.
4. No tap-to-pause, mute, progress, seek, resume, auto-advance, loop
   control → all implemented.
5. Single screen, no navigation → For You / Discover (search + genre
   filter + detail) / My List (continue watching + favorites) / Profile.
6. StoreKit: no loading/error states, no restore feedback, entitlement
   check accepted any product → full states, product-ID-filtered
   entitlements, restore with feedback, local .storekit config.
7. Simulated ad buried in StoreManager → `RewardedAdProvider` protocol +
   clearly-labelled simulated overlay, TODO path to AdMob/AppLovin.
8. Paywall missing renewal terms + Terms/Privacy links (Guideline 3.1.2)
   → added, with placeholder URLs flagged.
9. No accessibility labels, no haptics → added throughout.
10. No project/CI/docs → hand-written .xcodeproj + shared scheme,
    Codemagic (manual) + GitHub Actions (manual), publishing runbook.

## Deliberate divergences from genre leaders
- First **two** episodes free (genre norm: one), ad unlock is permanent
  per episode (not time-boxed), no coins/points, no weekly plan,
  prices shown before any tap, cancellation inside the app.
