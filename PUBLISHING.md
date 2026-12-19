# DramaBite — Publishing Runbook

Status: public repo DeathCreationMachine/drama-bite, GitHub Actions
builds (Codemagic retired), internal TestFlight exists. Starter catalog
of openly licensed / public-domain classics built — see
content-research/starter-catalog-build.md and rights-evidence.md.

> **Hard gate:** do not submit to App Review until ALL of these exist —
> a real rewarded-ad SDK, live subscription products, hosted
> Terms/Privacy URLs, and non-US rights confirmation for the PD titles.
> The ad unlock is still simulated; submitting as-is risks rejection
> (Guidelines 2.1, 3.1.2, 4.0/5.2) and worse.

## 0. Decisions needed first
- [ ] Final app name (DramaBite is a placeholder) + trademark sanity check
- [x] Starter content: CC BY / public-domain catalog (see content-research/)
- [ ] Long-term content: licensed micro-dramas vs. AI-generated series
- [ ] Go-ahead to create the GitHub repo + connect Codemagic (step 1–2)

## 1. GitHub
- [ ] Create a **private** repo (suggested: `drama-bite`) under
      `lolfallahlol-arch`
- [ ] Push this folder as the initial commit
- [ ] Keep Actions manual-only (already configured) to save macOS minutes

## 2. First compile check (before anything Apple-side)
- [ ] Connect the repo to Codemagic, run **ios-simulator-check** manually
- [ ] Fix any compile errors (project was authored on Linux, never built
      in Xcode — expect possibly a small fix-up round)
- [ ] Sanity-check in the simulator build: feed paging, lock overlay,
      simulated ad unlock, drawer labels, paywall fallback state

## 3. Apple Developer / App Store Connect
- [ ] Register App ID `com.abdulrahman.dramabite` (Certificates,
      Identifiers & Profiles → Identifiers) with In-App Purchase capability
- [ ] Create the App Store Connect app record (name, primary language,
      bundle ID, SKU e.g. `DRAMABITE001`)
- [ ] Note the numeric Apple ID → Codemagic env group `app_store` →
      `APPLE_ID`
- [ ] Codemagic: add App Store Connect API key integration named
      `codemagic` (reuse the existing Cube Sprinkle key if its role
      allows; needs App Manager or Admin)
- [ ] Run **ios-testflight** manually → internal TestFlight build
- [ ] Add internal testers; playtest the full unlock/VIP flow on device

## 4. Subscription products (App Store Connect)
- [ ] Create subscription group "DramaBite VIP"
- [ ] `com.abdulrahman.dramabite.vip.monthly` — $4.99, 1 month
- [ ] `com.abdulrahman.dramabite.vip.yearly` — $39.99, 1 year
- [ ] Localized display names/descriptions matching `DramaBite.storekit`
- [ ] Review screenshot of the paywall for each product
- [ ] Paid Applications agreement + banking/tax info active (required
      before products can sell)
- [ ] Test purchase/restore/cancel in sandbox + TestFlight

## 5. Real content + streaming
- [x] Starter series produced (vertical 720×1280 MP4 episodes);
      rights evidence per title in content-research/rights-evidence.md
- [ ] Confirm non-US (incl. Saudi/Gulf) status of PD titles before
      monetised international release
- [x] Episode playback fixed: GitHub Release assets are served as
      octet-stream + attachment (AVPlayer refuses them — build 102
      played nothing), so catalog URLs now go through the free
      Cloudflare Worker proxy `dramabite-media` (backend/README.md)
      which re-serves them as video/mp4 with Range support
- [ ] Move episode hosting from GitHub Release assets to Cloudflare
      Stream/R2 (R2 not yet enabled on the account) → HLS `.m3u8`
- [ ] Host `catalog.json` remotely; set `CatalogService.remoteCatalogURL`
- [x] Placeholder sample URLs removed from bundled catalog
- [ ] Preload next episode player item for instant swipes (perf pass)

## 6. Rewarded ads
- [ ] Create AdMob (or AppLovin MAX) account + app + rewarded ad unit
- [ ] Add SDK via Swift Package Manager; implement `RewardedAdProvider`
      with `GADRewardedAd`, replacing `SimulatedRewardedAdProvider`
- [ ] Info.plist: `GADApplicationIdentifier`, SKAdNetworkItems
- [ ] App Tracking Transparency prompt + `NSUserTrackingUsageDescription`
      if you request personalized ads
- [ ] Update `PrivacyInfo.xcprivacy` + App Privacy labels for the ad SDK's
      data collection; update `PRIVACY.md` accordingly
- [ ] Test with test ad units; confirm reward callback → unlock persists

## 7. Legal pages
- [ ] Host Terms of Use + Privacy Policy at stable URLs (GitHub Pages /
      Cloudflare Pages is fine); drafts in `PRIVACY.md` / store listing
- [ ] Replace the `example.com` placeholders in `PaywallView.swift` and
      `ProfileView.swift`
- [ ] App Store Connect: privacy policy URL, support URL, marketing URL

## 8. Store listing & review
- [ ] Finalize `STORE_LISTING.md` copy (name, subtitle, description,
      keywords — no competitor names, no "free" claims you can't back)
- [ ] Screenshots: 6.7" + 6.5" iPhone sets (feed, drawer, discover,
      paywall, my list) — real content only
- [ ] App Privacy questionnaire (must match ad SDK reality)
- [ ] Age rating questionnaire (drama content: expect 12+/17+ depending
      on themes — answer honestly)
- [ ] Review notes: explain free episodes + ad-unlock + VIP model;
      provide a sandbox/demo account only if any login is added (none
      currently); note subscriptions are optional
- [ ] Submit subscriptions **with** the first app version (required)
- [ ] Phased release on; monitor crash + paywall conversion after launch

## 9. Post-launch
- [ ] Remote catalog updates for new series (no resubmission needed)
- [ ] Consider: push notifications for new episodes, Apple ID sign-in +
      cloud sync of unlocks (currently device-local), analytics
      (privacy-manifest implications), intro offer / free trial test
