import {spawn} from 'node:child_process';
import {readFile, writeFile, mkdir, rm, copyFile} from 'node:fs/promises';
import {resolve, dirname} from 'node:path';
import {fileURLToPath, pathToFileURL} from 'node:url';
const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const out = resolve(root, 'previews/home_reference');
const portable=process.argv.includes('--portable');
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
 const pageUrl=pathToFileURL(resolve(targetDir,'play.html')).href+'?check';
 if(portable){
  await cdp('Emulation.setScriptExecutionDisabled',{value:true});
  await cdp('Page.navigate',{url:pageUrl});
  let visible=false;for(let i=0;i<100;i++){visible=await evaluate('!!document.querySelector("#room-backdrop")?.complete && document.querySelector("#room-backdrop").naturalWidth===1536');if(visible)break;await pause(100);}
  check('static room visible even with JavaScript disabled',visible);
  const fallback=await cdp('Page.captureScreenshot',{format:'png'});await writeFile(resolve(out,'static-fallback.png'),Buffer.from(fallback.data,'base64'));
  await cdp('Emulation.setScriptExecutionDisabled',{value:false});
  await cdp('Page.navigate',{url:'about:blank'});
 }
 await cdp('Page.navigate',{url:pageUrl});
 let loaded=false;for(let i=0;i<100;i++){loaded=await evaluate('document.body?.dataset.ready === "true"');if(loaded)break;await pause(100);}check('images and scene load',loaded);if(!loaded){console.log(await evaluate('JSON.stringify({status:document.querySelector("#status")?.textContent,data:document.body.dataset,image:document.querySelector("#room-backdrop")?.naturalWidth,script:typeof assets,ready:typeof ready,resources:performance.getEntriesByType("resource").map(r=>({type:r.initiatorType,length:r.name.length}))})'));throw Error('Scene failed to load');}
 if(portable)check('standalone file uses only embedded images',await evaluate('Array.from(document.images).every(i=>i.src.startsWith("data:")) && !performance.getEntriesByType("resource").some(r=>!r.name.startsWith("data:"))'));
 check('new hero has sixteen nonempty transparent frames',await evaluate('heroFrames.length===4&&heroFrames.every(row=>row.length===4&&row.every(f=>f.w>0&&f.h>0))&&layout.hero.texture==="hero-home-v4.png"&&heroScale>0'));
 check('old tea table location is clear',await evaluate('!homePreview.blocked([700,700])&&homePreview.layout.objects.find(o=>o.id==="tea_table").footprint[0]===943'));
 for(const [code,keyName,row] of [['KeyW','w',3],['KeyS','s',0],['KeyA','a',1],['KeyD','d',2]]){
  await evaluate('homePreview.setPosition([600,580])');await key('keyDown',code,keyName);await pause(120);await key('keyUp',code,keyName);
  check('new hero direction '+keyName,await evaluate('facing')===row);
 }
 await evaluate('homePreview.setPosition([699,825])');await key('keyDown','KeyF','f');await key('keyUp','KeyF','f');
 const exitTitle=await evaluate('document.querySelector("#title").textContent');check('exit takes priority over nearby tea table',exitTitle==='家门出口',exitTitle);
 await key('keyDown','Escape','Escape');await key('keyUp','Escape','Escape');
 await evaluate('homePreview.setPosition([1320,700])');await key('keyDown','KeyF','f');await key('keyUp','KeyF','f');
 check('removed side desk has no ghost interaction',!await evaluate('document.querySelector("#modal").classList.contains("open")'));
 await key('keyDown','Escape','Escape');await key('keyUp','Escape','Escape');
 check('removed partition leaves continuous floor',await evaluate('Math.abs(homePreview.sweep([960,600],[160,0])[0]-1120)<0.01 && !homePreview.layout.objects.some(o=>["side_desk","chair","partition_post","partition_beam","door_frame"].includes(o.id))'));
 await evaluate('homePreview.setPosition([960,600])');await key('keyDown','KeyD','d');await pause(500);await key('keyUp','KeyD','d');check('actual walking crosses former partition',await evaluate('homePreview.position[0] > 1045'));
 const anchors=await evaluate('homePreview.layout.objects.filter(o=>o.interaction)');
 for(const object of anchors){
  await evaluate(`homePreview.setPosition(${JSON.stringify(object.interaction)})`);
  await key('keyDown','KeyF','f');await key('keyUp','KeyF','f');
  check('anchor selects '+object.id,await evaluate('document.querySelector("#modal").classList.contains("open") && document.querySelector("#title").textContent')===object.name);
  await key('keyDown','Escape','Escape');await key('keyUp','Escape','Escape');
 }
 await evaluate('homePreview.setPosition([450,580])');const before=await evaluate('homePreview.position');
 await key('keyDown','KeyD','d');await pause(250);await key('keyUp','KeyD','d');const after=await evaluate('homePreview.position');check('actual D key moves player',after[0]>before[0]+10,JSON.stringify({before,after}));
 await key('keyDown','KeyR','r');await key('keyUp','KeyR','r');check('reset returns to spawn',await evaluate('JSON.stringify(homePreview.position)===JSON.stringify(homePreview.layout.spawn)'));
 await evaluate('homePreview.setPosition([1065,780])');await key('keyDown','KeyW','w');await pause(250);
 const blockedAt=await evaluate('homePreview.position'),walkAt=await evaluate('walkTime');await pause(120);
 check('table blocks held movement and stops walk animation',blockedAt[1]>=768&&JSON.stringify(blockedAt)===JSON.stringify(await evaluate('homePreview.position'))&&walkAt===await evaluate('walkTime')&&!await evaluate('moving'));
 await key('keyUp','KeyW','w');
 await evaluate('homePreview.setPosition([450,580])');await key('keyDown','KeyD','d');await pause(60);
 await evaluate('window.dispatchEvent(new Event("blur"))');await pause(80);const blurAt=await evaluate('homePreview.position');await pause(100);
 check('focus loss clears held movement',JSON.stringify(blurAt)===JSON.stringify(await evaluate('homePreview.position')));await key('keyUp','KeyD','d');
 await evaluate('homePreview.setPosition([1064,789])');await key('keyDown','KeyF','f');await key('keyUp','KeyF','f');const stopped=await evaluate('homePreview.position');await key('keyDown','KeyD','d');await pause(180);await key('keyUp','KeyD','d');check('interaction panel pauses movement',JSON.stringify(stopped)===JSON.stringify(await evaluate('homePreview.position')));
 await key('keyDown','Escape','Escape');await key('keyUp','Escape','Escape');
 const labels=await evaluate('document.querySelector("#space").textContent');await key('keyDown','F2','F2');await key('keyUp','F2','F2');await pause(80);check('F2 toggles movement overlay',labels!==await evaluate('document.querySelector("#space").textContent'));
 await evaluate('homePreview.setDebug(false);homePreview.setPosition([700,650])');
 const clickAt=await evaluate('(()=>{const r=document.querySelector("canvas").getBoundingClientRect();return {x:r.left+900/1536*r.width,y:r.top+650/1024*r.height};})()');
 await cdp('Input.dispatchMouseEvent',{type:'mousePressed',button:'left',clickCount:1,...clickAt});
 await cdp('Input.dispatchMouseEvent',{type:'mouseReleased',button:'left',clickCount:1,...clickAt});
 check('real left click starts slash along current facing',await evaluate('attackTime>0&&facing===2'));
 const fixed=await evaluate('homePreview.position');await key('keyDown','KeyD','d');await pause(120);await key('keyUp','KeyD','d');
 check('slash keeps planted feet',JSON.stringify(fixed)===JSON.stringify(await evaluate('homePreview.position')));
 const slashShot=await cdp('Page.captureScreenshot',{format:'png'});await writeFile(resolve(out,'iron-slash-preview.png'),Buffer.from(slashShot.data,'base64'));
 await pause(550);check('slash returns to idle',await evaluate('attackTime===0'));
 for(const [code,keyName,row] of [['KeyW','w',3],['KeyS','s',0],['KeyA','a',1],['KeyD','d',2]]){
  await evaluate('homePreview.setPosition([700,650])');await key('keyDown',code,keyName);await pause(100);await key('keyUp',code,keyName);
  await cdp('Input.dispatchMouseEvent',{type:'mousePressed',button:'left',clickCount:1,...clickAt});await cdp('Input.dispatchMouseEvent',{type:'mouseReleased',button:'left',clickCount:1,...clickAt});
  check('slash locks character direction '+keyName,await evaluate('attackTime>0&&facing')===row);
  await key('keyDown',row===1?'KeyD':'KeyA',row===1?'d':'a');await pause(80);await key('keyUp',row===1?'KeyD':'KeyA',row===1?'d':'a');
  check('movement cannot turn mid-slash '+keyName,await evaluate('facing')===row);
  const directionShot=await cdp('Page.captureScreenshot',{format:'png'});await writeFile(resolve(out,`iron-slash-direction-${row}.png`),Buffer.from(directionShot.data,'base64'));
  await pause(550);
 }
 check('no browser runtime exceptions',errors.length===0,JSON.stringify(errors));
 check('sword qi appears only during active slash',await evaluate('qiAlpha(0)===0&&qiAlpha(0.22)===0&&qiAlpha(0.5)>0.99&&qiAlpha(0.78)===0&&qiAlpha(1)===0'));
 await evaluate('homePreview.setPosition([700,650]);facing=2;attackTime=0.28');await pause(35);
 const qiShot=await cdp('Page.captureScreenshot',{format:'png'});await writeFile(resolve(out,'sword-qi-preview.png'),Buffer.from(qiShot.data,'base64'));
 await pause(350);
 await evaluate('homePreview.setDebug(false);homePreview.setPosition([1065,620])');await pause(80);
 const shot=await cdp('Page.captureScreenshot',{format:'png'});await writeFile(resolve(out,'audit-behind-table.png'),Buffer.from(shot.data,'base64'));
 await evaluate('homePreview.setPosition([1320,700])');await pause(80);const floorShot=await cdp('Page.captureScreenshot',{format:'png'});await writeFile(resolve(out,'open-floor-preview.png'),Buffer.from(floorShot.data,'base64'));
 await cdp('Browser.close').catch(()=>{});
} catch(e){check('audit completes',false,String(e));} finally {
 socket?.close();chrome.kill();
 await writeFile(resolve(out,portable?'browser-audit-portable.json':'browser-audit.json'),JSON.stringify({results,errors},null,2)+'\n');
}
if(results.some(r=>!r.pass))process.exitCode=1;
