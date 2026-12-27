extends RefCounted
## 立面与道路细节限定在原占地内，不添加无碰撞的新实体。
static func palette(index: int) -> Array:
	# wall, roof base, roof highlight, roof shadow, fabric accent
	match index:
		0: return ["c39a65","4d5c61","889591","334449","667f76"]
		1: return ["c4a36b","5c6652","969d77","3d493a","b39352"]
		6: return ["c4a276","52655d","8e9c83","374b43","6f8568"]
		7: return ["a99678","4b5a5c","839391","303f43","61777e"]
		8: return ["c19568","536267","8b9790","34454b","a15d4b"]
		9: return ["c7a070","5d6260","9a9b86","3f4745","a2765f"]
		10: return ["a68b70","505759","8b8d83","333a3d","8e6248"]
		11: return ["b59670","58605a","929982","39463e","9f7a52"]
		14: return ["d0b58e","60766a","9daa8e","40584e","84966f"]
		_: return ["bc9560","556259" if index%2==0 else "61645a","8b957d","394a40","937956"]

static func facade(g: Node, r: Rect2, index: int, door: Vector2) -> void:
	var colors := palette(index)
	# Timber edge posts and stone footing remain on the existing solid footprint.
	for x in [r.position.x+6,r.end.x-14]:
		g.draw_rect(Rect2(x,r.position.y+r.size.y*0.49,8,r.size.y*0.51-10),Color("715239"))
		g.draw_rect(Rect2(x+1,r.position.y+r.size.y*0.49,2,r.size.y*0.51-10),Color("b28c58"))
	for x in range(int(r.position.x)+10,int(r.end.x)-22,28):
		g.draw_rect(Rect2(x,r.end.y-10,23,6),Color("b1a184"))
	var width := minf(r.size.x*0.28,door.x-r.position.x-65)
	if width<28: return
	var zone := Rect2(r.position.x+20,r.end.y-104,width,62)
	match index:
		0:
			for i in range(3): g.draw_rect(Rect2(zone.position+Vector2(i*9,40),Vector2(7,3)),Color("a17e56"))
		1:
			for i in range(int(width/12)):
				g.draw_rect(Rect2(zone.position+Vector2(i*12,4),Vector2(10,17+(i%3)*3)),Color("b99b55"))
		6:
			g.draw_rect(Rect2(zone.position+Vector2(0,5),Vector2(width,7)),Color("ad8954"))
			for i in range(4):g.draw_rect(Rect2(zone.position+Vector2(6+i*12,12),Vector2(5,10)),Color("796443"))
		7:
			g.draw_rect(Rect2(zone.position+Vector2(8,4),Vector2(22,42)),Color("61777e"))
			g.draw_rect(Rect2(zone.position+Vector2(17,8),Vector2(4,32)),Color("b5ad85"))
		8,9:
			g.draw_rect(Rect2(zone.position,Vector2(width,23)),Color(colors[4]))
			for x in range(0,int(width)-6,14):g.draw_rect(Rect2(zone.position+Vector2(x,0),Vector2(6,23)),Color("d5bd92"))
		10:
			for y in range(0,60,15):
				for x in range(0,int(width)-15,21):g.draw_rect(Rect2(zone.position+Vector2(x,y),Vector2(17,10)),Color("72665a"))
		11:
			g.draw_rect(Rect2(zone.position+Vector2(0,3),Vector2(width,4)),Color("634f37"))
			for i in range(2):g.draw_rect(Rect2(zone.position+Vector2(6+i*22,9),Vector2(16,30)),Color("ba9064"))
		14:
			g.draw_rect(Rect2(zone.position+Vector2(6,3),Vector2(24,43)),Color(colors[4]))
			g.draw_line(zone.position+Vector2(18,11),zone.position+Vector2(18,37),Color("dce0ba"),2)
			for side in [-1,1]:g.draw_line(zone.position+Vector2(18,26),zone.position+Vector2(18+side*7,18),Color("dce0ba"),2)

static func road_details(g: Node, area: Rect2) -> void:
	# All marks are flat texture: no rocks, posts or foliage placed on the route.
	var view := Rect2(g.camera_offset/1.5-Vector2(30,30),Vector2(1280,800)/1.5+Vector2(60,60))
	var visible := area.intersection(view)
	if not visible.has_area():return
	for y in range(int(visible.position.y/31)*31,int(visible.end.y),31):
		for x in range(int(visible.position.x/43)*43,int(visible.end.x),43):
			var mark := Rect2(x+posmod(x+y,9),y+4,9,2).intersection(area.grow(-3))
			if mark.has_area():g.draw_rect(mark,Color("c2ad82"))
