import json
import math
from collections import deque
from pathlib import Path
import check_home_reference as physics
ROOT=Path(__file__).resolve().parents[1]
report={}
for path in sorted((ROOT/'assets/art/npc_interiors/layouts').glob('*.json')):
    data=json.loads(path.read_text(encoding='utf-8'))
    physics.DATA=data;physics.RADIUS=data['foot_radius']
    spawn=tuple(data['spawn'])
    assert not physics.blocked(spawn), f'{path.stem}: blocked spawn'
    queue=deque([spawn]);parents={spawn:None}
    while queue:
        p=queue.popleft()
        for step in [(10,0),(-10,0),(0,10),(0,-10)]:
            q=(p[0]+step[0],p[1]+step[1])
            if q in parents or physics.blocked(q):continue
            if math.dist(physics.sweep(p,step),q)>0.01:continue
            parents[q]=p;queue.append(q)
    routes={}
    for obj in data['objects']:
        x,y,w,h=obj['footprint']
        assert physics.blocked((x+w/2,y+h/2)),obj['id']
        # Both axes: one-frame travel must stop before a solid object.
        for start,step in [((x-20,y+h/2),(w+40,0)),((x+w/2,y+h+20),(0,-h-40))]:
            if not physics.blocked(start):
                result=physics.sweep(start,step)
                assert result[0]<x if step[0] else result[1]>=y+h, obj['id']+' tunnel'
        if 'interaction' not in obj:continue
        goal=obj['interaction']
        assert not physics.blocked(goal),f'{path.stem}: {obj["name"]} anchor blocked {goal}'
        near=min(parents,key=lambda p:math.dist(p,goal))
        assert math.dist(near,goal)<16,f'{path.stem}: {obj["name"]} unreachable'
        route=[]
        while near is not None:route.append(list(near));near=parents[near]
        routes[obj['id']]=list(reversed(route))
    free={(x,y) for y in range(410,831,10) for x in range(140,1401,10) if not physics.blocked((x,y))}
    assert any(physics.inside(p,data['exit']) for p in parents),f'{path.stem}: exit unreachable'
    isolated=free-set(parents)
    assert not isolated,f'{path.stem}: isolated floor region {sorted(isolated)}'
    print(path.stem,'objects=',len(data['objects']),'anchors=',len(routes),'reachable=',len(parents),'isolated=',len(isolated))
    report[path.stem]={'routes':routes,'reachable':len(parents),'isolated':len(isolated)}
out=ROOT/'previews/npc_interiors/collision-audit.json'
out.write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print(f'PASS {len(report)} rooms, long-step blocking, spawn and service routes')
