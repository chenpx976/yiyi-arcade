const fs = require('node:fs'), vm = require('node:vm'), assert = require('node:assert/strict');
const code = fs.readFileSync('web/share.js', 'utf8');
function setup(url, nav = {}) {
  const location = new URL(url), elements = new Map(), history = [];
  const el = id => {
    if (!elements.has(id)) elements.set(id, {hidden:false,open:false,listeners:{},value:'',textContent:'',
      addEventListener(k, fn){this.listeners[k]=fn},focus(){this.focused=true},select(){this.selected=true},
      showModal(){this.open=true},close(){this.open=false;this.listeners.close?.()}});
    return elements.get(id);
  };
  const context = {window:{addEventListener(){}},location,navigator:nav,URL,URLSearchParams,document:{getElementById:el},history:{
    pushState(a,b,url){history.push(url);location.href=url},replaceState(a,b,url){location.href=url}
  }};
  vm.runInNewContext(code,context);
  context.window.YiyiShare.configure({uno:'UNO',dice:'摇骰子'});
  return {api:context.window.YiyiShare,el,location,history,document:context.document};
}
(async()=>{
  let copied;
  let s=setup('https://example.com/yiyi-arcade/?tracking=x#game=uno',{clipboard:{async writeText(v){copied=v}}});
  assert.equal(s.api.getGame(),'uno');s.api.setGame('uno');assert.equal(s.history.length,0);
  s.api.open();assert.equal(s.el('share-url').value,'https://example.com/yiyi-arcade/#game=uno');
  assert.equal(s.el('share-native').hidden,true);
  await s.el('share-copy').listeners.click();assert.equal(copied,s.el('share-url').value);assert.match(s.el('share-status').textContent,/已复制/);
  s.api.setGame('dice');assert.equal(s.location.hash,'#game=dice');assert.equal(s.el('game-share').open,false);
  s.api.setGame('');assert.equal(s.location.hash,'');assert.equal(s.document.title,'一一游廊');
  for(const hash of ['#game=unknown','#game=%E0%A4%A','#game=__proto__','#game=<script>']) {
    s=setup('https://example.com/yiyi-arcade/index.html'+hash);assert.equal(s.api.getGame(),'');assert.equal(s.location.hash,'');
  }
  let shared;
  s=setup('https://example.com/yiyi-arcade/index.html#game=dice',{share:async d=>{shared=d}});
  s.api.setGame('dice');s.api.open();await s.el('share-native').listeners.click();assert.equal(shared.url,'https://example.com/yiyi-arcade/#game=dice');
  await s.el('share-copy').listeners.click();assert.ok(s.el('share-url').selected);assert.match(s.el('share-status').textContent,/手动复制/);
  s=setup('https://example.com/yiyi-arcade/#game=uno',{share:async()=>{throw {name:'AbortError'}}});
  s.api.setGame('uno');s.api.open();await s.el('share-native').listeners.click();assert.match(s.el('share-status').textContent,/取消/);
  console.log('PASS: direct routes, subpath links, home navigation, invalid IDs, clipboard fallback, native share and cancellation.');
})();
