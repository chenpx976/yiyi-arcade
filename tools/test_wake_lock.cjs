const fs = require('node:fs'), vm = require('node:vm'), assert = require('node:assert/strict');
const code = fs.readFileSync('web/wake-lock.js', 'utf8');
const flush = () => new Promise(setImmediate);
function setup(supported = true) {
  const handlers = {}, requests = [];
  const document = {visibilityState: 'visible', addEventListener: (n, fn) => handlers[n] = fn};
  const navigator = supported ? {wakeLock: {request(type) {
    assert.equal(type, 'screen');
    return new Promise((resolve, reject) => requests.push({resolve, reject}));
  }}} : {};
  vm.runInNewContext(code, {document, navigator, window: {addEventListener: (n, fn) => handlers[n] = fn}});
  return {document, handlers, requests};
}
function sentinel() {
  let onRelease;
  return {released: false, addEventListener(n, fn) {onRelease = fn;}, async release() {
    this.released = true;
    if (onRelease) onRelease();
  }};
}
(async () => {
  setup(false);
  const s = setup();
  assert.equal(s.requests.length, 1);
  s.handlers.pointerdown(); s.handlers.pageshow();
  assert.equal(s.requests.length, 1, 'coalesce pending requests');
  const first = sentinel(); s.requests[0].resolve(first); await flush();
  s.handlers.pointerdown(); assert.equal(s.requests.length, 1);
  s.document.visibilityState = 'hidden'; s.handlers.visibilitychange(); await flush();
  assert.ok(first.released);
  s.document.visibilityState = 'visible'; s.handlers.visibilitychange();
  assert.equal(s.requests.length, 2);
  s.requests[1].reject(new Error('Power saving')); await flush();
  s.handlers.pointerdown(); assert.equal(s.requests.length, 3);
  s.handlers.pagehide();
  const late = sentinel(); s.requests[2].resolve(late); await flush();
  assert.ok(late.released, 'release a request completing after pagehide');
  s.handlers.pageshow(); assert.equal(s.requests.length, 4);
  const restored = sentinel(); s.requests[3].resolve(restored); await flush();
  await restored.release(); s.handlers.keydown();
  assert.equal(s.requests.length, 5, 'retry after system release on next interaction');
  assert.match(fs.readFileSync('web/loading.html', 'utf8'), /src="wake-lock.js" defer/);
  if (fs.existsSync('builds/web/wake-lock.js')) {
    assert.equal(fs.readFileSync('builds/web/wake-lock.js', 'utf8'), code);
    assert.match(fs.readFileSync('builds/web/index.service.worker.js', 'utf8'), /wake-lock\.js/);
  }
  console.log('PASS: automatic wake lock, request deduplication, background release, foreground restore, denial retry, late completion and unsupported browsers.');
})();
