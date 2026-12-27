extends RefCounted

const ROOT := "res://assets/art/npc_style_v3/"
const X_GRID := [0.0, 0.16, 0.32, 0.50, 0.68, 0.84, 1.0]
const Y_GRID := [0.0, 0.50, 0.62, 0.73, 0.84, 0.92, 1.0]
const HEIGHTS := {"smith": 100.0, "captain": 103.0, "soldier": 93.0, "elder": 94.0, "innkeeper": 95.0}
const VIEW := [0, 1, 1, 2]
const FOOT_SWING := [0.0, 1.0, 0.35, -1.0, -0.35]
const FOOT_LIFT := [0.0, 1.0, 5.5, -1.0, -5.5]
const BOB := [0.0, 0.8, -1.6, 0.8, -1.6]

var sprites: Dictionary = {}
var first_texture: Texture2D

func setup() -> void:
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "catalog.json"))
	for file in catalog:
		var image := Image.load_from_file(ROOT + file)
		if image == null:
			continue
		var texture := ImageTexture.create_from_image(image)
		if first_texture == null:
			first_texture = texture
		for id in catalog[file]:
			var data: Dictionary = catalog[file][id]
			var height: float = HEIGHTS.get(id, 96.0)
			var directions := []
			for dir in range(4):
				var source: Array = data.views[VIEW[dir]]
				var region := Rect2(source[0], source[1], source[2], source[3])
				var mirrored: bool = (dir == 1 and not data.profile_left) or (dir == 2 and data.profile_left)
				var poses := []
				for frame in range(5):
					poses.append(make_pose(texture.get_size(), region, height, dir, frame, mirrored))
				directions.append(poses)
			sprites[id] = {"texture": texture, "poses": directions, "height": height}

func make_pose(texture_size: Vector2, region: Rect2, height: float, dir: int, frame: int, mirrored: bool) -> ArrayMesh:
	var size := region.size * height / region.size.y
	var profile := dir in [1, 2]
	var swing: float = FOOT_SWING[frame]
	var lift: float = FOOT_LIFT[frame]
	var bob: float = BOB[frame]
	var vertices := PackedVector2Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var columns := X_GRID.size()
	for y in Y_GRID:
		var foot_weight := smoothstep(0.71, 1.0, y)
		for x in X_GRID:
			var side := clampf((x - 0.5) * 4.0, -1.0, 1.0)
			var forward := (1.0 if dir == 2 else -1.0) if profile else 1.0
			var stride := (4.9 if profile else 1.8) * swing * side * forward
			var raising := maxf(0.0, lift * side)
			var sway := 1.0 * swing * (1.0 - foot_weight)
			var at := Vector2(x - 0.5, y - 1.0) * size
			at += Vector2(sway + stride * foot_weight, bob * (1.0 - foot_weight) - raising * foot_weight)
			vertices.append(at)
			var u: float = 1.0 - x if mirrored else x
			uvs.append((region.position + Vector2(u, y) * region.size) / texture_size)
	for y in range(Y_GRID.size() - 1):
		for x in range(columns - 1):
			var k := y * columns + x
			indices.append_array(PackedInt32Array([k, k + 1, k + columns, k + 1, k + columns + 1, k + columns]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	return mesh

func draw_actor(canvas: Node2D, id: String, foot: Vector2, direction: int, moving: bool, distance: float) -> void:
	var art: Dictionary = sprites.get(id, {})
	if art.is_empty():
		return
	var frame := 1 + posmod(floori(distance / 10.0), 4) if moving else 0
	preload("res://home_art_finish.gd").shadow(canvas, foot, art.height)
	canvas.draw_mesh(art.poses[direction][frame], art.texture, Transform2D(0.0, foot.round()))
