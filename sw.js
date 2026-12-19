const CACHE = "tt-mr223";
const ASSETS = ["./", "./index.html", "./config.js", "./supabase.min.js", "./manifest.webmanifest", "./icon-192.png", "./icon-512.png", "./apple-touch-icon.png", "./icon-maskable-512.png", "./emblem.png", "./favicon.png", "./privacy.html", "./download.html"];
self.addEventListener("install", (e) => e.waitUntil(caches.open(CACHE).then((c) => c.addAll(ASSETS.map((a) => new Request(a, { cache: "no-cache" })))).then(() => self.skipWaiting())));
self.addEventListener("activate", (e) => e.waitUntil(caches.keys().then((ks) => Promise.all(ks.filter((k) => k !== CACHE).map((k) => caches.delete(k)))).then(() => self.clients.claim())));
self.addEventListener("fetch", (e) => {
  const u = new URL(e.request.url);
  if (e.request.method !== "GET" || u.origin !== self.location.origin) return;
  const req = e.request.mode === "navigate" || /\.(html|js|webmanifest)$|\/$/.test(u.pathname) ? new Request(e.request.url, { cache: "no-cache", credentials: "same-origin" }) : e.request;   // always ask GitHub for the newest page (no old copy from the browser cache)
  e.respondWith(fetch(req).then((r) => { if (r.ok) { const c = r.clone(); caches.open(CACHE).then((x) => x.put(e.request, c)).catch(() => {}); } return r; }).catch(() => caches.match(e.request)));
});
