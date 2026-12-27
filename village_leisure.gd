extends RefCounted
const GroundArt = preload("res://home_art_finish.gd")

const MARKET := Rect2(895,670,850,194)
const BOARD_COURT := Rect2(1050,455,390,151)
const SPORTS_COURT := Rect2(1750,620,470,256)
const PITCH := Rect2(1750,620,276,256)
const RANGE_AREA := Rect2(2040,620,180,256)
const TARGET := Vector2(2130,716)
const LINE := Vector2(2130,804)
const Practice = preload("res://village_practice.gd")
# Anchor at the base of each prop. The interaction point sits in front of it.
const STATIONS := [
	["go","围棋",Vector2(1145,545),122,Vector2(112,37),Vector2(0,28),"围棋和象棋并排摆在村北的棋席。"],
	["chess","象棋",Vector2(1320,545),122,Vector2(112,37),Vector2(0,28),"红黑两方隔着楚河汉界，棋桌和围棋席并排。"],
	["cuju","蹴鞠 · 中场",Vector2(1888,666),94,Vector2(78,16),Vector2(0,85),""],
	["cuju_south","蹴鞠 · 南门",Vector2(1888,864),94,Vector2(78,16),Vector2(0,19),""],
	["archery","射箭 · 三箭试射",TARGET,144,Vector2(135,24),LINE-TARGET,""],
]

func place(g: Node, layout: RefCounted) -> void:
	for station in STATIONS:
		var at: Vector2 = station[2]
		var size: Vector2 = station[4]
		var solid := Rect2(at-Vector2(size.x*0.5,size.y),size)
		g.obstacles.append(solid)
		var sprite: String = "cuju" if station[0]=="cuju_south" else station[0]
		layout.props.append({"kind":"desert_decor","sprite":sprite,"at":at,"width":station[3],"rect":solid})
		g.actors.append({"id":"leisure_"+station[0],"name":station[1],"pos":at+station[5]})

func describe(g: Node, id: String) -> void:
	if id in ["leisure_archery","leisure_cuju","leisure_cuju_south"]:
		var archery := id == "leisure_archery"
		g.clear_modal("校场 · 三箭试射" if archery else "校场 · 蹴鞠穿门")
		var practice := Practice.new()
		practice.setup(g,archery)
		g.modal_body.add_child(practice)
		g.modal_body.add_child(g.button("结束练习    Esc",func(): g.modal.hide()))
		return
	for station in STATIONS:
		if id=="leisure_"+station[0]:
			g.toast(station[6])
			return

func ground(g: Node, art: RefCounted) -> void:
	# Compacted sand and fine grit blend the courts into the village ground.
	for court: Rect2 in [MARKET,BOARD_COURT]:
		if art.viewport(g).intersects(court):
			for factor: float in [1.0,0.88,0.74]:
				GroundArt.ellipse(g,court.get_center(),court.size*0.5*factor,Color(0.62,0.43,0.24,0.045))
	if not SPORTS_COURT.intersects(art.viewport(g)): return
	var chalk := Color("ffe2a9df")
	for court in [PITCH,RANGE_AREA]:
		art.surface(g,court,art.courtyard,315.0,Color(0.94,0.85,0.74,0.36),16.0)
		g.draw_rect(court.grow(-9),Color("9956267a"),false,4.0)
		g.draw_rect(court.grow(-9),chalk,false,1.5)
	var center := PITCH.get_center()
	g.draw_line(center-Vector2(128,0),center+Vector2(128,0),chalk,1.7)
	g.draw_arc(center,33,0,TAU,48,chalk,1.7,true)
	for sign_y in [-1,1]:
		g.draw_arc(center+Vector2(0,119*sign_y),68,0 if sign_y<0 else PI,PI if sign_y<0 else TAU,40, chalk,1.7,true)
	var goal: Texture2D = g.world_layout.desert_decor.get_texture("cuju")
	if goal != null:
		GroundArt.ellipse(g,center+Vector2(2,7),Vector2(11,4),Color("69371588"))
		g.draw_texture_rect_region(goal,Rect2(center-Vector2(9,9),Vector2(18,18)),Rect2(104,193,44,41))
	for x in [-45,0,45]:
		for y in range(730,796,12):
			sand_mark(g,Vector2(LINE.x+x,y),Vector2(2,7),Color("f2d19b"))
	g.draw_line(LINE-Vector2(72,0),LINE+Vector2(72,0),chalk,3)
	g.draw_line(LINE-Vector2(72,-5),LINE+Vector2(72,5),Color("a26034"),1.5)
	for x in [-45,0,45]:
		g.draw_circle(LINE+Vector2(x,0),4,Color("994328"))
		g.draw_circle(LINE+Vector2(x,0),2,chalk)

func sand_mark(g: Node, at: Vector2, size: Vector2, color: Color) -> void:
	var points := PackedVector2Array([Vector2(0.0,0.31),Vector2(0.22,0.0),Vector2(0.97,0.13),Vector2(0.86,0.87),Vector2(0.13,1.0)])
	for i in range(points.size()):
		points[i] = at+points[i]*size
	g.draw_colored_polygon(points,Color(color,0.72))
