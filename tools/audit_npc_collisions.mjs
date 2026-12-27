import {spawn} from 'node:child_process';
import {readFile, writeFile, mkdir, rm, copyFile} from 'node:fs/promises';
import {resolve, dirname} from 'node:path';
import {fileURLToPath, pathToFileURL} from 'node:url';
const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const out = resolve(root, 'previews/npc_interiors');
const portable=false;
const targetDir=portable?resolve(out,'_browser-standalone'):out;
await mkdir(targetDir,{recursive:true});
if(portable)await copyFile(resolve(out,'play.html'),resolve(targetDir,'play.html'));
const profile = resolve(out, '_browser-audit');
await mkdir(profile, {recursive:true});
await rm(resolve(profile,'DevToolsActivePort'), {force:true});
const chrome = spawn('C:/Program Files/Google/Chrome/Application/chrome.exe', ['--headless','--disable-gpu','--no-first-run','--remote-debugging-port=0',`--user-data-dir=${profile}`,'about:blank'], {windowsHide:true, stdio:'ignore'});
let socket, id = 0; const pending=new Map(), errors=[], results=[];
const pause=ms=>new Promise(r=>setTimeout(r,ms));
function check(name, condition, detail=''){results.push({name,pass:!!condition,detail});if(!condition)console.error('FAIL',name,detail);else console.log('PASS',name);}
try {
 let port;
 for(let i=0;i<100;i++){try{port=Number((await readFile(resolve(profile,'DevToolsActivePort'),'utf8')).split('\n')[0]);if(port)break;}catch{} await pause(100);}
 if(!port)throw Error('Chrome debugging port unavailable');
 const pages=await(await fetch(`http://127.0.0.1:${port}/json/list`)).json();
 socket=new WebSocket(pages.find(p=>p.type==='page').webSocketDebuggerUrl);
 await new Promise((r,j)=>{socket.onopen=r;socket.onerror=j;});
 socket.onmessage=event=>{const msg=JSON.parse(event.data);if(msg.id){const p=pending.get(msg.id);if(p){pending.delete(msg.id);clearTimeout(p.timer);msg.error?p.reject(Error(JSON.stringify(msg.error))):p.resolve(msg.result);}}else if(msg.method==='Runtime.exceptionThrown')errors.push(msg.params.exceptionDetails);};
 function cdp(method,params={}){return new Promise((resolve,reject)=>{const next=++id;const timer=setTimeout(()=>{pending.delete(next);reject(Error('CDP timeout: '+method));},15000);pending.set(next,{resolve,reject,timer});socket.send(JSON.stringify({id:next,method,params}));});}
 async function evaluate(expression){const response=await cdp('Runtime.evaluate',{expression,returnByValue:true,awaitPromise:true});if(response.exceptionDetails)throw Error(JSON.stringify(response.exceptionDetails));return response.result.value;}
 async function key(type,code,key){await cdp('Input.dispatchKeyEvent',{type,code,key});}
 await cdp('Runtime.enable');await cdp('Page.enable');
 await cdp('Emulation.setDeviceMetricsOverride',{width:1280,height:1050,deviceScaleFactor:1,mobile:false});


 const catalog=JSON.parse(await readFile(resolve(root,'assets/art/npc_interiors/catalog.json'),'utf8'));
 const routes=JSON.parse(await readFile(resolve(out,'collision-audit.json'),'utf8'));
 for(const room of catalog){
  await cdp('Page.navigate',{url:pathToFileURL(resolve(out,room.id+'-walk.html')).href+'?check'});
  let loaded=false;for(let i=0;i<100;i++){loaded=await evaluate('document.body?.dataset.ready === "true"');if(loaded)break;await pause(100);}
  check(room.id+' playable scene loads',loaded);if(!loaded)throw Error(room.id+' failed: '+await evaluate('document.body.dataset.error'));
  const before=await evaluate('homePreview.position');await key('keyDown','KeyW','w');await pause(120);await key('keyUp','KeyW','w');
  check(room.id+' actual movement',await evaluate('homePreview.position[1]')<before[1]-5);
  const trace=await evaluate(`(()=>{const routes=${JSON.stringify(routes)}[${JSON.stringify(room.id)}].routes;for(const path of Object.values(routes))for(let i=1;i<path.length;i++){const a=path[i-1],b=path[i],p=homePreview.sweep(a,[b[0]-a[0],b[1]-a[1]]);if(Math.hypot(p[0]-b[0],p[1]-b[1])>0.01)return false;}return true;})()`);
  check(room.id+' all service routes clear in browser',trace);
  const objects=await evaluate('layout.objects.filter(o=>o.interaction)');
  for(const object of objects){await evaluate(`homePreview.setPosition(${JSON.stringify(object.interaction)})`);check(room.id+' anchor '+object.id,await evaluate('nearest()?.id')===object.id);}
  check(room.id+' solid furniture and wall boundaries',await evaluate('layout.objects.every(o=>homePreview.blocked([o.footprint[0]+o.footprint[2]/2,o.footprint[1]+o.footprint[3]/2]))&&homePreview.blocked([0,700])&&homePreview.blocked([700,900])'));
  await evaluate('homePreview.setPosition(layout.spawn);homePreview.setDebug(true)');await pause(60);
  const shot=await cdp('Page.captureScreenshot',{format:'png'});await writeFile(resolve(out,room.id+'-collision.png'),Buffer.from(shot.data,'base64'));
 }
 check('no runtime exceptions',errors.length===0,JSON.stringify(errors));await cdp('Browser.close').catch(()=>{});
} catch(e){check('audit completes',false,String(e));} finally {
 socket?.close();chrome.kill();
 await writeFile(resolve(out,portable?'browser-audit-portable.json':'collision-browser-audit.json'),JSON.stringify({results,errors},null,2)+'\n');
}
if(results.some(r=>!r.pass))process.exitCode=1;
