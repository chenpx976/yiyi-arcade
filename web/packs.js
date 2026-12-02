(() => {
  'use strict';
  const t = source => window.YiyiLocale?.t(source) ?? source;
  let manifest, engine, cache, active = 0, background = false, priority = new Set(), booting = true;
  const records = new Map(), mounted = new Set();
  let runtimeReady = Promise.resolve();
  function publish() { window.dispatchEvent(new Event('yiyi-packs-progress')); }
  function state(game) {
    const ids = game ? manifest.games[game] || [] : [...records.keys()];
    const selected = ids.map(id => records.get(id));
    const remaining = selected.filter(record => record.phase !== 'downloaded');
    const failed = remaining.filter(record => record.phase === 'error').length;
    const inFlight = remaining.some(record => ['queued', 'downloading', 'installing'].includes(record.phase));
    const phase = !remaining.length ? (game && !ids.every(id => mounted.has(id)) ? 'initializing' : 'ready')
      : failed && (game || !inFlight) ? 'error' : 'downloading';
    const now = Date.now();
    const rate = selected.reduce((sum, record) => {
      const first = record.samples[0], last = record.samples.at(-1);
      return sum + (first && last.time > first.time && now - record.lastByteAt < 2000 ? Math.max(0, (last.bytes - first.bytes) * 1000 / (last.time - first.time)) : 0);
    }, 0);
    return {phase, bytesLoaded: selected.reduce((sum, r) => sum + r.loaded, 0), totalBytes: selected.reduce((sum, r) => sum + r.pack.size, 0),
      totalPackages: selected.length, remainingPackages: remaining.filter(record => record.phase !== 'installing').length, failedPackages: failed, bytesPerSecond: phase === 'ready' ? 0 : rate,
      installed: [...mounted], message: t(failed ? '部分游戏下载未完成，点击游戏可重试。' : '其他游戏正在下载，可以继续游玩。')};
  }
  async function verified(record) {
    const {pack} = record, url = new URL(pack.path, location.href);
    const hash = async bytes => [...new Uint8Array(await crypto.subtle.digest('SHA-256', bytes))].map(n => n.toString(16).padStart(2, '0')).join('');
    try {
      const cached = await cache?.match(url.href);
      if (cached) {
        const bytes = await cached.arrayBuffer();
        if (bytes.byteLength === pack.size && await hash(bytes) === pack.sha256) return bytes;
      }
    } catch (_) {}
    const controller = new AbortController();
    let timeout;
    function heartbeat() { clearTimeout(timeout); timeout = setTimeout(() => controller.abort(), 30000); }
    heartbeat();
    try {
      const response = await fetch(url, {cache: 'no-cache', signal: controller.signal});
      if (!response.ok) throw new Error('Resource request failed: ' + pack.id);
      const reader = response.body.getReader(), bytes = new Uint8Array(pack.size);
      let offset = 0;
      while (true) {
        const {done, value} = await reader.read();
        if (done) break;
        heartbeat();
        if (offset + value.length > bytes.length) { await reader.cancel(); throw new Error('Resource size mismatch'); }
        bytes.set(value, offset); offset += value.length;
        record.loaded = offset;
        const now = Date.now(); record.lastByteAt = now;
        record.samples.push({time: now, bytes: offset});
        while (record.samples.length > 1 && record.samples[1].time < now - 2000) record.samples.shift();
        publish();
      }
      if (offset !== pack.size || await hash(bytes) !== pack.sha256) throw new Error('Resource integrity mismatch');
      try { await cache?.put(url.href, new Response(bytes, {headers: {'Content-Type': 'application/octet-stream'}})); } catch (_) {}
      return bytes.buffer;
    } finally { clearTimeout(timeout); }
  }
  async function download(record) {
    active++; record.phase = 'downloading'; record.loaded = 0; record.samples = [{time: Date.now(), bytes: 0}]; publish();
    let bytes;
    try {
      bytes = await verified(record);
      record.loaded = record.pack.size; record.phase = 'installing';
    } catch (error) { record.phase = 'error'; record.error = String(error); }
    finally { active--; publish(); pump(); }
    if (record.phase === 'error') return;
    try {
      await runtimeReady;
      engine.copyToFS('/' + record.pack.path, bytes);
      record.phase = 'downloaded';
    } catch (error) { record.phase = 'error'; record.error = String(error); }
    finally { publish(); pump(); }
  }
  function pump() {
    const queued = [...records.values()].filter(r => r.phase === 'queued');
    const urgent = queued.filter(r => priority.has(r.pack.id));
    while (active < 3 && urgent.length) download(urgent.shift());
    if (background && active < 2) {
      for (const record of queued) {
        if (active >= 2) break;
        if (record.phase === 'queued') download(record);
      }
    }
    if (background && [...records.values()].every(r => r.phase === 'downloaded')) window.dispatchEvent(new Event('yiyi-packs-complete'));
  }
  function wait(ids) {
    return new Promise((resolve, reject) => {
      function check() {
        const failed = ids.map(id => records.get(id)).find(r => r.phase === 'error');
        if (failed || ids.every(id => records.get(id).phase === 'downloaded')) {
          window.removeEventListener('yiyi-packs-progress', check);
          if (failed) reject(new Error(failed.error)); else resolve();
        }
      }
      window.addEventListener('yiyi-packs-progress', check); check();
    });
  }
  window.YiyiPacks = {
    async configure(data, runtime) {
      manifest = data; engine = runtime;
      for (const pack of data.packs) records.set(pack.id, {pack, phase: 'queued', loaded: 0, samples: [], lastByteAt: 0});
      const base = new URL('./', location.href);
      try { cache = await caches.open(`yiyi-arcade:${base.pathname}:staging`); } catch (_) { cache = null; }
    },
    async boot(ready) { runtimeReady = ready; priority = new Set(manifest.boot); pump(); await wait(manifest.boot); booting = false; },
    startBackground() { background = true; priority.clear(); pump(); },
    request(game) {
      if (!manifest.games[game] || booting) return;
      priority = new Set(manifest.games[game]);
      for (const id of priority) { const record = records.get(id); if (record.phase === 'error') record.phase = 'queued'; }
      pump();
    },
    downloaded: id => records.get(id)?.phase === 'downloaded',
    mountFailed: id => { const record = records.get(id); record.phase = 'error'; record.error = 'Resource mount failed: ' + id; publish(); },
    mounted: id => { mounted.add(id); },
    state,
    complete: () => manifest && [...records.values()].every(r => r.phase === 'downloaded'),
  };
})();
