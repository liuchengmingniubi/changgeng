import json
import base64
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
ART=ROOT/'assets/art/home_yard_v2'
OUT=ROOT/'previews/home_yard_v2'
ART.mkdir(exist_ok=True);OUT.mkdir(parents=True,exist_ok=True)
base=json.loads((ROOT/'assets/art/home_reference/layout.json').read_text(encoding='utf-8'))
data={k:base[k] for k in ('schema','size','foot_radius','speed','hero')}
data.update(room_id='hero_yard',texture='yard.png',art_root='res://assets/art/home_yard_v2/',atmosphere=False,spawn=[470,490],bounds=[125,170,1290,800],exit=[690,875,95,65],front_walls=[],objects=[])
items=[
 ('house','陆家房门',[230,170,470,275],15,[470,490],'home'),
 ('well','水井',[195,675,135,80],545,[370,720],'water'),
 ('chest','农具箱',[610,545,115,45],500,[665,625],'storage'),
 ('wood','柴堆',[130,485,90,35],445,None,'inspect'),
 ('rack','农具架',[160,395,70,35],330,None,'inspect'),
 ('vase','门边花盆',[335,420,45,40],370,None,'inspect'),
 ('logs','门边木料',[565,425,65,35],395,None,'inspect'),
 ('tree','树干',[1285,280,80,45],120,None,'inspect'),
 ('fence_left_1','左围栏上段',[90,170,22,260],170,None,'inspect'),
 ('fence_left_2','左围栏中段',[70,430,22,250],410,None,'inspect'),
 ('fence_left_3','左围栏下段',[45,680,25,210],660,None,'inspect'),
 ('fence_right_1','右围栏上段',[1430,170,22,260],170,None,'inspect'),
 ('fence_right_2','右围栏中段',[1455,430,22,250],410,None,'inspect'),
 ('fence_right_3','右围栏下段',[1480,680,25,210],660,None,'inspect'),
 ('fence_front_left','左前围栏',[50,815,560,80],795,None,'inspect'),
 ('gate_left','左院门扇',[605,805,65,105],790,None,'inspect'),
 ('gate_right','右院门扇',[805,805,75,105],790,None,'inspect'),
 ('fence_front_right','右前围栏',[880,815,630,80],795,None,'inspect')]
for id,name,box,top,anchor,action in items:
 x,y,w,h=box
 obj=dict(id=id,name=name,footprint=box,sort=y+h,polygon=[[x,top],[x+w,top],[x+w,y+h],[x,y+h]],action=action)
 if anchor:obj['interaction']=anchor
 data['objects'].append(obj)
# Wider roof/canopy silhouettes occlude the hero, while only grounded bodies block feet.
for obj in data['objects']:
 if obj['id']=='tree':obj['polygon']=[[1140,125],[1220,20],[1350,0],[1500,30],[1530,170],[1460,250],[1370,275],[1365,325],[1285,325],[1280,275],[1180,240]]
 if obj['id']=='house':obj['polygon']=[[200,220],[250,70],[575,60],[575,20],[630,20],[655,80],[730,220],[700,270],[700,445],[230,445],[230,270]]
 if obj['id']=='well':obj['polygon']=[[175,610],[195,560],[215,545],[295,545],[320,560],[345,610],[330,630],[330,755],[195,755],[195,630]]
for row in range(3):
 for col in range(4):
  i=row*4+col;x=[860,1015,1170,1325][col];y=430+row*130
  data['objects'].append(dict(id=f'plot_{i}',name=f'农田{i+1}',footprint=[x-60,y-49,120,98],sort=0,polygon=[],solid=False,interaction=[x,y],action='farm',plot_index=i))
(ART/'layout.json').write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
if not (ART/'yard.png').exists():
 print('Layout ready; yard artwork not yet copied')
 raise SystemExit(0)
def image(path):return 'data:image/png;base64,'+base64.b64encode(path.read_bytes()).decode('ascii')
assets={'hero':image(ROOT/'assets/art/home_reference/hero-home-v4.png'),'attack':image(ROOT/'assets/art/hero_iron_attack_v5.png')}
page=(ROOT/'tools/home_reference_preview.html').read_text(encoding='utf-8').replace('/*LAYOUT*/null',json.dumps(data,ensure_ascii=False)).replace('/*ASSETS*/null',json.dumps(assets)).replace('__ROOM_DATA_URL__',image(ART/'yard.png'))
page=page.replace('主角的家','陆家院子').replace('家门出口','院门出口')
(OUT/'play.html').write_text(page,encoding='utf-8')
print('Built home yard art and collision preview with12 plots')
