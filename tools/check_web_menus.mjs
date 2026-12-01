import fs from 'node:fs/promises';
import assert from 'node:assert/strict';
const debugURL = process.argv[2] || 'http://127.0.0.1:9254';
const gameURL = process.argv[3] || 'http://127.0.0.1:8784/web/';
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
await send('Storage.clearDataForOrigin',{origin:new URL(gameURL).origin,storageTypes:'all'});
await send('Page.navigate',{url:gameURL});
try {await ready();} catch(e){console.log(await evaluate('({error:window.YiyiPackError,mounted:window.YiyiPacksMounted,text:document.body.innerText})'),errors);throw e;}
assert.equal(await evaluate('window.YiyiPacksMounted'),true);
const expectedVersion=(await fs.readFile('builds/web/pwa.js','utf8')).match(/currentVersion: '([^']+)'/)[1];
assert.equal(await evaluate('JSON.parse(window.YiyiUpdate.state()).currentVersion'),expectedVersion);
console.log('CURRENT LOCAL BUILD',expectedVersion);

const out=process.env.YIYI_SCREENSHOT_DIR || 'docs/menu-review/';
await fs.mkdir(out,{recursive:true});
async function shot(name){const image=await send('Page.captureScreenshot',{format:'png'});await fs.writeFile(out+name+'.png',Buffer.from(image.data,'base64'));}
await shot('web-home');
await send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x:80,y:330}]});
for(const y of [300,260,220,180]) {await send('Input.dispatchTouchEvent',{type:'touchMove',touchPoints:[{x:80,y}]});await delay(40);}
await send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});await delay(400);
assert.equal(await evaluate('window.YiyiShare.getGame()'),'','card scroll is not a launch');
await send('Page.reload');await ready();await delay(700);
await touch(382,354);
assert.equal(await evaluate('window.YiyiShare.getGame()'),'','favorite does not launch');
await touch(80,320);
assert.equal(await evaluate('window.YiyiShare.getGame()'),'memory','cover tap launches');
await touch(370,30);
await touch(235,282);
assert.equal(await evaluate('window.YiyiShare.getGame()'),'memory','title tap launches');
await touch(370,30);
console.log('HOME CARD: cover, title, favorite isolation, scroll cancellation PASS');
await evaluate('navigator.serviceWorker.ready.then(()=>true)');
await send('Network.emulateNetworkConditions',{offline:true,latency:0,downloadThroughput:0,uploadThroughput:0});
await send('Page.reload');await ready();

for(const game of ['memory','watermelon','uno','gomoku','ludo','2048','reversi','tap_match','snake','jigsaw','dice','tetris','bubble','mole','breakout','sokoban','link','spot','mines']) {
 await evaluate(`location.hash='game=${game}'`);await delay(800);
 await shot('web-entry-'+game);
 await touch(370,30);
 assert.equal(await evaluate('window.YiyiShare.getGame()'),'','entry back '+game);
 console.log('WEB ENTRY / TOUCH BACK',game);
}
await send('Emulation.setDeviceMetricsOverride',{width:320,height:568,deviceScaleFactor:3,mobile:true});
await evaluate("location.hash='game=gomoku'");await delay(1000);await shot('web-small-dpr3');
await send('Emulation.setDeviceMetricsOverride',{width:568,height:320,deviceScaleFactor:1,mobile:true});await delay(500);
assert.equal(await evaluate("document.getElementById('rotate-device').hidden"),false);
await send('Emulation.setDeviceMetricsOverride',{width:320,height:568,deviceScaleFactor:1,mobile:true});await delay(500);
assert.equal(await evaluate("document.getElementById('rotate-device').hidden"),true);
await touch(250,30);
assert.equal(await evaluate('window.YiyiShare.getGame()'),'');
assert.deepEqual(errors,[]);
console.log('PASS: 19 entry screens, touch return, 320 DPR3, rotation retained modal, no runtime errors');
ws.close();
