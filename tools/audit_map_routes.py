"""Offline extraction of existing Godot geometry for route diagnostics.
Native tests remain the authority; this does not execute GDScript.
"""
import json, re, math
from pathlib import Path
from collections import deque
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'previews/map_routes';OUT.mkdir(parents=True,exist_ok=True)
main=(ROOT/'main.gd').read_text(encoding='utf-8')
world=(ROOT/'world_layout.gd').read_text(encoding='utf-8')
front=(ROOT/'frontier.gd').read_text(encoding='utf-8')
art=(ROOT/'village_left_art.gd').read_text(encoding='utf-8')
cooking=(ROOT/'cooking.gd').read_text(encoding='utf-8')
commissions=(ROOT/'commissions.gd').read_text(encoding='utf-8')
def rects(s):return [list(map(float,m.split(','))) for m in re.findall(r'Rect2\(([\d., -]+)\)',s)]
def points(s):return [list(map(float,m.split(','))) for m in re.findall(r'Vector2\(([\d., -]+)\)',s)]
def scale(r,k):return [v*k for v in r]
def inside(p,r,g=0):return r[0]-g<=p[0]<r[0]+r[2]+g and r[1]-g<=p[1]<r[1]+r[3]+g
section=main.split('const HOUSE_DATA := [',1)[1].split('\n]',1)[0]
houses=[];old_doors=[];anchors=[]
for i,m in enumerate(re.finditer(r'\["([^"]+)",Rect2\(([^)]+)\),Vector2\(([^)]+)\)\]',section)):
 r=list(map(float,m[2].split(',')));x,y,w,h=scale(r,2);houses.append([x,y,w,h]);old_doors.append(scale(list(map(float,m[3].split(','))),2))
 d=[x+w-36 if i in [6,8,9,10,14] else x+w/2,y+h+30]
 if i==0:d=[356,352]
 if i==4:d=[x-20,y+114]
 anchors.append(dict(id='house_'+str(i),name=m[1],pos=scale(d,1.5),radius=60))
solid=houses+rects(world.split('g.obstacles.clear()',1)[1].split('g.obstacles.append_array(pond_solids())',1)[0])
px,py,pw,ph=rects(world.split('const POND :=',1)[1].split('\n',1)[0])[0]
solid.extend([[px,py+19,pw,ph-38],[px+27,py+5,pw-54,ph-10],[px+57,py-2,pw-114,ph+4]])
solid+=rects(world.split('const VILLAGE_WALLS := [',1)[1].split(']',1)[0])
fences=rects(world.split('fences=[',1)[1].split(']',1)[0]);solid+=fences
painted_houses={int(i) for i in re.findall(r'(\d+):\d+',art.split('func house_style(',1)[1].split('func house_slices(',1)[0])}
if (ROOT/'assets/art/village_layout_v2/elder-hall.png').is_file():
 painted_houses.add(6)
for i in [0,6,8,9,10,11,14]:
 if i not in painted_houses:
  x,y,w,h=houses[i];solid.append([x+24,y+h+8,32,29])
actor_section=main.split('elif scene_id == "village":',1)[1].split('elif frontier.SIZES',1)[0]
for m in re.finditer(r'\{"id":"([^"]+)"[^\n]+?"pos":Vector2\(([\d., -]+)\)',actor_section):anchors.append(dict(id=m[1],name=m[1],pos=scale(list(map(float,m[2].split(','))),1.5),radius=60))
mill_pos=points(cooking.split('const MILL_POS :=',1)[1].split('\n',1)[0])[0]
mill_offset=points(cooking.split('const MILL_RETURN :=',1)[1].split('\n',1)[0])[0]
mill_return=[a+b for a,b in zip(mill_pos,mill_offset)]
board_pos=points(commissions.split('const BOARD_POS=',1)[1].split('\n',1)[0])[0]
storage_pos=scale(points(world.split('g.actors.append({"id":"garden_storage"',1)[1].split('\n',1)[0])[0],1.5)
for id,p in [('wall',[4080,1410]),('gate_return',[4020,1410]),('commission_board',board_pos),('mill_entry',mill_pos),('garden_storage',storage_pos)]:anchors.append(dict(id=id,name=id,pos=p,radius=60))
for row in range(3):
 for col in range(4):anchors.append(dict(id=f'farm_{row*4+col}',name='农田',pos=scale([200+col*84,430+row*84],1.5),radius=32))
# The original setup adds trees before replacing raw house actor coordinates.
tree_actors=old_doors+[scale(a['pos'],1/1.5) for a in anchors if not a['id'].startswith('house_') and a['id']!='garden_storage']
tree_candidates=[[x,y] for y in range(180,1920,190) for x in [80,2490]]+[[1170,340],[1200,640],[1810,1040],[1800,1460],[700,1550],[1520,1830]]
for p in tree_candidates:
 if any(inside(p,r,70) for r in solid) or any(math.dist(p,a)<120 for a in tree_actors):continue
 solid.append([p[0]-12,p[1]-16,24,26])
solid+=rects(world.split('props=[',1)[1].split('for prop in props',1)[0])
solid+=rects(world.split('const MILL_RECT=',1)[1].split('\n',1)[0])
roads=rects(world.split('const ROAD_RECTS :=',1)[1].split('\n',1)[0])
if 'const WEST_TREES :=' in world:
 for p in points(world.split('const WEST_TREES :=',1)[1].split('\n',1)[0]):
  current_actors=[scale(a['pos'],1/1.5) for a in anchors if a['id']!='garden_storage']
  if any(inside(p,r,70) for r in solid) or any(math.dist(p,a)<120 for a in current_actors):continue
  if any(inside(p,r,70) for r in roads):continue
  solid.append([p[0]-12,p[1]-16,24,26])
planting=(ROOT/'village_landscaping.gd').read_text(encoding='utf-8').split('const TREES :=',1)[1].split('const FLOWER_BEDS :=',1)[0]
for x,y in points(planting):solid.append([x-11,y-11,22,19])
village_rect=scale(rects(world.split('const BASE_RECT :=',1)[1].split('\n',1)[0])[0],1.5)
vx,vy,vw,vh=village_rect
maps={'village':dict(name='东沙村',origin=[vx,vy],size=[vw,vh],bounds=[vx+40,vy+40,vw-80,vh-80],spawn=[534,555],obstacles=[scale(r,1.5) for r in solid],anchors=anchors,roads=[scale(r,1.5) for r in roads])}
cases=front.split('func setup(',1)[1].split('func camera_target',1)[0]
combat=(ROOT/'combat.gd').read_text(encoding='utf-8')
scene_names={'wall':'长城关口','barracks':'食宿院','desert_road':'沙漠古道','field':'塞外浅层','desert_deep':'沙漠深处'}
def frontier_point(key):
 return points(front.split(f'const {key} :=',1)[1].split('\n',1)[0])[0]
for id,spawn in [('wall',[200,825]),('barracks',[990,350]),('desert_road',[235,800]),('field',[240,960]),('desert_deep',[240,1080])]:
 size=points(re.search(r'"'+id+r'":\s*(Vector2\([^)]*\))',front)[1])[0]
 targets=[]
 if id in ['wall','barracks']:
  part=cases.split('"'+id+'":',1)[1].split('g.obstacles.assign([',1)[1]
  obstacles=rects(part.split('])',1)[0])
  actors=part.split('g.actors=',1)[1].split('\n',1)[0]
  targets=[dict(id=m[1],name=m[1],pos=list(map(float,m[2].split(','))),radius=60) for m in re.finditer(r'\{"id":"([^"]+)"[^\n]*?"pos":Vector2\(([\d., -]+)\)',actors)]
 elif id=='desert_road':
  obstacles=rects(front.split('const ROAD_SIDES :=',1)[1].split('\n',1)[0])
 else:
  valley=json.loads((ROOT/f'assets/art/frontier_v1/{id}-layout.json').read_text(encoding='utf-8'))
  sx,sy=(size[i]/valley['plate_size'][i] for i in range(2))
  obstacles=[[x*sx,y*sy,w*sx,h*sy] for x,y,w,h in valley['obstacles']]
  outcrops=front.split('const OUTCROPS :=',1)[1].split('"'+id+'":',1)[1].split('\n',1)[0]
  obstacles+=rects(outcrops)
  labels=[('SEARCH_FLASK','刻名水壶')] if id=='field' else [('CAVE_APPROACH','蝙蝠洞'),('MINE_APPROACH','矿洞'),('SOUTH_EXIT','南侧岔口'),('SEARCH_REMAINS','遗物')]
  targets+=[dict(id=key,name=name,pos=frontier_point(key),radius=55) for key,name in labels]
  roster=combat.split('const SPAWNS :=',1)[1].split('const ORIGINAL_COUNT',1)[0]
  for i,m in enumerate(re.finditer(r'\["([^"]+)", (Vector2\([^)]*\))\]',roster)):
   if (m[1] in ['甲壳虫','沙蝎']) == (id=='field'):
    targets.append(dict(id='enemy_'+str(i),name=m[1],pos=points(m[2])[0],radius=45))
 maps[id]=dict(name=scene_names[id],size=size,bounds=[35,35,size[0]-70,size[1]-70],spawn=spawn,obstacles=obstacles,anchors=targets,roads=[])
# Include NPC work positions and both ends of every cross-map portal.
life=(ROOT/'npc_life.gd').read_text(encoding='utf-8')
people=life.split('const PEOPLE := {',1)[1].split('const LOST',1)[0]
for m in re.finditer(r'"([^"\n]+)":\{[^\n]*?"scene":"([^"\n]+)"[^\n]*?"work":Vector2\(([\d., -]+)\)',people):
 scene=m[2]
 if scene not in maps:continue
 pos=list(map(float,m[3].split(',')))
 maps[scene]['anchors'].append(dict(id='work_'+m[1],name=m[1]+'工作点',pos=scale(pos,1.5) if scene=='village' else pos,radius=60))
portal_block=life.split('const PORTALS := {',1)[1].split('var live:',1)[0]
portal_block=portal_block.replace('Cooking.MILL_POS',f'Vector2({mill_pos[0]},{mill_pos[1]})').replace('Cooking.MILL_RETURN',f'Vector2({mill_return[0]},{mill_return[1]})')
for line in portal_block.splitlines():
 header=re.match(r'\s*"([^"\n]+)":\{',line)
 if not header:continue
 scene=header[1]
 for m in re.finditer(r'"([^"\n]+)":\[Vector2\(([\d., -]+)\),Vector2\(([\d., -]+)\)\]',line):
  destination=m[1]
  for owner,key,raw in [(scene,'portal_'+destination,m[2]),(destination,'arrival_'+scene,m[3])]:
   if owner in maps:maps[owner]['anchors'].append(dict(id=key,name=key,pos=list(map(float,raw.split(','))),radius=60))
def blocked(p,data):return not inside(p,data['bounds']) or any(inside(p,r,9) for r in data['obstacles'])
def sweep(a,d,data):
 n=max(1,math.ceil(math.hypot(*d)/4));x,y=a;dx,dy=d[0]/n,d[1]/n
 for _ in range(n):
  if not blocked((x+dx,y),data):x+=dx
  if not blocked((x,y+dy),data):y+=dy
 return [x,y]
report={}
for id,data in maps.items():
 assert not blocked(data['spawn'],data),id+' spawn blocked'
 step=20;start=tuple(round(v/step)*step for v in data['spawn'])
 assert not blocked(start,data),id+' sample start blocked'
 parent={start:None};todo=deque([start])
 while todo:
  p=todo.popleft()
  for d in [(step,0),(-step,0),(0,step),(0,-step)]:
   q=p[0]+d[0],p[1]+d[1]
   if q in parent or blocked(q,data):continue
   if math.dist(sweep(p,d,data),q)>0.01:continue
   parent[q]=p;todo.append(q)
 failures=[]
 for a in data['anchors']:
  nearest=min(parent,key=lambda p:math.dist(p,a['pos']))
  if math.dist(nearest,a['pos'])>=a['radius']:failures.append(a['id'])
  a['approach']=list(nearest)
 assert not failures,(id,failures)
 # Every primary lane center must be traversable, including short-frame gaps.
 for r in data['roads']:
  x,y,w,h=r
  length=max(w,h)
  for i in range(math.ceil(length/6)+1):
   t=min(1,i*6/length)
   p=[x+w*t,y+h/2] if w>=h else [x+w/2,y+h*t]
   assert not blocked(p,data),(id,'blocked road center',p)
 report[id]=dict(reachable_cells=len(parent),targets=len(data['anchors']))
 print('PASS',id,'reachable=',len(parent),'targets=',len(data['anchors']))
(OUT/'maps.json').write_text(json.dumps(maps,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
(OUT/'audit.json').write_text(json.dumps(report,indent=2)+'\n',encoding='utf-8')
