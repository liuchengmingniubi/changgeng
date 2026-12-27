extends RefCounted
# Coordinates in layout pixels. A row is sprite, foot X/Y, width, footprint width/depth.
const VERSION:=9
const Land=preload("res://village_landscaping.gd")
const Paint=preload("res://village_crafts.gd")
const Ground=preload("res://home_art_finish.gd")
const PIERS:=[
	["陆家河岸",Vector2(-102,746)],["桥南浅滩",Vector2(-116,1105)],["磨坊水湾",Vector2(-211,1630)]
]
const DISTRICTS:={
	2:[
		["tamarisk",483,-25,108,26,20],["outcrop",410,-67,81,50,23],["succulent",539,42,54,30,17],
		["barrels",616,75,54,46,19],["drying",822,107,103,94,15],["baskets",931,72,56,47,16],
		["jar",1104,63,37,29,19],["plum",1149,117,82,24,18],["rail",642,109,81,80,9],
		["rail",1060,101,98,95,10],["ginkgo",481,-153,108,27,18],["outcrop",1214,-120,115,60,27],
		["tool_rack",1331,205,74,48,15],["barrels",1528,203,49,38,18],["succulent",1594,238,54,28,16],
		["bench",673,367,94,75,18],["jar",613,366,34,24,21],["tamarisk",1122,385,85,25,19],
		["baskets",947,356,44,36,15],["counter",1265,359,93,69,19],
		["outcrop",1497,-121,83,50,20],["dry_tree",1550,-73,83,25,16]],
	3:[
		["ginkgo",1620,109,145,32,22],["dry_tree",1922,-75,109,34,20],["outcrop",2028,-57,112,71,30],
		["succulent",1994,167,54,33,18],["cargo",1778,202,88,62,24],["crates",1933,198,62,50,21],
		["barrel_cactus",2486,24,68,35,22],["tamarisk",2530,143,136,32,24],
		["drying",2114,203,105,92,16],["baskets",2383,195,50,42,17],["rail",2347,265,141,135,9],
		["rail",2105,264,102,98,9],["outcrop",2700,134,116,74,25],["cactus",2646,200,76,29,18],
		["outcrop",2607,360,108,61,22],["cargo",2434,333,101,62,25],["succulent",2286,311,61,39,19],
		["banner",1841,553,52,20,14],["counter",2320,569,104,77,20],["barrels",2407,558,56,41,20],
		["dry_tree",2730,456,94,34,18],["outcrop",2702,607,85,52,19]],
	4:[
		["willow",3,807,134,27,19],["baskets",-65,795,46,34,15],["tamarisk",-388,802,98,25,18],
		["double_lantern",-370,870,43,17,13],["double_lantern",-365,1043,43,17,13],
		["barrels",-53,1071,49,41,18],["willow",-112,1220,140,28,21],["succulent",-83,1175,48,24,13],
		["outcrop",-114,1292,82,47,20],["succulent",-396,1133,65,38,20],["outcrop",-407,665,93,51,23]],
	5:[
		["tamarisk",478,624,116,29,21],["counter",620,621,96,73,20],["bench",732,651,85,69,16],
		["barrels",506,620,52,39,19],["sign",811,789,53,30,14],["jar",444,864,38,29,19],
		["double_lantern",276,863,48,19,13],["double_lantern",771,1049,49,16,13],
		["double_lantern",1174,1035,51,20,13],["double_lantern",1613,1038,51,20,13],
		["double_lantern",2260,1039,50,19,13],["double_lantern",2482,864,48,19,13],
		["tamarisk",985,529,103,26,19],["counter",991,581,79,60,16],["bench",1449,567,85,67,18],
		["sacks",941,760,44,34,18],["jar",1646,769,38,31,17],["crates",1645,723,49,37,17],
		["banner",949,465,44,18,13],["barrels",1643,547,51,38,18],["plum",1699,526,115,22,20]],
	6:[
		["bench",1794,600,75,63,15],["bench",1976,600,77,64,15],["banner",1886,591,39,16,12],
		["tool_rack",2261,665,74,54,20],["quiver",2244,755,37,25,17],
		["quiver",2247,829,42,29,17],["cargo",2508,587,84,57,17],
		["outcrop",2730,710,93,58,24],["succulent",2650,759,57,26,15],
		["tower",2750,818,122,62,39],["tower",2680,1150,122,62,39],
		["banner",2643,864,43,17,14],["banner",2643,1044,43,17,14]],
	7:[
		["tamarisk",-150,1425,105,25,17],["wheel",-98,1510,103,48,28],
		["baskets",-91,1554,53,38,19],["reeds",-152,1552,44,22,13],
		["willow",-168,1741,137,26,19],["sacks",-98,1814,71,56,23],
		["scarecrow",202,1173,65,22,14],["barrels",28,1183,57,45,21],
		["tool_rack",381,1174,93,64,19],["hay",355,1764,120,83,27],
		["sacks",411,1814,73,55,24],["outcrop",-164,1870,86,46,26],
		["tamarisk",270,1874,92,23,17],["tamarisk",544,1113,92,26,18],
		["drying",718,1396,89,73,14],["barrels",709,1606,48,39,16],["jar",532,1610,35,25,20],
		["succulent",417,2052,78,42,17],["dry_tree",655,2057,98,31,18]],
	8:[
		["banner",1022,1179,52,17,14],["banner",1886,1179,52,17,14],
		["banner",1022,1578,52,17,14],["banner",1886,1578,52,17,14],
		["bench",921,1402,108,90,18],["bench",2009,1402,108,90,18],
		["ginkgo",933,1296,160,31,21],["ginkgo",1986,1296,160,31,21],
		["stele",1465,1174,89,74,26],["succulent",1402,1179,43,28,14],["succulent",1528,1179,43,28,14],
		["double_lantern",1254,1146,44,17,12],["double_lantern",1676,1146,44,17,12],
		["ginkgo",1165,1824,146,27,18],["plum",1571,1992,97,25,15],["barrels",1251,2044,46,37,18],
		["jar",964,1908,40,28,18],["counter",1730,2064,73,52,19],["tamarisk",2025,2026,114,26,18]],
	9:[
		["tool_rack",2287,1377,120,88,24],["cargo",2423,1385,92,66,26],["crates",2517,1370,63,47,20],
		["brazier",2212,1395,62,45,24],["barrels",2718,1410,58,42,18],["tamarisk",2723,1501,102,25,17],
		["herbs",2293,1762,111,88,20],["herbs",2421,1763,102,84,20],["jar",2510,1766,43,32,20],
		["plum",2717,1764,99,24,17],["drying",2228,1841,112,94,16],["baskets",2302,1855,49,36,16],
		["tamarisk",2163,1926,114,28,19],["cargo",2525,2019,88,52,23],
		["barrel_cactus",2693,1950,61,39,19],["outcrop",2728,2029,119,70,27]]
}
var stage:=VERSION
var land:=Land.new()
var placed:={}
var extras: Array=[]

func place(g: Node,layout: RefCounted) -> void:
	land.setup()
	placed.clear()
	extras.clear()
	for zone in DISTRICTS:
		if zone>stage: continue
		placed[zone]=0
		for spec in DISTRICTS[zone]:
			var at:=Vector2(spec[1],spec[2])
			var size:=Vector2(spec[4],spec[5])
			var rect:=Rect2(at-Vector2(size.x/2,size.y),size)
			if g.obstacles.any(func(b: Rect2): return b.grow(6).intersects(rect)): continue
			if g.actors.any(func(a: Dictionary): return rect.grow(29).has_point(a.pos) or rect.grow(29).has_point(a.get("talk_at",Vector2.INF))): continue
			if layout.SAND_LANES.any(func(path: Array): return layout.desert_decor.near_path(path,at,size.x/2+8)): continue
			if layout.ROAD_RECTS[0].grow(3).intersects(rect) or layout.PLAZA.grow(-108).intersects(rect): continue
			var prop:={"kind":"quarter","sprite":spec[0],"at":at,"width":float(spec[3]),"rect":rect}
			layout.props.append(prop)
			extras.append(prop)
			g.obstacles.append(rect)
			placed[zone]+=1

func draw(g: Node,layout: RefCounted,item: Dictionary) -> void:
	var p: Vector2=item.at
	var id: String=item.sprite
	var w: float=item.width
	var view: Rect2=layout.left_art.viewport(g)
	if not view.grow(175).has_point(p): return
	if Land.SPRITES.has(id):
		land.draw_tree(g,{"plant":id,"foot":p,"width":w},view)
	elif layout.left_art.HOME_PROP_REGIONS.has(id):
		layout.left_art.home_detail(g,id,p,w)
	elif id=="rail":
		layout.left_art.fence(g,item.rect,true)
	elif Paint.SIGNS.has(id): Paint.draw(g,id,p,w)
	else: layout.north_art.district.draw(g,layout,item)

func ground(g: Node,layout: RefCounted) -> void:
	var view: Rect2=layout.left_art.viewport(g)
	if stage>=4: Paint.bridge(g,layout.BRIDGE,view)
	if stage>=5:
		for x in [1040,1290,1540]:
			var rug:=layout.desert_decor.get_texture("rug") as Texture2D
			if rug: g.draw_texture_rect(rug,Rect2(x-88,738,176,89),false,Color("ffe1b5db"))
	if stage>=7: Paint.channels(g,view)
	if stage>=8: Paint.court(g,layout,view)
	for item in extras:
		var at: Vector2=item.at
		if not view.grow(90).has_point(at): continue
		var w: float=item.rect.size.x
		Ground.ellipse(g,at+Vector2(7,-2),Vector2(w*0.71,9),Color("53281046"))
		if item.sprite in ["willow","ginkgo","plum","succulent","dry_tree","wheel","tamarisk","outcrop","herbs"] and land.atlas:
			var r:=land.plant_rect("asters",at+Vector2(w*0.43,6),clampf(w,28,53))
			g.draw_texture_rect_region(land.atlas,r,Land.SPRITES.asters,Color("ffddb3"))
	if stage>=9 and view.has_point(Vector2(2353,1774)):
		for i in range(6):
			var r:=land.plant_rect("asters",Vector2(2226+i*55,1796),60)
			if land.atlas: g.draw_texture_rect_region(land.atlas,r,Land.SPRITES.asters)

func shore(c: Node2D,layout: RefCounted) -> void:
	for y in [655,697,809,857,1034,1151,1194,1270,1378,1468,1522,1710,1757,1833,1937]:
		for side in [-1,1]:
			var p:=Vector2(layout.river_x(y)+side*78,y+side*17)
			if land.atlas: c.draw_texture_rect_region(land.atlas,land.plant_rect("reeds",p,30+posmod(y*side,24)),Land.SPRITES.reeds)
	for site in PIERS: Paint.pier(c,site[1])
