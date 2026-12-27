import {spawn} from 'node:child_process';
import {readFile, writeFile, mkdir, rm, copyFile} from 'node:fs/promises';
import {resolve, dirname} from 'node:path';
import {fileURLToPath, pathToFileURL} from 'node:url';
const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const out = resolve(root, 'previews/home_yard_v2');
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


 await cdp('Page.navigate',{url:pathToFileURL(resolve(out,'play.html')).href+'?check'});
 let ready=false;for(let i=0;i<100;i++){ready=await evaluate('document.body?.dataset.ready === "true"');if(ready)break;await pause(100);}check('yard images and character load',ready);if(!ready)throw Error(await evaluate('document.body.dataset.error'));
 check('exactly12 passable plots',await evaluate('layout.objects.filter(o=>o.action==="farm").length===12&&layout.objects.filter(o=>o.action==="farm").every(o=>!homePreview.blocked(o.interaction))'));
 const routeData=JSON.parse(await readFile(resolve(out,'collision-audit.json'),'utf8'));
 check('all routes clear in actual browser physics',await evaluate(`(()=>{const routes=${JSON.stringify(routeData.routes)};for(const route of Object.values(routes))for(let i=1;i<route.length;i++){const a=route[i-1],b=route[i],p=homePreview.sweep(a,[b[0]-a[0],b[1]-a[1]]);if(Math.hypot(p[0]-b[0],p[1]-b[1])>0.01)return false;}return true;})()`));
 for(const obj of await evaluate('layout.objects.filter(o=>o.interaction)')){await evaluate(`homePreview.setPosition(${JSON.stringify(obj.interaction)})`);check('reachable anchor '+obj.id,await evaluate('nearest()?.id')===obj.id);}
 await evaluate('homePreview.setPosition([470,490])');await key('keyDown','KeyW','w');await pause(450);await key('keyUp','KeyW','w');check('actual walking cannot enter house wall',await evaluate('homePreview.position[1]>=455&&homePreview.position[1]<475'));
 await evaluate('homePreview.setPosition([370,720])');await key('keyDown','KeyA','a');await pause(400);await key('keyUp','KeyA','a');check('actual walking stops at well',await evaluate('homePreview.position[0]>=340&&homePreview.position[0]<360'));
 await evaluate('homePreview.setPosition([735,800])');await key('keyDown','KeyS','s');await pause(650);await key('keyUp','KeyS','s');check('actual walking through open gate',await evaluate('homePreview.position[1]>925'));
 await evaluate('homePreview.setPosition([470,780])');await key('keyDown','KeyS','s');await pause(400);await key('keyUp','KeyS','s');check('actual front fence blocks walking',await evaluate('homePreview.position[1]<805'));
 await evaluate('homePreview.setPosition([470,750]);homePreview.setDebug(true)');await pause(80);let shot=await cdp('Page.captureScreenshot',{format:'png'});await writeFile(resolve(out,'collision-preview.png'),Buffer.from(shot.data,'base64'));
 await evaluate('homePreview.setDebug(false)');await pause(80);shot=await cdp('Page.captureScreenshot',{format:'png'});await writeFile(resolve(out,'yard-preview.png'),Buffer.from(shot.data,'base64'));
 check('no runtime exceptions',errors.length===0,JSON.stringify(errors));await cdp('Browser.close').catch(()=>{});
} catch(e){check('audit completes',false,String(e));} finally {
 socket?.close();chrome.kill();
 await writeFile(resolve(out,portable?'browser-audit-portable.json':'browser-audit.json'),JSON.stringify({results,errors},null,2)+'\n');
}
if(results.some(r=>!r.pass))process.exitCode=1;
