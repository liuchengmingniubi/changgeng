extends RefCounted

const ROOT := "res://assets/art/village_layout_v2/desert-decor/"
const NEW_ART := {"lantern": "road-lantern.svg", "dune": "sand-rise.svg", "grass": "dry-grass.svg"}
const LAMP_FOOT := Vector2(25.0 / 78.0, 152.0 / 158.0)
# The anchor is at the base of each sprite. A zero footprint is walkable.
const ITEMS := [
	# One row of stalls with goods directly in front, leaving the southern aisle open.
	["canopy",Vector2(1040,758),184,Vector2(158,40)], ["awning",Vector2(1290,758),184,Vector2(158,40)],
	["canopy",Vector2(1540,758),184,Vector2(158,40)],
	["produce",Vector2(1004,798),58,Vector2(41,17)], ["baskets",Vector2(1078,798),55,Vector2(38,17)],
	["crates",Vector2(1254,798),58,Vector2(42,21)], ["sacks",Vector2(1328,798),53,Vector2(36,18)],
	["barrels",Vector2(1504,798),60,Vector2(42,20)], ["jar",Vector2(1578,798),42,Vector2(29,16)],
	["lantern",Vector2(922,835),48,Vector2(18,16)], ["lantern",Vector2(1718,835),48,Vector2(18,16)],
	# Pairs mark the plaza corners and the eastern and western approaches.
	["lantern",Vector2(891,1113),50,Vector2(18,16)], ["lantern",Vector2(2037,1113),50,Vector2(18,16)],
	["lantern",Vector2(891,1643),50,Vector2(18,16)], ["lantern",Vector2(2037,1643),50,Vector2(18,16)],
	["lantern",Vector2(6,846),49,Vector2(18,16)], ["lantern",Vector2(6,1042),49,Vector2(18,16)],
	["lantern",Vector2(2703,846),49,Vector2(18,16)], ["lantern",Vector2(2703,1042),49,Vector2(18,16)],
]

const TERRAIN := [
	# Warm, low ridges mark the open riverbank and the approaches to the sand flats.
	["dune", Vector2(-113, -101), 118.0, false],
	["dune", Vector2(21, 443), 145.0, true],
	["dune", Vector2(-57, 766), 92.0, false],
	["dune", Vector2(-118, 1109), 108.0, true],
	["dune", Vector2(324, 651), 86.0, false],
	["dune", Vector2(1115, -169), 210.0, false],
	["dune", Vector2(2155, -158), 196.0, true],
	["dune", Vector2(2666, 322), 188.0, false],
	["dune", Vector2(2735, 570), 107.0, true],
	["dune", Vector2(1730, 548), 185.0, true],
	["dune", Vector2(1180, 1978), 114.0, false],
	["dune", Vector2(2137, 2050), 165.0, true],
	["dune", Vector2(-112, 2011), 150.0, false],
	# Grass favors the river and sheltered ground. The drier edge has fewer tufts.
	["grass", Vector2(-149, -86), 22.0, false],
	["grass", Vector2(-183, 128), 29.0, true],
	["grass", Vector2(-175, 152), 18.0, false],
	["grass", Vector2(-136, 373), 25.0, false],
	["grass", Vector2(-121, 383), 15.0, true],
	["grass", Vector2(-106, 771), 29.0, true],
	["grass", Vector2(-96, 794), 16.0, false],
	["grass", Vector2(-127, 1118), 27.0, false],
	["grass", Vector2(-124, 1748), 25.0, true],
	["grass", Vector2(-109, 1762), 18.0, false],
	["grass", Vector2(42, 459), 22.0, true],
	["grass", Vector2(291, 640), 17.0, false],
	["grass", Vector2(1784, 554), 17.0, true],
	["grass", Vector2(1173, 1993), 21.0, false],
	["grass", Vector2(2683, 335), 18.0, true],
	["grass", Vector2(2147, 2041), 16.0, false],
]

var textures: Dictionary = {}
var terrain_marks: Array[Dictionary] = []

func place(g: Node, layout: RefCounted) -> void:
	for item in ITEMS:
		var at: Vector2 = item[1]
		var size: Vector2 = item[3]
		var solid := Rect2(at-Vector2(size.x*0.5,size.y),size)
		var space := solid.grow(12) if solid.has_area() else Rect2(at-Vector2(15,12),Vector2(30,24))
		if layout.ROAD_RECTS.any(func(road: Rect2): return road.grow(12).intersects(space)):
			continue
		if g.obstacles.any(func(block: Rect2): return block.intersects(space)):
			continue
		if g.actors.any(func(actor: Dictionary): return space.grow(32).has_point(actor.pos)):
			continue
		if layout.SAND_LANES.any(func(path: Array): return near_path(path,at,size.x*0.5+23.0)):
			continue
		layout.props.append({"kind":"desert_decor","sprite":item[0],"at":at,"width":item[2],"rect":solid})
		if solid.has_area():
			g.obstacles.append(solid)
	place_terrain(g, layout)

func place_terrain(g: Node, layout: RefCounted) -> void:
	terrain_marks.clear()
	var courts: Array[Rect2] = [layout.PLAZA, layout.PUBLIC_FIELD, layout.HOME_YARD,
		layout.leisure.MARKET, layout.leisure.BOARD_COURT, layout.leisure.SPORTS_COURT]
	for mark in TERRAIN:
		var name_: String = mark[0]
		var center: Vector2 = mark[1]
		var width: float = mark[2]
		var aspect := 116.0 / 300.0 if name_ == "dune" else 35.0 / 64.0
		var size := Vector2(width, width * aspect)
		var area := Rect2(center - size * 0.5, size)
		if not layout.BASE_RECT.encloses(area):
			continue
		if courts.any(func(court: Rect2): return court.grow(12.0).intersects(area)):
			continue
		if layout.ROAD_RECTS.any(func(road: Rect2): return road.grow(18.0).intersects(area)):
			continue
		if g.obstacles.any(func(block: Rect2): return block.grow(6.0).intersects(area)):
			continue
		if g.actors.any(func(actor: Dictionary): return area.grow(18.0).has_point(actor.pos)):
			continue
		if layout.SAND_LANES.any(func(path: Array): return near_path(path, center, size.length() * 0.5 + 18.0)):
			continue
		terrain_marks.append({"sprite": name_, "rect": area, "mirror": mark[3]})

func ground(g: Node, view: Rect2) -> void:
	for mark in terrain_marks:
		if not view.intersects(mark.rect):
			continue
		var sprite := get_texture(mark.sprite, mark.mirror)
		if sprite != null:
			g.draw_texture_rect(sprite, mark.rect, false)

func near_path(path: Array, at: Vector2, clearance: float) -> bool:
	for i in range(path.size()-1):
		var start: Vector2 = path[i]
		var finish: Vector2 = path[i+1]
		if at.distance_to(Geometry2D.get_closest_point_to_segment(at,start,finish)) < clearance:
			return true
	return false

func draw(g: Node, item: Dictionary, view: Rect2) -> void:
	if not view.grow(150).has_point(item.at): return
	var name_: String = item.sprite
	var sprite := get_texture(name_)
	if sprite == null: return
	var size := Vector2(item.width,item.width*float(sprite.get_height())/sprite.get_width())
	var foot := LAMP_FOOT if name_ == "lantern" else Vector2(0.5, 1.0)
	if name_ == "cuju":
		# The atlas has a loose ball under the net. Only one belongs at midfield.
		var scale_ := size.x/sprite.get_width()
		for region: Rect2 in [Rect2(0,0,310,193),Rect2(0,193,90,41),Rect2(212,193,98,41)]:
			g.draw_texture_rect_region(sprite,Rect2(item.at-size*foot+region.position*scale_,region.size*scale_),region)
		return
	g.draw_texture_rect(sprite, Rect2(item.at - size * foot, size), false)

func get_texture(name_: String, mirror: bool = false) -> Texture2D:
	var key := name_ + "_mirrored" if mirror else name_
	if not textures.has(key):
		var art: Texture2D
		if mirror:
			var base := get_texture(name_)
			if base != null:
				var flipped := base.get_image()
				flipped.flip_x()
				art = ImageTexture.create_from_image(flipped)
			textures[key] = art
			return art
		var path: String = ROOT + NEW_ART.get(name_, name_ + ".png")
		if ResourceLoader.exists(path, "Texture2D"):
			art = load(path)
		elif FileAccess.file_exists(path):
			var source := Image.load_from_file(path)
			if source != null and not source.is_empty():
				art = ImageTexture.create_from_image(source)
		textures[key] = art
	return textures[key]
