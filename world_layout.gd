extends RefCounted
const TILE=48
const SCALE=1.5
const Architecture = preload("res://village_architecture.gd")
const LeftArt = preload("res://village_left_art.gd")
const Home = preload("res://home_exterior_reference.gd")
const North = preload("res://north_central_art.gd")
const BASE_RECT := Rect2(-480, -280, 3376, 2452)
const WORLD_RECT := Rect2(BASE_RECT.position * SCALE, BASE_RECT.size * SCALE)
const MILL_RECT := Rect2(-52,1760,245,153)
const PUBLIC_FIELD := Rect2(-43,1210,520,488)
const PLAZA := Rect2(866,1080,1198,596)
const HOME_DOOR := Vector2(242,252)
const HOME_RETURN := (HOME_DOOR+Vector2(0,18))*SCALE
const HOME_YARD := Rect2(-117,287,410,239)
const HOME_GATE_X := 98.0
const HOME_FENCES := [Rect2(-117,287,410,8),Rect2(-117,287,8,239),Rect2(285,287,8,239),Rect2(-117,518,177,8),Rect2(137,518,156,8)]
const HOME_STORAGE := Rect2(242,529,38,19)
const WELL_BASE := Rect2(421,376,83,55)
const WELL_POINT := Vector2(459,451)
const SOUTH_EXIT := Vector2(1620,2105)
const BRIDGE := Rect2(-430,888,402,109)
const RIVER := [Vector2(-255,-280),Vector2(-235,-26.2),Vector2(-243,19.3),Vector2(-280,64.8),
	Vector2(-288,116.8),Vector2(-277,168.8),Vector2(-294,220.8),Vector2(-267,272.8),Vector2(-266,324.8),
	Vector2(-288,376.8),Vector2(-283,428.8),Vector2(-273,480.8),Vector2(-257,532.8),Vector2(-254,578.3),
	Vector2(-245,618.6),Vector2(-198,900),Vector2(-249,1190),Vector2(-345,1510),Vector2(-345,1860),Vector2(-105,2080),Vector2(260,2172)]
const RIVER_WIDTH := 164.0
const RiverSurface = preload("res://village_river.gdshader")
const ROCK_BANKS := [Rect2(420,-278,2320,64),Rect2(2810,-204,86,1034),Rect2(2810,1060,86,1110),Rect2(1685,2094,1115,76),Rect2(430,2094,1125,76)]
var quarters:=preload("res://village_quarters.gd").new()
var props: Array=[]
var fences: Array=[]
var left_art=LeftArt.new()
var ground_detail:=preload("res://village_ground_detail.gd").new()
var home_reference := Home.new()
var north_art := North.new()
var desert_decor := preload("res://village_desert_decor.gd").new()
var leisure := preload("res://village_leisure.gd").new()
var architecture := Architecture.new()
var frontier_art := preload("res://frontier_art.gd").new()
# Roads remain walkable ground; solid props sit outside their central lanes.
const ROAD_RECTS := [Rect2(-28,888,2820,109)]
const SAND_LANES := [
	[Vector2(242,268),Vector2(315,270),Vector2(315,545),Vector2(384,545),Vector2(384,638),Vector2(403,665),Vector2(403,944)],
	[Vector2(HOME_GATE_X,526),Vector2(HOME_GATE_X,554),Vector2(315,554),Vector2(315,545)],
	[Vector2(384,545),Vector2(384,450),Vector2(551,450),Vector2(551,406),Vector2(658,382),Vector2(2258,382)],
	[Vector2(551,406),Vector2(551,142),Vector2(1010,142)],
	[Vector2(2258,382),Vector2(2420,437),Vector2(2607,520),Vector2(2607,944)],
	[Vector2(55,944),Vector2(55,1113),Vector2(491,1113),Vector2(491,1230)],
	[Vector2(840,944),Vector2(840,1680),Vector2(1620,1680),Vector2(1620,2140)],
	[Vector2(2136,944),Vector2(2136,1715),Vector2(2070,1793),Vector2(1620,1793)],
	[Vector2(-8,1966),Vector2(325,1966),Vector2(351,1931),Vector2(840,1931),Vector2(840,1680)],
]

static var base_doors: Array[Vector2] = []

static func door(index: int) -> Vector2:
	return base_door(index)*SCALE

static func house_footprint(index: int, plot: Rect2, reference_home: bool = true) -> Rect2:
	if index == 0 and reference_home:
		return Home.pixel_rect(Home.HOUSE_BASE_PX)
	return North.footprint(index, Rect2(plot.position * 2, plot.size * 2))

static func base_door(index: int) -> Vector2:
	if base_doors.is_empty():
		var houses: Array = load("res://main.gd").HOUSE_DATA
		for i in range(houses.size()):
			var plot: Rect2 = houses[i][1]
			var footprint := house_footprint(i, plot)
			var x := Architecture.entry_x(footprint,i) if i==6 or Architecture.FACADES.has(i) else LeftArt.entry_x(footprint,i)
			base_doors.append(Vector2(x, footprint.end.y + 30))
		base_doors[0] = HOME_DOOR
		base_doors[4] = houses[4][1].position * 2.0 + Vector2(-20, 114)
	return base_doors[index]
func setup(g: Node) -> void:
	fences=[]; props=[]
	if g.scene_id=="village":
		home_reference.load_texture()
		architecture.setup()
		g.obstacles.clear()
		for i in range(g.HOUSE_DATA.size()):
			var plot: Rect2 = g.HOUSE_DATA[i][1]
			var footprint := house_footprint(i, plot, home_reference.texture != null)
			if i == 0:
				g.obstacles.append(footprint)
			else:
				g.obstacles.append_array(home_reference.outside_frame(footprint))
		g.obstacles.append(WELL_BASE)
		g.obstacles.append_array(natural_boundaries(home_reference.texture != null))
		if home_reference.texture == null:
			fences.assign(HOME_FENCES)
		fences.append_array([Rect2(-43,1210,520,8),Rect2(-43,1210,8,488),Rect2(-43,1690,520,8),Rect2(469,1210,8,170),Rect2(469,1476,8,222)])
		for f in fences: g.obstacles.append(f)
		for i in [0,6,8,9,10,11,14]:
			if architecture.has_house(i):
				continue
			if left_art.setup() and left_art.house_style(i) >= 0:
				continue
			var h: Rect2=g.HOUSE_DATA[i][1]; g.obstacles.append(Rect2(h.position.x*2+24,h.end.y*2+8,32,29))
		for a in g.actors:
			if str(a.id).begins_with("house_"):
				var index := int(str(a.id).trim_prefix("house_"))
				a.pos = base_door(index)
				if index == 4 and architecture.facades != null:
					var plot: Rect2 = g.HOUSE_DATA[index][1]
					a.talk_at = Architecture.zhao_porch(house_footprint(index, plot)) * SCALE
		props=[
			{"kind":"mill","rect":MILL_RECT},
			{"kind":"storage","rect":HOME_STORAGE},
			{"kind":"noticeboard","rect":Rect2(1925,1100,90,20)},
			{"kind":"anvil","rect":Rect2(2630,1360,60,45)},
			{"kind":"rack","rect":Rect2(534,1349,82,24)},
			{"kind":"cart","rect":Rect2(126,1927,62,29)},
			{"kind":"grain","rect":Rect2(-8,1465,52,26)}]
		for prop in props: g.obstacles.append(prop.rect)
		# Render the already-solid well in depth order, without a second collider.
		props.append({"kind":"well","rect":WELL_BASE})
		if home_reference.texture != null:
			for detail in Home.FIXTURE_FEET:
				var footprint := Home.pixel_rect(detail[1])
				props.append({"kind":"reference_detail","sprite":detail[0],"rect":footprint})
				g.obstacles.append(footprint)
			for edge in [["fence_front_left",Vector2(697,853)],["fence_front_right",Vector2(1059,853)]]:
				props.append({"kind":"reference_detail","sprite":edge[0],"rect":Rect2(Home.to_world(edge[1]),Vector2.ZERO)})
		for fence in fences:props.append({"kind":"fence","rect":fence})
		g.actors.append({"id":"garden_storage","name":"农具储物箱","pos":Vector2(HOME_STORAGE.get_center().x, HOME_STORAGE.end.y+13)})
		leisure.place(g,self)
		desert_decor.place(g, self)
		north_art.place(g,self)
		quarters.place(g,self)
		for i in range(quarters.PIERS.size()):
			var pier: Array=quarters.PIERS[i]
			g.actors.append({"id":"fish_"+str(i),"name":pier[0],"pos":pier[1]})
		for i in range(g.obstacles.size()): g.obstacles[i]=Rect2(g.obstacles[i].position*SCALE,g.obstacles[i].size*SCALE)
		for a in g.actors: a.pos*=SCALE
		preload("res://village_market.gd").place(g,self)
func rect(g: Node,r: Rect2,c: String) -> void: g.draw_rect(r,Color(c))
func tag(g: Node,p: Vector2,text: String,small: bool=false) -> void:
	var size_: int=13 if small else 16
	var w: float=text.length()*size_+18
	g.draw_style_box(load("res://jade_theme.gd").card("203e38","ad8b4e",6),Rect2(p-Vector2(w/2,21),Vector2(w,29)))
	g.draw_string(g.font,p+Vector2(-w/2+9,0),text,HORIZONTAL_ALIGNMENT_LEFT,-1,size_,Color("f0dfb7"))
func ground(g: Node) -> void:
	if g.interiors.draw_ground(g):
		return
	var area := Rect2(0,0,1280,800)
	if g.scene_id=="village": area=BASE_RECT
	elif g.frontier.SIZES.has(g.scene_id): area.size=g.frontier.SIZES[g.scene_id]
	if (g.scene_id in g.frontier.DESERT_MAPS or g.scene_id in ["wall", "barracks", "mill", "road_station"]) and frontier_art.draw(g, area, left_art, architecture):
		return
	if g.scene_id!="village" or not g.has_method("has_village_sand") or not g.has_village_sand():
		rect(g,area,"c9ac73")
	# The painted village ground replaces this procedural terrain pass.
	if g.scene_id != "village" or not left_art.setup():
		var view:=Rect2((g.camera_offset/SCALE if g.scene_id=="village" else g.camera_offset)-Vector2(48,48),Vector2(1376,896))
		for y in range(maxi(floori(area.position.y/TILE),floori(view.position.y/TILE)),mini(int(area.end.y/TILE)+1,int(view.end.y/TILE)+1)):
			for x in range(maxi(floori(area.position.x/TILE),floori(view.position.x/TILE)),mini(int(area.end.x/TILE)+1,int(view.end.x/TILE)+1)):
				var at:=Vector2(x*TILE,y*TILE); var n:=posmod(x*17+y*31,7)
				rect(g,Rect2(at,Vector2(TILE,TILE)),["d5bc83","d0b57e","ceb17a","d1b57f","d7bf88","cdb07a","d3b780"][n])
				for k in range(4): rect(g,Rect2(at+Vector2(4+posmod(x*7+k*13,39),4+posmod(y*9+k*11,39)),Vector2(3,2)),"bea16e")
	if g.scene_id=="village":
		left_art.ground(g)
		ground_detail.prepare(self,g.HOUSE_DATA)
		g.draw_mesh(ground_detail.soil,null)
		draw_boundaries(g)
		desert_decor.ground(g,left_art.viewport(g))
		left_art.plaza(g,PLAZA)
		if home_reference.texture == null:
			left_art.home_approach(g)
		north_art.ground(g,left_art)
		leisure.ground(g,left_art)
		for lane: Rect2 in ROAD_RECTS: road(g,lane)
		left_art.surface(g,BRIDGE,left_art.paving,left_art.STONE_REPEAT,Color("e5d7c9"),4.0)
		for dy: float in [0.0,BRIDGE.size.y-8.0]:
			left_art.surface(g,Rect2(BRIDGE.position+Vector2(0,dy),Vector2(BRIDGE.size.x,8)),left_art.paving,62.0,Color("91694e"),3.0)
		g.draw_mesh(ground_detail.finishing,null)
		quarters.ground(g,self)
		if not left_art.field(g):
			rect(g,PUBLIC_FIELD.grow(-8),"7b5c3c")
			for y in range(int(PUBLIC_FIELD.position.y)+36,int(PUBLIC_FIELD.end.y)-22,58):
				for x in range(int(PUBLIC_FIELD.position.x)+26,int(PUBLIC_FIELD.end.x)-19,33):
					g.draw_line(Vector2(x,y+14),Vector2(x,y-14),Color("748549"),3)
					for k in [-1,1]: rect(g,Rect2(x+k*3-2,y-9,5,9),"e2c578")
	elif g.frontier.SIZES.has(g.scene_id):
		for r in g.obstacles:
			if g.scene_id=="field": rock(g,r)
			else:
				if g.scene_id=="barracks" and r.size.x<450 and r.size.y<250: furniture(g,r)
				else: masonry(g,r)
		for rim in [Rect2(0,0,area.size.x,35),Rect2(0,area.size.y-35,area.size.x,35),Rect2(0,0,35,area.size.y),Rect2(area.size.x-35,0,35,area.size.y)]: rock(g,rim)
		if g.scene_id=="field": g.frontier.draw_herbs(g)
	else:
		rect(g,Rect2(260,170,760,480),"283e38")
		rect(g,Rect2(275,200,725,430),"9b7850")
		for y in range(200,630,28):
			for x in range(275,1000,56):
				rect(g,Rect2(x,y,54,26),"b99664" if (x+y)%3==0 else "ac865a")
				g.draw_line(Vector2(x+6,y+6),Vector2(x+42,y+6),Color("c4a777"),2)
		for r in g.obstacles: furniture(g,r)
		if g.scene_id=="mill": tag(g,Vector2(640,178),"周家磨坊")
		elif g.scene_id=="clinic": tag(g,Vector2(640,178),"许氏医馆 · 留观室")
		else: tag(g,Vector2(640,178),"陆家旧宅" if g.scene_id=="home" else "东沙村民居")
func road(g: Node,r: Rect2) -> void:
	if g.scene_id=="village" and left_art.setup():
		left_art.surface(g,r.grow(4),left_art.paving,left_art.STONE_REPEAT,Color(0.93,0.88,0.81,0.33),4.0)
		left_art.surface(g,r,left_art.paving,left_art.STONE_REPEAT,Color("e5d7c9"))
		return
	rect(g,r.grow(5),"9f986d"); rect(g,r,"d9c79c")
	for y in range(int(r.position.y),int(r.end.y),24):
		for x in range(int(r.position.x),int(r.end.x),32):
			var tile:=Rect2(x+2+(12 if int(y/24)%2==0 else 0),y+2,27,18).intersection(r)
			if tile.size.x>0 and tile.size.y>0: rect(g,tile,"e5d3a9")
	preload("res://village_art_finish.gd").road_details(g,r)

static func river_x(y: float) -> float:
	for i in range(RIVER.size()-1):
		var a: Vector2 = RIVER[i]
		var b: Vector2 = RIVER[i+1]
		if y <= b.y:
			return lerpf(a.x,b.x,clampf(inverse_lerp(a.y,b.y,y),0.0,1.0))
	return RIVER.back().x

static func natural_boundaries(reference_water: bool = false) -> Array[Rect2]:
	var solids: Array[Rect2] = []
	solids.assign(ROCK_BANKS)
	var sections := [Vector2(BASE_RECT.position.y,BRIDGE.position.y),Vector2(BRIDGE.end.y,BASE_RECT.end.y)]
	if reference_water:
		sections = [Vector2(BASE_RECT.position.y,Home.FRAME.position.y),Vector2(Home.FRAME.end.y,BRIDGE.position.y),sections[1]]
	for section: Vector2 in sections:
		var y := section.x
		while y < section.y:
			var end_y := minf(y+36,section.y)
			var left := minf(river_x(y),river_x(end_y))-RIVER_WIDTH/2
			var right := maxf(river_x(y),river_x(end_y))+RIVER_WIDTH/2
			solids.append(Rect2(left,y,right-left,end_y-y))
			y = end_y
	return solids

func house_sort_y(index: int, footprint: Rect2) -> float:
	return house_footprint(index, footprint, home_reference.texture != null).end.y*SCALE

func draw_boundaries(g: Node) -> void:
	var view: Rect2 = left_art.viewport(g)
	var has_flow := g.has_method("has_river_layer") and bool(g.has_river_layer())
	for y in range(int(BASE_RECT.position.y),int(BASE_RECT.end.y),32):
		var end_y := minf(y+32,BASE_RECT.end.y)
		var a := Vector2(river_x(y),y)
		var b := Vector2(river_x(end_y),end_y)
		if not Rect2(minf(a.x,b.x)-115,a.y,absf(a.x-b.x)+230,b.y-a.y).intersects(view):
			continue
		var outer_a := 100.0 + sin(float(y)*0.041)*9.0
		var outer_b := 100.0 + sin(end_y*0.041)*9.0
		var inner_a := river_half_width(a.y) - 2.0
		var inner_b := river_half_width(b.y) - 2.0
		if not has_flow or left_art.river_bank_art == null:
			for side: float in [-1.0,1.0]:
				draw_wet_bank(g,a,b,side,inner_a,inner_b,outer_a,outer_b)
		if not has_flow:
			# Preview and capture tools can draw the layout without a live water layer.
			river_strip(g,a,b,river_half_width(a.y),river_half_width(b.y),left_art.river_water,138.0,Color("b8d1c6"))
	if not frontier_art.setup(): return
	if not has_flow:
		draw_river_rocks(g,view)
	for bank: Rect2 in ROCK_BANKS:
		north_art.draw_ridge(g,self,bank,view)

func draw_river_rocks(g: Node,view: Rect2) -> void:
	if not frontier_art.setup(): return
	for y in range(-210,2090,74):
		if y > BRIDGE.position.y-34 and y < BRIDGE.end.y+42:
			continue
		var side := -1.0 if posmod(y,3)==0 else 1.0
		var at := Vector2(river_x(y)+side*(84.0+float(posmod(y,9))),y)
		frontier_art.sprite(g,"rocks",at,26.0+float(posmod(y,17)),view,Color("d6c2a4"))

static func river_half_width(y: float) -> float:
	return RIVER_WIDTH*0.5+sin(y*0.028)*3.0

func draw_wet_bank(g: Node,a: Vector2,b: Vector2,side: float,inner_a: float,inner_b: float,outer_a: float,outer_b: float) -> void:
	var points := PackedVector2Array([
		a+Vector2(inner_a*side,0),a+Vector2(outer_a*side,0),
		b+Vector2(outer_b*side,0),b+Vector2(inner_b*side,0),
	])
	var wet := Color(0.53,0.40,0.27,0.42)
	var dry := Color(wet,0.0)
	g.draw_polygon(points,PackedColorArray([wet,dry,dry,wet]))

func build_river_layer() -> Node2D:
	left_art.setup()
	var layer := Node2D.new()
	layer.name = "River"
	layer.scale = Vector2.ONE*SCALE
	var surface := MeshInstance2D.new()
	surface.name = "Water"
	var illustrated: bool = left_art.river_bank_art != null
	surface.mesh = build_river_mesh(1.52 if illustrated else 1.0)
	surface.texture = left_art.river_bank_art if illustrated else left_art.river_water
	surface.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	surface.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var water_material := ShaderMaterial.new()
	water_material.shader = RiverSurface
	water_material.set_shader_parameter("painted_surface",surface.texture!=null)
	water_material.set_shader_parameter("illustrated_banks",illustrated)
	surface.material = water_material
	layer.add_child(surface)
	if not illustrated:
		var rocks := Node2D.new()
		rocks.draw.connect(func(): draw_river_rocks(rocks,BASE_RECT.grow(100)))
		layer.add_child(rocks)
	if quarters.stage>=4:
		var edge:=Node2D.new()
		layer.add_child(edge)
		edge.draw.connect(quarters.shore.bind(edge,self))
	return layer

func build_river_mesh(width_scale: float = 1.0) -> ArrayMesh:
	var vertices := PackedVector2Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var distance_from_source := 0.0
	var exposed_sections := [Vector2(BASE_RECT.position.y,BRIDGE.position.y),Vector2(BRIDGE.end.y,BASE_RECT.end.y)]
	if home_reference.texture != null:
		# Let the authored banks crossfade over a short join at the image edges.
		exposed_sections = [Vector2(BASE_RECT.position.y,Home.FRAME.position.y+16),
			Vector2(Home.FRAME.end.y-16,BRIDGE.position.y),Vector2(BRIDGE.end.y,BASE_RECT.end.y)]
	for i in range(RIVER.size()-1):
		var start: Vector2 = RIVER[i]
		var finish: Vector2 = RIVER[i+1]
		var length := start.distance_to(finish)
		for section: Vector2 in exposed_sections:
			var top := maxf(start.y,section.x)
			var bottom := minf(finish.y,section.y)
			if top>=bottom: continue
			var steps := ceili((bottom-top)/16.0)
			for row in range(steps+1):
				var y := lerpf(top,bottom,float(row)/steps)
				var progress := inverse_lerp(start.y,finish.y,y)
				var center := start.lerp(finish,progress)
				var half_width := river_half_width(y) * width_scale
				var along := (distance_from_source+length*progress)/156.0
				var index := vertices.size()
				vertices.append(center-Vector2(half_width,0))
				vertices.append(center+Vector2(half_width,0))
				uvs.append(Vector2(0,along))
				uvs.append(Vector2(1,along))
				if row>0:
					indices.append_array(PackedInt32Array([index-2,index-1,index,index-1,index+1,index]))
		distance_from_source+=length
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	return mesh

func river_strip(g: Node,a: Vector2,b: Vector2,width_a: float,width_b: float,material: Texture2D,repeat: float,tint: Color) -> void:
	var points := PackedVector2Array([a-Vector2(width_a,0),a+Vector2(width_a,0),b+Vector2(width_b,0),b-Vector2(width_b,0)])
	if material == null:
		g.draw_colored_polygon(points,Color("64867a"))
		return
	var uv := PackedVector2Array()
	for point in points: uv.append(point/repeat)
	g.draw_polygon(points,PackedColorArray([tint]),uv,material)

func masonry(g: Node,r: Rect2) -> void:
	if not r.intersects(Rect2((g.camera_offset/SCALE if g.scene_id=="village" else g.camera_offset)-Vector2(60,60),Vector2(1400,920))): return
	rect(g,r.grow(3),"574b38"); rect(g,r,"95866a")
	var visible:=r.intersection(Rect2((g.camera_offset/SCALE if g.scene_id=="village" else g.camera_offset)-Vector2(48,48),Vector2(1376,896)))
	for y in range(floori(visible.position.y/24)*24,int(visible.end.y),24):
		for x in range(floori(visible.position.x/48)*48,int(visible.end.x),48):
			var b:=Rect2(x+(12 if int(y/24)%2==1 else 0),y,43,20).intersection(r)
			if b.size.x>0 and b.size.y>0: rect(g,b,"b5a381"); rect(g,Rect2(b.position,Vector2(b.size.x,minf(3,b.size.y))),"cbb995")
func rock(g: Node,r: Rect2) -> void:
	rect(g,r,"74695b"); rect(g,Rect2(r.position,Vector2(r.size.x,minf(r.size.y,12))),"b4a58b")
	for y in range(int(r.position.y)+18,int(r.end.y),36):
		for x in range(int(r.position.x)+10,int(r.end.x),48): rect(g,Rect2(x,y,minf(26,r.end.x-x),4),"8f826c")
func fence_draw(g: Node,r: Rect2) -> void:
	if left_art.fence(g,r):return
	rect(g,r.grow(2),"463d2e"); rect(g,r,"bd9456")
	for t in range(0,int(maxf(r.size.x,r.size.y)),24):
		var p: Vector2=r.position+(Vector2(t,0) if r.size.x>r.size.y else Vector2(0,t))
		rect(g,Rect2(p-Vector2(2,12),Vector2(8,24)),"6c5136"); rect(g,Rect2(p-Vector2(0,10),Vector2(3,16)),"d0af70")
func house(g: Node,index: int) -> void:
	var r := house_footprint(index, g.HOUSE_DATA[index][1], home_reference.texture != null)
	if not r.grow(180).intersects(Rect2(g.camera_offset/SCALE,Vector2(1280,800)/SCALE)): return
	if index == 0 and home_reference.texture != null:
		home_reference.draw_foreground(g,"house")
		return
	var entry := base_door(index)
	var facade := r
	if north_art.draw_house(g,self,index,r,entry) or architecture.house(g, facade, index, entry) or left_art.house(g,r,index,entry):
		return
	rect(g,Rect2(r.position+Vector2(8,12),r.size),"77684d")
	var palette: Array=preload("res://village_art_finish.gd").palette(index)
	rect(g,r,"685139"); rect(g,r.grow(-5),str(palette[0])); rect(g,Rect2(r.position+Vector2(8,8),Vector2(r.size.x-16,22)),"dec08a")
	# Stucco wear, brick sill and a raised foundation are visible at the exact solid footprint.
	for y in range(int(r.position.y+r.size.y*.5),int(r.end.y)-12,19):
		for x in range(int(r.position.x)+12,int(r.end.x)-12,29):
			if posmod(x*3+y,7)<2: rect(g,Rect2(x,y,12,3),"9e774b")
	rect(g,Rect2(r.position.x,r.end.y-10,r.size.x,10),"8e7956")
	var roof:=Rect2(r.position+Vector2(-10,-17),Vector2(r.size.x+20,r.size.y*0.48))
	rect(g,roof.grow(3),"403f35"); rect(g,roof,str(palette[1]))
	for y in range(int(roof.position.y)+4,int(roof.end.y),14):
		for x in range(int(roof.position.x)+4,int(roof.end.x)-10,20):
			rect(g,Rect2(x,y,16,5),str(palette[2])); rect(g,Rect2(x,y+5,16,3),str(palette[3]))
	rect(g,Rect2(roof.position+Vector2(0,-6),Vector2(roof.size.x,9)),"ac8550")
	var d:=base_door(index)
	preload("res://village_art_finish.gd").facade(g,r,index,d)
	var door_r:=Rect2(d.x-23,r.end.y-66,46,66)
	if index==4: door_r=Rect2(r.position.x-4,d.y-58,12,56)
	rect(g,door_r.grow(4),"765337"); rect(g,door_r,"46392b")
	for x in range(int(door_r.position.x)+4,int(door_r.end.x),8): rect(g,Rect2(x,door_r.position.y+4,3,58),"84613b")
	rect(g,Rect2(d.x+12,r.end.y-35,5,5),"d4b66a")
	for side in [-1,1]:
		var at:=Vector2(r.get_center().x+side*r.size.x*.30,r.end.y-61)
		if absf(at.x-d.x)<48: continue
		rect(g,Rect2(at-Vector2(23,20),Vector2(46,38)),"64513b"); rect(g,Rect2(at-Vector2(19,16),Vector2(38,30)),"dcb477")
		for j in range(3): rect(g,Rect2(at.x-15+j*12,at.y-16,3,30),"7e6645")
	# Door lamps, stone steps and timber braces give each house a readable entrance.
	if index!=4:
		rect(g,Rect2(d.x-29,r.end.y,58,9),"ad9b75"); rect(g,Rect2(d.x-34,r.end.y+9,68,7),"c6b690")
		for sign_ in [-1,1]:
			var lamp:=Vector2(d.x+sign_*34,r.end.y-55)
			rect(g,Rect2(lamp+Vector2(-5,-10),Vector2(10,20)),"8e4935"); rect(g,Rect2(lamp+Vector2(-3,-7),Vector2(6,13)),"e3bb6c")
			rect(g,Rect2(lamp+Vector2(-6,-12),Vector2(12,3)),"5c4930")
	if index in [0,6,8,9,10,11,14]:
		var pot:=Vector2(r.position.x+40,r.end.y+25)
		rect(g,Rect2(pot-Vector2(16,17),Vector2(32,28)),"694b32"); rect(g,Rect2(pot-Vector2(13,14),Vector2(26,23)),"b97d4e")
		for k in range(3): rect(g,Rect2(pot+Vector2(-18+k*12,-34-abs(k-1)*7),Vector2(13,22)),"778d4c")
	if index in [8,9,10,11,14]:
		var emblem: String={8:"面条",9:"铜锭",10:"军用铁锤",11:"皮革",14:"基础草药"}[index]
		preload("res://item_art.gd").draw(g,emblem,Rect2(r.position.x+25,r.end.y-93,40,40))
	tag(g,Vector2(r.get_center().x,r.end.y-90),str(g.HOUSE_DATA[index][0]),true)
	if index==10:
		rect(g,Rect2(r.position.x+30,r.end.y-60,42,50),"443b30"); rect(g,Rect2(r.position.x+39,r.end.y-45,24,20),"ed9d43")
func tree(g: Node,p: Vector2) -> void:
	if left_art.tree(g,p):return
	rect(g,Rect2(p-Vector2(27,2),Vector2(54,12)),"a28c5c")
	rect(g,Rect2(p-Vector2(10,62),Vector2(20,66)),"654b32"); rect(g,Rect2(p-Vector2(4,58),Vector2(7,57)),"aa7947")
	for i in range(4):
		var r:=Rect2(p+Vector2(-43+i%2*8,-132+i*20),Vector2(84-i*9,39))
		rect(g,r.grow(3),"3e5137"); rect(g,r,"6c8243"); rect(g,Rect2(r.position+Vector2(6,3),Vector2(r.size.x-16,10)),"a1ac59")
		for j in range(5):
			rect(g,Rect2(r.position+Vector2(6+j*11,15+posmod(j*7+i,13)),Vector2(7,4)),"889e4c")
			rect(g,Rect2(r.position+Vector2(4+j*11,24),Vector2(6,3)),"516c39")
func furniture(g: Node,r: Rect2) -> void:
	rect(g,r.grow(2),"493a2c"); rect(g,r,"876640"); rect(g,Rect2(r.position+Vector2(4,4),Vector2(maxf(0,r.size.x-8),minf(16,r.size.y-8))),"c19c67")
	if r.size.y>100:
		rect(g,Rect2(r.position+Vector2(12,28),Vector2(maxf(12,r.size.x-24),r.size.y-42)),"6b9080")
		rect(g,Rect2(r.position+Vector2(16,12),Vector2(maxf(12,r.size.x-32),24)),"e3d9b2")
		for x in range(int(r.position.x)+16,int(r.end.x)-12,12): rect(g,Rect2(x,r.end.y-28,4,12),"9db399")
	if g.scene_id=="home" and r.position==Vector2(870,250):
		rect(g,Rect2(r.position+Vector2(3,16),Vector2(r.size.x-6,8)),"5d573b"); rect(g,Rect2(r.get_center()-Vector2(7,0),Vector2(14,17)),"d2ae5f")
	if g.scene_id=="home" and r.position==Vector2(810,465):
		rect(g,r,"6c6856"); rect(g,Rect2(r.position+Vector2(20,10),Vector2(40,12)),"252e29"); rect(g,Rect2(r.position+Vector2(24,39),Vector2(24,19)),"e9a44a")
func markers(g: Node) -> void:
	for a in g.actors:
		if g.npc_life.PEOPLE.has(a.id) or str(a.id).begins_with("farm_") or a.id == "house_0" or str(a.id).begins_with("stall_"): continue
		if g.scene_id == "village" and (str(a.id).begins_with("house_") or a.id == "home"):
			# Draw door labels after foreground props so nearby roofs cannot cover them.
			var entry: Vector2 = a.pos
			if a.has("talk_at") and g.player.distance_squared_to(a.talk_at) < g.player.distance_squared_to(entry):
				entry = a.talk_at
			if g.player.distance_to(entry) < 190:
				tag(g,Vector2(entry.x,maxf(entry.y+34,g.player.y+30)),str(a.name),true)
			continue
		var d: float=g.player.distance_to(a.pos)
		if d>170: continue
		if g.scene_id != "village":
			g.draw_rect(Rect2(a.pos-Vector2(8,5),Vector2(16,10)),Color("ad8d52"),false,2)
		if d<90: tag(g,a.pos+Vector2(0,34),str(a.name),true)

func mill(g: Node) -> void:
	var r := MILL_RECT
	rect(g,r,"b69765")
	rect(g,Rect2(r.position,Vector2(r.size.x,34)),"425d50")
	for x in range(int(r.position.x)+10,int(r.end.x)-12,22):
		rect(g,Rect2(x,r.position.y+9,16,6),"829373")
	var door_x: float = g.cooking.MILL_POS.x / SCALE
	rect(g,Rect2(door_x-17,r.end.y-55,34,55),"524232")
	rect(g,Rect2(door_x-22,r.end.y,44,14),"c6b690")
	var stone := Vector2(r.end.x-62,r.end.y-36)
	g.draw_circle(stone,32,Color("716c56"))
	g.draw_circle(stone,26,Color("b6b198"))
	g.draw_line(stone+Vector2(-20,-16),stone+Vector2(20,15),Color("786e54"),4)
	tag(g,Vector2(r.get_center().x,r.position.y-12),"周家磨坊",true)

func prop(g: Node,item: Dictionary) -> void:
	if item.kind=="quarter":
		quarters.draw(g,self,item)
		return
	if item.kind == "north_detail":
		north_art.draw_detail(g,self,item)
		return
	if item.kind == "desert_decor":
		if item.sprite in ["canopy","awning"]:
			north_art.draw_stall(g,self,item)
		else:
			desert_decor.draw(g,item,left_art.viewport(g))
		return
	var r: Rect2=item.rect
	if not r.grow(160).intersects(Rect2(g.camera_offset/SCALE,Vector2(1280,800)/SCALE)): return
	if home_reference.texture != null:
		if item.kind == "well":
			home_reference.draw_foreground(g,"well")
			return
		if item.kind == "reference_detail":
			home_reference.draw_foreground(g,item.sprite)
			return
	if item.kind == "well" and left_art.home_detail(g, "well", Vector2(r.get_center().x,r.end.y), 77.0):
		return
	if frontier_art.village_prop(g, item, left_art.viewport(g)): return
	if left_art.prop(g,item):return
	if item.kind=="noticeboard":g.commissions.draw(g);return
	if item.kind=="fence":fence_draw(g,r);return
	if item.kind=="well":
		rect(g,r,"675c43")
		rect(g,r.grow(-6),"355e5b")
		for x in [r.position.x,r.end.x-6]:
			rect(g,Rect2(x,r.position.y-60,6,60),"735438")
		rect(g,Rect2(r.position-Vector2(8,64),Vector2(r.size.x+16,12)),"47665b")
		return
	if item.kind=="mill": mill(g); return
	rect(g,Rect2(r.position+Vector2(5,5),r.size),"aa9163")
	match item.kind:
		"storage":
			rect(g,r,"674a30"); rect(g,r.grow(-3),"a47e48")
			for x in range(int(r.position.x)+7,int(r.end.x),12): rect(g,Rect2(x,r.position.y+3,3,r.size.y-6),"bf9c62")
			for y in [r.position.y+5,r.end.y-10]: rect(g,Rect2(r.position.x+2,y,r.size.x-4,5),"59634b")
			rect(g,Rect2(r.get_center()-Vector2(5,3),Vector2(10,12)),"dfbc68")
		"barrel":
			rect(g,r,"654c32"); rect(g,r.grow(-4),"b68a4f")
			for y in [r.position.y+7,r.end.y-11]: rect(g,Rect2(r.position.x,y,r.size.x,5),"5b6253")
			rect(g,Rect2(r.position+Vector2(5,0),Vector2(r.size.x-10,8)),"557e7c")
		"stall":
			rect(g,r,"765333"); rect(g,Rect2(r.position-Vector2(3,8),Vector2(r.size.x+6,19)),"ba975c")
			for i in range(3):
				var at:=r.position+Vector2(10+i*25,-15)
				rect(g,Rect2(at,Vector2(20,17)),"d8bc80"); rect(g,Rect2(at+Vector2(2,1),Vector2(16,5)),"8f8053")
		"anvil":
			rect(g,r,"6c5039"); rect(g,Rect2(r.position+Vector2(5,-12),Vector2(r.size.x-10,25)),"4b5a57")
			rect(g,Rect2(r.position+Vector2(-5,-12),Vector2(r.size.x+10,9)),"a5aaa0")
			g.draw_line(r.position+Vector2(17,-26),r.position+Vector2(37,-5),Color("ac804b"),5)
			rect(g,Rect2(r.position+Vector2(9,-28),Vector2(20,9)),"89978b")
		"rack":
			for x in [r.position.x,r.end.x-7]: rect(g,Rect2(x,r.position.y-55,7,78),"695138")
			rect(g,Rect2(r.position-Vector2(4,55),Vector2(r.size.x+8,7)),"aa8250")
			for x in range(int(r.position.x)+14,int(r.end.x)-17,30):
				rect(g,Rect2(x,r.position.y-44,24,46),"a4754c"); rect(g,Rect2(x+4,r.position.y-40,16,35),"c39865")
		"cart":
			rect(g,r,"6d4c32"); rect(g,Rect2(r.position-Vector2(0,12),Vector2(r.size.x,25)),"b79056")
			for x in [r.position.x-3,r.end.x-13]:
				g.draw_circle(Vector2(x+7,r.end.y-3),10,Color("493d30")); g.draw_circle(Vector2(x+7,r.end.y-3),4,Color("c7a76d"))
			for x in [r.position.x+6,r.position.x+33]: rect(g,Rect2(x,r.position.y-25,23,28),"d5ba84")
		"bench":
			rect(g,r,"6c4f32"); rect(g,Rect2(r.position-Vector2(3,8),Vector2(r.size.x+6,19)),"b18d55")
			for x in [r.position.x+5,r.end.x-12]: rect(g,Rect2(x,r.end.y-12,7,17),"554230")
