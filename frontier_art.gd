extends RefCounted

const ROOT := "res://assets/art/frontier_v1/"
const Frontier = preload("res://frontier.gd")
const ROAD_SCALE := Vector2(Frontier.ROAD_LENGTH / Frontier.OLD_ROAD_LENGTH, 1.0)
const LANDMARKS := {
	"station": Rect2(23, 181, 696, 393),
	"mine": Rect2(795, 135, 596, 449),
	"cave": Rect2(1475, 125, 671, 469),
}
const MILLSTONE := Rect2(91, 60, 765, 769)
const GRAIN := Rect2(967, 148, 717, 616)
const REGIONS := {
	"rocks": Rect2(1260, 65, 443, 210), "scrub": Rect2(96, 374, 393, 157),
	"anvil": Rect2(738, 317, 275, 259), "bench": Rect2(1278, 379, 400, 166),
	"bed": Rect2(202, 606, 184, 266), "mess": Rect2(634, 644, 506, 210),
	"supplies": Rect2(1266, 634, 425, 215),
}
const CAMP_ROOMS := [Rect2(240, 280, 610, 535), Rect2(240, 945, 600, 430), Rect2(1095, 950, 625, 425)]
# Tiles cut from Assets/Object.png in the supplied 村庄田园像素游戏 archive.
const LOCAL_REGIONS := {
	"sign": Rect2(0, 0, 26, 46), "log": Rect2(28, 0, 29, 17),
	"stump": Rect2(59, 0, 25, 16), "crate": Rect2(85, 0, 16, 22),
	"rubble": Rect2(28, 20, 17, 15), "stake": Rect2(49, 20, 10, 18),
}
const DESERT_DECOR := {
	"field": [
		["sign", Vector2(400, 1048), 30.0],
		["stump", Vector2(833, 817), 31.0], ["rubble", Vector2(847, 835), 16.0],
		["log", Vector2(1548, 1160), 41.0], ["stake", Vector2(1745, 1165), 16.0],
		["stump", Vector2(2387, 798), 28.0], ["rubble", Vector2(2395, 825), 17.0],
	],
	"desert_deep": [
		["log", Vector2(1132, 955), 42.0], ["rubble", Vector2(1349, 989), 16.0],
		["sign", Vector2(2515, 585), 29.0],
		["crate", Vector2(2685, 526), 26.0], ["log", Vector2(2713, 539), 37.0],
		["stake", Vector2(2667, 538), 16.0],
		["rubble", Vector2(3397, 1080), 19.0], ["log", Vector2(3408, 1103), 34.0],
		["sign", Vector2(2807, 1755), 29.0],
	],
}
const ROAD_CENTER := [Vector2(0, 800), Vector2(390, 780), Vector2(780, 765), Vector2(1220, 794), Vector2(1660, 821), Vector2(2050, 796), Vector2(2480, 768), Vector2(2960, 784), Vector2(3500, 800)]
# Baked paths are traced in the plate's pixel coordinates so their grain stays visible.
const FIELD_TRACK := [Vector2(0, 464), Vector2(108, 471), Vector2(162, 474), Vector2(216, 464), Vector2(324, 430), Vector2(432, 408), Vector2(486, 402), Vector2(540, 403), Vector2(648, 429), Vector2(756, 469), Vector2(864, 485), Vector2(972, 477), Vector2(1026, 480), Vector2(1134, 502), Vector2(1188, 500), Vector2(1296, 463), Vector2(1404, 434), Vector2(1458, 430), Vector2(1512, 434), Vector2(1620, 455), Vector2(1672, 460)]
const DEEP_TRACK := [Vector2(0, 452), Vector2(115, 463), Vector2(170, 480), Vector2(320, 498), Vector2(395, 495), Vector2(540, 469), Vector2(610, 465), Vector2(740, 485), Vector2(810, 485), Vector2(950, 477), Vector2(1090, 488), Vector2(1160, 494), Vector2(1230, 489), Vector2(1300, 469), Vector2(1370, 446), Vector2(1440, 443), Vector2(1535, 445)]
const DEEP_MINE_TRACK := [Vector2(958, 474), Vector2(1015, 443), Vector2(1046, 386), Vector2(1087, 334), Vector2(1121, 286), Vector2(1131, 236), Vector2(1136, 201)]
const DEEP_SOUTH_TRACK := [Vector2(1040, 490), Vector2(1099, 523), Vector2(1142, 562), Vector2(1166, 610), Vector2(1181, 665), Vector2(1214, 718), Vector2(1251, 765), Vector2(1267, 825), Vector2(1261, 885), Vector2(1257, 941)]
const SCENERY_REGIONS := {
	"cactus": Rect2(142, 161, 248, 204), "pads": Rect2(644, 151, 238, 199),
	"deadwood": Rect2(1163, 77, 260, 333), "branch": Rect2(88, 681, 360, 165),
}
const SCENERY := {
	"desert_road": [
		["cactus", Vector2(206, 965), 46], ["pads", Vector2(246, 979), 22],
		["cactus", Vector2(335, 657), 74], ["pads", Vector2(387, 662), 26],
		["scrub", Vector2(434, 646), 30], ["rocks", Vector2(517, 900), 24],
		["branch", Vector2(556, 951), 66], ["scrub", Vector2(586, 965), 20],
		["cactus", Vector2(671, 963), 31], ["pads", Vector2(719, 945), 38],
		["cactus", Vector2(650, 632), 54], ["pads", Vector2(697, 648), 24],
		["deadwood", Vector2(850, 641), 69], ["pads", Vector2(904, 629), 34],
		["branch", Vector2(955, 666), 35], ["cactus", Vector2(1160, 1009), 83],
		["cactus", Vector2(994, 1003), 34], ["pads", Vector2(1032, 1016), 20],
		["pads", Vector2(1223, 1026), 48], ["branch", Vector2(1280, 975), 56],
		["scrub", Vector2(1105, 912), 28], ["rocks", Vector2(1409, 682), 27],
		["deadwood", Vector2(1530, 631), 47], ["cactus", Vector2(1590, 664), 39],
		["scrub", Vector2(1630, 951), 30], ["deadwood", Vector2(1681, 1003), 34],
		["pads", Vector2(1827, 606), 48], ["scrub", Vector2(1876, 642), 22],
		["cactus", Vector2(1965, 646), 61], ["branch", Vector2(2020, 661), 43],
		["cactus", Vector2(1932, 992), 52], ["pads", Vector2(1974, 1007), 26],
		["cactus", Vector2(2154, 951), 79], ["branch", Vector2(2198, 959), 74],
		["scrub", Vector2(2104, 957), 35], ["rocks", Vector2(2328, 673), 30],
		["pads", Vector2(2248, 937), 21], ["deadwood", Vector2(2490, 665), 54],
		["pads", Vector2(2552, 643), 42], ["cactus", Vector2(2760, 935), 36],
		["cactus", Vector2(2607, 958), 67], ["pads", Vector2(2646, 973), 25],
		["pads", Vector2(2822, 952), 30], ["branch", Vector2(2881, 939), 46],
		["scrub", Vector2(2912, 919), 26], ["rocks", Vector2(3030, 655), 31],
		["deadwood", Vector2(3090, 964), 64], ["scrub", Vector2(3160, 958), 40],
		["cactus", Vector2(3142, 655), 88], ["pads", Vector2(3206, 673), 38],
		["scrub", Vector2(3254, 653), 18],
	],
	"field": [
		["cactus", Vector2(314, 718), 82], ["pads", Vector2(379, 740), 35],
		["scrub", Vector2(410, 722), 30], ["rocks", Vector2(593, 735), 29],
		["deadwood", Vector2(485, 716), 38], ["branch", Vector2(592, 1098), 65],
		["scrub", Vector2(641, 1111), 18], ["cactus", Vector2(715, 1177), 53],
		["cactus", Vector2(695, 1230), 27], ["branch", Vector2(751, 693), 43],
		["cactus", Vector2(890, 1240), 57], ["pads", Vector2(937, 1246), 21],
		["pads", Vector2(771, 1190), 38], ["deadwood", Vector2(1046, 656), 60],
		["scrub", Vector2(814, 1164), 33], ["rocks", Vector2(1005, 710), 29],
		["pads", Vector2(1099, 650), 29], ["cactus", Vector2(1250, 678), 45],
		["cactus", Vector2(1457, 652), 61], ["pads", Vector2(1500, 669), 24],
		["cactus", Vector2(1383, 1228), 79], ["branch", Vector2(1440, 1235), 49],
		["scrub", Vector2(1483, 1212), 24], ["deadwood", Vector2(1710, 657), 80],
		["cactus", Vector2(1594, 1259), 36], ["pads", Vector2(1630, 1268), 23],
		["pads", Vector2(1775, 674), 46], ["cactus", Vector2(2015, 1200), 34],
		["branch", Vector2(1940, 1249), 70], ["cactus", Vector2(1965, 683), 61],
		["scrub", Vector2(1850, 695), 36], ["rocks", Vector2(2121, 1185), 26],
		["pads", Vector2(2070, 1205), 27], ["branch", Vector2(2185, 1273), 63],
		["cactus", Vector2(2290, 660), 67], ["pads", Vector2(2337, 686), 40],
		["cactus", Vector2(2425, 1265), 53], ["pads", Vector2(2468, 1260), 27],
		["scrub", Vector2(2510, 656), 33], ["deadwood", Vector2(2715, 1194), 64],
		["pads", Vector2(2791, 1198), 52], ["cactus", Vector2(2840, 1156), 30],
		["deadwood", Vector2(2890, 691), 34], ["scrub", Vector2(2945, 1177), 24],
		["cactus", Vector2(3000, 1199), 65], ["pads", Vector2(3052, 1213), 29],
		["branch", Vector2(3032, 674), 48], ["cactus", Vector2(3105, 695), 85],
	],
	"desert_deep": [
		["deadwood", Vector2(341, 1210), 64], ["pads", Vector2(401, 1226), 27],
		["scrub", Vector2(474, 1212), 18], ["cactus", Vector2(690, 841), 81],
		["pads", Vector2(748, 844), 44], ["branch", Vector2(966, 1320), 74],
		["cactus", Vector2(838, 1197), 46], ["pads", Vector2(878, 1208), 24],
		["pads", Vector2(1023, 1310), 28], ["scrub", Vector2(1091, 1303), 33],
		["cactus", Vector2(1126, 1359), 35], ["scrub", Vector2(1212, 794), 22],
		["deadwood", Vector2(1363, 774), 43], ["cactus", Vector2(1427, 792), 63],
		["cactus", Vector2(1562, 731), 32], ["pads", Vector2(1600, 742), 20],
		["branch", Vector2(1558, 1470), 40], ["cactus", Vector2(1622, 1504), 79],
		["pads", Vector2(1835, 1485), 49], ["deadwood", Vector2(1980, 737), 73],
		["cactus", Vector2(1801, 723), 53], ["pads", Vector2(1844, 741), 26],
		["scrub", Vector2(2037, 775), 27], ["cactus", Vector2(2215, 1461), 42],
		["branch", Vector2(2277, 1458), 59], ["pads", Vector2(2330, 701), 43],
		["scrub", Vector2(2120, 882), 34], ["branch", Vector2(2165, 878), 57],
		["pads", Vector2(2202, 897), 21], ["rocks", Vector2(2237, 868), 27],
		["cactus", Vector2(2282, 1260), 47], ["pads", Vector2(2319, 1274), 22],
		["cactus", Vector2(2402, 682), 53], ["cactus", Vector2(2865, 700), 33],
		["cactus", Vector2(2500, 1294), 74], ["pads", Vector2(2558, 1317), 39],
		["scrub", Vector2(2593, 1299), 21], ["scrub", Vector2(2680, 1284), 37],
		["deadwood", Vector2(2772, 871), 59], ["rocks", Vector2(2829, 859), 30],
		["cactus", Vector2(2905, 1272), 61], ["pads", Vector2(2945, 1288), 30],
		["deadwood", Vector2(2961, 710), 60], ["pads", Vector2(3093, 1389), 43],
		["cactus", Vector2(3150, 1351), 76], ["scrub", Vector2(3198, 1379), 28],
		["branch", Vector2(3306, 1235), 67], ["pads", Vector2(3370, 1277), 28],
	],
}
var atlas: Texture2D
var local_props: Texture2D
var local_props_loaded := false
var mill_atlas: Texture2D
var desert_textures: Dictionary = {}
var desert_tracks: Dictionary = {}
var roadside_gravel: Dictionary = {}
var scenery_atlas: Texture2D
var scenery_loaded := false
var landmark_atlas: Texture2D
var landmarks_loaded := false
var wood: Texture2D
var loaded := false


func setup() -> bool:
	if not loaded:
		loaded = true
		atlas = texture(ROOT + "props.png")
		mill_atlas = texture(ROOT + "mill.png")
		if atlas != null:
			wood = ImageTexture.create_from_image(atlas.get_image().get_region(Rect2i(1329, 393, 282, 31)))
	return atlas != null


func texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path, "Texture2D"):
		return load(path)
	if not FileAccess.file_exists(path):
		return null
	var source := Image.load_from_file(path)
	return ImageTexture.create_from_image(source) if source != null and not source.is_empty() else null


func viewport(g: Node) -> Rect2:
	return Rect2(g.camera_offset - Vector2(110, 130), Vector2(1500, 1060))


func surface(g: Node, rect: Rect2, material: Texture2D, repeat: float, tint: Color, view: Rect2) -> void:
	if material == null or not rect.intersects(view):
		return
	var points := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
	var uv := PackedVector2Array()
	for point in points:
		uv.append(point / repeat)
	g.draw_polygon(points, PackedColorArray([tint]), uv, material)


func sprite(g: Node, kind: String, at: Vector2, width: float, view: Rect2, tint: Color = Color.WHITE, height: float = -1.0, mirror: bool = false) -> void:
	var region: Rect2 = REGIONS[kind]
	var size := Vector2(width, width / region.size.aspect() if height < 0.0 else height)
	var target := Rect2(at - Vector2(size.x * 0.5, size.y), size)
	if target.intersects(view):
		if mirror:
			target.size.x = -target.size.x
		g.draw_texture_rect_region(atlas, target, region, tint)


func village_prop(g: Node, item: Dictionary, view: Rect2) -> bool:
	if item.kind not in ["anvil", "bench"] or not setup():
		return false
	var r: Rect2 = item.rect
	var at := Vector2(r.get_center().x, r.end.y)
	g.draw_circle(at - Vector2(0, 4), 7.0, Color(0.2, 0.14, 0.08, 0.17))
	sprite(g, item.kind, at, r.size.x + 4.0, view, Color("e2d3b8"))
	return true


func draw(g: Node, area: Rect2, ground: RefCounted, walls: RefCounted) -> bool:
	if not setup() or not ground.setup():
		return false
	var view := viewport(g)
	match str(g.scene_id):
		"field", "desert_deep", "desert_road":
			desert(g, area, view)
		"road_station":
			station_interior(g, area, view)
		"wall":
			walls.setup()
			if walls.walls == null:
				return false
			camp(g, area, ground, walls, view)
		"barracks":
			walls.setup()
			if walls.walls == null:
				return false
			barracks(g, area, ground, walls, view)
		"mill":
			if mill_atlas == null:
				return false
			walls.setup()
			mill(g, walls, view)
		_:
			return false
	return true


func desert(g: Node, area: Rect2, view: Rect2) -> void:
	var scene: String = g.scene_id
	if not desert_textures.has(scene):
		desert_textures[scene] = texture(ROOT + scene + ".png")
	var plate: Texture2D = desert_textures[scene]
	g.draw_rect(area, Color("caa879") if scene == "desert_road" else Color("be945e"))
	if plate != null:
		g.draw_texture_rect(plate, area, false)
		if not desert_tracks.has(scene):
			desert_tracks[scene] = build_desert_tracks(scene, area.size, plate.get_size())
			roadside_gravel[scene] = build_roadside_gravel(scene, area.size / plate.get_size())
		for i in range(desert_tracks[scene].size()):
			var texture_: Texture2D = null if scene == "desert_road" and i == 0 else plate
			g.draw_mesh(desert_tracks[scene][i], texture_)
		draw_roadside_gravel(g, scene, view)
	draw_scenery(g, scene, view)
	match scene:
		"desert_road":
			landmark(g, "station", Rect2(1148, 504, 344, 195), view)
		"field":
			boundary_sign(g, Vector2(3087, 872), view)
		"desert_deep":
			boundary_sign(g, Vector2(353, 974), view)
			landmark(g, "mine", Rect2(2424, 218, 316, 244), view)
			mine_waymark(g, view)
			landmark(g, "cave", Rect2(3279, 671, 391, 369), view)
	if scene != "desert_road":
		g.frontier.draw_herbs(g)

func build_desert_tracks(scene: String, map_size: Vector2, plate_size: Vector2) -> Array:
	var scale_to_map := map_size / plate_size
	match scene:
		"desert_road":
			var tracks := [sand_ribbon(ROAD_CENTER, ROAD_SCALE, map_size, 64.0, Color("fbd49a60"))]
			for offset in [-22.0, 21.0]:
				var rut: Array = ROAD_CENTER.map(func(point: Vector2): return point + Vector2(0, offset))
				tracks.append(sand_ribbon(rut, ROAD_SCALE, map_size, 9.0, Color(0.985, 0.971, 0.935, 0.40)))
			return tracks
		"field":
			return [sand_ribbon(FIELD_TRACK, scale_to_map, map_size, 37.0, Color(0.984, 0.936, 0.866))]
		_:
			var tracks := [sand_ribbon(DEEP_TRACK, scale_to_map, map_size, 40.0, Color(0.98, 0.94, 0.914, 0.85))]
			for path in [DEEP_MINE_TRACK, DEEP_SOUTH_TRACK]:
				tracks.append(sand_ribbon(path, scale_to_map, map_size, 40.0, Color(0.956, 0.896, 0.866, 0.85)))
			return tracks

func build_roadside_gravel(scene: String, plate_scale: Vector2) -> PackedVector3Array:
	var ancient := scene == "desert_road"
	var path: Array = ROAD_CENTER if ancient else FIELD_TRACK if scene == "field" else DEEP_TRACK
	var scale_to_map := ROAD_SCALE if ancient else plate_scale
	var shoulder := 65.0 if ancient else 39.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 42813
	var gravel := PackedVector3Array()
	for i in range(1, path.size()):
		var start: Vector2 = path[i - 1] * scale_to_map
		var end: Vector2 = path[i] * scale_to_map
		var length := start.distance_to(end)
		var axis := (end - start).normalized()
		var side := axis.orthogonal()
		for side_sign: float in [-1.0, 1.0]:
			var distance := rng.randf_range(9.0, 30.0)
			while distance < length - 8.0:
				var center: Vector2 = start + axis * distance + side * (side_sign * (shoulder + rng.randf_range(-7.0, 17.0)))
				gravel.append(Vector3(center.x, center.y, rng.randf_range(3.0, 7.0)))
				if rng.randf() < 0.59:
					var chip := center + axis * rng.randf_range(5.0, 13.0) + side * rng.randf_range(-8.0, 8.0)
					gravel.append(Vector3(chip.x, chip.y, rng.randf_range(2.0, 4.0)))
				distance += rng.randf_range(19.0, 51.0)
	return gravel

func draw_roadside_gravel(g: Node, scene: String, view: Rect2) -> void:
	var side_color := Color("8b5132a6") if scene == "desert_deep" else Color("a67043ba")
	var lit_color := Color("ce925e") if scene == "desert_deep" else Color("e0a768")
	for stone: Vector3 in roadside_gravel[scene]:
		var at := Vector2(stone.x, stone.y).round()
		if not view.has_point(at):
			continue
		var size := Vector2(roundf(stone.z), maxf(2.0, roundf(stone.z * 0.6)))
		g.draw_rect(Rect2(at, size), side_color)
		g.draw_rect(Rect2(at - Vector2(0, 1), Vector2(maxf(1.0, size.x - 1.0), size.y - 1.0)), lit_color)

func sand_ribbon(path: Array, path_scale: Vector2, map_size: Vector2, radius: float, tint: Color) -> ArrayMesh:
	var vertices := PackedVector2Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var triangles := PackedInt32Array()
	const OFFSETS := [-1.0, -0.55, 0.0, 0.55, 1.0]
	const OPACITY := [0.0, 0.75, 1.0, 0.75, 0.0]
	for i in range(path.size()):
		var point: Vector2 = path[i] * path_scale
		var axis: Vector2 = (path[mini(i + 1, path.size() - 1)] - path[maxi(0, i - 1)]) * path_scale
		var side := axis.normalized().orthogonal()
		for band in range(OFFSETS.size()):
			var vertex := point + side * radius * float(OFFSETS[band])
			vertices.append(vertex)
			uvs.append((vertex / map_size).clamp(Vector2.ZERO, Vector2.ONE))
			colors.append(Color(tint, tint.a * float(OPACITY[band])))
			if i > 0 and band > 0:
				var next := vertices.size() - 1
				var prev := next - OFFSETS.size()
				triangles.append_array(PackedInt32Array([prev - 1, next - 1, next, prev - 1, next, prev]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = triangles
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	return mesh

func draw_scenery(g: Node, scene: String, view: Rect2) -> void:
	if not scenery_loaded:
		scenery_loaded = true
		scenery_atlas = texture(ROOT + "desert-scenery.png")
	if scenery_atlas == null:
		return
	var tint := Color("d8b698") if scene == "desert_deep" else Color("f6e5d1")
	for prop: Array in SCENERY[scene]:
		var at: Vector2 = prop[1]
		if scene == "desert_road":
			at *= ROAD_SCALE
			if Frontier.STATION_BASE.grow(25.0).has_point(at):
				continue
		if not view.has_point(at):
			continue
		if REGIONS.has(prop[0]):
			sprite(g, prop[0], at, float(prop[2]), view, tint)
			continue
		var region: Rect2 = SCENERY_REGIONS[prop[0]]
		var growth := 1.25 if prop[0] in ["cactus", "pads"] else 1.0
		var size := region.size * (float(prop[2]) * growth / region.size.x)
		g.draw_set_transform(at + Vector2(size.x * 0.08, -1.0), 0.0, Vector2(1.0, 0.35))
		g.draw_circle(Vector2.ZERO, size.x * 0.29, Color(0.30, 0.14, 0.04, 0.16))
		var mirror := -1.0 if posmod(int(at.x), 5) < 2 else 1.0
		g.draw_set_transform(at, 0.0, Vector2(mirror, 1.0))
		g.draw_texture_rect_region(scenery_atlas, Rect2(Vector2(-size.x * 0.5, -size.y), size), region, tint)
	g.draw_set_transform(Vector2.ZERO)

func landmark(g: Node, kind: String, target: Rect2, view: Rect2) -> void:
	if not target.intersects(view):
		return
	if not landmarks_loaded:
		landmark_atlas = texture(ROOT + "frontier-landmarks.png")
		landmarks_loaded = true
	if landmark_atlas != null:
		g.draw_texture_rect_region(landmark_atlas, target, LANDMARKS[kind])

func boundary_sign(g: Node, at: Vector2, view: Rect2) -> void:
	if not view.has_point(at):
		return
	var post := Rect2(at - Vector2(7, 79), Vector2(14, 80))
	g.draw_rect(post.grow(2.0), Color("4c3024"))
	g.draw_rect(post, Color("885837"))
	g.draw_line(post.position + Vector2(4, 6), post.position + Vector2(4, 76), Color("b17e4f"), 2)
	var panel := at - Vector2(52, 75)
	g.draw_colored_polygon(PackedVector2Array([panel, panel + Vector2(84, -4), panel + Vector2(116, 18), panel + Vector2(89, 42), panel + Vector2(0, 38)]), Color("4d3023"))
	g.draw_colored_polygon(PackedVector2Array([panel + Vector2(3, 3), panel + Vector2(84, 0), panel + Vector2(109, 18), panel + Vector2(88, 38), panel + Vector2(3, 35)]), Color("966340"))
	g.draw_line(panel + Vector2(6, 6), panel + Vector2(84, 3), Color("c0915b"), 2)
	g.draw_line(panel + Vector2(9, 32), panel + Vector2(74, 34), Color("67412d"), 2)
	g.draw_line(panel + Vector2(16, 19), panel + Vector2(89, 19), Color("ecce96"), 5)
	g.draw_polyline(PackedVector2Array([panel + Vector2(71, 9), panel + Vector2(91, 19), panel + Vector2(72, 29)]), Color("ecce96"), 4, true)
	var skull := at + Vector2(41, -8)
	g.draw_circle(skull, 13.0, Color("785739"))
	g.draw_circle(skull - Vector2(1, 1), 11.0, Color("dbc28e"))
	g.draw_rect(Rect2(skull + Vector2(-7, 5), Vector2(13, 8)), Color("bd9c6d"))
	for x in [-5.0, 4.0]:
		g.draw_circle(skull + Vector2(x, 0), 2.7, Color("543c2d"))
	g.draw_rect(Rect2(skull + Vector2(-2, 4), Vector2(3, 3)), Color("624532"))

func draw_notches(g: Node, at: Vector2) -> void:
	for i in range(3):
		var cut := at + Vector2(i * 8, 4 if i == 2 else 0)
		g.draw_line(cut + Vector2(1, 1), cut + Vector2(4, 8), Color("c69a65"), 2)
		g.draw_line(cut, cut + Vector2(3, 7), Color("523627"), 2)

func mine_waymark(g: Node, view: Rect2) -> void:
	var at := Frontier.MINE_APPROACH + Vector2(-21, -43)
	if not view.grow(35.0).has_point(at):
		return
	# A low plank under the old frame leaves the path through the entrance clear.
	g.draw_rect(Rect2(at + Vector2(-6, -4), Vector2(32, 20)), Color("51372b"))
	g.draw_rect(Rect2(at + Vector2(-5, -3), Vector2(30, 15)), Color("916740"))
	g.draw_rect(Rect2(at + Vector2(-5, -3), Vector2(29, 2)), Color("b98a55"))
	draw_notches(g, at)

func station_interior(g: Node, area: Rect2, view: Rect2) -> void:
	var room := Frontier.STATION_ROOM
	g.draw_rect(area, Color("261e1c"))
	g.draw_rect(room.grow(14.0), Color("513524"))
	floorboards(g, room, view)
	g.draw_rect(Rect2(room.position, Vector2(room.size.x, 48)), Color("8e6242"))
	g.draw_rect(Rect2(room.position + Vector2(9, 8), Vector2(room.size.x - 18, 26)), Color("b3865c"))
	g.draw_rect(Rect2(room.position + Vector2(0, 41), Vector2(room.size.x, 9)), Color("5f402d"))
	for i in range(13):
		var at := room.position + Vector2(20 + i * 58, 12 + i % 3 * 6)
		g.draw_line(at, at + Vector2(15 + i % 4 * 6, -3 + i % 5), Color("80573690"), 1.5)
	for x in [room.position.x, 530.0, 953.0, room.end.x - 13.0]:
		g.draw_rect(Rect2(x, room.position.y, 13, 77), Color("59402e"))
		g.draw_rect(Rect2(x + 3.0, room.position.y + 3.0, 4, 69), Color("986c48"))
	g.draw_rect(Rect2(614, 176, 96, 43), Color("593d2c"))
	g.draw_rect(Rect2(622, 182, 80, 31), Color("b49869"))
	for x in range(630, 702, 16):
		g.draw_rect(Rect2(x, 181, 4, 33), Color("775238"))
	g.draw_colored_polygon(PackedVector2Array([Vector2(632, 215), Vector2(690, 215), Vector2(755, 429), Vector2(651, 448)]), Color("eed0a51b"))
	g.draw_rect(Rect2(room.position, Vector2(9, room.size.y)), Color("6c4833"))
	g.draw_rect(Rect2(room.end.x - 9, room.position.y, 9, room.size.y), Color("6c4833"))
	for edge in [Rect2(room.position.x, room.end.y - 14, 365, 14), Rect2(678, room.end.y - 14, room.end.x - 678, 14)]:
		g.draw_rect(edge, Color("6c4833"))
	g.draw_rect(Rect2(603, room.end.y - 7, 75, 12), Color("b19365"))
	sprite(g, "supplies", Vector2(Frontier.STATION_SHELF.get_center().x, Frontier.STATION_SHELF.end.y), 193, view, Color("b7a28b"), 93)
	sprite(g, "bench", Vector2(Frontier.STATION_DESK.get_center().x, Frontier.STATION_DESK.end.y), 204, view, Color("c5a991"), 85)
	# The unsent dispatch sits on top of the ledger, beside a spent lamp wick.
	g.draw_rect(Rect2(807, 316, 43, 25), Color("513727"))
	g.draw_rect(Rect2(809, 314, 40, 23), Color("82604a"))
	var dispatch := PackedVector2Array([Vector2(815, 313), Vector2(849, 311), Vector2(848, 329), Vector2(813, 334)])
	g.draw_colored_polygon(dispatch, Color("cfb27d"))
	g.draw_line(Vector2(817, 317), Vector2(840, 315), Color("83603d"), 2)
	g.draw_line(Vector2(817, 322), Vector2(835, 320), Color("83603d"), 2)
	g.draw_rect(Rect2(837, 323, 6, 5), Color("985c42"))
	g.draw_rect(Rect2(860, 319, 10, 12), Color("d2b582"))
	g.draw_rect(Rect2(863, 315, 3, 5), Color("4c3528"))
	draw_notches(g, Vector2(388, 332))
	var rug := Rect2(573, 477, 130, 77)
	g.draw_rect(rug, Color("6c4a34"))
	g.draw_rect(rug.grow(-4.0), Color("826747"))
	for i in range(6):
		g.draw_line(rug.position + Vector2(4, 7 + i * 11), rug.position + Vector2(125, 7 + i * 11), Color("a68b60"), 1)
	draw_desert_decor(g, ["log", Vector2(292, 575), 37])
	draw_desert_decor(g, ["rubble", Vector2(994, 599), 26])
	for i in range(26):
		var dust := Vector2(280 + posmod(i * 79, 715), 225 + posmod(i * 47, 375))
		g.draw_rect(Rect2(dust, Vector2(4 + i % 4, 2)), Color("b894655b"))

func draw_valley_rock(canvas: Node2D, rock: Rect2) -> void:
	sprite(canvas, "rocks", Vector2(rock.get_center().x, rock.end.y + 2.0), rock.size.x + 8.0, viewport(canvas), Color("dac0a5"), rock.size.y + 38.0)

func draw_desert_decor(canvas: Node2D, decor: Array) -> void:
	var at: Vector2 = decor[1]
	if not viewport(canvas).has_point(at):
		return
	if not local_props_loaded:
		local_props = texture(ROOT + "local-desert-props.png")
		local_props_loaded = true
	if local_props == null:
		return
	var region: Rect2 = LOCAL_REGIONS[decor[0]]
	var size := region.size * (float(decor[2]) / region.size.x)
	var tint := Color("e8c39e") if canvas.scene_id == "field" else Color("ceab94")
	var target := Rect2(at - Vector2(size.x * 0.5, size.y), size)
	canvas.draw_set_transform(at + Vector2(1, -2), 0.0, Vector2(1.0, 0.33))
	canvas.draw_circle(Vector2.ZERO, size.x * (0.18 if decor[0] == "sign" else 0.38), Color(0.16, 0.08, 0.04, 0.23))
	canvas.draw_set_transform(Vector2.ZERO)
	canvas.draw_texture_rect_region(local_props, target, region, tint)

func route_mark(g: Node, at: Vector2) -> void:
	draw_desert_decor(g, ["stump", at + Vector2(6, 3), 29.0])
	draw_desert_decor(g, ["log", at + Vector2(-23, 8), 52.0])
	sprite(g, "rocks", at + Vector2(18, 11), 43.0, viewport(g), Color("bca48c"))


var training_props: Dictionary = {}

func draw_camp_prop(g: Node, prop: Array) -> void:
	var kind: String = prop[0]
	if not training_props.has(kind):
		training_props[kind] = texture(ROOT+"camp/"+kind+".png")
	var art: Texture2D = training_props[kind]
	if art == null: return
	var at: Vector2 = prop[1]
	var size := Vector2(float(prop[2]),float(prop[2])*art.get_height()/art.get_width())
	var target := Rect2(at-Vector2(size.x*0.5,size.y),size)
	if not target.intersects(viewport(g)): return
	g.draw_texture_rect(art,target,false)
	if kind == "roster":
		g.text_at(target.position+Vector2(size.x*0.5-32,size.y*0.18),"失踪名册",16,Color("f2dcb0"))
		for i in range(g.npc_life.LOST.size()):
			var column := i/7
			var row := i%7
			g.text_at(target.position+Vector2(30+column*28,55+row*9),g.npc_life.LOST[i],8,Color("765034"))

func practice_ground(g: Node, center: Vector2, radii: Vector2, material: Texture2D, view: Rect2) -> void:
	if material == null or not Rect2(center-radii,radii*2).intersects(view): return
	for i in range(20):
		var a := Vector2.from_angle(TAU*i/20.0)*radii
		var b := Vector2.from_angle(TAU*(i+1)/20.0)*radii
		var points := PackedVector2Array([center,center+a,center+b])
		var uv := PackedVector2Array([center/250.0,(center+a)/250.0,(center+b)/250.0])
		g.draw_polygon(points,PackedColorArray([Color(0.89,0.76,0.61,0.73),Color(0.89,0.76,0.61,0.0),Color(0.89,0.76,0.61,0.0)]),uv,material)

func camp(g: Node, area: Rect2, ground: RefCounted, walls: RefCounted, view: Rect2) -> void:
	surface(g, area, ground.courtyard, 415.0, Color("d7c5a7"), view)
	surface(g, Rect2(36, 758, area.size.x - 72, 136), ground.paving, 260.0, Color("d7c5a9"), view)
	var yard = Frontier.Yard
	surface(g, yard.TRAINING_AREA, ground.gravel, 295.0, Color("e6cda3"), view)
	surface(g, yard.ARMORY_AREA, ground.paving, 185.0, Color("c7b299"), view)
	surface(g, yard.STAFF_AREA, ground.paving, 185.0, Color("ceb99e"), view)
	surface(g, yard.LOGISTICS_AREA, ground.gravel, 235.0, Color("e1cfab"), view)
	surface(g, Rect2(1158,894,164,735), ground.paving, 185.0, Color("d7c2a2"), view)
	for x in [300.0,470.0,640.0,810.0]:
		practice_ground(g,Vector2(x,544),Vector2(75,49),ground.gravel,view)
		practice_ground(g,Vector2(x,708),Vector2(68,41),ground.gravel,view)
	for block: Rect2 in Frontier.Yard.WALLS:
		g.draw_rect(block, Color("89765c"))
		surface(g, block, ground.paving, 235.0, Color("8e8170"), view)
		walls.wall_face(g, block.position.x, block.size.x, block.end.y, view, 91.0)
		for x in range(int(block.position.x) + 30, int(block.end.x) - 12, 217):
			walls.pier(g, Vector2(x, block.end.y), 54.0, view)
		if block.position.y > 0.0:
			walls.run(g, Rect2(block.position.x, block.position.y, block.size.x, 29.0), walls.WALL_FACE, view, true, 130.0)
		if block.size.x == 215.0:
			walls.wall_cap(g, Rect2(block.position.x, block.position.y, 45, block.size.y), view)
			walls.wall_cap(g, Rect2(block.end.x - 45, block.position.y, 45, block.size.y), view)
	for at in [Vector2(111,749),Vector2(81,1325),Vector2(1444,1345),Vector2(1878,746),Vector2(2055,928)]:
		sprite(g, "scrub", at, 62.0, view, Color("b3a184"))
	if view.has_point(Vector2(1652, 760)):
		for x in [1572.0, 1734.0]:
			walls.pier(g, Vector2(x, 760), 54.0, view)
		g.draw_rect(Rect2(1600, 684, 104, 34), Color("472f20"))
		g.draw_rect(Rect2(1603, 687, 98, 28), Color("a37746"))
		g.text_at(Vector2(1624, 708), "东沙关", 18, Color("f0d9a7"))


func floorboards(g: Node, room: Rect2, view: Rect2) -> void:
	if not room.intersects(view):
		return
	g.draw_rect(room, Color("9b7048"))
	for y in range(int(room.position.y), int(room.end.y), 21):
		var height := minf(20.0, room.end.y - y - 1.0)
		var offset := posmod(y * 7, 138)
		for x in range(int(room.position.x) - offset, int(room.end.x), 138):
			var plank := Rect2(x, y + 1, 137, height).intersection(room)
			if not plank.has_area() or not plank.intersects(view):
				continue
			var variant := float(posmod(x + y, 4))
			var region := Rect2(variant * 29.0 + (plank.position.x - x) * 1.4, 0, plank.size.x * 1.4, 31)
			var tone := Color("a58c77").lerp(Color("c29e7d"), variant / 3.0)
			g.draw_texture_rect_region(wood, plank, region, tone)


func barracks(g: Node, area: Rect2, ground: RefCounted, walls: RefCounted, view: Rect2) -> void:
	surface(g, area, ground.paving, 245.0, Color("c9b898"), view)
	for room in CAMP_ROOMS:
		floorboards(g, room, view)
	for block: Rect2 in g.obstacles:
		if not block.grow(75).intersects(view):
			continue
		if block.size.x <= 55.0:
			walls.wall_cap(g, block, view)
		elif block.size.y <= 40.0:
			walls.wall_face(g, block.position.x, block.size.x, block.end.y, view, maxf(36.0, block.size.y))
		elif block.size.x >= 445.0 or block.size.y >= 250.0:
			surface(g, block, ground.paving, 180.0, Color("817562"), view)
			walls.wall_face(g, block.position.x, block.size.x, block.end.y, view, 63.0)
		else:
			var kind := "bed" if block.position.y >= 1050.0 else ("mess" if block.position.y >= 600.0 else "supplies")
			var at := Vector2(block.get_center().x, block.end.y)
			sprite(g, kind, at, block.size.x, view, Color("e0d1b2"), block.size.y + 12.0)


func mill(g: Node, walls: RefCounted, view: Rect2) -> void:
	var room := Rect2(275, 200, 725, 430)
	g.draw_rect(room.grow(16), Color("4b3329"))
	floorboards(g, room, view)
	if walls.walls != null:
		walls.wall_face(g, room.position.x - 16.0, room.size.x + 32.0, room.position.y + 9.0, view, 58.0)
		walls.wall_cap(g, Rect2(room.position.x - 19.0, room.position.y, 19.0, room.size.y + 15.0), view)
		walls.wall_cap(g, Rect2(room.end.x, room.position.y, 19.0, room.size.y + 15.0), view)
		for x in [room.position.x - 10.0, room.end.x + 10.0]:
			walls.pier(g, Vector2(x, room.end.y + 18.0), 30.0, view)
	g.draw_rect(Rect2(603, 625, 74, 17), Color("a68b6e"))
	for block: Rect2 in g.obstacles:
		var machinery := block.get_center().x > 600.0
		var region := MILLSTONE if machinery else GRAIN
		var height := 148.0 if machinery else 108.0
		var target := Rect2(block.position.x - 6.0, block.end.y - height, block.size.x + 12.0, height + 2.0)
		g.draw_texture_rect_region(mill_atlas, target, region)
