import http from 'node:http';
import fs from 'node:fs/promises';
import crypto from 'node:crypto';
import assert from 'node:assert/strict';
const debug=process.argv[2]||'http://127.0.0.1:9237';
let version=1,active=0,peak=0,requests=[];
const body=i=>Buffer.alloc(128*1024,i<2?i:i+version);
const assets=()=>Array.from({length:7},(_,i)=>({path:`game-${i}.pck`,size:body(i).length,integrity:'sha256-'+crypto.createHash('sha256').update(body(i)).digest('base64')}));
const workerTemplate=await fs.readFile('web/service-worker.js','utf8'),pageTemplate=await fs.readFile('web/pwa.js','utf8');
const server=http.createServer((req,res)=>{
 const path=new URL(req.url,'http://localhost').pathname;
 res.setHeader('Cache-Control','no-store');
 if(path.endsWith('/index.service.worker.js')){res.setHeader('Content-Type','application/javascript');res.end(workerTemplate.replace('__VERSION__',`fixture-${version}`).replace('__RELEASE_TIME__',`2026-12-01 12:00:0${version}`).replace('__ASSETS__',JSON.stringify(assets())));return;}
 if(path.endsWith('/pwa.js')){res.setHeader('Content-Type','application/javascript');res.end(pageTemplate.replace('__RELEASE_TIME__','2026-12-01 12:00:01'));return;}
 const match=path.match(/\/game-(\d)\.pck$/);
 if(match){
  const i=Number(match[1]),bytes=body(i);requests.push(i);active++;peak=Math.max(peak,active);
  res.setHeader('Content-Type','application/octet-stream');res.setHeader('Content-Length',bytes.length);
  let offset=0,closed=false;
  const finish=()=>{if(!closed){closed=true;active--;clearInterval(timer);}};
  const timer=setInterval(()=>{if(offset<bytes.length){res.write(bytes.subarray(offset,offset+16384));offset+=16384;}if(offset>=bytes.length){finish();res.end();}},35);
  res.on('close',finish);return;
 }
 res.setHeader('Content-Type','text/html');
 res.end(`<div id="pwa-notice" hidden></div><progress id="progress" max="100"></progress><pre id="state"></pre><script>
 window.transfers=[];window.samples=[];navigator.serviceWorker.addEventListener('message',e=>{if(e.data?.type==='YIYI_UPDATE_PROGRESS')transfers.push(e.data)});
 setInterval(()=>{if(window.YiyiUpdate){const s=JSON.parse(YiyiUpdate.state());samples.push(s);document.getElementById('state').textContent=JSON.stringify(s);document.getElementById('progress').value=s.progress}},20);
 </script><script src="pwa.js"></script>`);
});
await new Promise(r=>server.listen(0,'127.0.0.1',r));
const url=`http://127.0.0.1:${server.address().port}/test-${Date.now()}/`;
let ws,tab;
const delay=ms=>new Promise(r=>setTimeout(r,ms));
try{
 tab=await(await fetch(new URL('/json/new?about:blank',debug),{method:'PUT'})).json();
 ws=new WebSocket(tab.webSocketDebuggerUrl);await new Promise(r=>ws.addEventListener('open',r,{once:true}));
 let id=0;const pending=new Map(),errors=[];
 ws.onmessage=e=>{const m=JSON.parse(e.data);if(m.id){const p=pending.get(m.id);pending.delete(m.id);m.error?p.reject(m.error):p.resolve(m.result);}else if(m.method==='Runtime.exceptionThrown')errors.push(m.params.exceptionDetails);};
 const send=(method,params={})=>new Promise((resolve,reject)=>{const n=++id;pending.set(n,{resolve,reject});ws.send(JSON.stringify({id:n,method,params}));});
 const evaluate=async expression=>(await send('Runtime.evaluate',{expression,returnByValue:true,awaitPromise:true})).result.value;
 const wait=async expression=>{for(let n=0;n<200;n++){if(await evaluate(expression))return;await delay(30);}throw Error('Browser timeout: '+expression);};
 await send('Runtime.enable');await send('Page.enable');await send('Page.navigate',{url});
 await wait("window.transfers?.some(p=>p.phase==='complete') && !!navigator.serviceWorker.controller && JSON.parse(window.YiyiUpdate.state()).status==='current'");
 assert.equal(peak,3);assert.equal(active,0);assert.deepEqual([...requests].sort(),[0,1,2,3,4,5,6]);
 assert.equal(await evaluate('JSON.parse(YiyiUpdate.state()).progress'),100);
 let transfer=await evaluate('window.transfers');assert.equal(transfer.at(-1).bytesLoaded,7*128*1024);
 assert.ok(transfer.some(p=>p.bytesLoaded>0&&p.bytesLoaded<p.totalBytes),'real intermediate aggregate progress');
 console.log('BROWSER first offline cache: peak=3, bytes='+transfer.at(-1).bytesLoaded);
 version=2;peak=0;requests=[];
 await evaluate('window.transfers=[];window.samples=[];window.keepRunning=true;window.YiyiUpdate.check()');
 await wait("JSON.parse(window.YiyiUpdate.state()).status==='ready'");
 assert.equal(peak,3);assert.equal(active,0);assert.deepEqual([...requests].sort(),[2,3,4,5,6]);
 transfer=await evaluate('window.transfers');const completed=transfer.findLast(p=>p.phase==='complete');
 assert.equal(completed.bytesLoaded,5*128*1024);assert.equal(completed.totalBytes,completed.bytesLoaded);
 const samples=await evaluate('window.samples');assert.ok(samples.some(p=>p.progress>0&&p.progress<100));
 assert.ok(samples.filter(p=>p.status==='downloading').every(p=>p.progress<100));
 assert.equal(await evaluate('window.keepRunning'),true,'download must not reload current game');
 assert.equal(await evaluate('JSON.parse(YiyiUpdate.state()).progress'),100);
 assert.deepEqual(errors,[]);
 console.log('BROWSER changed-pack update: peak=3, bytes='+completed.bytesLoaded+', unchanged packages not requested; 100% only at ready');
 await fs.writeFile('/tmp/yiyi-concurrent-browser.json',JSON.stringify({peak,requests,transfer,samples},null,2));
 // Before explicit activation, the old release stays fully available offline.
 await send('Network.enable');await send('Network.emulateNetworkConditions',{offline:true,latency:0,downloadThroughput:0,uploadThroughput:0});
 const offline=await evaluate(`Promise.all(Array.from({length:7},(_,i)=>fetch('game-'+i+'.pck').then(r=>r.arrayBuffer()).then(b=>[b.byteLength,new Uint8Array(b)[0]])))`);
 assert.deepEqual(offline,Array.from({length:7},(_,i)=>[128*1024,i<2?i:i+1]));
 await send('Network.emulateNetworkConditions',{offline:false,latency:0,downloadThroughput:-1,uploadThroughput:-1});
 await evaluate('window.YiyiUpdate.apply()');
 await wait('!window.keepRunning && !!window.YiyiUpdate && !!navigator.serviceWorker.controller');
 await send('Network.emulateNetworkConditions',{offline:true,latency:0,downloadThroughput:0,uploadThroughput:0});
 assert.deepEqual(await evaluate(`Promise.all(Array.from({length:7},(_,i)=>fetch('game-'+i+'.pck').then(r=>r.arrayBuffer()).then(b=>new Uint8Array(b)[0])))`),Array.from({length:7},(_,i)=>i<2?i:i+2));
 console.log('PASS real browser concurrent first cache/update and retained offline release');
}finally{
 if(tab)await fetch(new URL('/json/close/'+tab.id,debug)).catch(()=>{});
 ws?.close();server.closeAllConnections();await new Promise(r=>server.close(r));
}
