extends RefCounted

const STALL_ART := "res://assets/art/village_layout_v2/north-market-stalls-v0292.png"
const STALL_REGIONS := [Rect2i(22,48,680,628),Rect2i(739,48,686,628),Rect2i(1470,48,687,628)]
# The roof can overhang the walkable ground; these are the solid wall bases.
const HOUSE_PLOTS := {
	1: Rect2(580,-80,242,126),
	2: Rect2(884,-83,242,118),
	3: Rect2(1300,40,266,127),
	6: Rect2(580,226,562,106),
	8: Rect2(459,735,326,131),
}
const FIXTURES := [
	["cactus",Vector2(1217,54),77,Vector2(32,21)],
	["barrel_cactus",Vector2(760,464),61,Vector2(38,23)],
	["barrel_cactus",Vector2(1248,242),63,Vector2(38,21)],
	["cactus",Vector2(1518,316),64,Vector2(25,20)],
	["banner",Vector2(1454,468),49,Vector2(19,16)],
	["cargo",Vector2(1550,555),110,Vector2(67,37)],
	["succulent",Vector2(647,539),62,Vector2(38,23)],
	["cactus",Vector2(895,597),62,Vector2(27,20)],
	["board",Vector2(824,552),91,Vector2(67,22)],
	["succulent",Vector2(1609,652),63,Vector2(41,20)],
]

var district = preload("res://village_district_art.gd").new()
var house_textures: Dictionary = {}
var stall_textures: Array[Texture2D] = []
var stones: Array[Vector2] = []

static func footprint(index: int, fallback: Rect2) -> Rect2:
	return HOUSE_PLOTS.get(index,fallback)

func draw_house(g: Node, layout: RefCounted, index: int, plot: Rect2, door: Vector2) -> bool:
	if not HOUSE_PLOTS.has(index):
		return false
	var art = layout.left_art
	var architecture = layout.architecture
	var target: Rect2
	var source: Rect2
	var texture: Texture2D
	if architecture.has_house(index):
		var data: Dictionary = architecture.ELDER if index == 6 else architecture.FACADES[index]
		target = architecture.house_target(plot,index)
		source = data.region
		texture = architecture.elder if index == 6 else architecture.facades
	elif art.setup() and art.house_style(index) >= 0:
		var slices: Array = art.house_slices(plot,index,door)
		target = slices[0].target
		source = slices[0].source
		texture = art.houses
	else:
		return false
	if texture == null:
		return false
	if not house_textures.has(index):
		# Resample the full source facade at native game resolution, including its alpha.
		# This preserves the painted tile detail and removes nearest-neighbor stepping.
		var image := texture.get_image().get_region(Rect2i(source))
		if index == 3:
			# Reuse the intact west eave, ending at the roof beam above the windows.
			var half := image.get_width() / 2
			var eave := image.get_region(Rect2i(0,0,half,146))
			eave.flip_x()
			image.blit_rect(eave,Rect2i(Vector2i.ZERO,eave.get_size()),Vector2i(half,0))
		var dimensions := Vector2i((target.size*layout.SCALE).round())
		image.resize(dimensions.x,dimensions.y,Image.INTERPOLATE_LANCZOS)
		house_textures[index] = ImageTexture.create_from_image(image)
	g.draw_texture_rect(house_textures[index],target,false)
	return true

func place(g: Node, layout: RefCounted) -> void:
	district.setup()
	if stall_textures.is_empty():
		var source: Image
		if ResourceLoader.exists(STALL_ART,"Texture2D"):
			var atlas: Texture2D = load(STALL_ART)
			source = atlas.get_image()
		elif FileAccess.file_exists(STALL_ART):
			source = Image.load_from_file(STALL_ART)
		if source != null:
			for region: Rect2i in STALL_REGIONS:
				var image := source.get_region(region)
				var width := roundi(184.0*layout.SCALE)
				image.resize(width,roundi(width*float(region.size.y)/region.size.x),Image.INTERPOLATE_LANCZOS)
				stall_textures.append(ImageTexture.create_from_image(image))
	stones.clear()
	for spec in FIXTURES:
		var at: Vector2 = spec[1]
		var size: Vector2 = spec[3]
		var solid := Rect2(at-Vector2(size.x*0.5,size.y),size)
		if g.obstacles.any(func(body: Rect2): return body.grow(8).intersects(solid)):
			continue
		if g.actors.any(func(actor: Dictionary): return solid.grow(34).has_point(actor.pos)):
			continue
		if layout.SAND_LANES.any(func(path: Array): return layout.desert_decor.near_path(path,at,size.x*0.5+16.0)):
			continue
		g.obstacles.append(solid)
		layout.props.append({"kind":"north_detail","sprite":spec[0],"at":at,"width":spec[2],"rect":solid})
		if spec[0] == "board":
			g.actors.append({"id":"north_board","name":"北市公告栏 · 委托／悬赏","pos":at+Vector2(0,20)})

	var paths := [
		[layout.base_door(1),Vector2(704,130),Vector2(827,146),layout.base_door(2)],
		[Vector2(827,146),Vector2(1015,151),Vector2(1179,186),Vector2(1187,311),Vector2(1194,391),Vector2(1226,459)],
		[layout.base_door(3),Vector2(1420,257),Vector2(1334,334),Vector2(1194,391)],
		[layout.base_door(6),Vector2(1074,398),Vector2(982,471),Vector2(1014,535),Vector2(1020,621),Vector2(945,675),Vector2(934,824)],
		[Vector2(1226,459),Vector2(1221,590),Vector2(1159,671),Vector2(1173,812),Vector2(1160,879)],
		[Vector2(1221,590),Vector2(1372,610),Vector2(1430,642),Vector2(1410,780),Vector2(1415,877)],
	]
	for path: Array in paths:
		for index in range(path.size()-1):
			var start: Vector2 = path[index]
			var end: Vector2 = path[index+1]
			var along := (end-start).normalized()
			for step in range(ceili(start.distance_to(end)/17.0)):
				var center := start+along*step*17.0
				for side: int in [-1,1]:
					var at: Vector2 = center+along.orthogonal()*side*(7.0+5.0*sin(step*2.0+index))+along*side*4.0
					if layout.Home.FRAME.grow(10).has_point(at) or at.y >= 884.0:
						continue
					if g.obstacles.any(func(body: Rect2): return body.grow(11).has_point(at)):
						continue
					if stones.any(func(existing: Vector2): return existing.distance_squared_to(at)<36.0):
						continue
					stones.append(at)

func ground(g: Node, art: RefCounted) -> void:
	var view: Rect2 = art.viewport(g)
	for at in stones:
		if view.grow(15).has_point(at):
			draw_cobble(g,at)

func draw_cobble(g: Node, at: Vector2) -> void:
	var variant := float(posmod(int(at.x*3+at.y*7),23))/22.0
	var size := Vector2(13.0+variant*13.0,6.5+variant*5.0)
	var angle := sin(at.x*0.22+at.y*0.6)*0.34
	var shape := PackedVector2Array()
	var shadow := PackedVector2Array()
	for index in range(7):
		var axis := TAU*index/7.0
		var radius := 0.43+0.065*sin(index*2.1+at.x*0.13)
		var point := at+(Vector2.from_angle(axis)*size*radius).rotated(angle)
		shape.append(point)
		shadow.append(point+Vector2(1.1,1.9))
	var stone := Color("bf875c").lerp(Color("dab489"),variant)
	g.draw_colored_polygon(shadow,Color(0.33,0.23,0.13,0.30))
	g.draw_colored_polygon(shape,stone)
	g.draw_colored_polygon(PackedVector2Array([shape[0],shape[1],shape[2],shape[3],at]),stone.darkened(0.13))
	g.draw_polyline(PackedVector2Array([shape[4],shape[5],shape[6]]),Color("dac3a1"),0.8,true)
	if variant > 0.48:
		g.draw_line(at-Vector2(3,0.5),at+Vector2(3,1),Color(stone.darkened(0.14),0.55),0.75,true)

func draw_ridge(g: Node,layout: RefCounted,bank: Rect2,view: Rect2) -> void:
	if not bank.grow(130).intersects(view): return
	var horizontal:=bank.size.x>bank.size.y
	var length:=bank.size.x if horizontal else bank.size.y
	var distance:=0.0
	var rng:=RandomNumberGenerator.new()
	rng.seed=301+int(bank.position.x*7+bank.position.y)
	while distance<length:
		var width:=rng.randf_range(70,126)
		var span:=width*0.70 if horizontal else width*0.30
		var axis:=minf(distance+span*0.5,length-12)
		var at:=Vector2(bank.position.x+axis,bank.end.y-rng.randf_range(-4,9)) if horizontal else Vector2(bank.get_center().x+rng.randf_range(-11,11),bank.position.y+axis+13)
		var tint:=Color("f1c496").lerp(Color("ffe9cb"),rng.randf())
		if rng.randf()<0.51:
			layout.frontier_art.sprite(g,"rocks",at,width,view,tint)
		else:
			district.sprite(g,"outcrop",at,width,view,tint)
		distance+=span

func draw_detail(g: Node, layout: RefCounted, item: Dictionary) -> void:
	var view: Rect2 = layout.left_art.viewport(g)
	if not view.grow(160).has_point(item.at):
		return
	if item.sprite == "cactus" or item.sprite == "barrel_cactus":
		layout.left_art.home_detail(g,item.sprite,item.at,item.width)
	elif item.sprite == "board":
		var texture: Texture2D = layout.left_art.noticeboard
		if texture != null:
			var size := texture.get_size()*(float(item.width)/texture.get_width())
			g.draw_texture_rect(texture,Rect2(item.at-Vector2(size.x*0.5,size.y),size),false)
	else:
		district.sprite(g,item.sprite,item.at,item.width,view)

func draw_stall(g: Node, layout: RefCounted, item: Dictionary) -> void:
	var view: Rect2 = layout.left_art.viewport(g)
	if stall_textures.size() == 3:
		var index := 1 if item.sprite == "awning" else (0 if item.at.x < 1200 else 2)
		var texture := stall_textures[index]
		var size := texture.get_size()*(float(item.width)/texture.get_width())
		var target := Rect2(item.at-Vector2(size.x*0.5,size.y),size)
		if view.intersects(target):
			var foot: Vector2 = g.player/layout.SCALE
			var dx := absf(foot.x-item.at.x)
			var cover := (1.0-smoothstep(size.x*0.43,size.x*0.55,dx))*smoothstep(target.position.y,target.position.y+36,foot.y)
			if foot.y >= item.at.y: cover = 0.0
			g.draw_texture_rect(texture,target,false,Color(1,1,1,1.0-cover*0.67))
		return
	layout.desert_decor.draw(g,item,view)
	district.sprite(g,"counter",item.at,118.0,view)
