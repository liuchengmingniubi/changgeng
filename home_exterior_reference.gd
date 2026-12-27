extends RefCounted

const IMAGE_PATH := "res://assets/art/village_layout_v2/home-reference-exterior.png"
const IMAGE_SIZE := Vector2(1586,992)
const PIXEL_SCALE := 0.65
const ORIGIN := Vector2(242,252) - Vector2(1100,428)*PIXEL_SCALE
const FRAME := Rect2(ORIGIN, IMAGE_SIZE*PIXEL_SCALE)
const FARM_CUTOUT := Rect2(600,532,529,293)
const PLANT_BEDS := Rect2(ORIGIN+FARM_CUTOUT.position*PIXEL_SCALE,FARM_CUTOUT.size*PIXEL_SCALE)
const PLATE_SHADER := preload("res://home_exterior_reference.gdshader")
# Measured left/right water edges every 28 source pixels; the last point is at y=992.
const WATER_EDGES := [
	Vector2(255,476),Vector2(271,492),Vector2(256,466),Vector2(207,466),Vector2(198,458),
	Vector2(174,419),Vector2(153,431),Vector2(174,405),Vector2(185,376),Vector2(204,386),
	Vector2(211,421),Vector2(181,422),Vector2(160,414),Vector2(146,395),Vector2(152,371),
	Vector2(176,376),Vector2(223,405),Vector2(228,420),Vector2(239,420),Vector2(229,412),
	Vector2(221,412),Vector2(184,420),Vector2(169,405),Vector2(155,407),Vector2(144,433),
	Vector2(165,418),Vector2(198,431),Vector2(209,437),Vector2(190,435),Vector2(209,426),
	Vector2(230,454),Vector2(228,437),Vector2(226,436),Vector2(222,456),Vector2(224,479),
	Vector2(223,477),Vector2(211,484),
]
const FENCE_LINES := [
	[Vector2(560,428),Vector2(561,600),Vector2(563,730),Vector2(568,845)],
	[Vector2(560,428),Vector2(651,449),Vector2(725,485),Vector2(861,501),Vector2(1007,504),Vector2(1137,519)],
	[Vector2(1137,519),Vector2(1147,629),Vector2(1157,728),Vector2(1171,847)],
	[Vector2(568,845),Vector2(760,846),Vector2(818,850)],
	[Vector2(947,850),Vector2(1075,847),Vector2(1171,847)],
]
const HOUSE_BASE_PX := Rect2(855,230,478,185)
const FIXTURE_FEET := [
	["left_awning",Rect2(663,331,186,55)],
	["right_awning",Rect2(1365,483,182,46)],
	["wheel",Rect2(593,466,95,52)],
	["cactus_nw",Rect2(56,102,33,27)],
	["cactus_w",Rect2(48,574,43,34)],
	["cactus_sw",Rect2(50,891,40,33)],
	["cactus_yard",Rect2(560,195,46,31)],
	["cactus_ne",Rect2(1510,278,42,26)],
	["cactus_se",Rect2(1398,891,62,41)],
	["round_n",Rect2(681,54,64,49)],
	["round_e",Rect2(1227,743,60,51)],
	["round_s",Rect2(678,889,70,69)],
	["round_se",Rect2(1492,925,50,39)],
	["round_far_e",Rect2(1507,860,50,39)],
	["tree",Rect2(1493,139,59,38)],
	["lamp",Rect2(1377,255,26,25)],
	["barrel",Rect2(568,339,48,29)],
	["barrel",Rect2(1514,660,43,34)],
	["barrel",Rect2(1332,646,32,27)],
	["rock_n",Rect2(65,259,118,44)],
	["rock_e",Rect2(427,544,75,36)],
	["rock_sw",Rect2(55,729,80,39)],
	["rock_s",Rect2(463,882,91,41)],
]
const SILHOUETTES := {
	"round_n": [Vector2(677,71),Vector2(688,48),Vector2(704,40),Vector2(712,30),Vector2(727,39),Vector2(744,53),Vector2(749,78),Vector2(737,99),Vector2(710,107),Vector2(688,99)],
	"round_e": [Vector2(1223,755),Vector2(1233,733),Vector2(1247,721),Vector2(1270,723),Vector2(1288,741),Vector2(1292,766),Vector2(1280,786),Vector2(1254,795),Vector2(1233,783)],
	"round_s": [Vector2(677,922),Vector2(687,903),Vector2(701,898),Vector2(708,888),Vector2(720,890),Vector2(728,898),Vector2(741,904),Vector2(749,925),Vector2(743,944),Vector2(729,954),Vector2(704,958),Vector2(686,948)],
	"round_se": [Vector2(1488,943),Vector2(1497,925),Vector2(1514,913),Vector2(1532,922),Vector2(1544,943),Vector2(1536,958),Vector2(1516,964),Vector2(1494,956)],
	"round_far_e": [Vector2(1502,874),Vector2(1513,855),Vector2(1529,844),Vector2(1547,852),Vector2(1558,874),Vector2(1551,894),Vector2(1531,901),Vector2(1511,892)],
	"cactus_nw": [Vector2(21,85),Vector2(30,71),Vector2(47,89),Vector2(54,37),Vector2(69,25),Vector2(82,39),Vector2(83,88),Vector2(99,72),Vector2(110,87),Vector2(98,110),Vector2(81,113),Vector2(76,131),Vector2(57,129),Vector2(53,113),Vector2(29,106)],
	"cactus_sw": [Vector2(22,866),Vector2(33,853),Vector2(48,872),Vector2(51,828),Vector2(63,813),Vector2(77,827),Vector2(80,869),Vector2(94,848),Vector2(109,863),Vector2(98,888),Vector2(79,899),Vector2(74,924),Vector2(54,922),Vector2(50,899),Vector2(29,890)],
	"cactus_ne": [Vector2(1490,256),Vector2(1502,242),Vector2(1515,258),Vector2(1516,230),Vector2(1531,215),Vector2(1545,229),Vector2(1544,258),Vector2(1562,235),Vector2(1572,252),Vector2(1560,275),Vector2(1543,282),Vector2(1537,301),Vector2(1520,300),Vector2(1515,279),Vector2(1495,272)],
	"house": [Vector2(827,165),Vector2(857,107),Vector2(923,66),Vector2(918,28),Vector2(949,28),Vector2(963,47),Vector2(1205,47),Vector2(1205,0),Vector2(1274,0),Vector2(1274,31),Vector2(1300,79),Vector2(1375,141),Vector2(1357,214),Vector2(1330,412),Vector2(1175,418),Vector2(1164,433),Vector2(1024,433),Vector2(1015,417),Vector2(847,420),Vector2(838,240)],
	"well": [Vector2(1370,550),Vector2(1508,549),Vector2(1512,587),Vector2(1496,588),Vector2(1496,620),Vector2(1513,646),Vector2(1506,680),Vector2(1485,698),Vector2(1397,702),Vector2(1369,675),Vector2(1368,642),Vector2(1383,618),Vector2(1382,587),Vector2(1365,586)],
	"left_awning": [Vector2(656,249),Vector2(670,191),Vector2(715,215),Vector2(787,210),Vector2(839,195),Vector2(863,254),Vector2(853,389),Vector2(660,391)],
	"right_awning": [Vector2(1353,392),Vector2(1363,347),Vector2(1421,369),Vector2(1494,366),Vector2(1546,347),Vector2(1565,389),Vector2(1552,525),Vector2(1347,527)],
	"wheel": [Vector2(584,464),Vector2(592,427),Vector2(620,400),Vector2(653,391),Vector2(687,418),Vector2(696,452),Vector2(687,516),Vector2(588,518)],
	"cactus_yard": [Vector2(556,152),Vector2(570,147),Vector2(570,110),Vector2(591,106),Vector2(602,124),Vector2(602,158),Vector2(622,148),Vector2(629,163),Vector2(614,194),Vector2(595,214),Vector2(574,222),Vector2(558,194)],
	"cactus_se": [Vector2(1348,826),Vector2(1365,781),Vector2(1375,780),Vector2(1383,828),Vector2(1395,794),Vector2(1409,747),Vector2(1438,746),Vector2(1456,779),Vector2(1464,822),Vector2(1485,791),Vector2(1493,809),Vector2(1477,862),Vector2(1455,882),Vector2(1449,926),Vector2(1419,939),Vector2(1397,922),Vector2(1391,878),Vector2(1360,859)],
	"cactus_w": [Vector2(34,509),Vector2(44,485),Vector2(46,449),Vector2(64,429),Vector2(79,443),Vector2(83,490),Vector2(109,481),Vector2(120,496),Vector2(107,536),Vector2(85,559),Vector2(80,593),Vector2(60,597),Vector2(46,572)],
	"rock_n": [Vector2(54,220),Vector2(77,189),Vector2(121,175),Vector2(156,184),Vector2(181,212),Vector2(200,257),Vector2(185,287),Vector2(152,304),Vector2(91,304),Vector2(61,280)],
	"rock_e": [Vector2(411,533),Vector2(430,500),Vector2(463,491),Vector2(489,507),Vector2(508,541),Vector2(493,563),Vector2(452,580),Vector2(421,568)],
	"rock_s": [Vector2(459,870),Vector2(478,839),Vector2(521,824),Vector2(553,840),Vector2(577,878),Vector2(568,901),Vector2(538,923),Vector2(493,922),Vector2(465,904)],
	"fence_front_left": [Vector2(555,817),Vector2(631,829),Vector2(635,815),Vector2(821,815),Vector2(821,883),Vector2(800,874),Vector2(780,860),Vector2(557,862)],
	"fence_front_right": [Vector2(944,813),Vector2(967,817),Vector2(1102,823),Vector2(1185,812),Vector2(1183,866),Vector2(971,866),Vector2(966,886),Vector2(943,880)],
}

var texture: Texture2D

static func to_world(pixel: Vector2) -> Vector2:
	return ORIGIN+pixel*PIXEL_SCALE

static func pixel_rect(rect: Rect2) -> Rect2:
	return Rect2(to_world(rect.position),rect.size*PIXEL_SCALE)

static func water_edges_at(y: float) -> Vector2:
	var row := clampi(floori(y/28.0),0,WATER_EDGES.size()-2)
	var start := float(row*28)
	var finish := minf(start+28.0,IMAGE_SIZE.y)
	return WATER_EDGES[row].lerp(WATER_EDGES[row+1],clampf(inverse_lerp(start,finish,y),0.0,1.0))

func blocks_foot(at: Vector2, radius: float) -> bool:
	if texture == null or not FRAME.grow(radius).has_point(at):
		return false
	var pixel := (at-ORIGIN)/PIXEL_SCALE
	var margin := radius/PIXEL_SCALE
	if pixel.x < 520.0 and pixel.y >= 0.0 and pixel.y <= IMAGE_SIZE.y:
		var water := water_edges_at(pixel.y)
		if pixel.x >= water.x-margin and pixel.x <= water.y+margin:
			return true
	if pixel.x < 525.0 or pixel.x > 1200.0 or pixel.y < 395.0 or pixel.y > 877.0:
		return false
	for path in FENCE_LINES:
		for i in range(path.size()-1):
			var nearest := Geometry2D.get_closest_point_to_segment(pixel,path[i],path[i+1])
			if pixel.distance_squared_to(nearest) <= (margin+8.0)*(margin+8.0):
				return true
	return false

func load_texture() -> void:
	if texture != null:
		return
	if ResourceLoader.exists(IMAGE_PATH, "Texture2D"):
		texture = load(IMAGE_PATH)
	elif FileAccess.file_exists(IMAGE_PATH):
		var image := Image.load_from_file(IMAGE_PATH)
		if image != null:
			texture = ImageTexture.create_from_image(image)

func create_plate() -> Sprite2D:
	load_texture()
	if texture == null:
		return null
	var plate := Sprite2D.new()
	plate.name = "HomeReference"
	plate.centered = false
	plate.texture = texture
	plate.position = ORIGIN
	plate.scale = Vector2.ONE*PIXEL_SCALE
	plate.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	plate.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
	var material := ShaderMaterial.new()
	material.shader = PLATE_SHADER
	plate.material = material
	return plate

func draw_foreground(g: Node, kind: String) -> void:
	if texture == null or not SILHOUETTES.has(kind):
		return
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	for pixel: Vector2 in SILHOUETTES[kind]:
		points.append(ORIGIN+pixel*PIXEL_SCALE)
		uvs.append(pixel/IMAGE_SIZE)
	g.draw_polygon(points,PackedColorArray([Color.WHITE]),uvs,texture)

func outside_frame(area: Rect2) -> Array[Rect2]:
	var covered := FRAME.intersection(area)
	if texture == null or not covered.has_area():
		return [area]
	var pieces: Array[Rect2] = [
		Rect2(area.position,Vector2(area.size.x,covered.position.y-area.position.y)),
		Rect2(Vector2(area.position.x,covered.end.y),Vector2(area.size.x,area.end.y-covered.end.y)),
		Rect2(Vector2(area.position.x,covered.position.y),Vector2(covered.position.x-area.position.x,covered.size.y)),
		Rect2(Vector2(covered.end.x,covered.position.y),Vector2(area.end.x-covered.end.x,covered.size.y)),
	]
	return pieces.filter(func(piece: Rect2) -> bool: return piece.has_area())

func draw_neighbor(g: Node, atlas: Texture2D, target: Rect2, source: Rect2) -> void:
	var ratio := source.size/target.size
	for visible in outside_frame(target):
		var region := Rect2(source.position+(visible.position-target.position)*ratio,visible.size*ratio)
		g.draw_texture_rect_region(atlas,visible,region)
