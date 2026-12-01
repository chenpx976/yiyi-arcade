/* Build tool replaces these values using the complete exported release. */
const VERSION = '__VERSION__';
const RELEASED_AT = '__RELEASE_TIME__';
const ASSETS = __ASSETS__;
const BASE = new URL('./', self.location.href);
const PREFIX = `yiyi-arcade:${BASE.pathname}:`;
const CACHE = PREFIX + VERSION;
const urls = new Set(ASSETS.map(asset => new URL(asset.path, BASE).href));

const PROGRESS_URL = new URL('__update_progress__', BASE).href;
const progress = {type: 'YIYI_UPDATE_PROGRESS', bytesLoaded: 0,
  totalBytes: 0, reusedBytes: 0, totalPackages: 0, remainingPackages: 0, phase: 'preparing'};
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
async function integrityOf(bytes) {
  const digest = new Uint8Array(await crypto.subtle.digest('SHA-256', bytes));
  return 'sha256-' + btoa(String.fromCharCode(...digest));
}
async function reusable(asset, sources) {
  const url = new URL(asset.path, BASE).href;
  for (const source of sources) {
    const response = await source.match(url);
    if (!response?.ok) continue;
    // Hash the actual cached body, including caches made by older app versions.
    // A stale or damaged entry must never be promoted into a new release.
    const bytes = await response.clone().arrayBuffer();
    if (bytes.byteLength === asset.size && await integrityOf(bytes) === asset.integrity) return response;
  }
  return null;
}
self.addEventListener('install', event => {
  event.waitUntil((async () => {
    try {
      Object.assign(progress, {bytesLoaded: 0, totalBytes: 0, reusedBytes: 0, totalPackages: 0, remainingPackages: 0, phase: 'preparing'});
      const cache = await caches.open(CACHE);
      await report(true);
      const keys = (await caches.keys()).filter(key => key.startsWith(PREFIX));
      const sources = await Promise.all([CACHE, ...keys.filter(key => key !== CACHE).reverse()].map(key => caches.open(key)));
      const downloads = [];
      for (const asset of ASSETS) {
        const cached = await reusable(asset, sources);
        if (cached) {
          await cache.put(new URL(asset.path, BASE).href, cached);
          progress.reusedBytes += asset.size;
        } else {
          downloads.push(asset);
        }
        await report();
      }
      progress.totalBytes = downloads.reduce((sum, asset) => sum + asset.size, 0);
      progress.totalPackages = downloads.filter(asset => asset.path.endsWith('.pck')).length;
      progress.remainingPackages = progress.totalPackages;
      progress.phase = 'downloading';
      await report(true);
      const controller = new AbortController();
      let next = 0, transfersRemaining = downloads.length, failure = null;
      async function download(asset) {
        const url = new URL(asset.path, BASE);
        // Read decoded bytes for accurate progress even when HTTP uses compression.
        // Verify before caching; installation cannot succeed with mixed release files.
        const response = await fetch(new Request(url, {cache: 'reload', signal: controller.signal}));
        if (!response.ok) throw new Error('Download failed');
        const reader = response.body.getReader();
        const bytes = new Uint8Array(asset.size);
        let length = 0;
        while (true) {
          const {done, value} = await reader.read();
          if (done) break;
          if (length + value.byteLength > asset.size) { await reader.cancel(); throw new Error('Release size mismatch'); }
          bytes.set(value, length); length += value.byteLength;
          progress.bytesLoaded += value.byteLength;
          await report();
        }
        transfersRemaining--;
        if (transfersRemaining === 0) progress.phase = 'verifying';
        await report(true);
        if (length !== asset.size) throw new Error('Release size mismatch');
        if (controller.signal.aborted) throw new Error('Download cancelled');
        const integrity = await integrityOf(bytes);
        if (controller.signal.aborted) throw new Error('Download cancelled');
        if (integrity !== asset.integrity) throw new Error('Release integrity mismatch');
        const headers = new Headers(response.headers);
        headers.delete('content-encoding'); headers.set('content-length', String(length));
        await cache.put(url.href, new Response(bytes, {status: response.status, statusText: response.statusText, headers}));
        if (asset.path.endsWith('.pck')) progress.remainingPackages--;
        await report(true);
      }
      // Each slot includes streaming, verification and cache writes, bounding both
      // network concurrency and the number of complete package buffers in memory.
      async function slot() {
        while (!failure && next < downloads.length) {
          const asset = downloads[next++];
          try { await download(asset); }
          catch (error) {
            if (!failure) { failure = error; controller.abort(); }
          }
        }
      }
      await Promise.all(Array.from({length: Math.min(3, downloads.length)}, slot));
      // All slots must settle before reporting failure or completion. A late hash
      // or cache write must never turn a failed installation into a ready release.
      if (failure) throw failure;
      progress.phase = 'complete';
      await cache.put(PROGRESS_URL, new Response(JSON.stringify(progress)));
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
    event.waitUntil((async () => {
      const saved = await (await caches.open(CACHE)).match(PROGRESS_URL);
      const completed = saved ? await saved.json() : progress;
      event.source?.postMessage({type: 'YIYI_RELEASE_INFO', releasedAt: RELEASED_AT,
        totalBytes: completed.totalBytes, reusedBytes: completed.reusedBytes,
        totalPackages: completed.totalPackages || 0, remainingPackages: completed.remainingPackages || 0});
    })());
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
