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
await send('Emulation.setDeviceMetricsOverride',{width:440,height:956,deviceScaleFactor:2,mobile:true});
await send('Page.navigate',{url:new URL('#game=bubble',gameURL).href});await ready();await delay(1500);
for(const game of ['tetris','bubble','breakout','sokoban','link','spot','mole','mines']){
 await evaluate(`location.hash='game=${game}'`);await delay(1000);
 assert.equal(await evaluate('window.YiyiShare.getGame()'),game);
 await touch(34,28);
 assert.equal(await evaluate('window.YiyiShare.getGame()'),'',`native back button: ${game}`);
 await evaluate(`location.hash='game=${game}'`);await delay(700);
 // Board tap / primary action and actual in-game menu/back navigation.
 await touch(220,450);await touch(220,920);
 const shot=await send('Page.captureScreenshot',{format:'png'});
 await fs.writeFile(`/tmp/yiyi-web-redesign-${game}.png`,Buffer.from(shot.data,'base64'));
 await touch(412,28);await delay(150);
 // Browser route change must dismiss any paused menu without trapping the next game.
 await evaluate("location.hash=''");await delay(500);
 assert.equal(await evaluate('window.YiyiShare.getGame()'),'');
 console.log('ROUTE / TOUCH / MENU',game);
}
for(const [width,height,dpr] of [[440,780,1],[320,568,2],[834,1194,2],[507,1024,2],[440,956,3]]){
 await send('Emulation.setDeviceMetricsOverride',{width,height,deviceScaleFactor:dpr,mobile:true});
 await evaluate("location.hash='game=mines'");await delay(750);
 assert.deepEqual(await evaluate("(()=>{const c=document.getElementById('canvas');return [c.clientWidth,c.clientHeight,c.width,c.height]})()"),[width,height,width*dpr,height*dpr]);
 console.log('DPR / RESIZE',width,height,dpr);
}
await send('Emulation.setDeviceMetricsOverride',{width:956,height:440,deviceScaleFactor:2,mobile:true});await delay(500);
assert.equal(await evaluate("document.getElementById('rotate-device').hidden"),false);
await send('Emulation.setDeviceMetricsOverride',{width:440,height:956,deviceScaleFactor:2,mobile:true});await delay(500);
assert.equal(await evaluate("document.getElementById('rotate-device').hidden"),true);
await evaluate('navigator.serviceWorker.ready.then(()=>true)');
await send('Network.emulateNetworkConditions',{offline:true,latency:0,downloadThroughput:0,uploadThroughput:0});
await send('Page.reload');await ready();await delay(1000);
assert.equal(await evaluate('window.YiyiShare.getGame()'),'mines');
assert.ok(await evaluate('!!navigator.serviceWorker.controller'));
console.log('OFFLINE RELOAD / SHARE ROUTE PASS');
assert.deepEqual(errors,[]);
console.log('PASS: eight production routes, native browser touch, menu route exit, five CSS/DPR sizes, rotation fallback, cached offline boot; no runtime console errors');
await send('Network.emulateNetworkConditions',{offline:false,latency:0,downloadThroughput:-1,uploadThroughput:-1});
ws.close();
