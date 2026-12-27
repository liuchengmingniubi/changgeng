extends RefCounted
## Village-only planting, in the same unscaled coordinates as the house plots.
const ATLAS := "res://assets/art/village_layout_v2/landscape-plants.png"
const SPRITES := {
	"willow": Rect2(52, 45, 416, 422),
	"ginkgo": Rect2(537, 45, 456, 427),
	"plum": Rect2(1058, 105, 445, 318),
	"pond": Rect2(21, 633, 476, 272),
	"reeds": Rect2(606, 604, 308, 299),
	"asters": Rect2(1051, 657, 452, 207),
}
const ANCHORS := {"willow": 0.55, "ginkgo": 0.51, "plum": 0.48}
const FLOWER_TINTS := [Color("eadcc7"), Color("d5d4b6"), Color("dbcea9")]
const GroundArt = preload("res://home_art_finish.gd")
const TREES := [
	["willow", Vector2(1783, 737), 140.0],
	["ginkgo", Vector2(1831, 1108), 131.0],
	["plum", Vector2(706, 443), 88.0],
	["plum", Vector2(1241, 1808), 82.0],
]
const FLOWER_BEDS := [
	# Outside the home fence, beside the public field, and south of the mill yard.
	[Vector2(699, 460), 52.0], [Vector2(736, 476), 35.0],
	[Vector2(681, 527), 41.0], [Vector2(719, 541), 33.0],
	[Vector2(-325, 790), 48.0], [Vector2(-261, 782), 36.0],
	[Vector2(-414, 891), 33.0], [Vector2(-414, 980), 39.0],
	[Vector2(-414, 1175), 34.0], [Vector2(-408, 1274), 32.0],
	[Vector2(-70, 1562), 54.0], [Vector2(-21, 1554), 31.0],
	# Pond and square: low flowers around the perimeter and room at the noticeboard.
	[Vector2(1504, 776), 42.0], [Vector2(1518, 822), 36.0],
	[Vector2(1793, 793), 41.0], [Vector2(1815, 849), 48.0],
	[Vector2(1533, 868), 46.0], [Vector2(1567, 883), 54.0],
	[Vector2(1611, 892), 37.0], [Vector2(1736, 876), 51.0],
	[Vector2(1768, 890), 34.0], [Vector2(1801, 878), 56.0],
	[Vector2(1512, 1275), 45.0], [Vector2(1542, 1291), 28.0],
	[Vector2(1830, 1124), 39.0], [Vector2(1810, 1141), 27.0],
	[Vector2(1579, 1261), 48.0], [Vector2(1631, 1267), 32.0],
	[Vector2(1812, 1247), 48.0], [Vector2(1846, 1258), 34.0],
	# Lower house lanes and the south gate verge.
	[Vector2(618, 1796), 52.0], [Vector2(658, 1810), 31.0],
	[Vector2(878, 1850), 52.0], [Vector2(927, 1861), 34.0],
	[Vector2(1204, 1814), 45.0], [Vector2(1254, 1827), 36.0],
	[Vector2(1243, 1952), 53.0], [Vector2(1269, 1966), 34.0],
	[Vector2(1518, 1925), 47.0], [Vector2(1556, 1943), 29.0],
	[Vector2(2272, 1834), 49.0], [Vector2(2321, 1849), 39.0],
	[Vector2(2495, 1805), 44.0], [Vector2(2534, 1831), 36.0],
]
const RIPPLE_POINTS := [Vector2(-30, -17), Vector2(15, 17), Vector2(27, -20)]
const BANK_REEDS := [
	[Vector2(-101, 14), 26.0], [Vector2(-72, -40), 27.0],
	[Vector2(80, -35), 30.0], [Vector2(105, 14), 28.0],
	[Vector2(66, 49), 26.0],
]

var atlas: Texture2D
var loaded := false
var flowers: Array[Rect2] = []


func setup() -> bool:
	if not loaded:
		loaded = true
		if ResourceLoader.exists(ATLAS, "Texture2D"):
			atlas = load(ATLAS)
		else:
			var image := Image.load_from_file(ATLAS)
			if image != null and not image.is_empty():
				atlas = ImageTexture.create_from_image(image)
	return atlas != null


func place(g: Node, layout: RefCounted) -> void:
	flowers.clear()
	if not setup():
		return
	var doors: Array[Vector2] = []
	for index in range(g.HOUSE_DATA.size()):
		doors.append(layout.base_door(index))
	for tree in TREES:
		var at: Vector2 = tree[1]
		var trunk := Rect2(at - Vector2(11, 11), Vector2(22, 19))
		if g.obstacles.any(func(solid: Rect2): return solid.grow(12).intersects(trunk)):
			continue
		if layout.ROAD_RECTS.any(func(lane: Rect2): return lane.grow(20).intersects(trunk)):
			continue
		if g.actors.any(func(actor: Dictionary): return at.distance_to(actor.pos) < 76.0):
			continue
		if near_path(at, layout.left_art.paths, 34.0):
			continue
		layout.props.append({"kind": "landscape_tree", "rect": trunk, "plant": tree[0], "foot": at, "width": tree[2]})
		g.obstacles.append(trunk)
	for bed in FLOWER_BEDS:
		var at: Vector2 = bed[0]
		var width: float = bed[1]
		var target := plant_rect("asters", at, width)
		var footprint := Rect2(target.position.x + 2, at.y - 8, target.size.x - 4, 9)
		if layout.ROAD_RECTS.any(func(lane: Rect2): return lane.grow(5).intersects(footprint)):
			continue
		if g.obstacles.any(func(solid: Rect2): return solid.intersects(footprint)):
			continue
		if doors.any(func(door: Vector2): return at.distance_to(door) < 59.0):
			continue
		if near_path(at, layout.left_art.paths, width * 0.5 + 12.0):
			continue
		flowers.append(target)


func near_path(at: Vector2, paths: Array, clearance: float) -> bool:
	for path in paths:
		for index in range(path.size() - 1):
			var a := Vector2(path[index][0], path[index][1])
			var b := Vector2(path[index + 1][0], path[index + 1][1])
			if Geometry2D.get_closest_point_to_segment(at, a, b).distance_to(at) < clearance:
				return true
	return false


func plant_rect(kind: String, foot: Vector2, width: float) -> Rect2:
	var source: Rect2 = SPRITES[kind]
	var height := width / source.size.aspect()
	# The trunks in the atlas are asymmetrical. Pin their root, not the canopy center.
	var anchor: float = ANCHORS.get(kind, 0.5)
	return Rect2(foot - Vector2(width * anchor, height - 2.0), Vector2(width, height))


func draw_pond(g: Node, pond: Rect2, view: Rect2) -> bool:
	if not setup():
		return false
	var source: Rect2 = SPRITES.pond
	var width := pond.size.x + 16.0
	var size := Vector2(width, width / source.size.aspect())
	var target := Rect2(pond.get_center() - size * 0.5, size)
	if target.grow(28).intersects(view):
		GroundArt.ellipse(g, pond.get_center() + Vector2(0, 6), size * Vector2(0.56, 0.54), Color(0.34, 0.37, 0.18, 0.21))
		g.draw_texture_rect_region(atlas, target, source, Color("e1dfcc"))
		for index in range(RIPPLE_POINTS.size()):
			var wave := 0.5 + 0.5 * sin(float(g.elapsed) * 1.6 + index * 1.7)
			var at: Vector2 = pond.get_center() + RIPPLE_POINTS[index]
			g.draw_line(at - Vector2(7.0 + wave * 5.0, 0), at + Vector2(8.0 + wave * 4.0, 0), Color(0.70, 0.87, 0.77, 0.21 * wave), 0.9, true)
		for reed in BANK_REEDS:
			var at: Vector2 = pond.get_center() + reed[0]
			g.draw_texture_rect_region(atlas, plant_rect("reeds", at, reed[1]), SPRITES.reeds, Color("d5c9a2"))
	return true


func draw_flowers(g: Node, view: Rect2) -> void:
	if atlas == null:
		return
	for index in range(flowers.size()):
		var target := flowers[index]
		if target.intersects(view):
			var tint: Color = FLOWER_TINTS[index % FLOWER_TINTS.size()]
			g.draw_texture_rect_region(atlas, target, SPRITES.asters, tint)


func draw_tree(g: Node, item: Dictionary, view: Rect2) -> void:
	var kind: String = item.plant
	var at: Vector2 = item.foot
	var target := plant_rect(kind, at, item.width)
	if not target.intersects(view):
		return
	var width: float = item.width
	GroundArt.ellipse(g, at + Vector2(3, 2), Vector2(0.23, 0.08) * width, Color(0.22, 0.17, 0.10, 0.18))
	GroundArt.ellipse(g, at + Vector2(1, 1), Vector2(0.16, 0.052) * width, Color(0.20, 0.15, 0.08, 0.13))
	g.draw_texture_rect_region(atlas, target, SPRITES[kind], Color("e9ddc1"))
