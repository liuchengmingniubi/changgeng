extends RefCounted
## Walk cels use the original atlas colors. The mesh moves the leg pixels
## below their joints while the head, shell, pincers and tail stay anchored.
const FRAMES := 12
const GRID := 9.0
const STANCE := 0.57
const GAITS := {
	"甲壳虫": {
		"stride": 21.0, "reach": 27.0, "lift": 24.0,
		"legs": [
			[Vector2(135,296), Vector2(111,323), Vector2(84,352), 19.0, 0.0],
			[Vector2(193,308), Vector2(160,350), Vector2(138,388), 23.0, 0.5],
			[Vector2(268,296), Vector2(257,346), Vector2(280,389), 22.0, 0.0],
			[Vector2(301,293), Vector2(330,331), Vector2(355,368), 24.0, 0.5],
		],
	},
	"厚甲甲壳虫": {
		"stride": 25.0, "reach": 31.0, "lift": 23.0,
		"legs": [
			[Vector2(648,303), Vector2(602,346), Vector2(565,389), 27.0, 0.0],
			[Vector2(739,297), Vector2(721,347), Vector2(686,407), 29.0, 0.5],
			[Vector2(804,310), Vector2(843,354), Vector2(888,397), 26.0, 0.0],
		],
	},
	"沙蝎": {
		"stride": 24.0, "reach": 28.0, "lift": 26.0,
		"legs": [
			[Vector2(1155,282), Vector2(1116,317), Vector2(1085,370), 21.0, 0.0],
			[Vector2(1195,309), Vector2(1160,352), Vector2(1132,411), 22.0, 0.5],
			[Vector2(1244,323), Vector2(1218,377), Vector2(1224,424), 21.0, 0.0],
			[Vector2(1283,331), Vector2(1280,370), Vector2(1322,411), 23.0, 0.5],
		],
	},
	"岩背蜥": {
		"stride": 35.0, "reach": 35.0, "lift": 25.0,
		"legs": [
			[Vector2(692,753), Vector2(671,801), Vector2(696,836), 27.0, 0.5],
			[Vector2(827,762), Vector2(800,808), Vector2(838,851), 32.0, 0.0],
			[Vector2(884,775), Vector2(890,797), Vector2(932,812), 25.0, 0.5],
		],
	},
	"荒漠狼": {
		"stride": 39.0, "reach": 75.0, "lift": 54.0,
		"legs": [
			[Vector2(647,416), Vector2(535,559), Vector2(548,663), 75.0, 0.0],
			[Vector2(750,449), Vector2(688,560), Vector2(763,650), 69.0, 0.5],
			[Vector2(984,440), Vector2(971,567), Vector2(1000,672), 70.0, 0.5],
			[Vector2(1088,454), Vector2(1093,563), Vector2(1157,651), 69.0, 0.0],
		],
	},
}
var grids: Dictionary = {}
var frames: Dictionary = {}


func frame(kind: String, region: Rect2, pivot: Vector2, atlas_size: Vector2, distance: float) -> ArrayMesh:
	if not GAITS.has(kind):
		return null
	var gait: Dictionary = GAITS[kind]
	var stride_phase := fposmod(distance / float(gait.stride), 1.0)
	var pose := int(stride_phase * FRAMES)
	if not frames.has(kind):
		frames[kind] = {}
		grids[kind] = make_grid(region, pivot, atlas_size, gait.legs)
	var cached: Dictionary = frames[kind]
	if cached.has(pose):
		return cached[pose]
	var grid: Dictionary = grids[kind]
	var shifts := PackedVector2Array()
	for leg in gait.legs:
		shifts.append(leg_shift(float(pose) / FRAMES + float(leg[4]), gait))
	var vertices: PackedVector3Array = grid.vertices.duplicate()
	for index in range(vertices.size()):
		var weight: Vector2 = grid.weights[index]
		var offset := shifts[int(weight.x)] * weight.y / region.size.x
		vertices[index] += Vector3(offset.x, offset.y, 0.0)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = grid.uv
	arrays[Mesh.ARRAY_INDEX] = grid.indices
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	cached[pose] = result
	return result


func leg_shift(phase: float, gait: Dictionary) -> Vector2:
	phase = fposmod(phase, 1.0)
	if phase < STANCE:
		return Vector2(lerpf(gait.reach, -gait.reach, phase / STANCE), 0.0)
	var lift_phase := (phase - STANCE) / (1.0 - STANCE)
	return Vector2(lerpf(-gait.reach, gait.reach, lift_phase), -sin(lift_phase * PI) * float(gait.lift))


func make_grid(region: Rect2, pivot: Vector2, atlas_size: Vector2, legs: Array) -> Dictionary:
	var spacing := maxf(GRID, region.size.x / 50.0)
	var columns := ceili(region.size.x / spacing)
	var rows := ceili(region.size.y / spacing)
	var vertices := PackedVector3Array()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	var weights := PackedVector2Array()
	for y in range(rows + 1):
		for x in range(columns + 1):
			var local := Vector2(float(x) / columns, float(y) / rows)
			var point := region.position + region.size * local
			var relative := (local - pivot) * region.size / region.size.x
			vertices.append(Vector3(relative.x, relative.y, 0.0))
			uv.append(point / atlas_size)
			var strongest := Vector2.ZERO
			for leg_index in range(legs.size()):
				var weight := leg_weight(point, legs[leg_index])
				if weight > strongest.y:
					strongest = Vector2(leg_index, weight)
			weights.append(strongest)
			if x < columns and y < rows:
				var index := y * (columns + 1) + x
				var below := index + columns + 1
				indices.append_array(PackedInt32Array([index, index + 1, below, below, index + 1, below + 1]))
	return {"vertices": vertices, "uv": uv, "weights": weights, "indices": indices}


func leg_weight(point: Vector2, leg: Array) -> float:
	var root: Vector2 = leg[0]
	var knee: Vector2 = leg[1]
	var foot: Vector2 = leg[2]
	var width: float = leg[3]
	if point.y <= root.y or point.y > foot.y + 24.0:
		return 0.0
	var center_x := foot.x
	if point.y < knee.y:
		center_x = lerpf(root.x, knee.x, inverse_lerp(root.y, knee.y, point.y))
	elif point.y < foot.y:
		center_x = lerpf(knee.x, foot.x, inverse_lerp(knee.y, foot.y, point.y))
	var edge := 1.0 - smoothstep(width * 0.44, width, absf(point.x - center_x))
	var joint := smoothstep(root.y, lerpf(root.y, foot.y, 0.73), point.y)
	var toe := 1.0 - smoothstep(foot.y + 6.0, foot.y + 24.0, point.y)
	return edge * joint * toe
