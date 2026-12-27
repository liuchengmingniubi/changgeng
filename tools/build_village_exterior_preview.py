"""Village exterior art board plus exact source-coordinate layout comparison."""
import base64
import json
import re
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
ART=ROOT/'assets/art/village_exterior'
OUT=ROOT/'previews/village_exterior'
OUT.mkdir(parents=True,exist_ok=True)
source=(ROOT/'main.gd').read_text(encoding='utf-8')
section=source.split('const HOUSE_DATA := [',1)[1].split('\n]',1)[0]
houses=[]
styles={0:0,1:1,6:2,8:3,9:4,10:5,11:6,14:7}
for index,match in enumerate(re.finditer(r'\["([^"]+)",Rect2\(([^)]+)\),Vector2\(([^)]+)\)\]',section)):
    name=match.group(1);x,y,w,h=map(float,match.group(2).split(','))
    box=[x*3,y*3,w*3,h*3]
    door=[(x*2+w)*1.5,(y*2+h*2+30)*1.5]
    if index in [6,8,9,10,14]:door[0]=(x*2+w*2-36)*1.5
    if index==0:door=[356*1.5,352*1.5]
    if index==4:door=[2160*1.5,230*1.5]
    houses.append(dict(index=index,name=name,rect=box,door=door,style=styles.get(index,index%2)))
assert len(houses)==19,len(houses)
def data(name):return 'data:image/png;base64,'+base64.b64encode((ART/name).read_bytes()).decode('ascii')
world=(ROOT/'world_layout.gd').read_text(encoding='utf-8')
roads=[list(map(float,r.split(','))) for r in re.findall(r'Rect2\(([\d., -]+)\)',world.split('const ROAD_RECTS :=',1)[1].split('\n',1)[0])]
pond=list(map(float,re.search(r'const POND := Rect2\(([^)]+)\)',world)[1].split(',')))
bounds=[float(v)*1.5 for v in re.search(r'const BASE_RECT := Rect2\(([^)]+)\)',world)[1].split(',')]
payload=dict(bounds=bounds,houses=houses,roads=roads,pond=pond,map=data('village-concept.png'),atlas=data('house-atlas.png'))
template=(ROOT/'tools/village_exterior_preview.html').read_text(encoding='utf-8')
page=template.replace('/*DATA*/null',json.dumps(payload,ensure_ascii=False).replace('</','<\\/'))
page=page.replace('__FALLBACK__',payload['map'])
(OUT/'preview.html').write_text(page,encoding='utf-8')
(ART/'layout-reference.json').write_text(json.dumps(houses,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print('Built exterior preview with19 source-coordinate house plots')
