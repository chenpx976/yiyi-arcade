const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict'),crypto=require('node:crypto');
const tick=()=>new Promise(setImmediate);
async function until(test){for(let i=0;i<2500;i++){if(test())return;await new Promise(resolve=>setTimeout(resolve,2));}throw Error('Fixture did not settle');}
function fixture(reuse=0){
 const base='https://example.test/concurrent/', prefix='yiyi-arcade:/concurrent/:';
 const bodies=Array.from({length:8},(_,i)=>Buffer.from(`pack ${i} contents`));
 const assets=bodies.map((b,i)=>({path:`game-${i}.pck`,size:b.length,integrity:'sha256-'+crypto.createHash('sha256').update(b).digest('base64')}));
 const stores=new Map(),old=new Map(),events=[],requests=[],streams=new Map(),handlers={};
 if(reuse){for(let i=0;i<8;i++)old.set(base+assets[i].path,new Response(i<reuse?bodies[i]:Buffer.from('old '+i)));stores.set(prefix+'old',old);}
 let active=0,peak=0,aborted=0,skipped=false,clock=0,blockIndex=-1,releaseWrite;
 const caches={keys:async()=>[...stores.keys()],delete:async key=>stores.delete(key),open:async key=>{
  if(!stores.has(key))stores.set(key,new Map());const data=stores.get(key);
  return {match:async url=>data.get(String(url))?.clone(),put:async(url,response)=>{
   if(String(url)===base+assets[blockIndex]?.path)await new Promise(resolve=>releaseWrite=resolve);
   data.set(String(url),response.clone());
  }};
 }};
 const fetch=async request=>{
  const index=assets.findIndex(a=>base+a.path===request.url);requests.push(index);active++;peak=Math.max(peak,active);
  let controller,done=false;
  const body=new ReadableStream({start(c){controller=c;}},{highWaterMark:0});
  const stop=()=>{if(!done){done=true;active--;}};
  request.signal.addEventListener('abort',()=>{if(!done){aborted++;stop();controller.error(Error('aborted'));}},{once:true});
  streams.set(index,{
   chunk(bytes){assert.ok(!done);controller.enqueue(bytes);},
   end(){assert.ok(!done);stop();controller.close();},
   error(){assert.ok(!done);stop();controller.error(Error('network failure'));}
  });
  return new Response(body);
 };
 const source=fs.readFileSync('web/service-worker.js','utf8').replace('__VERSION__','next').replace('__RELEASE_TIME__','2026-12-01 12:00:00').replace('__ASSETS__',JSON.stringify(assets));
 vm.runInNewContext(source,{URL,Request,Response,Headers,Uint8Array,AbortController,btoa,crypto:crypto.webcrypto,caches,fetch,Date:{now:()=>clock+=200},self:{
  location:{href:base+'index.service.worker.js'},clients:{matchAll:async()=>[{url:base,postMessage:e=>events.push(e)}],claim:async()=>{}},
  skipWaiting:async()=>skipped=true,addEventListener:(name,fn)=>handlers[name]=fn
 }});
 return {base,bodies,assets,stores,old,events,requests,streams,get peak(){return peak},get active(){return active},get aborted(){return aborted},get skipped(){return skipped},
  block(index){blockIndex=index},release(){releaseWrite()},get blocked(){return !!releaseWrite},
  install(){let work;handlers.install({waitUntil(p){work=p;}});return work},
  finish(index,corrupt=false){const b=Buffer.from(bodies[index]);if(corrupt)b[0]^=1;streams.get(index).chunk(b);streams.get(index).end();}
 };
}
(async()=>{
 for(const reused of [0,2]){
  const f=fixture(reused);f.block(reused);let settled=false;
  const install=f.install().finally(()=>settled=true);
  await until(()=>f.requests.length===3);assert.equal(f.peak,3);
  // Two streams contribute bytes before either package completes.
  for(const index of f.requests.slice(0,2))f.streams.get(index).chunk(f.bodies[index].subarray(0,3));
  await until(()=>f.events.some(e=>e.bytesLoaded===6));
  const first=f.requests[0],second=f.requests[1];
  f.streams.get(first).chunk(f.bodies[first].subarray(3));f.streams.get(first).end();
  await until(()=>f.blocked);assert.equal(f.requests.length,3,'verification/cache write holds its slot');
  f.streams.get(second).chunk(f.bodies[second].subarray(3));f.streams.get(second).end();
  const finished=new Set([first,second]);
  while(finished.size<8-reused){
   await until(()=>f.requests.some(i=>!finished.has(i)));
   for(const index of [...f.requests])if(!finished.has(index)){f.finish(index);finished.add(index);}
  }
  await until(()=>f.events.some(e=>e.phase==='verifying'&&e.bytesLoaded===e.totalBytes));
  assert.equal(settled,false,'all bytes are insufficient while a cache write is pending');
  assert.ok(f.events.at(-1).remainingPackages >= 1, 'pending cache write still counts as remaining');
  assert.ok(!f.events.some(e=>e.phase==='complete'));
  f.release();await install;
  assert.equal(f.peak,3);assert.equal(f.active,0);assert.equal(f.skipped,false);
  const last=f.events.at(-1);assert.equal(last.phase,'complete');
  assert.equal(last.totalBytes,f.bodies.slice(reused).reduce((n,b)=>n+b.length,0));
  assert.equal(last.bytesLoaded,last.totalBytes);
  assert.equal(last.totalPackages,8-reused);assert.equal(last.remainingPackages,0);
  for(let i=1;i<f.events.length;i++)assert.ok(f.events[i].bytesLoaded>=f.events[i-1].bytesLoaded,'aggregate progress is monotonic');
  if(reused)assert.equal(await f.old.get(f.base+f.assets[2].path).text(),'old 2','old release untouched');
 }
 for(const kind of ['network','integrity']){
  const f=fixture(2);const install=f.install();const rejection=assert.rejects(install,kind==='network'?/network failure/:/integrity mismatch/);
  await until(()=>f.requests.length===3);
  if(kind==='network')f.streams.get(f.requests[0]).error();else f.finish(f.requests[0],true);
  await rejection;
  assert.equal(f.requests.length,3,'no new queued requests after failure');
  assert.equal(f.active,0);assert.equal(f.aborted,2);
  assert.equal(f.events.at(-1).phase,'error');assert.ok(!f.events.some(e=>e.phase==='complete'));
  const count=f.events.length;await tick();await tick();assert.equal(f.events.length,count,'no late progress after failed install');
  assert.equal(f.skipped,false);assert.ok([...f.stores.keys()].some(k=>k.endsWith('old')));
 }
 {
  const f=fixture();f.block(0);let settled=false;
  const install=f.install().finally(()=>settled=true);const rejection=assert.rejects(install,/network failure/);
  await until(()=>f.requests.length===3);f.finish(0);await until(()=>f.blocked);
  f.streams.get(1).error();await until(()=>f.aborted===1);
  assert.equal(settled,false,'failure waits for an already-started cache write');
  f.release();await rejection;
  assert.equal(f.requests.length,3);assert.equal(f.events.at(-1).phase,'error');
  assert.ok(!f.events.some(e=>e.phase==='complete'),'late successful write cannot overwrite failure');
 }
 console.log('PASS: cold install and update peak=3; summed monotonic byte progress; cache-write completion barrier; abort siblings and queued work on network/integrity failure; old release preserved.');
})().catch(error=>{console.error(error);process.exitCode=1});
