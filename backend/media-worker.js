// DramaBite media proxy.
//
// Why: episodes are hosted as GitHub Release assets (free), but GitHub
// serves them as Content-Type: application/octet-stream with
// Content-Disposition: attachment, which AVPlayer on iOS refuses to play.
// This worker streams the same files with video/mp4 (image/jpeg for
// posters), forwards Range requests (206 + Content-Range), and strips
// Content-Disposition. Only catalog-v1 / ai-v1 filenames are proxied —
// no open proxy.

const UPSTREAM =
  "https://github.com/DeathCreationMachine/drama-bite/releases/download/";
const FILE_RE = /^\/(catalog-v1|ai-v1)\/([a-z0-9][a-z0-9-]*\.(mp4|jpg))$/;

export default {
  async fetch(request) {
    if (request.method !== "GET" && request.method !== "HEAD") {
      return new Response("Method not allowed", { status: 405 });
    }
    const url = new URL(request.url);
    const match = url.pathname.match(FILE_RE);
    if (!match) return new Response("Not found", { status: 404 });
    const [, tag, filename, ext] = match;

    const headers = {};
    const range = request.headers.get("Range");
    if (range) headers["Range"] = range;

    // Manual redirect: forwarding Range through GitHub's 302 to the signed
    // Azure URL returns 404; fetching the Location directly with Range
    // returns a proper 206 (same as curl -L).
    let upstream = await fetch(UPSTREAM + tag + "/" + filename, {
      method: request.method,
      headers,
      redirect: "manual",
    });
    const location = upstream.headers.get("Location");
    if (upstream.status >= 300 && upstream.status < 400 && location) {
      upstream = await fetch(location, { method: request.method, headers });
    }

    const out = new Headers();
    out.set("Content-Type", ext === "mp4" ? "video/mp4" : "image/jpeg");
    out.set("Accept-Ranges", "bytes");
    out.set("Cache-Control", "public, max-age=86400");
    for (const h of ["Content-Range", "Content-Length", "ETag", "Last-Modified"]) {
      const v = upstream.headers.get(h);
      if (v) out.set(h, v);
    }
    return new Response(request.method === "HEAD" ? null : upstream.body, {
      status: upstream.status,
      headers: out,
    });
  },
};
