import fs from 'node:fs/promises';
import assert from 'node:assert/strict';
import crypto from 'node:crypto';
const debugURL = process.argv[2] || 'http://127.0.0.1:9237';
const gameURL = process.argv[3] || 'http://127.0.0.1:8769/web/';
// Connect only to a disposable Chromium profile; never to a personal browser.
const tab = await (await fetch(new URL('/json/new?about:blank',debugURL),{method:'PUT'})).json();
const ws = new WebSocket(tab.webSocketDebuggerUrl);
await new Promise(r=>ws.addEventListener('open',r,{once:true}));
let sequence=0;
const pending=new Map(),errors=[];
ws.onmessage=e=>{const m=JSON.parse(e.data);if(m.id){const p=pending.get(m.id);pending.delete(m.id);m.error?p.reject(m.error):p.resolve(m.result);}else if(m.method==='Runtime.exceptionThrown')errors.push(m.params.exceptionDetails);else if(m.method==='Runtime.consoleAPICalled'&&m.params.type==='error')errors.push(m.params.args.map(a=>a.value||a.description).join(' '));};
const send=(method,params={})=>new Promise((resolve,reject)=>{const id=++sequence;pending.set(id,{resolve,reject});ws.send(JSON.stringify({id,method,params}));});
const evaluate=async expression=>(await send('Runtime.evaluate',{expression,returnByValue:true,awaitPromise:true})).result.value;
const delay=ms=>new Promise(r=>setTimeout(r,ms));
async function ready(){for(let i=0;i<120;i++){if(await evaluate("!!document.getElementById('canvas')&&!document.getElementById('loading')"))return;await delay(500);}throw Error('Web boot timed out');}
async function touch(x,y){await send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x,y}]});await send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});await delay(350);}
await send('Runtime.enable'); await send('Page.enable');
await send('Emulation.setTouchEmulationEnabled',{enabled:true});
await send('Emulation.setDeviceMetricsOverride',{width:440,height:780,deviceScaleFactor:1,mobile:true});
await send('Page.navigate',{url:gameURL}); await ready();
await evaluate(`(async()=>{const reg=await navigator.serviceWorker.ready;await reg.update();
 while(reg.installing)await new Promise(resolve=>setTimeout(resolve,50));return true;})()`);
await delay(500);
await touch(394,54);
const path='builds/web/index.service.worker.js';
const gameId=process.argv[4] || 'bubble';
assert.match(gameId,/^[a-z0-9_]+$/);
const assetName=`game-${gameId}.pck`;
const assetPath=`builds/web/${assetName}`;
const manifestPath='builds/web/packs.json';
const htmlPath='builds/web/index.html';
const original=await fs.readFile(path,'utf8');
const originalAsset=await fs.readFile(assetPath);
const originalManifest=await fs.readFile(manifestPath,'utf8');
const originalHtml=await fs.readFile(htmlPath,'utf8');
// A harmless trailing marker changes the valid PCK's content hash without gameplay edits.
const changed=Buffer.concat([originalAsset,Buffer.from(`incremental probe ${Date.now()}`)]);
const plan=JSON.parse(originalManifest);
const gamePack=plan.packs.find(p=>p.id===gameId);
assert.ok(gamePack,'game pack exists');
gamePack.size=changed.length;gamePack.sha256=crypto.createHash('sha256').update(changed).digest('hex');
const changedManifest=JSON.stringify(plan)+'\n';
const changedHtml=originalHtml.replace(/const packs = .*;/,'const packs = '+JSON.stringify(plan.packs.slice(1))+';');
const changedFiles={[assetName]:changed,'packs.json':Buffer.from(changedManifest),'index.html':Buffer.from(changedHtml)};
const assets=JSON.parse(original.match(/const ASSETS = (.*);/)[1]);
for(const [name,bytes] of Object.entries(changedFiles)){
 const asset=assets.find(a=>a.path===name);asset.size=bytes.length;asset.integrity='sha256-'+crypto.createHash('sha256').update(bytes).digest('base64');
}
const modified=original.replace(/const ASSETS = .*;/,'const ASSETS = '+JSON.stringify(assets)+';');
async function update(suffix,expectedBytes) {
 await fs.writeFile(path,modified.replace(/const VERSION = '([^']+)'/,`const VERSION = '$1-${suffix}-${Date.now()}'`));
 await evaluate(`window.__updateProbe = true; window.__transfer = [];
  if(!window.__captureTransfer){window.__captureTransfer=true;navigator.serviceWorker.addEventListener('message',event=>{
    if(event.data?.type==='YIYI_UPDATE_PROGRESS')window.__transfer.push(event.data);
  });} window.YiyiUpdate.check()`);
 const samples=[];
 for(let i=0;i<300;i++) {
  const state=JSON.parse(await evaluate('window.YiyiUpdate.state()')); samples.push(state);
  if(state.status==='ready' && await evaluate("window.__transfer.some(p=>p.phase==='complete')")) break;
  await delay(50);
 }
 assert.equal(samples.at(-1).status,'ready');
 assert.equal(samples.at(-1).progress,100);
 assert.equal(await evaluate('window.__updateProbe'),true,'update must not reload the running page');
 const transfer=await evaluate('window.__transfer');
 const complete=transfer.findLast(p=>p.phase==='complete');
 assert.ok(complete,'all files verified and saved');
 assert.equal(complete.totalBytes,expectedBytes);
 assert.equal(complete.bytesLoaded,expectedBytes);
 assert.equal(complete.totalPackages,expectedBytes > 0 ? 1 : 0);
 assert.equal(complete.remainingPackages,0);
 assert.equal(samples.at(-1).totalPackages,complete.totalPackages);
 assert.equal(samples.at(-1).remainingPackages,0);
 assert.equal(samples.at(-1).bytesPerSecond,0);
 assert.ok(complete.reusedBytes>100000000,'large engine and game packages reused locally');
 assert.ok(transfer.some(p=>p.phase==='preparing'),'local cache verification is reported');
 console.log('REAL INCREMENTAL UPDATE',suffix,JSON.stringify(complete));
 await fs.writeFile(`/tmp/yiyi-incremental-${suffix}.json`,JSON.stringify({samples,transfer},null,2));
}
try {
 await fs.writeFile(assetPath,changed);
 await fs.writeFile(manifestPath,changedManifest);
 await fs.writeFile(htmlPath,changedHtml);
 await update('one-game',Object.values(changedFiles).reduce((sum,b)=>sum+b.length,0));
 await update('unchanged',0);
 await delay(600);
 const shot=await send('Page.captureScreenshot',{format:'png'});
 await fs.writeFile('/tmp/yiyi-incremental-ready.png',Buffer.from(shot.data,'base64'));
 assert.deepEqual(errors,[]);
 console.log('PASS actual browser: changed-file download / zero-byte update / verified readiness / no automatic reload');
} finally { await fs.writeFile(path,original); await fs.writeFile(assetPath,originalAsset); await fs.writeFile(manifestPath,originalManifest); await fs.writeFile(htmlPath,originalHtml); ws.close(); }
