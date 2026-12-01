/* Build tool replaces these values using the complete exported release. */
const VERSION = '__VERSION__';
const RELEASED_AT = '__RELEASE_TIME__';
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
self.addEventListener('message', event => {
  if (event.data?.type === 'YIYI_RELEASE_INFO') {
    event.source?.postMessage({type: 'YIYI_RELEASE_INFO', releasedAt: RELEASED_AT});
    return;
  }
  if (event.data?.type !== 'YIYI_APPLY_UPDATE' || !event.source) return;
  event.waitUntil((async () => {
    const windows = await self.clients.matchAll({type: 'window', includeUncontrolled: true});
    const own = windows.filter(client => new URL(client.url).origin === BASE.origin && new URL(client.url).pathname.startsWith(BASE.pathname));
    // Never interrupt a game running in another tab or installed window.
    if (own.length !== 1 || own[0].id !== event.source.id) {
      event.source.postMessage({type: 'YIYI_UPDATE_BLOCKED'}); return;
    }
    await self.skipWaiting();
  })());
});
self.addEventListener('activate', event => {
  // Activation is automatic after all windows close, or explicitly requested from settings.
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
