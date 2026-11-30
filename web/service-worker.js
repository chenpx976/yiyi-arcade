/* Build tool replaces these values using the complete exported release. */
const VERSION = '__VERSION__';
const ASSETS = __ASSETS__;
const BASE = new URL('./', self.location.href);
const PREFIX = `yiyi-arcade:${BASE.pathname}:`;
const CACHE = PREFIX + VERSION;
const urls = new Set(ASSETS.map(asset => new URL(asset.path, BASE).href));

self.addEventListener('install', event => {
  // One atomic precache: a partial download must never replace a working release.
  // Integrity checks reject mixed files if a deployment changes mid-download.
  event.waitUntil(caches.open(CACHE).then(cache => cache.addAll(ASSETS.map(asset =>
    new Request(new URL(asset.path, BASE), {cache: 'reload', integrity: asset.integrity})
  ))));
});
self.addEventListener('activate', event => {
  // No skipWaiting: keep the current release until all its windows are closed.
  event.waitUntil(caches.keys().then(keys => Promise.all(keys
    .filter(key => key.startsWith(PREFIX) && key !== CACHE)
    .map(key => caches.delete(key)))).then(() => self.clients.claim()));
});
self.addEventListener('fetch', event => {
  if (event.request.method !== 'GET') return;
  const url = new URL(event.request.url);
  if (url.origin !== BASE.origin || !url.pathname.startsWith(BASE.pathname)) return;
  if (url.pathname === BASE.pathname) url.pathname += 'index.html';
  url.search = ''; url.hash = '';
  if (!urls.has(url.href)) return;
  event.respondWith((async () => {
    const cache = await caches.open(CACHE);
    const cached = await cache.match(url.href);
    if (cached) return cached;
    try { return await fetch(event.request); }
    catch (error) {
      if (event.request.mode === 'navigate') return await cache.match(new URL('index.offline.html', BASE).href);
      throw error;
    }
  })());
});
