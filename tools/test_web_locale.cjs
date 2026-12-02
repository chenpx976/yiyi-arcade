const fs = require('node:fs'), vm = require('node:vm'), assert = require('node:assert/strict');
const localeCode = fs.readFileSync('web/locale.js', 'utf8');
function page(saved = 'en', storageFails = false) {
  const events = {}, store = new Map([['yiyi.locale', saved]]);
  const heading = {dataset: {i18n: '快乐，即将开场'}};
  const aria = {dataset: {i18nAria: '游戏资源下载进度'}, setAttribute(k, v) {this[k] = v;}};
  const meta = {}, notice = {};
  const document = {documentElement: {}, addEventListener(k, fn) {events[k] = fn;},
    querySelector: () => meta, querySelectorAll: selector => selector === '[data-i18n]' ? [heading] : [aria],
    getElementById: () => notice};
  const window = {addEventListener(k, fn) {events[k] = fn;}, dispatchEvent(event) {events[event.type]?.();}};
  const context = {window, document, Event, Date, navigator: {}, setTimeout: () => 1, clearTimeout() {}, localStorage: {
    getItem(k) {if (storageFails) throw Error('denied'); return store.get(k);},
    setItem(k, v) {if (storageFails) throw Error('denied'); store.set(k, v);}
  }};
  vm.runInNewContext(localeCode, context);
  events.DOMContentLoaded();
  return {context, window, document, heading, aria, store};
}
const p = page();
assert.equal(p.document.documentElement.lang, 'en');
assert.equal(p.heading.textContent, 'Let the fun begin');
assert.equal(p.aria['aria-label'], 'Game download progress');
assert.equal(p.window.YiyiLocale.t('已等待 {seconds} 秒', {seconds: 12}), 'Waiting 12s');
assert.equal(p.window.YiyiLocale.t('下载速度：{speed}', {speed: '1.2 MB/s'}), 'Download speed: 1.2 MB/s');
assert.equal(p.window.YiyiLocale.t('资源包：剩余 {remaining} / 共 {total} 个', {remaining: 3, total: 66}), 'Packages: 3 remaining / 66 total');
assert.match(p.window.YiyiLocale.t('横屏时也会继续下载，转回竖屏后即可开始。'), /Downloads continue in landscape/);
vm.runInNewContext(fs.readFileSync('web/pwa.js', 'utf8'), p.context);
assert.match(JSON.parse(p.window.YiyiUpdate.state()).message, /does not support offline updates/);
p.window.YiyiLocale.set('zh');
assert.equal(p.heading.textContent, '快乐，即将开场');
assert.match(JSON.parse(p.window.YiyiUpdate.state()).message, /此浏览器/);
assert.equal(p.store.get('yiyi.locale'), 'zh');
p.window.YiyiLocale.set('invalid');
assert.equal(p.window.YiyiLocale.get(), 'zh');
assert.equal(page('invalid').window.YiyiLocale.get(), 'zh');
const denied = page('en', true); denied.window.YiyiLocale.set('en');
assert.equal(denied.heading.textContent, 'Let the fun begin');
assert.match(fs.readFileSync('tools/prepare_pwa.cjs', 'utf8'), /web\/locale.js/);
console.log('PASS: saved locale at startup, explicit text and accessibility labels, interpolated loading, live update messages, invalid or unavailable storage.');
