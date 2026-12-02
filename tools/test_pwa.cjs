const fs = require('node:fs'), vm = require('node:vm'), assert = require('node:assert/strict');
const crypto = require('node:crypto');
const root = 'builds/web/';
const code = fs.readFileSync(root + 'index.service.worker.js', 'utf8');
const manifest = JSON.parse(fs.readFileSync(root + 'index.manifest.json'));
assert.equal(manifest.start_url, './'); assert.equal(manifest.scope, './');
assert.equal(manifest.display, 'standalone');
for (const size of ['192x192', '512x512']) assert.ok(manifest.icons.some(i => i.sizes === size));
for (const icon of manifest.icons) assert.ok(fs.existsSync(root + icon.src));
assert.match(fs.readFileSync(root + 'index.html', 'utf8'), /apple-touch-icon/);
const base = 'https://example.test/yiyi-arcade/';
const stores = new Map([['unrelated-cache', new Map()], ['yiyi-arcade:/yiyi-arcade/:old', new Map()]]);
let corrupt = false;
let online = true, claimed = false, skipped = false;
const progressEvents = [];
let windows = [{id: "one", url: base, postMessage: message => progressEvents.push(message)}];
const network = async request => {
  if (!online) throw new Error('offline');
  const path = new URL(typeof request === 'string' ? request : request.url).pathname.slice('/yiyi-arcade/'.length);
  const bytes = fs.readFileSync(root + path);
  if (corrupt) bytes[0] ^= 1;
  if (request.integrity) assert.equal(request.integrity, 'sha256-' + crypto.createHash('sha256').update(bytes).digest('base64'));
  return new Response(bytes);
};
const caches = {
  keys: async () => [...stores.keys()], delete: async key => stores.delete(key),
  async open(key) {
    if (!stores.has(key)) stores.set(key, new Map());
    const data = stores.get(key);
    return {
      async addAll(requests) {
        const responses = await Promise.all(requests.map(network));
        requests.forEach((request, i) => data.set(request.url, responses[i]));
      },
      async put(url, response) { data.set(String(url), response); },
      async match(url) { return data.get(String(url))?.clone(); }
    };
  }
};
const handlers = {};
vm.runInNewContext(code, {URL, Request, Response, Headers, Uint8Array, AbortController, crypto: crypto.webcrypto, btoa, caches, fetch: network, self: {
  location: {href: base + 'index.service.worker.js'},
  clients: {claim: async () => {claimed = true;}, matchAll: async () => windows},
  skipWaiting: async () => {skipped = true;},
  addEventListener: (name, fn) => handlers[name] = fn
}});
async function lifecycle(name) { let work; handlers[name]({waitUntil(p) {work = p;}}); await work; }
function get(path, mode = 'same-origin') {
  let response;
  handlers.fetch({request: {url: new URL(path, base).href, method: 'GET', mode}, respondWith(p) {response = p;}});
  return response;
}
(async () => {
  await lifecycle('install');
  assert.ok(progressEvents.some(p => p.bytesLoaded > 0 && p.phase === 'verifying'));
  assert.equal(progressEvents.at(-1).phase, 'complete');
  assert.equal(progressEvents.at(-1).bytesLoaded, progressEvents.at(-1).totalBytes);
  assert.ok(stores.has('yiyi-arcade:/yiyi-arcade/:old'), 'install must not delete active release');
  await lifecycle('activate'); assert.ok(claimed);
  assert.ok(stores.has('unrelated-cache')); assert.ok(!stores.has('yiyi-arcade:/yiyi-arcade/:old'));
  online = false;
  assert.match(await (await get('./', 'navigate')).text(), /快乐，即将开场/);
  assert.equal(await (await get('index.html?from=homescreen', 'navigate')).text(), fs.readFileSync(root + 'index.html', 'utf8'));
  assert.equal(await (await get('./#game=uno', 'navigate')).text(), fs.readFileSync(root + 'index.html', 'utf8'));
  assert.equal(await (await get('share.js')).text(), fs.readFileSync(root + 'share.js', 'utf8'));
  for (const path of ['index.js', 'index.pck', 'index.wasm', 'pwa.js', 'icon-192.png']) {
    const actual = Buffer.from(await (await get(path)).arrayBuffer());
    assert.ok(actual.equals(fs.readFileSync(root + path)), `offline bytes: ${path}`);
  }
  assert.equal(get('https://example.test/another-app/'), undefined, 'scope isolation');
  assert.equal(get('https://other.test/index.js'), undefined, 'origin isolation');
  const current = [...stores.keys()].find(key => key.startsWith('yiyi-arcade:'));
  stores.get(current).delete(base + 'index.html');
  assert.match(await (await get('./', 'navigate')).text(), /离线资源还未保存完整/);
  await assert.rejects(lifecycle('install'), /offline/, 'partial install must fail');
  online = true; corrupt = true;
  await assert.rejects(lifecycle('install'), /integrity mismatch/, 'mixed deployment must fail verification');
  assert.equal(progressEvents.at(-1).phase, 'error');
  corrupt = false;
  assert.equal(skipped, false, 'no automatic activation');
  let work, blocked = false;
  const source = {id: 'one', postMessage: () => {blocked = true;}};
  windows.push({id: 'two', url: base + '#game=uno'});
  handlers.message({data: {type: 'YIYI_APPLY_UPDATE'}, source, waitUntil(p) {work = p;}});
  await work; assert.ok(blocked); assert.equal(skipped, false);
  windows.pop();
  handlers.message({data: {type: 'YIYI_APPLY_UPDATE'}, source, waitUntil(p) {work = p;}});
  await work; assert.equal(skipped, true, 'single window explicit activation');
  console.log('PASS: manifest/icons, integrity, full offline boot assets, directory/query URLs, scope isolation, offline fallback, failed install, safe update cleanup.');
})();

// Offline browser registration can reject although the installed worker still runs.
(async () => {
  const notice = {hidden: true};
  vm.runInNewContext(fs.readFileSync('web/pwa.js', 'utf8'), {
    window: {addEventListener() {}}, document: {getElementById: () => notice}, setTimeout: () => 1, clearTimeout() {},
    navigator: {serviceWorker: {
      addEventListener() {}, register: async () => {throw new Error('offline');},
      getRegistration: async () => ({active: {}})
    }}
  });
  await new Promise(setImmediate);
  assert.equal(notice.textContent, '正在使用已保存的离线版本');
  console.log('PASS: offline registration failure retains installed-app status.');
})();

assert.equal(manifest.orientation, 'portrait');
{
  const events = {}, overlay = {hidden: true}, fields = new Map();
  const field = id => {if (!fields.has(id)) fields.set(id, {dataset: {}, addEventListener() {}, removeAttribute() {}}); return fields.get(id);};
  const viewport = {innerWidth: 390, innerHeight: 844, addEventListener: (name, fn) => events[name] = fn};
  vm.runInNewContext(fs.readFileSync('web/portrait.js', 'utf8'), {
    navigator: {maxTouchPoints: 5}, window: viewport, screen: {},
    document: {getElementById: id => id === 'rotate-device' ? overlay : field(id), addEventListener() {}}, setInterval() {}, location: {reload() {}}
  });
  assert.ok(overlay.hidden);
  viewport.innerWidth = 844; viewport.innerHeight = 390; events.resize();
  assert.equal(overlay.hidden, false);
  viewport.innerWidth = 834; viewport.innerHeight = 1194; events.resize();
  assert.ok(overlay.hidden);
  console.log('PASS: portrait manifest, unsupported-lock fallback, phone rotation, tablet portrait.');
}

(async () => {
  const events = {}, notice = {}, messages = [];
  let reloads = 0, failure = false, now = 1000;
  const registration = {
    active: {}, waiting: null, installing: null, addEventListener() {},
    async update() { if (failure) throw new Error('offline'); }
  };
  const window = {addEventListener() {}, location: {reload() {reloads++;}}};
  vm.runInNewContext(fs.readFileSync('web/pwa.js', 'utf8'), {
    Date: {now: () => now}, window, document: {getElementById: () => notice}, setTimeout: () => 1, clearTimeout() {},
    navigator: {serviceWorker: {
      controller: {}, addEventListener: (name, fn) => events[name] = fn,
      register: async () => registration, getRegistration: async () => registration
    }}
  });
  await new Promise(setImmediate);
  await window.YiyiUpdate.check();
  assert.equal(JSON.parse(window.YiyiUpdate.state()).status, 'current');
  failure = true; await window.YiyiUpdate.check();
  assert.equal(JSON.parse(window.YiyiUpdate.state()).status, 'error');
  failure = false;
  registration.installing = {};
  events.message({source: registration.installing, data: {type: 'YIYI_UPDATE_PROGRESS', bytesLoaded: 0, totalBytes: 0, phase: 'preparing'}});
  assert.equal(JSON.parse(window.YiyiUpdate.state()).progress, 0);
  assert.match(JSON.parse(window.YiyiUpdate.state()).message, /校验本地资源/);
  now = 2000;
  events.message({source: registration.installing, data: {type: 'YIYI_UPDATE_PROGRESS', bytesLoaded: 50, totalBytes: 100, phase: 'downloading', totalPackages: 3, remainingPackages: 2}});
  assert.equal(JSON.parse(window.YiyiUpdate.state()).bytesPerSecond, 50);
  assert.equal(JSON.parse(window.YiyiUpdate.state()).totalPackages, 3);
  assert.equal(JSON.parse(window.YiyiUpdate.state()).remainingPackages, 2);
  now = 4500;
  assert.equal(JSON.parse(window.YiyiUpdate.state()).bytesPerSecond, 0, 'stalled transfer clears stale speed');
  assert.equal(JSON.parse(window.YiyiUpdate.state()).progress, 50);
  assert.equal(JSON.parse(window.YiyiUpdate.state()).status, 'downloading');
  events.message({source: registration.active, data: {type: 'YIYI_UPDATE_PROGRESS', bytesLoaded: 10, totalBytes: 100}});
  assert.equal(JSON.parse(window.YiyiUpdate.state()).progress, 50, 'ignore other worker');
  events.message({source: registration.installing, data: {type: 'YIYI_UPDATE_PROGRESS', bytesLoaded: 100, totalBytes: 100, phase: 'verifying'}});
  assert.equal(JSON.parse(window.YiyiUpdate.state()).progress, 99, 'not complete before verified installation');
  assert.equal(JSON.parse(window.YiyiUpdate.state()).bytesPerSecond, 0, 'verification is not downloading');
  events.message({source: registration.installing, data: {type: 'YIYI_UPDATE_PROGRESS', bytesLoaded: 100, totalBytes: 100, phase: 'error'}});
  registration.installing = null;
  registration.waiting = {postMessage: message => messages.push(message)};
  await window.YiyiUpdate.check();
  assert.equal(JSON.parse(window.YiyiUpdate.state()).status, 'ready');
  assert.equal(JSON.parse(window.YiyiUpdate.state()).progress, 100);
  registration.installing = {};
  await window.YiyiUpdate.check();
  assert.equal(JSON.parse(window.YiyiUpdate.state()).status, 'downloading', 'new install takes priority over older waiting release');
  events.message({source: registration.installing, data: {type: 'YIYI_UPDATE_PROGRESS', bytesLoaded: 30, totalBytes: 100, phase: 'error'}});
  registration.installing = null;
  await window.YiyiUpdate.check();
  const currentVersion = JSON.parse(window.YiyiUpdate.state()).currentVersion;
  events.message({source: registration.waiting, data: {type: 'YIYI_RELEASE_INFO', releasedAt: '2026-12-01 12:34:56'}});
  assert.equal(JSON.parse(window.YiyiUpdate.state()).availableVersion, '2026-12-01 12:34:56');
  assert.equal(JSON.parse(window.YiyiUpdate.state()).currentVersion, currentVersion);
  events.controllerchange(); assert.equal(reloads, 0);
  window.YiyiUpdate.apply(); assert.equal(messages.at(-1).type, 'YIYI_APPLY_UPDATE');
  events.message({data: {type: 'YIYI_UPDATE_BLOCKED'}});
  assert.equal(JSON.parse(window.YiyiUpdate.state()).status, 'ready');
  events.controllerchange(); assert.equal(reloads, 0);
  window.YiyiUpdate.apply(); events.controllerchange(); assert.equal(reloads, 1);
  console.log('PASS: manual check, offline retry, update readiness, explicit reload and other-window protection.');
})();

{
  const runtime = fs.readFileSync(root + 'pwa.js', 'utf8');
  const release = runtime.match(/currentVersion: '([^']+)'/)[1];
  assert.match(release, /^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}$/);
  assert.ok(code.includes(`const RELEASED_AT = '${release}'`));
  assert.ok(!runtime.includes('__RELEASE_TIME__'));
  console.log('PASS: release timestamp embedded consistently in page and worker.');
}

// Independent releases: unchanged and legacy entries must cost zero network bytes.
(async () => {
  const scope = 'https://example.test/delta/';
  const prefix = 'yiyi-arcade:/delta/:';
  const local = new Map();
  const cacheAPI = {
    keys: async () => [...local.keys()], delete: async key => local.delete(key),
    async open(key) {
      if (!local.has(key)) local.set(key, new Map());
      const entries = local.get(key);
      return {match: async url => entries.get(String(url))?.clone(),
        put: async (url, response) => entries.set(String(url), response.clone())};
    }
  };
  let downloads = [], fail = false;
  const bodies = {'engine.wasm': 'stable engine', 'game.pck': 'new game', 'icon.png': 'stable icon'};
  const assets = Object.entries(bodies).map(([path, body]) => ({path, size: Buffer.byteLength(body), integrity: 'sha256-' + crypto.createHash('sha256').update(body).digest('base64')}));
  const legacy = await cacheAPI.open(prefix + 'legacy');
  await legacy.put(scope + 'engine.wasm', new Response(bodies['engine.wasm']));
  await legacy.put(scope + 'icon.png', new Response(bodies['icon.png']));
  await legacy.put(scope + 'game.pck', new Response('old game'));
  const unrelated = await cacheAPI.open('other-site');
  await unrelated.put(scope + 'game.pck', new Response(bodies['game.pck']));
  function worker(version) {
    const handlers = {}, events = [];
    vm.runInNewContext(fs.readFileSync('web/service-worker.js','utf8').replace('__VERSION__',version).replace('__RELEASE_TIME__','2026-12-01 12:00:00').replace('__ASSETS__',JSON.stringify(assets)), {
      URL, Request, Response, Headers, Uint8Array, AbortController, btoa, crypto: crypto.webcrypto, caches: cacheAPI,
      fetch: async request => {const path = new URL(request.url).pathname.split('/').at(-1); downloads.push(path); if(fail) throw Error('offline'); return new Response(bodies[path]);},
      self: {location: {href: scope+'index.service.worker.js'},addEventListener: (name,fn)=>handlers[name]=fn,
        clients: {matchAll: async()=>[{url:scope,postMessage: message=>events.push(message)}],claim:async()=>{}},skipWaiting:async()=>{}}
    });
    const run = async name => {let work;handlers[name]({waitUntil(p){work=p;}});await work;};
    return {run,events,handlers};
  }
  const first = worker('v2'); await first.run('install');
  assert.deepEqual(downloads,['game.pck'],'only changed file downloads; unrelated caches excluded');
  assert.equal(first.events.at(-1).totalBytes,Buffer.byteLength(bodies['game.pck']));
  assert.equal(first.events.at(-1).totalPackages,1);
  assert.equal(first.events.at(-1).remainingPackages,0);
  assert.equal(first.events.at(-1).reusedBytes,Buffer.byteLength(bodies['engine.wasm']+bodies['icon.png']));
  assert.equal(await (await legacy.match(scope+'game.pck')).text(),'old game','active cache never mutated');
  downloads=[]; fail=true;
  const second=worker('v3'); await second.run('install');
  assert.deepEqual(downloads,[],'unchanged release can install fully offline');
  assert.equal(second.events.at(-1).totalBytes,0);
  assert.equal(second.events.at(-1).totalPackages,0);
  assert.equal(second.events.at(-1).remainingPackages,0);
  await second.run('activate');
  assert.ok(local.has('other-site')); assert.ok(!local.has(prefix+'legacy'));
  // Worker restart must retain the actual update size, not the full app size.
  const restarted=worker('v3'); let work,info;
  restarted.handlers.message({data:{type:'YIYI_RELEASE_INFO'},source:{postMessage:value=>info=value},waitUntil(p){work=p;}});
  await work; assert.equal(info.totalBytes,0); assert.equal(info.totalPackages,0); assert.equal(info.remainingPackages,0); assert.ok(info.reusedBytes>0);
  const active = await cacheAPI.open(prefix+'v3');
  await active.put(scope+'icon.png',new Response('broken icon'));
  downloads=[]; fail=false;
  const repair=worker('v4'); await repair.run('install');
  assert.deepEqual(downloads,['icon.png'],'corrupt cached bytes re-download');
  await repair.run('activate');
  local.get(prefix+'v4').delete(scope+'engine.wasm');
  downloads=[]; fail=true;
  await assert.rejects(worker('v5').run('install'),/offline/);
  assert.ok(local.has(prefix+'v4'),'failed update preserves active cache');
  assert.equal(await (await (await cacheAPI.open(prefix+'v4')).match(scope+'game.pck')).text(),bodies['game.pck']);
  downloads=[]; fail=false;
  await worker('v5').run('install');
  assert.deepEqual(downloads,['engine.wasm'],'retry reuses verified files in partial candidate');
  console.log('PASS: incremental downloads, legacy cache migration, zero-byte update, persisted totals, corrupt cache repair, failed update and retry.');
})();
