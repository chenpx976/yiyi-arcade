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
let online = true, claimed = false;
const network = async request => {
  if (!online) throw new Error('offline');
  const path = new URL(typeof request === 'string' ? request : request.url).pathname.slice('/yiyi-arcade/'.length);
  const bytes = fs.readFileSync(root + path);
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
      async match(url) { return data.get(String(url))?.clone(); }
    };
  }
};
const handlers = {};
vm.runInNewContext(code, {URL, Request, caches, fetch: network, self: {
  location: {href: base + 'index.service.worker.js'},
  clients: {claim: async () => {claimed = true;}},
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
  assert.ok(!code.includes('self.skipWaiting('), 'updates must not interrupt a game');
  console.log('PASS: manifest/icons, integrity, full offline boot assets, directory/query URLs, scope isolation, offline fallback, failed install, safe update cleanup.');
})();

// Offline browser registration can reject although the installed worker still runs.
(async () => {
  const notice = {hidden: true};
  vm.runInNewContext(fs.readFileSync('web/pwa.js', 'utf8'), {
    document: {getElementById: () => notice}, setTimeout: () => 1, clearTimeout() {},
    navigator: {serviceWorker: {
      register: async () => {throw new Error('offline');},
      getRegistration: async () => ({active: {}})
    }}
  });
  await new Promise(setImmediate);
  assert.equal(notice.textContent, '正在使用已保存的离线版本');
  console.log('PASS: offline registration failure retains installed-app status.');
})();

assert.equal(manifest.orientation, 'portrait');
{
  const events = {}, overlay = {hidden: true};
  const viewport = {innerWidth: 390, innerHeight: 844, addEventListener: (name, fn) => events[name] = fn};
  vm.runInNewContext(fs.readFileSync('web/portrait.js', 'utf8'), {
    navigator: {maxTouchPoints: 5}, window: viewport, screen: {},
    document: {getElementById: () => overlay, addEventListener() {}}
  });
  assert.ok(overlay.hidden);
  viewport.innerWidth = 844; viewport.innerHeight = 390; events.resize();
  assert.equal(overlay.hidden, false);
  viewport.innerWidth = 834; viewport.innerHeight = 1194; events.resize();
  assert.ok(overlay.hidden);
  console.log('PASS: portrait manifest, unsupported-lock fallback, phone rotation, tablet portrait.');
}
