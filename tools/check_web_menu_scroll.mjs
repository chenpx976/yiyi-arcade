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

const out=process.env.YIYI_SCREENSHOT_DIR || 'docs/menu-review/';
await fs.mkdir(out,{recursive:true});
async function shot(name){const image=await send('Page.captureScreenshot',{format:'png'});await fs.writeFile(out+name+'.png',Buffer.from(image.data,'base64'));}

await evaluate("location.hash='game=ludo'");await delay(1000);
await touch(220,678);await delay(500);await touch(398,28);
await send('Emulation.setDeviceMetricsOverride',{width:320,height:568,deviceScaleFactor:2,mobile:true});await delay(800);
await shot('web-long-menu-top');
for(let swipe=0;swipe<3;swipe++) {
 await send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x:160,y:455}]});
 for(const y of [420,380,340,300,260,220,180,140]) {await send('Input.dispatchTouchEvent',{type:'touchMove',touchPoints:[{x:160,y}]});await delay(45);}
 await send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});await delay(300);
}
await shot('web-long-menu-scrolled');
assert.equal(await evaluate('window.YiyiShare.getGame()'),'ludo');
await touch(160,516);
assert.equal(await evaluate('window.YiyiShare.getGame()'),'');
assert.deepEqual(errors,[]);
console.log('PASS: mobile long menu swipes reach the bottom Return button, drag never activated options, final build no runtime errors');
ws.close();
