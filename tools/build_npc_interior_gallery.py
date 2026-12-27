"""Package seven room artworks into one portable local review file."""
import base64
import html
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / 'assets/art/npc_interiors'
OUT = ROOT / 'previews/npc_interiors'
rooms = json.loads((ART / 'catalog.json').read_text(encoding='utf-8'))
OUT.mkdir(parents=True, exist_ok=True)
for room in rooms:
    data = (ART / room['texture']).read_bytes()
    assert data[:8] == b'\x89PNG\r\n\x1a\n', room['id']
    width, height = int.from_bytes(data[16:20], 'big'), int.from_bytes(data[20:24], 'big')
    assert (width, height) == (1536, 1024), (room['id'], width, height)
    room['image'] = 'data:image/png;base64,' + base64.b64encode(data).decode('ascii')
first = rooms[0]['image']
rooms[0]['image'] = None
buttons = ''.join('<button>' + html.escape(r['name']) + '</button>' for r in rooms)
page = '''<!doctype html><html lang="zh-CN"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>东沙村 · NPC室内美术</title>
<style>*{box-sizing:border-box}body{margin:0;background:#14100c;color:#eedfc3;font:16px 'Microsoft YaHei',sans-serif}main{max-width:1280px;margin:auto;padding:20px}h1{font-size:24px}nav{display:flex;flex-wrap:wrap;gap:8px;margin-bottom:16px}button{padding:10px 15px;background:#30251a;color:#eedfc3;border:1px solid #715839;border-radius:5px;cursor:pointer}button.active{border-color:#e1bd7a;background:#57412a}img{display:block;width:100%;height:auto}p{line-height:1.7;color:#bdab8d}</style>
<main><h1>东沙村 · NPC室内美术</h1><nav>__BUTTONS__</nav><h2 id="name">田敬修 · 村长家</h2><p><a id="walk" href="elder-walk.html" style="color:#efdbb3">进入可走动预览 · WASD移动 / F2碰撞箱</a></p><p id="brief">议事长桌、村图与旧兵器</p><img id="room" src="__FIRST__" alt="NPC室内场景"><p>点击上方人物切换。已提供逐间可走动碰撞预览；正式游戏入口尚未接入。</p></main>
<script>const rooms=__DATA__;rooms[0].image=document.querySelector('#room').src;let current=0;function show(i){current=i;document.querySelector("#walk").href=rooms[i].id+"-walk.html";document.querySelector('#room').src=rooms[i].image;document.querySelector('#name').textContent=rooms[i].name;document.querySelector('#brief').textContent=rooms[i].brief;document.querySelectorAll('button').forEach((b,n)=>b.classList.toggle('active',n===i));}document.querySelectorAll('button').forEach((b,i)=>b.onclick=()=>show(i));show(0);window.npcGallery={rooms,show,get current(){return current;}};</script></html>'''
page = page.replace('__BUTTONS__', buttons).replace('__FIRST__', first).replace('__DATA__', json.dumps(rooms, ensure_ascii=False).replace('</', '<\\/'))
(OUT / 'gallery.html').write_text(page, encoding='utf-8')
print('Built seven-room portable gallery:', OUT / 'gallery.html')
