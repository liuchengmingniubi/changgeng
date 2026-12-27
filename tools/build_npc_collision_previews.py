import json
import base64
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
ART=ROOT/'assets/art/npc_interiors'
OUT=ROOT/'previews/npc_interiors'
def image(path):return 'data:image/png;base64,'+base64.b64encode(path.read_bytes()).decode('ascii')
template=(ROOT/'tools/home_reference_preview.html').read_text(encoding='utf-8')
assets={'hero':image(ROOT/'assets/art/home_reference/hero-home-v4.png'),'attack':image(ROOT/'assets/art/hero_iron_attack_v5.png')}
for room in json.loads((ART/'catalog.json').read_text(encoding='utf-8')):
    layout=json.loads((ART/'layouts'/f'{room["id"]}.json').read_text(encoding='utf-8'))
    page=template.replace('/*LAYOUT*/null',json.dumps(layout,ensure_ascii=False)).replace('/*ASSETS*/null',json.dumps(assets)).replace('__ROOM_DATA_URL__',image(ART/room['texture']))
    page=page.replace('主角的家',room['name']).replace('家门出口','离开房间')
    page=page.replace('<header>','<header><a href="gallery.html" style="color:#efdbb3">返回房间列表</a>')
    (OUT/f'{room["id"]}-walk.html').write_text(page,encoding='utf-8')
print('Built seven walkable room previews')
