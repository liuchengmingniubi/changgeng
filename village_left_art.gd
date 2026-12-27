extends RefCounted
## Painted western district. Gameplay geometry stays owned by world_layout.
const EDGE := 1448.0
const ROOT := "res://assets/art/village_left_v1/"
const REVISION_ROOT := "res://assets/art/village_layout_v2/"
# Godot's polygon offset rounds in fixed-point units. Work at a smaller
# scale so each rounded corner gets screen-scale detail instead of thousands
# of subpixel vertices, then restore the original world coordinates.
const ROAD_OFFSET_UNIT := 5000.0
const STONE_REPEAT := 134.0
const PLAZA_STONES := [Rect2(220,200,90,55),Rect2(188,485,100,60),Rect2(450,245,100,60)]
var earth: Texture2D
var village_sand: Texture2D
var plaza_paving: Texture2D
var houses: Texture2D
var props: Texture2D
var crops: Texture2D
var gravel: Texture2D
var courtyard: Texture2D
var loam: Texture2D
var paving: Texture2D
var tannery: Texture2D
var workshops: Texture2D
var pond_street: Texture2D
var river_water: Texture2D
var river_bank_art: Texture2D
var home_props: Texture2D
const HOME_PROP_REGIONS := {
	"awning": Rect2(36,73,438,371),
	"well": Rect2(602,77,350,377),
	"wheel": Rect2(1101,76,380,376),
	"cactus": Rect2(126,539,285,433),
	"barrel_cactus": Rect2(620,671,297,264),
	"dry_tree": Rect2(1084,553,384,418),
}
# The door centers are measured in the atlas. Each sprite uses one uniform scale.
const WORKSHOP_SOURCES := {
	12: {"region": Rect2(708, 178, 817, 653), "door_x": 1093.0},
	16: {"region": Rect2(12, 215, 675, 616), "door_x": 363.0},
}
const POND_STREET_SOURCES := {
	10: {"region": Rect2(89, 5, 1388, 506), "door_x": 1295.0, "half_door": 66.0},
	14: {"region": Rect2(67, 539, 1403, 471), "door_x": 1310.0, "half_door": 63.0},
}
var noticeboard: Texture2D
var house_regions: Array[Rect2] = []
var prop_regions: Array[Rect2] = []
var crop_regions: Array[Rect2] = []
var loaded := false
var road_strokes: Dictionary = {}

func setup() -> bool:
	if loaded: return earth!=null and houses!=null and props!=null and crops!=null
	loaded=true
	earth=texture("earth.png")
	houses=texture("houses-clean.png")
	props=texture("props.png")
	crops=texture("crops.png")
	load_revision_art()
	if houses!=null: house_regions=regions("houses-clean.png",3,2)
	if props!=null: prop_regions=regions("props.png",4,2)
	if crops!=null: crop_regions=regions("crops.png",2,2)
	if earth != null:
		village_sand = make_sand_texture(earth.get_image())
	if paving != null:
		var stone_image := paving.get_image()
		stone_image.adjust_bcs(1.22,0.78,0.68)
		plaza_paving = ImageTexture.create_from_image(stone_image)
	return earth!=null and houses!=null and props!=null and crops!=null

func make_sand_texture(source: Image) -> Texture2D:
	# Keep the painted grain and tint it pale gold. The wind profile wraps at the tile edges.
	const SIZE := 384
	source.resize(SIZE,SIZE,Image.INTERPOLATE_LANCZOS)
	var sand := Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGB8)
	for y in range(SIZE):
		var v := TAU*y/float(SIZE)
		for x in range(SIZE):
			var u := TAU*x/float(SIZE)
			var grain := (source.get_pixel(x,y).get_luminance()-0.65)*0.52
			var dune := sin(v*15.0+u*3.0+sin(u*2.0+v)*1.35+0.5*sin(v*3.0-u*4.0))
			var exposure := 0.47+0.40*sin(u+v)*cos(v*2.0-u)
			var shade := grain+dune*exposure*0.047
			sand.set_pixel(x,y,Color(0.966+shade,0.721+shade,0.410+shade))
	return ImageTexture.create_from_image(sand)


func load_revision_art() -> void:
	var props_path := REVISION_ROOT + "home-irrigation-props.png"
	if ResourceLoader.exists(props_path, "Texture2D"):
		home_props = load(props_path)
	elif FileAccess.file_exists(props_path):
		var props_image := Image.load_from_file(props_path)
		if props_image != null:
			home_props = ImageTexture.create_from_image(props_image)
	var river_path := REVISION_ROOT + "river-illustrated-banks.png"
	if ResourceLoader.exists(river_path, "Texture2D"):
		river_bank_art = load(river_path)
	elif FileAccess.file_exists(river_path):
		var river_image := Image.load_from_file(river_path)
		if river_image != null:
			river_bank_art = ImageTexture.create_from_image(river_image)
	var facades := Image.load_from_file(REVISION_ROOT + "workshop-facades.png")
	if facades != null:
		workshops = ImageTexture.create_from_image(facades)
	var water_path := REVISION_ROOT + "river-painted.png"
	if ResourceLoader.exists(water_path, "Texture2D"):
		river_water = load(water_path)
	elif FileAccess.file_exists(water_path):
		var water_image := Image.load_from_file(water_path)
		if water_image != null:
			river_water = ImageTexture.create_from_image(water_image)
	var street := Image.load_from_file(REVISION_ROOT + "pond-street-facades.png")
	if street != null:
		pond_street = ImageTexture.create_from_image(street)
	var materials := Image.load_from_file(REVISION_ROOT + "materials.png")
	if materials != null:
		var cell := materials.get_size() / 2
		gravel = ImageTexture.create_from_image(materials.get_region(Rect2i(Vector2i.ZERO, cell)))
		courtyard = ImageTexture.create_from_image(materials.get_region(Rect2i(Vector2i(cell.x, 0), cell)))
		loam = ImageTexture.create_from_image(materials.get_region(Rect2i(Vector2i(0, cell.y), cell)))
		paving = ImageTexture.create_from_image(materials.get_region(Rect2i(cell, cell)))
	var buildings := Image.load_from_file(REVISION_ROOT + "buildings.png")
	if buildings != null:
		# Measured silhouette bounds in the 1536×1024 production sheet.
		tannery = ImageTexture.create_from_image(buildings.get_region(Rect2i(24, 240, 868, 607)))
		noticeboard = ImageTexture.create_from_image(buildings.get_region(Rect2i(970, 330, 524, 500)))

func texture(file: String) -> Texture2D:
	var image:=Image.load_from_file(ROOT+file)
	return ImageTexture.create_from_image(image) if image!=null else null

func regions(file: String,columns: int,rows: int) -> Array[Rect2]:
	var image:=Image.load_from_file(ROOT+file)
	var result: Array[Rect2]=[]
	# Cells use actual image dimensions, never assumed 512px export sizes.
	for y in range(rows):
		for x in range(columns):
			var cell:=Rect2i(x*image.get_width()/columns,y*image.get_height()/rows,image.get_width()/columns,image.get_height()/rows)
			if file=="props.png" and x==1 and y==0:
				# The grass sits low in its cell; exclude the neighboring tree's tips.
				cell.position+=Vector2i(12,int(cell.size.y*0.44));cell.size-=Vector2i(24,int(cell.size.y*0.44)+12)
			# Ignore invisible alpha dust when finding a sprite's usable bounds.
			var lo:=cell.end;var hi:=cell.position
			for py in range(cell.position.y,cell.end.y):
				for px in range(cell.position.x,cell.end.x):
					if image.get_pixel(px,py).a<0.5:continue
					lo=lo.min(Vector2i(px,py));hi=hi.max(Vector2i(px+1,py+1))
			var used:=Rect2i(lo-cell.position,hi-lo).grow(1).intersection(Rect2i(Vector2i.ZERO,cell.size))
			result.append(Rect2(Vector2(cell.position+used.position),Vector2(used.size)))
	return result

func viewport(g: Node) -> Rect2:
	return Rect2(g.camera_offset/1.5-Vector2(160,260),Vector2(1280,800)/1.5+Vector2(320,520))

func ground(g: Node) -> void:
	if not setup():return
	if not g.has_method("has_village_sand") or not g.has_village_sand():
		surface(g,g.world_layout.BASE_RECT,village_sand,256.0,Color.WHITE)
	yard_details(g)

func surface(g: Node, r: Rect2, material: Texture2D, repeat: float, tint: Color, corner: float = 0.0) -> void:
	if material == null or not r.has_area() or not r.intersects(viewport(g)):
		return
	var points := PackedVector2Array([
		r.position + Vector2(corner, 0), Vector2(r.end.x - corner, r.position.y),
		Vector2(r.end.x, r.position.y + corner), r.end - Vector2(0, corner),
		r.end - Vector2(corner, 0), Vector2(r.position.x + corner, r.end.y),
		Vector2(r.position.x, r.end.y - corner), r.position + Vector2(0, corner),
	]) if corner > 0.0 else PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	var uv := PackedVector2Array()
	for point in points:
		uv.append(point / repeat)
	g.draw_polygon(points, PackedColorArray([tint]), uv, material)

func plaza(g: Node, bounds: Rect2) -> void:
	# Small staggered sandstone tiles sit inside a sandy perimeter.
	if plaza_paving == null: return
	var paved := bounds.grow(-38.0)
	var visible := viewport(g).intersection(paved)
	if not visible.has_area(): return
	var tile_size := Vector2(38,30)
	var first_row := maxi(0,floori((visible.position.y-paved.position.y)/tile_size.y))
	var last_row := ceili((visible.end.y-paved.position.y)/tile_size.y)
	for row in range(first_row,last_row):
		var shift := tile_size.x*0.5 if row%2 else 0.0
		var first_column := floori((visible.position.x-paved.position.x+shift)/tile_size.x)
		var last_column := ceili((visible.end.x-paved.position.x+shift)/tile_size.x)
		for column in range(first_column,last_column):
			var at := paved.position+Vector2(column*tile_size.x-shift,row*tile_size.y)
			var tile := Rect2(at+Vector2(0.6,0.6),tile_size-Vector2(1.2,1.2)).intersection(paved)
			if tile.size.x<4.0 or tile.size.y<4.0: continue
			var tone := 0.96+float(posmod(row*11+column*7,6))*0.012
			var source: Rect2 = PLAZA_STONES[posmod(row*5+column*7,PLAZA_STONES.size())]
			g.draw_texture_rect_region(plaza_paving,tile,source,Color(tone,tone*0.98,tone*0.93))
			g.draw_line(tile.position+Vector2(1,0),Vector2(tile.end.x-1,tile.position.y),Color(0.97,0.90,0.77,0.22),0.7)

func yard_details(g: Node) -> void:
	if not viewport(g).intersects(g.world_layout.HOME_YARD.grow(110)):
		return
	if g.world_layout.home_reference.texture != null:
		var beds: Rect2 = g.world_layout.Home.PLANT_BEDS
		surface(g,beds.grow(2),courtyard,133.0,Color("dfbe83"))
		for y in [381.5,445.5]:
			var ditch := PackedVector2Array()
			for segment in range(17):
				var x := lerpf(beds.position.x,beds.end.x,float(segment)/16.0)
				ditch.append(Vector2(x,y+sin(segment*1.6+y)*0.8))
			g.draw_polyline(ditch,Color("a17a48"),9.5,true)
			g.draw_polyline(ditch,Color("396d72"),6.7,true)
			g.draw_polyline(ditch,Color("509a9d"),4.0,true)
			for i in range(ditch.size()-1):
				var at := ditch[i].lerp(ditch[i+1],0.15)
				var until := ditch[i].lerp(ditch[i+1],0.6+0.15*sin(i*2.0))
				g.draw_line(at,until,Color("a1d1b9"),1.05,true)
				var edge := Vector2(0,3.8 if i%2 else -3.8)
				g.draw_line(at+edge,until+edge,Color("d9b675"),1.1,true)
			yard_step(g,Vector2(g.world_layout.HOME_GATE_X,y),Vector2(32,12))
		return
	var canals := [
		PackedVector2Array([Vector2(-62,304),Vector2(-62,307),Vector2(193,307),Vector2(193,477),Vector2(-86,477),Vector2(-86,307),Vector2(-62,307)]),
		PackedVector2Array([Vector2(-86,361),Vector2(193,361)]),
		PackedVector2Array([Vector2(-86,420),Vector2(193,420)]),
	]
	for canal in canals:
		g.draw_polyline(canal, Color("907350"), 13.0, true)
		g.draw_polyline(canal, Color("5b7971"), 9.0, true)
		g.draw_polyline(canal, Color("3a98a1"), 6.0, true)
		g.draw_polyline(canal, Color("9bd7c8"), 1.5, true)
		for i in range(canal.size()-1):
			var a: Vector2 = canal[i]
			var b: Vector2 = canal[i+1]
			var segment := b-a
			var normal := segment.normalized().orthogonal()
			for k in range(1, floori(segment.length()/14.0)):
				var p := a + segment.normalized() * (k*14.0)
				for side in [-1, 1]:
					g.draw_circle(p + side*normal*5.5, 2.8, Color("c3a685"))
	for at: Vector2 in [Vector2(55,307),Vector2(55,361),Vector2(55,420),Vector2(55,477)]:
		yard_step(g, at, Vector2(30, 12))
	for at: Vector2 in [Vector2(-92,297),Vector2(-86,346),Vector2(-92,407),Vector2(-94,475),
			Vector2(-28,312),Vector2(92,317),Vector2(131,389),Vector2(199,349),Vector2(198,412),
			Vector2(-27,487),Vector2(148,484), Vector2(222,277), Vector2(311,264), Vector2(383,353)]:
		var width := 15.0 + float(posmod(int(at.x+at.y),11))
		g.draw_texture_rect_region(props,Rect2(at-Vector2(width*0.5,10),Vector2(width,13)),prop_regions[1],Color("b7b886"))

func yard_step(g: Node, at: Vector2, size: Vector2) -> void:
	var shape := PackedVector2Array([
		Vector2(-0.47,-0.20),Vector2(-0.34,-0.45),Vector2(0.21,-0.48),Vector2(0.47,-0.23),
		Vector2(0.44,0.25),Vector2(0.15,0.48),Vector2(-0.27,0.40),Vector2(-0.50,0.14),
	])
	var shadow := PackedVector2Array()
	var uv := PackedVector2Array()
	var angle := 0.25*sin(at.x*0.19+at.y*0.8)
	for i in range(shape.size()):
		shape[i] = at+(shape[i]*size).rotated(angle)
		shadow.append(shape[i]+Vector2(1,2))
		uv.append(shape[i]/74.0)
	g.draw_colored_polygon(shadow,Color(0.28,0.20,0.13,0.25))
	if paving != null:
		g.draw_polygon(shape,PackedColorArray([Color("d4c1a2")]),uv,paving)
	else:
		g.draw_colored_polygon(shape,Color("b7a18a"))

func home_approach(g: Node) -> void:
	if not viewport(g).intersects(g.world_layout.HOME_YARD.grow(210)):
		return
	for i in range(10):
		yard_step(g,Vector2(242+sin(i*1.3)*5,275+i*24),Vector2(26+posmod(i,3)*3,15))
	for i in range(4):
		yard_step(g,Vector2(270+i*22,352+sin(i*0.9)*6),Vector2(25,14))

func home_detail(g: Node, kind: String, foot: Vector2, width: float) -> bool:
	if home_props == null:
		return false
	var source: Rect2 = HOME_PROP_REGIONS[kind]
	var size := source.size * (width/source.size.x)
	g.draw_texture_rect_region(home_props,Rect2(foot-Vector2(size.x*0.5,size.y),size),source)
	return true

func road(g: Node,r: Rect2) -> void:
	if not r.intersects(viewport(g)):return
	var horizontal:=r.size.x>=r.size.y
	var width:=minf(r.size.x,r.size.y)
	var a:=r.position+(Vector2(width/2,r.size.y/2) if horizontal else Vector2(r.size.x/2,width/2))
	var b:=r.end-(Vector2(width/2,r.size.y/2) if horizontal else Vector2(r.size.x/2,width/2))
	stroke(g,PackedVector2Array([a,b]),width)

func stroke(g: Node,path: PackedVector2Array,width: float,sand: bool = false) -> void:
	if path.size()<2:return
	var key := [path, width, sand]
	if not road_strokes.has(key):
		road_strokes[key] = build_stroke(path, width, sand)
	var material: Texture2D = village_sand if sand else paving
	if material == null:
		material = earth
	for strip in road_strokes[key]:
		g.draw_polygon(strip.outline, strip.colors, strip.uv, material)

func build_stroke(path: PackedVector2Array, width: float,sand: bool = false) -> Array:
	var curve:=PackedVector2Array([path[0]])
	for i in range(1,path.size()-1):
		var corner:=path[i]
		var radius:=minf(7,minf(corner.distance_to(path[i-1]),corner.distance_to(path[i+1]))/3)
		var entry:=corner+(path[i-1]-corner).normalized()*radius
		var exit:=corner+(path[i+1]-corner).normalized()*radius
		curve.append(entry)
		for j in range(1,5):
			var t:=j/4.0
			curve.append(entry*(1-t)*(1-t)+corner*2*(1-t)*t+exit*t*t)
	curve.append(path[-1])
	for i in range(curve.size()):
		curve[i] /= ROAD_OFFSET_UNIT
	var strips: Array = []
	var layers := [[8.0,0.10],[4.0,0.23],[0.0,0.52],[-4.0,1.0]]
	for layer in layers:
		var radius: float = (width + layer[0]) / (2.0 * ROAD_OFFSET_UNIT)
		# Clipper resolves short inner bends without self-intersecting the mesh.
		for outline in Geometry2D.offset_polyline(curve,radius,Geometry2D.JOIN_ROUND,Geometry2D.END_ROUND):
			var uv:=PackedVector2Array()
			for i in range(outline.size()):
				outline[i] *= ROAD_OFFSET_UNIT
				uv.append(outline[i] / (205.0 if sand else STONE_REPEAT))
			strips.append({
				"outline": outline,
				"colors": PackedColorArray([Color(1.0, 0.91, 0.81, layer[1]*0.40) if sand else Color(0.93, 0.88, 0.81, layer[1])]),
				"uv": uv,
			})
	return strips

const HOUSE_STYLES := {0:0,1:1,2:2,5:1,8:3,9:3,10:3,11:4,12:2,13:2,14:3,15:1,16:2}
const DOOR_ANCHORS := [0.505,0.495,0.505,0.825,0.825,0.825]

func house_style(index: int) -> int:
	return HOUSE_STYLES.get(index,-1)

static func door_fraction(index: int) -> float:
	if POND_STREET_SOURCES.has(index):
		var variant: Dictionary = POND_STREET_SOURCES[index]
		return (float(variant.door_x)-variant.region.position.x)/variant.region.size.x
	if WORKSHOP_SOURCES.has(index):
		var variant: Dictionary = WORKSHOP_SOURCES[index]
		return (float(variant.door_x)-variant.region.position.x)/variant.region.size.x
	return 0.5 if index==11 else DOOR_ANCHORS[HOUSE_STYLES.get(index,0)]

static func entry_x(footprint: Rect2,index: int) -> float:
	return footprint.position.x-10.0+(footprint.size.x+20.0)*door_fraction(index)

func house_slices(r: Rect2,index: int,door: Vector2) -> Array:
	var style:=house_style(index)
	if style<0:return []
	if pond_street != null and POND_STREET_SOURCES.has(index):
		var variant: Dictionary = POND_STREET_SOURCES[index]
		var region: Rect2 = variant.region
		var size := region.size*((r.size.x+20.0)/region.size.x)
		var at := Vector2(door.x-size.x*door_fraction(index),r.end.y+15.0-size.y)
		return [{"source":region,"target":Rect2(at,size)}]
	if workshops != null and WORKSHOP_SOURCES.has(index):
		var variant: Dictionary = WORKSHOP_SOURCES[index]
		var region: Rect2 = variant.region
		var scale_ := (r.size.x + 20.0) / region.size.x
		var size := region.size * scale_
		var at := Vector2(door.x - (float(variant.door_x) - region.position.x) * scale_, r.end.y + 15.0 - size.y)
		return [{"source": region, "target": Rect2(at, size)}]
	if index == 11 and tannery != null:
		var dimensions := tannery.get_size()
		var size := dimensions * ((r.size.x + 20.0) / dimensions.x)
		return [{"source": Rect2(Vector2.ZERO, dimensions), "target": Rect2(Vector2(door.x - size.x / 2, r.end.y + 15 - size.y), size)}]
	var source:=house_regions[style]
	# Scale the complete facade once so roof tiles, windows and door share one scale.
	var size := source.size*((r.size.x+20.0)/source.size.x)
	var at := Vector2(door.x-size.x*door_fraction(index),r.end.y+15.0-size.y)
	return [{"source":source,"target":Rect2(at,size)}]

func house(g: Node,r: Rect2,index: int,door: Vector2) -> bool:
	if not setup() or house_style(index)<0:return false
	var material := tannery if index == 11 and tannery != null else houses
	if workshops != null and WORKSHOP_SOURCES.has(index):
		material = workshops
	if pond_street != null and POND_STREET_SOURCES.has(index):
		material = pond_street
	for slice in house_slices(r,index,door):
		g.world_layout.home_reference.draw_neighbor(g,material,slice.target,slice.source)
	return true

func tree(g: Node,p: Vector2) -> bool:
	if not setup():
		return false
	var size := Vector2(136, 174) if p.x >= EDGE else Vector2(176, 226)
	var target := Rect2(p - Vector2(size.x * 0.5, size.y - 9.0), size)
	if target.intersects(viewport(g)):
		g.draw_texture_rect_region(props, target, prop_regions[0])
	return true

func prop(g: Node,item: Dictionary) -> bool:
	var r: Rect2=item.rect
	if not setup():return false
	if item.kind == "noticeboard" and noticeboard != null:
		var size := noticeboard.get_size() * (122.0 / noticeboard.get_width())
		g.draw_texture_rect_region(noticeboard, Rect2(Vector2(r.get_center().x - size.x / 2, r.end.y - size.y), size), Rect2(Vector2.ZERO, noticeboard.get_size()))
		return true
	if item.kind == "grain":
		g.draw_texture_rect_region(props, Rect2(r.position - Vector2(0, 12), Vector2(r.size.x, 40)), prop_regions[3])
		preload("res://item_art.gd").draw(g, "沙麦", Rect2(r.position + Vector2(8, -27), Vector2(36, 31)), false)
		return true
	if item.kind=="fence":return fence(g,r)
	if item.kind=="rack":
		var source:=prop_regions[5]
		for x in [r.position.x,r.end.x-8]:
			g.draw_texture_rect_region(props,Rect2(x,r.position.y-55,10,78),Rect2(source.position,source.size*Vector2(0.24,1)))
		g.draw_texture_rect_region(props,Rect2(r.position.x-4,r.position.y-55,r.size.x+8,8),Rect2(source.position+source.size*Vector2(0.24,0.22),source.size*Vector2(0.52,0.12)))
		for x in range(int(r.position.x)+14,int(r.end.x)-17,30):
			preload("res://item_art.gd").draw(g,"皮革",Rect2(x,r.position.y-44,24,46))
		return true
	if item.kind=="mill":
		var source:=house_regions[5]
		var size:=source.size*((r.size.x+16.0)/source.size.x)
		# Mirror the mill so its steps face the open western passage.
		var scale_: float = g.world_layout.SCALE
		g.draw_set_transform(Vector2(2.0 * r.get_center().x * scale_, 0), 0, Vector2(-scale_, scale_))
		g.draw_texture_rect_region(houses,Rect2(r.position.x-8,r.end.y+15.0-size.y,size.x,size.y),source)
		g.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * scale_)
		return true
	var index: int={"storage":3,"barrel":4,"stall":6,"cart":7,"well":2}.get(item.kind,-1)
	if index<0:return false
	var height: float={"storage":51,"barrel":54,"stall":67,"cart":70,"well":103}[item.kind]
	var width: float=70 if item.kind=="well" else r.size.x+10
	g.draw_texture_rect_region(props,Rect2(r.get_center().x-width*0.5,r.end.y-height+3,width,height),prop_regions[index])
	return true

func fence(g: Node,r: Rect2,allow_east:=false) -> bool:
	if (not allow_east and r.end.x>=EDGE) or not setup():return false
	if r.size.x<r.size.y:
		var source:=prop_regions[5]
		g.draw_texture_rect_region(props,Rect2(r.position.x,r.position.y-18,7,r.size.y+18),Rect2(source.position+source.size*Vector2(0.22,0.21),source.size*Vector2(0.54,0.12)))
		for y in range(int(r.position.y),int(r.end.y)+1,36):
			g.draw_texture_rect_region(props,Rect2(r.position.x-4,y-30,16,39),Rect2(source.position,source.size*Vector2(0.24,1)))
		return true
	var count:=maxi(1,int(ceil(r.size.x/76)))
	for i in range(count):
		var width:=r.size.x/count
		g.draw_texture_rect_region(props,Rect2(r.position.x+i*width,r.end.y-35,width,39),prop_regions[5])
	return true

func plot_soil(g: Node,bed: Rect2,tilled: bool=false,watered: bool=false) -> bool:
	if not setup():return false
	var tint := Color("a3a2ae") if watered else (Color("ebd3b4") if tilled else Color("eccea4"))
	g.draw_texture_rect_region(crops,bed,crop_regions[3],tint)
	return true

func crop(g: Node,pos: Vector2,growth: int,days: int,seed: String = "") -> bool:
	if not setup():return false
	var mature:=growth>=days
	var progress := clampf(float(growth)/days,0.0,1.0)
	if seed=="药草种子":
		for y in [-7.0,12.0]:
			for x in [-17.0,0.0,17.0]:
				var plant := pos+Vector2(x,y)
				var radius := lerpf(2.5,4.8,progress)
				for petal in range(5):
					var leaf := Vector2.from_angle(petal*TAU/5.0)*radius
					g.draw_circle(plant+leaf,radius*0.68,Color("426531"))
					g.draw_circle(plant+leaf*0.8-Vector2(0.8,0.8),radius*0.42,Color("8aaa48"))
				if mature:
					for tip in [Vector2(-1.7,0),Vector2(1.7,0),Vector2(0,-2)]:
						g.draw_circle(plant+tip,1.65,Color("f6e7bf"))
		return true
	var height := lerpf(10.0,26.0,progress)
	var tint := Color("ffdb8d") if mature and seed=="稀有种子" else Color.WHITE
	for row in [-3.0,14.0]:
		g.draw_texture_rect_region(crops,Rect2(pos+Vector2(-25,row-height),Vector2(50,height)),crop_regions[1 if mature else 0],tint)
	return true

func field(g: Node) -> bool:
	if not setup():return false
	var field_bounds: Rect2 = g.world_layout.PUBLIC_FIELD
	if not field_bounds.intersects(viewport(g)):return true
	var beds := [Rect2(-372,834,220,151), Rect2(-119,834,227,151), Rect2(-372,1091,220,181), Rect2(-119,1091,227,181)]
	var offset_from_original := field_bounds.position - Vector2(-390,814)
	for old_bed: Rect2 in beds:
		var bed := Rect2(old_bed.position+offset_from_original,old_bed.size)
		surface(g, bed.grow(6), courtyard, 170.0, Color("b6a58d"), 10.0)
		surface(g, bed, loam, 164.0, Color("dfcbb6"), 8.0)
		for y in range(int(bed.position.y) + 28, int(bed.end.y), 33):
			for x in range(int(bed.position.x) + 17, int(bed.end.x) - 9, 34):
				var offset := Vector2(posmod(y+x,7), posmod(x,5))
				g.draw_texture_rect_region(crops, Rect2(Vector2(x-17,y-31)+offset,Vector2(34,40)), crop_regions[1], Color("e9d7a0"))
	stroke(g, PackedVector2Array([Vector2(-346,1035)+offset_from_original,Vector2(135,1035)+offset_from_original]),56.0,true)
	return true
