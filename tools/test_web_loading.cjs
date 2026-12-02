const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict');
const html=fs.readFileSync('builds/web/index.html','utf8');
const manifest=JSON.parse(fs.readFileSync('builds/web/packs.json','utf8'));
const code=html.match(/<script>\s*([\s\S]*?)<\/script>/)[1];
function setup(mode){
 const elements=new Map();let script,resolve,reject,options,reloaded=false,tick,now=0,cleared=false;const preloaded=[];
 const el=id=>{if(!elements.has(id))elements.set(id,{style:{},hidden:id==='error',textContent:'',remove(){this.removed=true},focus(){this.focused=true},removeAttribute(k){delete this[k]},addEventListener(k,fn){this[k]=fn}});return elements.get(id)};
 class Engine{init(){return Promise.resolve()}constructor(o){options=o}preloadFile(file,path){preloaded.push([file,path]);return mode==='pack-failure'?Promise.reject(Error('Pack failed')):Promise.resolve()}static getMissingFeatures(){return mode==='missing'?['WebGL2']:[]}start(o){options={...options,...o};return new Promise((a,b)=>{resolve=a;reject=b})}}
 vm.runInNewContext(code,{window:{YiyiLocale:mode==='missing-locale'?undefined:{t:(s,values={})=>s.replace(/\{(\w+)\}/g,(_,key)=>values[key])}},Date:{now:()=>now},setInterval(fn){tick=fn;return 1},clearInterval(){cleared=true},Engine,YiyiPacksMounted:mode!=='unmounted',document:{getElementById:el,createElement:()=>({}),body:{appendChild:s=>script=s}},console:{error(){}},location:{reload(){reloaded=true}}});
 return {el,script,preloaded,wait(ms){now+=ms;tick()},get cleared(){return cleared},get options(){return options},finish:()=>resolve(),fail:()=>reject('Network failed'),reload:()=>reloaded};
}
(async()=>{
 let s=setup();s.script.onload();await new Promise(setImmediate);assert.equal(s.preloaded.length,manifest.packs.length+1);for(const pack of manifest.packs)assert.ok(s.preloaded.some(([file])=>file===pack.path),'preload '+pack.path);assert.ok(s.preloaded.some(([file,path])=>file==='game-bubble.pck'&&path==='/game-bubble.pck'));s.options.onProgress(37,100);assert.equal(s.el('progress').value,37);assert.equal(s.el('amount').textContent,'37%');s.options.onProgress(100,100);assert.equal(s.el('message').textContent,'正在初始化游戏');assert.ok(!s.el('loading').removed);s.finish();await new Promise(setImmediate);assert.ok(s.el('loading').removed);assert.ok(s.el('canvas').focused);assert.ok(s.cleared);assert.equal(s.options.args[0],'--main-pack');
 const completedAmount=s.el('amount').textContent;s.options.onProgress(50,100);assert.equal(s.el('amount').textContent,completedAmount,'late progress must not update the removed loading screen');
 s=setup('missing-locale');s.script.onload();await new Promise(setImmediate);s.options.onProgress(1048576,2097152);assert.equal(s.el('hint').textContent,'已下载 1.0 / 2.0 MB');s.finish();await new Promise(setImmediate);assert.ok(s.el('loading').removed,'missing locale script must not prevent game startup');
 s=setup();s.wait(21000);assert.equal(s.el('slow').hidden,false);s.el('slow-retry').click();assert.ok(s.reload());s.script.onerror();assert.ok(s.cleared);assert.equal(s.el('error').hidden,false);s.el('retry').click();assert.ok(s.reload());
 s=setup('missing');s.script.onload();await new Promise(setImmediate);assert.equal(s.el('error').hidden,false);assert.match(s.el('error-message').textContent,/WebGL 2/);
 s=setup();s.script.onload();await new Promise(setImmediate);s.options.onProgress(0,0);assert.equal(s.el('progress').value,undefined);s.fail();await new Promise(setImmediate);assert.equal(s.el('error').hidden,false);
 s=setup('pack-failure');s.script.onload();await new Promise(setImmediate);assert.equal(s.el('error').hidden,false);assert.ok(!s.el('loading').removed);
 s=setup('unmounted');s.script.onload();await new Promise(setImmediate);s.finish();await new Promise(setImmediate);assert.equal(s.el('error').hidden,false);
 console.log('PASS: real progress, initialization boundary, missing locale script, script failure, unsupported browser, unknown progress, startup rejection, retry.');
})();
