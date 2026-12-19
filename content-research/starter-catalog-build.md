# DramaBite Starter Catalog — Build Report

## What was built
6 series, 45 episodes, all Tier A from `cc0-ccby-videos.md` (no Tier B/C):

| Series | Basis | Episodes | Treatment |
|---|---|---|---|
| Sintel (2010) | CC BY 3.0, Blender Foundation | 8 | center crop; full credits scroll in finale |
| Tears of Steel (2012) | CC BY 3.0, Blender Foundation | 7 | center crop; no actor faces in poster/marketing |
| Big Buck Bunny (2008) | CC BY 3.0, Blender Foundation | 6 | center crop; full credits scroll in finale |
| Spring (2019) | CC BY 4.0, Blender Studio | 4 | blurred-fill (wide landscapes) |
| The Phantom Empire Ch.1 (1935) | US public domain, Mascot | 12 | blurred-fill (4:3) |
| The Mad Scientist + The Mechanical Monsters (1941) | US public domain, Fleischer | 8 | blurred-fill (4:3); titled by episode names, no DC branding |

Deferred: Dick Tracy (chapter ~29 min makes episodes too long for a
starter set), Sherlock Holmes, more Phantom Empire chapters — add once
the format is validated. Episode lengths ~105–155 s (Phantom Empire
longest, preserving the full chapter). First 2 episodes of each series
free; rest behind existing simulated-ad/VIP unlock, unchanged.

## Media spec
720×1280 MP4, H.264 High@4.0, CRF 23 capped 1.6 Mbps, AAC 128k stereo,
24 fps, faststart. All 45 outputs ffprobe-verified
(H.264 720×1280 + AAC, moov-first); total 1.18 GB. Spot frames checked
(Phantom Empire blurred-fill, Spring blurred-fill — wide band, small
picture height; switch Spring to center crop if it looks too small). Sources downloaded only from Wikimedia Commons
(Blender titles, license re-verified via Commons API at download) and
Internet Archive items named in the research. Rights record:
`rights-evidence.md`. Poster JPG per series in `media/posters/`
(app still uses generated gradient/symbol art; posters are release
assets for future use).

## Hosting decision
- Cloudflare R2: **blocked** — API returns 403/code 10042 "Please enable
  R2 through the Cloudflare Dashboard" on account
  Deathcreationmachine@gmail.com's Account. Enabling may require a
  payment method; not done (no payment signup authorised).
- Fallback: GitHub Release assets on public DeathCreationMachine/drama-bite,
  tag `catalog-v1`, URL pattern
  `https://github.com/DeathCreationMachine/drama-bite/releases/download/catalog-v1/<episode>.mp4`
  (already baked into catalog.json). Free, range-request capable.
  Verify with: `curl -I -L -H "Range: bytes=0-1023" <url>` → 206.
- Long term: move to R2/Stream once enabled; only catalog URLs change.

## App changes (local, ready to push)
- `DramaBite/catalog.json` — placeholder sample series replaced with the
  6-series/45-episode starter catalog; real titles/genres/synopses/
  episode titles; durations from source segmentation; first 2 free.
- `DramaBite/ProfileView.swift` — Credits & Licenses screen (Profile →
  About) with per-title attribution, license links, source links and
  changes made; preview-build text updated.
- `PUBLISHING.md` — placeholder list updated (real catalog now; simulated
  ad, subscription products, legal URLs, non-US rights still open).
- `.github/workflows/catalog-build.yml` — optional Actions workflow that
  re-encodes from sources and publishes the `catalog-v1` release itself
  (push-triggered); useful if local upload is impractical.
- Secrets audit: no keys/tokens/passwords in app folder outside
  content-research. Simulated ad + VIP untouched. No version bump
  (workflow sets build = 100 + run number).

## Blockers (need parent's signed-in browser)
GitHub connector write is 403 ("Resource not accessible by integration")
on push_files; local gh CLI unauthenticated; no workflow-dispatch or
release-create tool. So these remain for the parent via GitHub web:
1. Create release `catalog-v1` on DeathCreationMachine/drama-bite and
   upload all 45 MP4s from `content-research/media/out/` + 6 poster JPGs
   from `content-research/media/posters/` (exact filenames matter —
   catalog.json URLs depend on them). OR push
   `.github/workflows/catalog-build.yml` + `.github/trigger-catalog`
   first and let Actions encode+publish the release (then local MP4s
   are just backup; durations in catalog.json still match).
2. Push changed files: DramaBite/catalog.json, DramaBite/ProfileView.swift,
   PUBLISHING.md, content-research/rights-evidence.md,
   content-research/starter-catalog-build.md (and the workflow above).
3. Run simulator compile-check workflow; fix errors if any (batch).
4. Run TestFlight workflow once (upload_to_testflight=true); build
   number = 100 + run number; verify in App Store Connect / TestFlight.
5. Range-request check one episode URL (206) before/after upload.

## What Abdulrahman should test
Install the new TestFlight build; For You feed should show Sintel first;
play free episodes 1–2 of a few series (check vertical crop/blurred-fill
look, audio, buffering); episode 3 should hit the simulated ad/VIP gate;
Profile → Credits & Licenses lists all six titles; Phantom Empire and
Mad Scientist episodes are longer/vintage — judge if they fit the app.
