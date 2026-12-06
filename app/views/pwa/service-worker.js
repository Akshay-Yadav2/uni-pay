// NYU Pay service worker. Balances and payments must always be live, so pages and API
// responses are never cached: only the offline page and the app icons are, and the
// offline page is shown when a page can't be reached at all.
const CACHE = "nyu-pay-v1"
const OFFLINE_URL = "/offline.html"
const PRECACHE = [ OFFLINE_URL, "/icons/icon-192.png", "/icons/icon-512.png" ]

self.addEventListener("install", (event) => {
  event.waitUntil(caches.open(CACHE).then((cache) => cache.addAll(PRECACHE)))
  self.skipWaiting()
})

self.addEventListener("activate", (event) => {
  event.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(keys.filter((key) => key !== CACHE).map((key) => caches.delete(key))))
      .then(() => self.clients.claim())
  )
})

self.addEventListener("fetch", (event) => {
  const { request } = event
  if (request.method !== "GET") return

  if (request.mode === "navigate") {
    event.respondWith(fetch(request).catch(() => caches.match(OFFLINE_URL)))
    return
  }

  const url = new URL(request.url)
  if (url.origin === self.location.origin && url.pathname.startsWith("/icons/")) {
    event.respondWith(caches.match(request).then((cached) => cached || fetch(request)))
  }
})
