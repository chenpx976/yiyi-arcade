import fs from 'node:fs/promises';
import assert from 'node:assert/strict';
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
await send('Runtime.enable');await send('Page.enable');await send('Network.enable');
await send('Emulation.setTouchEmulationEnabled',{enabled:true});
await send('Emulation.setDeviceMetricsOverride',{width:440,height:956,deviceScaleFactor:1,mobile:true});
await send('Page.navigate',{url:gameURL});
try {await ready();} catch(e){console.log(await evaluate('({error:window.YiyiPackError,mounted:window.YiyiPacksMounted,text:document.body.innerText})'),errors);throw e;}
assert.equal(await evaluate('window.YiyiPacksMounted'),true);
await evaluate('navigator.serviceWorker.ready.then(()=>true)');
await send('Network.emulateNetworkConditions',{offline:true,latency:0,downloadThroughput:0,uploadThroughput:0});
await send('Page.reload');await ready();
assert.equal(await evaluate('window.YiyiPacksMounted'),true);
for(const game of ['memory','watermelon','uno','gomoku','ludo','2048','reversi','tap_match','snake','jigsaw','dice','tetris','bubble','mole','breakout','sokoban','link','spot','mines']) {
 await evaluate(`location.hash='game=${game}'`);await delay(700);
 assert.equal(await evaluate('window.YiyiShare.getGame()'),game);
 if(game==='uno'){await touch(220,630);await delay(600);}
 await touch(220,450);
 const shot=await send('Page.captureScreenshot',{format:'png'});
 await fs.writeFile(`/tmp/yiyi-split-${game}.png`,Buffer.from(shot.data,'base64'));
 await touch(34,28);await delay(250);
 // A fresh save can finish Sokoban's first level on the test tap. The result
 // modal then owns input; continuing saves may instead return directly above.
 if(game==='sokoban' && await evaluate('window.YiyiShare.getGame()')==='sokoban') {
  await touch(220,519);await touch(34,28);await delay(250);
 }
 assert.equal(await evaluate('window.YiyiShare.getGame()'),'','back '+game);
 console.log('OFFLINE GAME / TOUCH / BACK',game);
}
assert.deepEqual(errors,[]);
console.log('PASS all 19 games offline after cold reload, all packs mounted before play, no runtime errors');
await send('Network.emulateNetworkConditions',{offline:false,latency:0,downloadThroughput:-1,uploadThroughput:-1});ws.close();
