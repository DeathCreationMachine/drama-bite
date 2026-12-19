# DramaBite backend

## media-worker.js — episode media proxy (live)

- URL: https://dramabite-media.abdulrahman-apps.workers.dev/catalog-v1/<file>.mp4
- Why: episodes live as GitHub Release assets (`catalog-v1` tag, free), but
  GitHub serves them as `application/octet-stream` + `Content-Disposition:
  attachment`, which AVPlayer refuses — build 102 played nothing. This
  Cloudflare Worker (free tier, user's existing account) streams the same
  files as `video/mp4` / `image/jpeg`, forwards Range (206), strips the
  disposition header. Only `catalog-v1/<safe-name>.(mp4|jpg)` is proxied.
- Note: Range must be fetched from GitHub's redirect Location directly;
  forwarding it through the 302 returns 404 from the signed Azure URL.
- Redeploy: Cloudflare connector `execute` PUT
  `/accounts/{accountId}/workers/scripts/dramabite-media` (multipart,
  main_module worker.js) + POST `.../subdomain` {enabled:true}.
- Long term: move to R2/Stream + HLS once R2 is enabled (see PUBLISHING.md).
