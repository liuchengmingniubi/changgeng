extends RefCounted
## NPC room art, collision and anchors share one reference-image coordinate system.
const ROOT := "res://assets/art/npc_interiors/"
const HOME_ROOT := "res://assets/art/home_reference/"
const HOME_ACTIONS := {
	"sleep": ["bed", "休息与保存"],
	"storage": ["chest", "家中储物箱"],
	"letter": ["letter", "父母的遗书"],
	"cooking": ["kitchen", "灶台 · 打开合成大全"],
}
const SIZE := Vector2(1536, 1024)
const SCALE := 0.70
const OFFSET := (Vector2(1280, 800) - SIZE * SCALE) * 0.5
const ROOMS := ["elder", "smith", "doctor", "merchant", "farmer", "innkeeper", "leather", "embroiderer", "potter"]
const WORKSHOPS := {
	12: {"id": "potter", "name": "陶冬生家 · 陶作坊"},
	16: {"id": "embroiderer", "name": "郑绣娘家 · 织绣间"},
}
static var layouts: Dictionary = {}
var active_id := ""
var room: Dictionary = {}
var texture: Texture2D

static func point(values: Array) -> Vector2:
	return Vector2(float(values[0]), float(values[1]))

static func box(values: Array) -> Rect2:
	return Rect2(OFFSET + point(values) * SCALE, Vector2(float(values[2]), float(values[3])) * SCALE)

static func mesh(points: Array) -> Dictionary:
	var vertices := PackedVector2Array()
	var uv := PackedVector2Array()
	for raw in points:
		var at := point(raw)
		vertices.append(OFFSET + at * SCALE)
		uv.append(at / SIZE)
	return {"vertices": vertices, "uv": uv}

static func room_id(scene: String) -> String:
	if scene == "home":
		return scene
	if scene == "clinic":
		return "doctor"
	var id := scene.trim_prefix("home_")
	return id if scene.begins_with("home_") and id in ROOMS else ""

static func layout_for(scene: String) -> Dictionary:
	var id := room_id(scene)
	if id.is_empty():
		return {}
	if layouts.has(id):
		return layouts[id]
	var path := HOME_ROOT + "layout.json" if id == "home" else ROOT + "layouts/" + id + ".json"
	var raw = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not raw is Dictionary:
		return {}
	var bounds := box(raw.bounds).grow(-float(raw.foot_radius) * SCALE)
	var exit := box(raw.exit).get_center()
	var solids: Array[Rect2] = []
	var furniture: Array[Dictionary] = []
	var front: Array[Dictionary] = []
	var exhibits: Array[Dictionary] = []
	var anchors: Dictionary = {}
	var home_targets: Array = []
	var spawn := OFFSET + point(raw.spawn) * SCALE
	var rest := spawn + Vector2(34, -25)
	var has_bed := false
	for object in raw.objects:
		if object.get("solid", true):
			solids.append(box(object.footprint))
		var layer := mesh(object.polygon)
		layer["sort"] = OFFSET.y + float(object.sort) * SCALE
		furniture.append(layer)
		if object.has("interaction"):
			var at := OFFSET + point(object.interaction) * SCALE
			anchors[object.name] = at
			if not has_bed and (str(object.name).begins_with("床") or object.name == "病床一"):
				rest = at
				has_bed = true
			var action: String = object.get("action", "")
			if id == "home" and HOME_ACTIONS.has(action):
				var target: Array = HOME_ACTIONS[action]
				home_targets.append({"id": target[0], "name": target[1], "pos": at})
			if object.has("detail"):
				exhibits.append({"id": "room_item_" + str(object.id), "name": object.name, "pos": at, "detail": object.detail})
	for barrier in raw.get("barriers", []):
		solids.append(box(barrier))
	for wall in raw.front_walls:
		front.append(mesh(wall))
	var art_root: String = raw.get("art_root", HOME_ROOT if id == "home" else ROOT)
	var data := {"texture": art_root + str(raw.texture), "bounds": bounds, "spawn": spawn, "exit": exit,
		"solids": solids, "furniture": furniture, "front": front,
		"anchors": anchors, "rest": rest, "exhibits": exhibits, "home_targets": home_targets}
	layouts[id] = data
	return data

static func entry(scene: String) -> Vector2:
	return layout_for(scene).get("spawn", Vector2(640, 580))

static func exit_at(scene: String) -> Vector2:
	return layout_for(scene).get("exit", Vector2(640, 615))

static func rest_at(scene: String) -> Vector2:
	return layout_for(scene).get("rest", Vector2(700, 410))

func enter(scene: String) -> void:
	var id := room_id(scene)
	if id == active_id:
		return
	active_id = id
	room = {}
	texture = null
	var layout := layout_for(scene)
	if layout.is_empty():
		return
	var image := Image.load_from_file(str(layout.texture))
	if image != null:
		texture = ImageTexture.create_from_image(image)
		room = layout

func actors(scene: String) -> Array:
	if scene == "home":
		var targets: Array = room.home_targets.duplicate()
		targets.append({"id": "exit", "name": "出门", "pos": room.exit})
		return targets
	if scene == "clinic":
		return [
			{"id": "clinic_exit", "name": "离开医馆", "pos": room.exit},
			{"id": "clinic_bed", "name": "医馆床铺", "pos": room.anchors["病床一"]},
			{"id": "clinic_treatment", "name": "请许素问治疗", "pos": room.anchors["诊桌"]},
		]
	var result := [{"id": "resident_exit", "name": "返回村庄", "pos": room.exit}]
	result.append_array(room.exhibits)
	return result

func draw_ground(canvas: Node) -> bool:
	if texture == null:
		return false
	canvas.draw_rect(Rect2(0, 0, 1280, 800), Color("161311"))
	canvas.draw_texture_rect(texture, Rect2(OFFSET, SIZE * SCALE), false)
	return true

func draw_atmosphere(canvas: Node2D, elapsed: float) -> void:
	if active_id == "home" and texture != null:
		canvas.draw_set_transform(OFFSET, 0.0, Vector2.ONE * SCALE)
		preload("res://home_art_finish.gd").atmosphere(canvas, elapsed)
		canvas.draw_set_transform(Vector2.ZERO)

func draw_mesh(canvas: Node, layer: Dictionary) -> void:
	canvas.draw_polygon(layer.vertices, PackedColorArray([Color.WHITE]), layer.uv, texture)
