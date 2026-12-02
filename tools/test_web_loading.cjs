const fs = require('node:fs'), vm = require('node:vm'), assert = require('node:assert/strict');
const html = fs.readFileSync('builds/web/index.html', 'utf8');
const manifest = JSON.parse(fs.readFileSync('builds/web/packs.json', 'utf8'));
const code = html.match(/<script>\s*([\s\S]*?)<\/script>/)[1];
const tick = () => new Promise(setImmediate);
function setup(mode) {
 const elements = new Map(), events = {}, intervals = new Map();
 let script, resolve, reject, options, reloaded = false, now = 0, intervalId = 0, startCalls = 0, bootDone, bootReject, background = false;
 const packs = manifest.packs.filter(p => manifest.boot.includes(p.id));
 const progress = {phase: 'downloading', bytesLoaded: 0, totalBytes: packs.reduce((sum, p) => sum + p.size, 0), totalPackages: packs.length, remainingPackages: packs.length, bytesPerSecond: 0};
 const el = id => {
  if (!elements.has(id)) elements.set(id, {style: {}, dataset: {}, hidden: id === 'error', textContent: '',
   remove() {this.removed = true;}, focus() {this.focused = true;}, removeAttribute(k) {delete this[k];},
   addEventListener(k, fn) {this[k] = fn;}});
  return elements.get(id);
 };
 const window = {innerWidth: 440, innerHeight: 956,
  YiyiLocale: mode === 'missing-locale' ? undefined : {t: (s, values = {}) => s.replace(/\{(\w+)\}/g, (_, key) => values[key])},
  addEventListener(k, fn) {(events[k] ||= []).push(fn);}, removeEventListener(k, fn) {events[k] = (events[k] || []).filter(item => item !== fn);}, dispatchEvent(e) {for (const fn of events[e.type] || []) fn(e);},
  YiyiPacks: {configure: async () => {}, state: () => progress, boot: () => new Promise((a,b) => {bootDone=a;bootReject=b;}), startBackground() {background=true;}}};
 class Engine {
  constructor(o) {options = o;}
  init() {return Promise.resolve();}
  copyToFS() {}
  static getMissingFeatures() {return mode === 'missing' ? ['WebGL2'] : [];}
  start(o) {startCalls++; options = {...options, ...o}; return new Promise((a, b) => {resolve = a; reject = b;});}
 }
 const context = {window, Event, TextEncoder, Date: {now: () => now}, setInterval(fn) {intervals.set(++intervalId, fn); return intervalId;}, clearInterval(id) {intervals.delete(id);}, Engine,
  YiyiPacksMounted: mode !== 'unmounted', navigator: {maxTouchPoints: 5}, screen: {},
  document: {getElementById: el, createElement: () => ({}), addEventListener() {}, body: {appendChild: s => script = s}},
  console: {error() {}}, location: {reload() {reloaded = true;}}};
 vm.runInNewContext(code, context);
 return {el, script, window, progress,
  advance(ms) {now += ms; for (const fn of [...intervals.values()]) fn();},
  bytes(value) {progress.bytesLoaded=value;window.dispatchEvent(new Event('yiyi-packs-progress'));},
  complete() {progress.bytesLoaded=progress.totalBytes;progress.remainingPackages=0;progress.phase='ready';window.dispatchEvent(new Event('yiyi-packs-progress'));bootDone();},
  portrait() {vm.runInNewContext(fs.readFileSync('web/portrait.js', 'utf8'), context);},
  rotate(width, height) {window.innerWidth = width; window.innerHeight = height; window.dispatchEvent(new Event('resize'));},
  get options() {return options;}, get startCalls() {return startCalls;}, get cleared() {return intervals.size === 0;}, get background() {return background;},
  finish: () => resolve(), fail: () => reject('Engine failed'), failPack: () => bootReject(Error('Pack failed')), reload: () => reloaded};
}
(async () => {
 let s = setup(); s.script.onload(); await tick();
 assert.equal(s.window.YiyiLoading.state().totalPackages, manifest.boot.length);
 assert.ok(manifest.boot.length < manifest.packs.length);
 s.advance(1000); s.bytes(1048576);
 assert.equal(s.el('progress').value, 1048576);
 assert.equal(s.el('speed').textContent, '下载速度：1.0 MB/s');
 s.advance(2000); assert.equal(s.el('speed').textContent, '下载速度：0 KB/s');
 s.bytes(100); assert.equal(s.window.YiyiLoading.state().bytesPerSecond, 0);
 assert.equal(s.startCalls, 0);
 s.complete(); await tick();
 assert.equal(s.window.YiyiLoading.state().remainingPackages, 0);
 assert.equal(s.el('message').textContent, '正在初始化游戏');
 assert.equal(s.background, false);
 s.finish(); await tick();
 assert.ok(s.el('loading').removed); assert.ok(s.el('canvas').focused); assert.ok(s.cleared);
 assert.equal(s.background, true); assert.equal(s.window.YiyiLoading.state().phase, 'ready');
 assert.equal(s.options.args[0], '--main-pack');
 s = setup(); s.portrait(); s.script.onload(); await tick();
 s.rotate(956, 440); assert.equal(s.el('rotation-title').textContent, '资源正在准备');
 s.advance(1000); s.bytes(1048576);
 assert.equal(s.el('rotation-speed').textContent, '下载速度：1.0 MB/s');
 s.complete(); await tick(); s.finish(); await tick();
 assert.equal(s.startCalls, 1); assert.equal(s.el('rotation-title').textContent, '竖起来，继续玩');
 s.progress.phase='downloading';s.progress.remainingPackages=4;
 s.advance(1000);assert.equal(s.el('rotation-download').hidden,false);
 assert.match(s.el('rotation-packages').textContent,/剩余 4/);
 s.rotate(440,956);assert.equal(s.el('rotate-device').hidden,true);
 s = setup('missing-locale');s.script.onload();await tick();s.bytes(1048576);assert.match(s.el('hint').textContent,/已下载 1.0/);
 s = setup();s.advance(21000);assert.equal(s.el('slow').hidden,false);s.script.onerror();assert.equal(s.el('error').hidden,false);s.el('retry').click();assert.ok(s.reload());
 s = setup('missing');s.portrait();s.rotate(956,440);s.script.onload();await tick();assert.match(s.el('error-message').textContent,/WebGL 2/);assert.equal(s.el('rotation-retry').hidden,false);
 s = setup();s.script.onload();await tick();s.failPack();await tick();assert.equal(s.el('error').hidden,false);assert.equal(s.startCalls,0);
 s = setup();s.script.onload();await tick();s.complete();await tick();s.fail();await tick();assert.equal(s.el('error').hidden,false);
 s = setup('unmounted');s.script.onload();await tick();s.complete();await tick();s.finish();await tick();assert.equal(s.el('error').hidden,false);
 console.log('PASS: boot-only progress, speed and package counts, startup boundary, background downloads in landscape, locale fallback and loading errors.');
})().catch(error => {console.error(error);process.exitCode=1;});
