const fs = require('node:fs'), vm = require('node:vm'), assert = require('node:assert/strict'), crypto = require('node:crypto');
const tick = () => new Promise(setImmediate);
async function until(predicate) {const deadline=Date.now()+2000;while(!predicate()){if(Date.now()>deadline)throw Error('Timed out waiting for transfer');await tick();}}
const source = fs.readFileSync('web/packs.js','utf8');
function fixture() {
  const target = new EventTarget(), pending = new Map(), requests = [], copied = [], cache = new Map();
  const packs = ['common','memory','a','b','c','d'].map(id => {
    const bytes = Buffer.from(`pack ${id}`);
    return {id,path:id+'.pck',size:bytes.length,sha256:crypto.createHash('sha256').update(bytes).digest('hex'),bytes};
  });
  const manifest = {packs,boot:['common','memory'],games:{memory:['common','memory'],c:['common','memory','c'],d:['common','memory','d']}};
  const window = {addEventListener: target.addEventListener.bind(target),removeEventListener:target.removeEventListener.bind(target),dispatchEvent:target.dispatchEvent.bind(target)};
  const context = {window,Event,URL,Date,Uint8Array,Response,AbortController,crypto:crypto.webcrypto,setTimeout,clearTimeout,location:{href:'https://test.example/arcade/'},
    caches:{open:async () => ({match:async key=>cache.get(key)?.clone(),put:async(key,response)=>{cache.set(key,response);}})},
    fetch: (url, options) => {assert.equal(options.cache,'no-cache','Stable pack names must revalidate HTTP cache after an upgrade');const id=url.pathname.split('/').at(-1).replace('.pck','');requests.push(id);return new Promise(resolve=>pending.set(id,resolve));}};
  vm.runInNewContext(source,context);
  return {api:window.YiyiPacks,manifest,requests,copied,cache,
    async configure(){await window.YiyiPacks.configure(manifest,{copyToFS(path,bytes){copied.push([path,bytes.byteLength]);}});},
    async finish(id, corrupt=false) {assert.ok(pending.has(id),id+' requested');pending.get(id)(new Response(corrupt?Buffer.from('bad'):packs.find(p=>p.id===id).bytes));pending.delete(id);await until(()=>corrupt?window.YiyiPacks.state(id).phase==='error':cache.has('https://test.example/arcade/'+id+'.pck'));await tick();},
    mount(id){window.YiyiPacks.mounted(id);}
  };
}
(async()=>{
 const overlap=fixture();overlap.manifest.boot=['common','memory','a','b'];overlap.manifest.games.memory=overlap.manifest.boot;
 await overlap.configure();let release;const held=new Promise(resolve=>release=resolve);const overlaps=overlap.api.boot(held);let bootFinished=false;overlaps.then(()=>{bootFinished=true;});await tick();
 assert.equal(overlap.requests.length,3);await overlap.finish('common');await tick();
 assert.ok(overlap.requests.includes('b'),'a fourth boot pack downloads before the engine is ready');
 assert.equal(overlap.api.state('memory').remainingPackages,3,'verified pack leaves download counter before the engine is ready');
 await overlap.finish('memory');await overlap.finish('a');await overlap.finish('b');assert.equal(overlap.copied.length,0);
 assert.equal(overlap.api.state('memory').remainingPackages,0,'all boot downloads can finish while runtime initialization is pending');
 assert.equal(bootFinished,false,'zero download packages does not complete boot before filesystem installation');
 assert.notEqual(overlap.api.state('memory').phase,'ready');release();await overlaps;assert.equal(overlap.copied.length,4);
 const f=fixture();await f.configure();let engineReady;const ready=new Promise(resolve=>engineReady=resolve);
 const boot=f.api.boot(ready);await tick();assert.deepEqual(f.requests,['common','memory']);
 await f.finish('common');await f.finish('memory');assert.equal(f.copied.length,0,'fetch overlaps engine initialization without writing before it is ready');
 engineReady();await boot;f.mount('common');f.mount('memory');assert.equal(f.api.state('memory').phase,'ready');
 assert.equal(f.requests.length,2,'optional packs do not compete with startup');
 f.api.startBackground();await tick();assert.deepEqual(f.requests,['common','memory','a','b']);
 f.api.request('c');await tick();assert.equal(f.requests.at(-1),'c','reserved foreground slot bypasses two stalled background transfers');
 await f.finish('c',true);assert.equal(f.api.state('c').phase,'error');assert.equal(f.api.state('c').remainingPackages,1,'failed verification remains pending');assert.equal(f.api.state().phase,'downloading','one failed pack cannot hide other active transfers');assert.equal(f.api.state().failedPackages,1);assert.equal(f.api.state('memory').phase,'ready');assert.ok(!f.copied.some(([path])=>path==='/c.pck'));
 f.api.request('c');await tick();await f.finish('c');assert.equal(f.api.state('c').phase,'initializing','download completion alone does not claim playable');
 f.mount('c');assert.equal(f.api.state('c').phase,'ready');
 await f.finish('a');await tick();await f.finish('b');await tick();await f.finish('d');
 assert.equal(f.api.complete(),true);assert.equal(f.copied.length,6);assert.equal(f.cache.size,6);
 f.api.mountFailed('d');assert.equal(f.api.state('d').phase,'error');assert.equal(f.api.state('d').remainingPackages,1,'mount failure remains retryable');f.api.request('d');await until(()=>f.api.downloaded('d'));f.mount('d');
 assert.equal(f.api.state('d').phase,'ready');assert.equal(f.requests.filter(id=>id==='d').length,1,'mount retry reuses verified bytes');
 const manifest=JSON.parse(fs.readFileSync('builds/web/packs.json','utf8'));
 assert.deepEqual(manifest.games.memory,manifest.boot);
 assert.ok(manifest.packs.some(pack=>!manifest.boot.includes(pack.id)));
 for(const dependencies of Object.values(manifest.games))for(const id of dependencies)assert.ok(manifest.packs.some(pack=>pack.id===id));
 console.log('PASS: progressive boot concurrency, reserved priority slot, integrity failure isolation, retry, mount readiness and staging cache reuse.');
})().catch(error=>{console.error(error);process.exit(1);});

async function registrationGate(active) {
 const target=new EventTarget();let complete=false, registrations=0;
 const registration={active:active?{}:null,addEventListener(){}};
 const window={YiyiPacks:{complete:()=>complete},addEventListener:target.addEventListener.bind(target)};
 const navigator={serviceWorker:{addEventListener(){},getRegistration:async()=>active?registration:undefined,register:async()=>{registrations++;return registration;}}};
 vm.runInNewContext(fs.readFileSync('web/pwa.js','utf8'),{window,navigator,document:{getElementById:()=>({})},Date,setTimeout:()=>1,clearTimeout(){}});
 await tick();assert.equal(registrations,active?1:0,'cold SW installation cannot compete with boot/background packs');
 complete=true;target.dispatchEvent(new Event('yiyi-packs-complete'));await tick();assert.equal(registrations,1);
}
Promise.all([registrationGate(false),registrationGate(true)]).then(()=>console.log('PASS: cold worker registration waits for pack completion; installed-app updates remain active.')).catch(error=>{console.error(error);process.exit(1);});
