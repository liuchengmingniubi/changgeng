extends RefCounted

const ATLAS := "res://assets/art/village_layout_v2/district-props.png"
const REGIONS := {
	"outcrop": Rect2(25,162,335,244), "tamarisk": Rect2(392,73,369,362),
	"banner": Rect2(863,40,219,421), "double_lantern": Rect2(1230,60,231,397),
	"counter": Rect2(17,672,354,214), "tool_rack": Rect2(408,636,341,259),
	"cargo": Rect2(786,632,352,261), "succulent": Rect2(1171,660,350,231),
}

# The final pair is the solid footprint, independent of the visible height.
const FIXTURES := [
	# River walk and communal fields.
	["succulent",Vector2(-130,713),57,Vector2(28,18)],
	["outcrop",Vector2(-101,1129),94,Vector2(58,25)],
	["succulent",Vector2(-181,1262),54,Vector2(27,15)],
	["tamarisk",Vector2(-120,1460),93,Vector2(23,19)],
	["wheel",Vector2(-105,1588),73,Vector2(37,21)],
	["succulent",Vector2(-126,1782),60,Vector2(31,19)],
	["cargo",Vector2(244,1879),86,Vector2(51,30)],
	["tool_rack",Vector2(90,1717),70,Vector2(43,23)],
	# North homes, lower residences and the dry edges.
	["tamarisk",Vector2(838,104),110,Vector2(24,20)],
	["succulent",Vector2(1142,-92),75,Vector2(39,21)],
	["cargo",Vector2(1583,263),70,Vector2(40,23)],
	["tamarisk",Vector2(1773,214),99,Vector2(24,19)],
	["outcrop",Vector2(2470,185),102,Vector2(60,28)],
	["succulent",Vector2(2720,430),73,Vector2(35,21)],
	["outcrop",Vector2(2735,695),107,Vector2(69,35)],
	["succulent",Vector2(722,1917),62,Vector2(36,21)],
	["tamarisk",Vector2(1037,1964),108,Vector2(25,18)],
	["cargo",Vector2(1526,2034),72,Vector2(45,22)],
	["succulent",Vector2(1784,2028),58,Vector2(30,18)],
	["tamarisk",Vector2(2174,1808),98,Vector2(24,19)],
	# The court is open between two rows of market stalls.
	["canopy",Vector2(951,649),111,Vector2(72,24)],
	["awning",Vector2(1170,649),111,Vector2(72,24)],
	["canopy",Vector2(1397,649),110,Vector2(70,24)],
	["awning",Vector2(1621,649),108,Vector2(70,24)],
	["counter",Vector2(957,695),63,Vector2(42,20)],
	["counter",Vector2(1180,690),71,Vector2(46,20)],
	["counter",Vector2(1404,690),68,Vector2(42,20)],
	["cargo",Vector2(1627,696),68,Vector2(43,22)],
	["counter",Vector2(1040,767),87,Vector2.ZERO],
	["counter",Vector2(1290,767),87,Vector2.ZERO],
	["counter",Vector2(1540,767),87,Vector2.ZERO],
	["tamarisk",Vector2(1725,585),108,Vector2(24,18)],
	["bench",Vector2(1060,578),67,Vector2(49,17)],
	["bench",Vector2(1368,584),64,Vector2(47,18)],
	["cargo",Vector2(2142,767),64,Vector2(42,23)],
	# The avenue and the assembly ground.
	["double_lantern",Vector2(390,866),50,Vector2(17,13)],
	["double_lantern",Vector2(784,1035),51,Vector2(17,13)],
	["double_lantern",Vector2(1240,865),46,Vector2(17,13)],
	["double_lantern",Vector2(1409,1049),52,Vector2(17,15)],
	["double_lantern",Vector2(2230,1032),52,Vector2(18,15)],
	["banner",Vector2(1028,1164),51,Vector2(16,14)],
	["banner",Vector2(1880,1164),51,Vector2(16,14)],
	["banner",Vector2(1028,1609),51,Vector2(16,14)],
	["banner",Vector2(1880,1609),51,Vector2(16,14)],
	["bench",Vector2(932,1385),70,Vector2(54,18)],
	["bench",Vector2(2001,1420),70,Vector2(54,18)],
	["tamarisk",Vector2(1190,1737),110,Vector2(25,20)],
	["succulent",Vector2(1929,1698),59,Vector2(31,17)],
	# Workshops, medical herb storage and the south approach.
	["tool_rack",Vector2(2298,1376),105,Vector2(68,24)],
	["cargo",Vector2(2437,1383),81,Vector2(53,27)],
	["tool_rack",Vector2(2628,1422),90,Vector2(60,26)],
	["succulent",Vector2(2700,1474),73,Vector2(38,21)],
	["counter",Vector2(2304,1795),86,Vector2(59,22)],
	["cargo",Vector2(2662,1809),78,Vector2(45,25)],
	["outcrop",Vector2(2697,2041),98,Vector2(63,30)],
	["banner",Vector2(1500,2004),47,Vector2(15,13)],
	["banner",Vector2(1737,2004),47,Vector2(15,13)],
]

var atlas: Texture2D
var ground_details: Array[Vector2] = []

func setup() -> void:
	if atlas != null:
		return
	if ResourceLoader.exists(ATLAS, "Texture2D"):
		atlas = load(ATLAS)
	elif FileAccess.file_exists(ATLAS):
		var source := Image.load_from_file(ATLAS)
		if source != null:
			atlas = ImageTexture.create_from_image(source)

func place(g: Node, layout: RefCounted) -> void:
	setup()
	ground_details.clear()
	if atlas == null:
		return
	for fixture in FIXTURES:
		var at: Vector2 = fixture[1]
		var solid_size: Vector2 = fixture[3]
		var footprint := Rect2(at-Vector2(solid_size.x*0.5,solid_size.y),solid_size)
		if solid_size != Vector2.ZERO:
			if g.obstacles.any(func(block: Rect2) -> bool: return block.grow(8).intersects(footprint)):
				continue
			if g.actors.any(func(actor: Dictionary) -> bool: return footprint.grow(28).has_point(actor.pos)):
				continue
			if layout.ROAD_RECTS.any(func(road: Rect2) -> bool: return road.grow(12).intersects(footprint)):
				continue
			if layout.SAND_LANES.any(func(path: Array) -> bool: return layout.desert_decor.near_path(path,at,solid_size.x*0.5+20.0)):
				continue
			g.obstacles.append(footprint)
		layout.props.append({"kind":"district_prop","sprite":fixture[0],"at":at,"width":fixture[2],"rect":footprint})
	for row in range(11):
		for col in range(15):
			var at := Vector2(-390+col*217+posmod(row*89+col*47,114),-192+row*221+posmod(col*53+row*39,114))
			if not layout.BASE_RECT.grow(-48).has_point(at) or layout.Home.FRAME.grow(26).has_point(at):
				continue
			if [layout.PLAZA.grow(10),layout.PUBLIC_FIELD,layout.leisure.MARKET,layout.leisure.SPORTS_COURT,layout.leisure.BOARD_COURT].any(func(area: Rect2) -> bool: return area.has_point(at)):
				continue
			if g.obstacles.any(func(block: Rect2) -> bool: return block.grow(36).has_point(at)):
				continue
			if layout.ROAD_RECTS.any(func(road: Rect2) -> bool: return road.grow(35).has_point(at)):
				continue
			if layout.SAND_LANES.any(func(path: Array) -> bool: return layout.desert_decor.near_path(path,at,24.0)):
				continue
			ground_details.append(at)

func sprite(g: Node, kind: String, at: Vector2, width: float, view: Rect2, tint: Color = Color.WHITE) -> bool:
	if atlas == null or not REGIONS.has(kind):
		return false
	var source: Rect2 = REGIONS[kind]
	var size := source.size * (width/source.size.x)
	var target := Rect2(at-Vector2(size.x*0.5,size.y),size)
	if view.intersects(target):
		g.draw_texture_rect_region(atlas,target,source,tint)
	return true

func draw(g: Node, layout: RefCounted, item: Dictionary) -> void:
	var view: Rect2 = layout.left_art.viewport(g)
	if not view.grow(120).has_point(item.at):
		return
	if sprite(g,item.sprite,item.at,item.width,view):
		return
	if item.sprite == "wheel":
		layout.left_art.home_detail(g,"wheel",item.at,item.width)
	else:
		layout.desert_decor.draw(g,item,view)

func sand(g: Node, art: RefCounted) -> void:
	var view: Rect2 = art.viewport(g)
	for at in ground_details:
		if not view.grow(42).has_point(at):
			continue
		var color := Color(0.57,0.36,0.20,0.23)
		for i in range(5):
			var shift := Vector2(posmod(int(at.x)+i*13,37)-18,posmod(int(at.y)+i*17,23)-11)
			var p: Vector2 = at+shift
			g.draw_line(p,p+Vector2(3+posmod(i*5+int(at.x),9),-2),color,1.5,true)
		if posmod(int(at.x+at.y),7) < 3:
			sprite(g,"succulent",at,19.0+posmod(int(at.x),12),view,Color(1.0,0.95,0.86,0.82))

func escarpment(g: Node, art: RefCounted, bank: Rect2) -> void:
	var view: Rect2 = art.viewport(g)
	if not bank.grow(150).intersects(view):
		return
	var horizontal := bank.size.x > bank.size.y
	var span := bank.size.x if horizontal else bank.size.y
	var cursor := 30.0
	var index := 0
	while cursor < span-12.0:
		var variation := float(posmod(index*31+int(bank.position.x),61))
		var at := bank.position+Vector2(cursor,bank.size.y*0.80+variation*0.37) if horizontal else bank.position+Vector2(bank.size.x*0.56-variation*0.32,cursor)
		var width := 73.0+variation
		sprite(g,"outcrop" if index%4 != 1 else "succulent",at,width,view,Color(0.96,0.89,0.81))
		if index%3 == 0:
			sprite(g,"succulent",at+Vector2(24,13),width*0.41,view)
		cursor += 61.0+variation*0.85
		index += 1

func plaza_carving(g: Node, art: RefCounted, bounds: Rect2) -> void:
	var center := bounds.get_center()
	var view: Rect2 = art.viewport(g)
	if not view.intersects(Rect2(center-Vector2(184,137),Vector2(368,274))):
		return
	for radius in [154.0,146.0,125.0,35.0,27.0]:
		engrave(g,ellipse(center,radius,0.77))
	for i in range(12):
		var axis := i*TAU/12.0
		var petal := PackedVector2Array()
		for j in range(25):
			var angle := j*TAU/24.0
			var point := Vector2(69.0+46.0*cos(angle),18.0*sin(angle)).rotated(axis)
			petal.append(center+point*Vector2(1.0,0.77))
		engrave(g,petal)
	for i in range(24):
		var angle := i*TAU/24.0
		var spoke := Vector2.from_angle(angle)
		var side := spoke.orthogonal()
		var diamond := PackedVector2Array()
		for point in [spoke*130.0,spoke*137.0+side*5.0,spoke*144.0,spoke*137.0-side*5.0,spoke*130.0]:
			diamond.append(center+point*Vector2(1.0,0.77))
		engrave(g,diamond)

func ellipse(center: Vector2, radius: float, aspect: float) -> PackedVector2Array:
	var outline := PackedVector2Array()
	for i in range(81):
		outline.append(center+Vector2.from_angle(i*TAU/80.0)*Vector2(radius,radius*aspect))
	return outline

func engrave(g: Node, points: PackedVector2Array) -> void:
	var rim := PackedVector2Array()
	for point in points:
		rim.append(point-Vector2(0.7,0.9))
	g.draw_polyline(points,Color(0.35,0.23,0.13,0.38),1.8,true)
	g.draw_polyline(rim,Color(1.0,0.88,0.65,0.67),1.1,true)

func bridge(g: Node, art: RefCounted, span: Rect2) -> void:
	if not art.viewport(g).intersects(span):
		return
	g.draw_rect(span,Color("63422d"))
	for i in range(1,ceili(span.size.x/10.0)):
		var x := span.position.x+i*10.0
		var strip := Rect2(x,span.position.y+5,minf(9.5,span.end.x-x),span.size.y-10)
		var grain := posmod(i*13,9)
		g.draw_rect(strip,Color("a87243").lightened(grain*0.017))
		g.draw_line(strip.position+Vector2(1,2),Vector2(strip.position.x+1,strip.end.y-2),Color("d9a168"),1.0)
		for y in [strip.position.y+10,strip.end.y-10]:
			g.draw_circle(Vector2(x+4,y),1.4,Color("5f4330"))
	for y in [span.position.y+4,span.end.y-4]:
		g.draw_line(Vector2(span.position.x,y),Vector2(span.end.x,y),Color("4d3224"),8.0)
		g.draw_line(Vector2(span.position.x,y-2),Vector2(span.end.x,y-2),Color("bf8852"),3.0)
		for x in range(int(span.position.x)+10,int(span.end.x),37):
			g.draw_rect(Rect2(x-3,y-7,6,10),Color("64402a"))
			g.draw_rect(Rect2(x-3,y-7,6,3),Color("cf9b63"))
