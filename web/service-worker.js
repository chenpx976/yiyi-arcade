/* Build tool replaces these values using the complete exported release. */
const VERSION = '__VERSION__';
const RELEASED_AT = '__RELEASE_TIME__';
const ASSETS = __ASSETS__;
const BASE = new URL('./', self.location.href);
const PREFIX = `yiyi-arcade:${BASE.pathname}:`;
const CACHE = PREFIX + VERSION;
const urls = new Set(ASSETS.map(asset => new URL(asset.path, BASE).href));

const progress = {type: 'YIYI_UPDATE_PROGRESS', bytesLoaded: 0,
  totalBytes: ASSETS.reduce((sum, asset) => sum + asset.size, 0), phase: 'downloading'};
let lastReport = 0;
async function report(force = false) {
  if (!force && Date.now() - lastReport < 150) return;
  lastReport = Date.now();
  const windows = await self.clients.matchAll({type: 'window', includeUncontrolled: true});
  for (const client of windows) {
    const url = new URL(client.url);
    if (url.origin === BASE.origin && url.pathname.startsWith(BASE.pathname)) client.postMessage({...progress});
  }
}
self.addEventListener('install', event => {
  event.waitUntil((async () => {
    try {
      progress.bytesLoaded = 0; progress.phase = 'downloading';
      const cache = await caches.open(CACHE);
      await report(true);
      for (const asset of ASSETS) {
        const url = new URL(asset.path, BASE);
        // Read decoded bytes for accurate progress even when HTTP uses compression.
        // Verify before caching; installation cannot succeed with mixed release files.
        const response = await fetch(new Request(url, {cache: 'reload'}));
        if (!response.ok) throw new Error('Download failed');
        const reader = response.body.getReader();
        const bytes = new Uint8Array(asset.size);
        let length = 0;
        progress.phase = 'downloading';
        while (true) {
          const {done, value} = await reader.read();
          if (done) break;
          if (length + value.byteLength > asset.size) { await reader.cancel(); throw new Error('Release size mismatch'); }
          bytes.set(value, length); length += value.byteLength;
          progress.bytesLoaded += value.byteLength;
          await report();
        }
        progress.phase = 'verifying';
        await report(true);
        if (length !== asset.size) throw new Error('Release size mismatch');
        const digest = new Uint8Array(await crypto.subtle.digest('SHA-256', bytes));
        const integrity = 'sha256-' + btoa(String.fromCharCode(...digest));
        if (integrity !== asset.integrity) throw new Error('Release integrity mismatch');
        const headers = new Headers(response.headers);
        headers.delete('content-encoding'); headers.set('content-length', String(length));
        await cache.put(url.href, new Response(bytes, {status: response.status, statusText: response.statusText, headers}));
      }
      progress.phase = 'complete';
      await report(true);
    } catch (error) {
      progress.phase = 'error';
      await report(true);
      throw error;
    }
  })());
});
self.addEventListener('message', event => {
  if (event.data?.type === 'YIYI_UPDATE_PROGRESS') {
    event.source?.postMessage({...progress}); return;
  }
  if (event.data?.type === 'YIYI_RELEASE_INFO') {
    event.source?.postMessage({type: 'YIYI_RELEASE_INFO', releasedAt: RELEASED_AT, totalBytes: progress.totalBytes});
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
