import fs from 'node:fs/promises';
import assert from 'node:assert/strict';
// Connect only to a browser launched with a disposable profile for this test.
const debugURL = process.argv[2] || 'http://127.0.0.1:9226';
const gameURL = process.argv[3] || 'http://127.0.0.1:8766/';
const tab=await (await fetch(new URL('/json/new?about:blank', debugURL),{method:'PUT'})).json();
const ws=new WebSocket(tab.webSocketDebuggerUrl);
await new Promise(r=>ws.addEventListener('open',r,{once:true}));
let sequence=0;const pending=new Map(), errors=[];
ws.onmessage=e=>{const m=JSON.parse(e.data);if(m.id){const p=pending.get(m.id);pending.delete(m.id);m.error?p.reject(m.error):p.resolve(m.result)}else if(m.method==='Runtime.exceptionThrown')errors.push(m.params.exceptionDetails);else if(m.method==='Runtime.consoleAPICalled' && m.params.type==='error')errors.push(m.params.args.map(a=>a.value || a.description).join(' '))};
function send(method,params={}){return new Promise((resolve,reject)=>{const id=++sequence;pending.set(id,{resolve,reject});ws.send(JSON.stringify({id,method,params}))})}
const delay=ms=>new Promise(r=>setTimeout(r,ms));
const evaluate=async expression=>(await send('Runtime.evaluate',{expression,returnByValue:true})).result.value;
await send('Runtime.enable');await send('Page.enable');
await send('Network.enable');
await send('Network.setBypassServiceWorker',{bypass:true});
await send('Network.setCacheDisabled',{cacheDisabled:true});
for(const dpr of [1,2,3]){
 await send('Emulation.setDeviceMetricsOverride',{width:390,height:844,deviceScaleFactor:dpr,mobile:true});
 await send('Emulation.setTouchEmulationEnabled',{enabled:true});
 if(dpr===1) await send('Page.navigate',{url:new URL('#game=watermelon',gameURL).href});
 let ready=false;for(let i=0;i<120;i++){if(await evaluate("!!document.getElementById('canvas') && !document.getElementById('loading')")){ready=true;break}await delay(500)}
 assert.ok(ready,'Web startup timed out');await delay(1500);
 const metrics=await evaluate("(()=>{const c=document.getElementById('canvas');return {width:c.width,height:c.height,cssWidth:c.clientWidth,cssHeight:c.clientHeight,dpr:devicePixelRatio,title:document.title}})()");
 assert.equal(metrics.width,390*dpr);assert.equal(metrics.height,844*dpr);assert.equal(metrics.cssWidth,390);assert.equal(metrics.cssHeight,844);console.log(JSON.stringify(metrics));
 for(const game of ['watermelon','dice']){
  await evaluate(`location.hash='game=${game}'`);await delay(1200);
  const shot=await send('Page.captureScreenshot',{format:'png'});await fs.writeFile(`/tmp/yiyi-hidpi-web-${game}-${dpr}x.png`,Buffer.from(shot.data,'base64'));
 }
}
for(const [width,height,dpr] of [[834,1194,2],[844,390,3],[390,844,3],[320,568,2]]){
 await send('Emulation.setDeviceMetricsOverride',{width,height,deviceScaleFactor:dpr,mobile:true});await delay(1500);
 const dimensions=await evaluate("(()=>{const c=document.getElementById('canvas');return [c.clientWidth,c.clientHeight,c.width,c.height]})()");
 assert.deepEqual(dimensions,[width,height,width*dpr,height*dpr]);console.log('RESIZE',JSON.stringify(dimensions));
}
assert.equal(errors.length,0,JSON.stringify(errors));console.log('PASS: live DPR changes, stable CSS layout, Web startup, no JS exceptions');ws.close();
