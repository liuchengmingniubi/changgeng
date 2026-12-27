extends RefCounted
## Painted village exteriors. Plot and wall rectangles still come from world_layout.
const ROOT := "res://assets/art/village_layout_v2/"
const FACADES := {
	3: {"region": Rect2(28, 118, 466, 365), "door": 259.0, "half": 56.0},
	4: {"region": Rect2(519, 138, 484, 344), "door": 605.0, "half": 38.0},
	7: {"region": Rect2(16, 607, 482, 347), "door": 259.0, "half": 55.0},
	17: {"region": Rect2(512, 579, 490, 376), "door": 750.0, "half": 57.0},
	18: {"region": Rect2(1014, 615, 505, 337), "door": 1269.0, "half": 58.0},
}
const ELDER := {"region": Rect2(5, 96, 1914, 615), "door": 1718.0, "half": 110.0}
const WALL_FACE := Rect2(84, 129, 855, 272)
const WALL_CAP := Rect2(314, 546, 124, 382)
const PIER := Rect2(1133, 84, 200, 327)
const GATE := Rect2(711, 502, 679, 468)
const GATE_LEFT_OPEN := 910.0
const GATE_RIGHT_OPEN := 1184.0

var facades: Texture2D
var elder: Texture2D
var walls: Texture2D
var loaded := false


func setup() -> void:
	if loaded:
		return
	loaded = true
	facades = texture("north-south-facades.png")
	elder = texture("elder-hall.png")
	walls = texture("perimeter-walls.png")


func texture(file: String) -> Texture2D:
	var path := ROOT + file
	if ResourceLoader.exists(path, "Texture2D"):
		return load(path)
	var source := Image.load_from_file(path)
	return ImageTexture.create_from_image(source) if source != null and not source.is_empty() else null


static func entry_x(footprint: Rect2, index: int) -> float:
	var data: Dictionary = ELDER if index == 6 else FACADES[index]
	var source: Rect2 = data.region
	return footprint.position.x - 10.0 + (footprint.size.x + 20.0) * (float(data.door) - source.position.x) / source.size.x


static func zhao_porch(footprint: Rect2) -> Vector2:
	return Vector2(entry_x(footprint, 4), footprint.end.y + 24.0)


func has_house(index: int) -> bool:
	return elder != null if index == 6 else facades != null and FACADES.has(index)


static func house_target(footprint: Rect2,index: int) -> Rect2:
	var source: Rect2 = (ELDER if index==6 else FACADES[index]).region
	var width := footprint.size.x+20.0
	var height := width/source.size.aspect()
	return Rect2(footprint.position.x-10.0,footprint.end.y+12.0-height,width,height)


func house(g: Node, footprint: Rect2, index: int, _entry: Vector2) -> bool:
	if not has_house(index):
		return false
	var data: Dictionary = ELDER if index == 6 else FACADES[index]
	var atlas := elder if index == 6 else facades
	var source: Rect2 = data.region
	var target := house_target(footprint,index)
	g.world_layout.home_reference.draw_neighbor(g,atlas,target,source)
	return true


func boundary(g: Node, bounds: Array, art: RefCounted) -> bool:
	if walls == null:
		return false
	var north: Rect2 = bounds[0]
	var west: Rect2 = bounds[1]
	var east: Rect2 = bounds[2]
	var upper_bastion: Rect2 = bounds[3]
	var lower_bastion: Rect2 = bounds[4]
	var southwest: Rect2 = bounds[5]
	var southeast: Rect2 = bounds[6]
	var view: Rect2 = art.viewport(g)
	# Dark stone on the inaccessible crowns keeps the battlement edge distinct from the road.
	for mass in [upper_bastion, lower_bastion, southwest, southeast]:
		art.surface(g, mass, art.paving, 140.0, Color("8a8073"))
	for side in [west, east]:
		wall_cap(g, side, view)
	for bastion in [upper_bastion, lower_bastion]:
		var cap := Rect2(bastion.position, Vector2(34.0, bastion.size.y))
		wall_cap(g, cap, view)
		var end_y: float = bastion.end.y if bastion == upper_bastion else bastion.position.y + 39.0
		wall_face(g, bastion.position.x, bastion.size.x, end_y, view)
		pier(g, Vector2(bastion.position.x + 17.0, end_y), 37.0, view)
		pier(g, Vector2(bastion.end.x - 19.0, end_y), 37.0, view)
	wall_face(g, north.position.x, north.size.x, north.end.y, view, north.size.y)
	for side in [southwest, southeast]:
		wall_face(g, side.position.x, side.size.x, side.position.y + 35.0, view)
		pier(g, Vector2(side.position.x + 18.0, side.position.y + 36.0), 34.0, view)
		pier(g, Vector2(side.end.x - 18.0, side.position.y + 36.0), 34.0, view)
	pier(g, Vector2(west.get_center().x, north.end.y), 38.0, view)
	pier(g, Vector2(east.get_center().x, north.end.y), 38.0, view)
	return true


func wall_cap(g: Node, span: Rect2, view: Rect2) -> void:
	if span.intersects(view):
		g.draw_rect(span.grow(-1.0), Color("4d3c31"))
		run(g, span, WALL_CAP, view, false, 108.0)


func wall_face(g: Node, x: float, width: float, floor_y: float, view: Rect2, height: float = 49.0) -> void:
	var face := Rect2(x, floor_y - height, width, height)
	if face.grow(7.0).intersects(view):
		g.draw_rect(Rect2(x, floor_y, width, 7.0), Color(0.20, 0.15, 0.10, 0.17))
		run(g, face, WALL_FACE, view, true, 155.0)


func run(g: Node, span: Rect2, source: Rect2, view: Rect2, horizontal: bool, repeat: float) -> void:
	if not span.intersects(view):
		return
	var axis := 0 if horizontal else 1
	var start := maxi(0, floori((view.position[axis] - span.position[axis]) / repeat))
	var finish := mini(ceili(span.size[axis] / repeat), ceili((view.end[axis] - span.position[axis]) / repeat))
	for i in range(start, finish):
		var at := span
		at.position[axis] += i * repeat
		at.size[axis] = minf(repeat, span.end[axis] - at.position[axis])
		var tile := source
		tile.size[axis] *= at.size[axis] / repeat
		g.draw_texture_rect_region(walls, at, tile)


func pier(g: Node, foot: Vector2, width: float, view: Rect2) -> void:
	var height := width / PIER.size.aspect()
	var at := Rect2(foot.x - width * 0.5, foot.y - height, width, height)
	if at.intersects(view):
		g.draw_texture_rect_region(walls, at, PIER)


func gate(g: Node, opening: Rect2, view: Rect2) -> void:
	if walls == null:
		return
	var arch := Rect2(opening.position.x - 58.0, opening.position.y - 99.0, opening.size.x + 116.0, 139.0)
	if not arch.intersects(view):
		return
	# Repeat roof tiles beside the crest so the roof spans the passage at the same tile scale.
	var center := opening.get_center().x
	var left := opening.position.x - 2.0
	var right := opening.end.x + 2.0
	var from_x := [GATE.position.x, GATE_LEFT_OPEN, 945.0, 945.0, 945.0, 1009.0, 1090.0, 1090.0, 1090.0, 1154.0]
	var to_x := [arch.position.x, left, left + 15.0, left + 46.0, left + 77.0, center - 14.0, center + 14.0, right - 77.0, right - 46.0, right - 15.0]
	var widths := [GATE_LEFT_OPEN - GATE.position.x, 35.0, 64.0, 64.0, 64.0, 81.0, 64.0, 64.0, 64.0, GATE_RIGHT_OPEN - 1154.0]
	for i in range(to_x.size()):
		var next_x: float = to_x[i + 1] if i + 1 < to_x.size() else right
		var section := Rect2(from_x[i], GATE.position.y, widths[i], GATE.size.y)
		var at := Rect2(to_x[i], arch.position.y, next_x - to_x[i], arch.size.y)
		g.draw_texture_rect_region(walls, at, section)
	var right_wing := Rect2(GATE_RIGHT_OPEN, GATE.position.y, GATE.end.x - GATE_RIGHT_OPEN, GATE.size.y)
	g.draw_texture_rect_region(walls, Rect2(right, arch.position.y, arch.end.x - right, arch.size.y), right_wing)
