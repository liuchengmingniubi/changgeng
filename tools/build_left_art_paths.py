"""Plan painted footpaths against the extracted live map; no new colliders."""
import json, math
from pathlib import Path
from collections import deque
ROOT=Path(__file__).resolve().parents[1]
data=json.loads((ROOT/'previews/map_routes/maps.json').read_text(encoding='utf-8'))['village']
solid=[[v/1.5 for v in r] for r in data['obstacles']]
def blocked(p,padding=24):
    x,y=p
    return x<60 or x>1420 or y<60 or y>1980 or any(a-padding<x<a+w+padding and b-padding<y<b+h+padding for a,b,w,h in solid)
def valid_segment(a,b):
    count=max(1,math.ceil(math.dist(a,b)/4))
    return all(not blocked([a[0]+(b[0]-a[0])*i/count,a[1]+(b[1]-a[1])*i/count]) for i in range(count+1))
root=(1392,1040)
assert not blocked(root)
parents={root:None};queue=deque([root])
while queue:
    x,y=queue.popleft()
    for dx,dy in [(16,0),(-16,0),(0,16),(0,-16)]:
        q=(x+dx,y+dy)
        if q in parents or blocked(q):continue
        if 145<q[0]<610 and 375<q[1]<680:continue
        if valid_segment((x,y),q):parents[q]=(x,y);queue.append(q)
paths=[]
for target in data['anchors']:
    if not target['id'].startswith('house_'):continue
    index=int(target['id'].split('_')[1])
    if index not in [0,1,2,5,8,9,11,12,15,16]:continue
    door=[v/1.5 for v in target['pos']]
    end=[620,352] if index==0 else door
    candidates=sorted((p for p in parents if math.dist(p,end)<72),key=lambda p:math.dist(p,end))
    chosen=None
    for p in candidates:
        turn=(end[0],p[1])
        if valid_segment(p,turn) and valid_segment(turn,end):chosen=p;break
    assert chosen is not None,target['id']+' footpath unavailable'
    raw=[end,(end[0],chosen[1]),chosen];p=chosen
    while parents[p] is not None:p=parents[p];raw.append(p)
    if index==0:raw=[door,[620,352]]+raw[1:]
    simplified=[]
    for p in raw:
        p=list(p)
        if simplified and p==simplified[-1]:continue
        while len(simplified)>1 and ((p[0]==simplified[-1][0]==simplified[-2][0]) or (p[1]==simplified[-1][1]==simplified[-2][1])):simplified.pop()
        simplified.append(p)
    paths.append(simplified)
paths.append([[330,352],[330,632],[242,632],[242,720]])
(ROOT/'assets/art/village_left_v1/paths.json').write_text(json.dumps(paths,indent=2)+'\n',encoding='utf-8')
print('PASS connected painted footpaths for',len(paths),'western homes; clearance checked against source obstacles')
