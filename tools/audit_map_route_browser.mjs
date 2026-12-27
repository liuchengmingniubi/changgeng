import {spawn} from 'node:child_process';
import {readFile, writeFile, mkdir, rm, copyFile} from 'node:fs/promises';
import {resolve, dirname} from 'node:path';
import {fileURLToPath, pathToFileURL} from 'node:url';
const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const out = resolve(root, 'previews/map_routes');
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


 await cdp('Page.navigate',{url:pathToFileURL(resolve(out,'play.html')).href});
 let ready=false;for(let i=0;i<100;i++){ready=await evaluate('document.body?.dataset.ready === "true"');if(ready)break;await pause(100);}check('map route preview loads',ready);if(!ready)throw Error('load failed');
 for(const id of ['village','wall','barracks','field']){
  await evaluate(`mapRoutes.select('${id}')`);
  const before=await evaluate('mapRoutes.position');await key('keyDown','KeyW','w');await pause(130);await key('keyUp','KeyW','w');check(id+' actual keyboard movement',await evaluate('mapRoutes.position[1]')<before[1]-5);
  for(let i=0;i<await evaluate('data.anchors.length');i++){
   await evaluate(`document.querySelector('#target').value='${i}';document.querySelector('#jump').click()`);
   check(id+' target '+i,await evaluate('!mapRoutes.blocked(mapRoutes.position)&&Math.hypot(pos[0]-data.anchors[Number(target.value)].pos[0],pos[1]-data.anchors[Number(target.value)].pos[1])<data.anchors[Number(target.value)].radius'));
  }
  check(id+' no large-step tunnelling',await evaluate('(()=>{for(const r of data.obstacles){const [x,y,w,h]=r,a=[x-20,y+h/2];if(!mapRoutes.blocked(a)){const p=mapRoutes.sweep(a,[w+40,0]);if(p[0]>=x)return false;}}return true;})()'));
  await evaluate('pos=[...data.spawn];overview=true;draw()');await pause(50);const shot=await cdp('Page.captureScreenshot',{format:'png'});await writeFile(resolve(out,id+'-collision.png'),Buffer.from(shot.data,'base64'));
 }
 check('no runtime exceptions',errors.length===0,JSON.stringify(errors));await cdp('Browser.close').catch(()=>{});
} catch(e){check('audit completes',false,String(e));} finally {
 socket?.close();chrome.kill();
 await writeFile(resolve(out,portable?'browser-audit-portable.json':'browser-audit.json'),JSON.stringify({results,errors},null,2)+'\n');
}
if(results.some(r=>!r.pass))process.exitCode=1;
