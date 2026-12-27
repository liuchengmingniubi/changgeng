import json
import math
from collections import deque
from pathlib import Path
import check_home_reference as physics
ROOT=Path(__file__).resolve().parents[1]
data=json.loads((ROOT/'assets/art/home_yard_v2/layout.json').read_text(encoding='utf-8'))
physics.DATA=data;physics.RADIUS=data['foot_radius']
spawn=tuple(data['spawn']);assert not physics.blocked(spawn)
parents={spawn:None};queue=deque([spawn])
while queue:
 p=queue.popleft()
 for d in [(10,0),(-10,0),(0,10),(0,-10)]:
  q=p[0]+d[0],p[1]+d[1]
  if q in parents or physics.blocked(q) or math.dist(physics.sweep(p,d),q)>0.01:continue
  parents[q]=p;queue.append(q)
routes={}
for obj in data['objects']:
 x,y,w,h=obj['footprint']
 if obj.get('solid',True):
  assert physics.blocked((x+w/2,y+h/2)),obj['id']
 else:assert not physics.blocked(obj['interaction']),obj['id']
 if 'interaction' not in obj:continue
 goal=obj['interaction'];assert not physics.blocked(goal),obj['id']+' blocked'
 near=min(parents,key=lambda p:math.dist(p,goal));assert math.dist(near,goal)<16,obj['id']+' unreachable'
 route=[]
 while near is not None:route.append(list(near));near=parents[near]
 routes[obj['id']]=list(reversed(route))
assert len([o for o in data['objects'] if o.get('action')=='farm'])==12
assert any(physics.inside(p,data['exit']) for p in parents),'Gate exit unreachable'
# Long travel cannot tunnel through house, well or closed fence segments.
for a,d,test in [((470,490),(0,-400),lambda p:p[1]>=455),((370,720),(-250,0),lambda p:p[0]>=340),((470,780),(0,160),lambda p:p[1]<805)]:
 assert test(physics.sweep(a,d)),(a,d)
assert physics.sweep((735,800),(0,140))[1]>930,'Open gate must allow passage'
free={(x,y) for y in range(180,961,10) for x in range(140,1401,10) if not physics.blocked((x,y))}
isolated=free-set(parents)
assert not isolated,f'Isolated floor: {sorted(isolated)[:20]}'
out=ROOT/'previews/home_yard_v2/collision-audit.json'
out.write_text(json.dumps(dict(routes=routes,reachable=len(parents),isolated=0),ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print('PASS house/well/fences block long steps; open gate passes; 12 plots and3service anchors reachable; no isolated floor; cells=',len(parents))
