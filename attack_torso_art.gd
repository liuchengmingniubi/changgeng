extends RefCounted

const FREE_ARM := [
	[Vector2(8,-38),Vector2(13,-38),Vector2(20,-33),Vector2(23,-24),Vector2(20,-18),Vector2(15,-17),Vector2(12,-22),Vector2(11,-29)],
	[Vector2(-10,-37),Vector2(-7,-34),Vector2(-11,-28),Vector2(-12,-23),Vector2(-15,-20),Vector2(-19,-22),Vector2(-19,-29),Vector2(-15,-33)],
	[Vector2(7,-37),Vector2(11,-36),Vector2(16,-32),Vector2(18,-26),Vector2(17,-21),Vector2(13,-20),Vector2(10,-24),Vector2(10,-30)],
	[Vector2(8,-38),Vector2(13,-38),Vector2(18,-34),Vector2(20,-25),Vector2(18,-20),Vector2(14,-20),Vector2(11,-24),Vector2(11,-31)],
]
const WEAPON_ARM := [
	[Vector2(-9,-38),Vector2(-14,-38),Vector2(-20,-34),Vector2(-23,-23),Vector2(-20,-18),Vector2(-15,-17),Vector2(-12,-22),Vector2(-11,-29)],
	[Vector2(1,-38),Vector2(7,-37),Vector2(13,-31),Vector2(16,-23),Vector2(15,-18),Vector2(7,-16),Vector2(0,-20),Vector2(0,-28)],
	[Vector2(-1,-38),Vector2(-7,-37),Vector2(-13,-32),Vector2(-16,-23),Vector2(-14,-18),Vector2(-7,-17),Vector2(0,-20),Vector2(0,-28)],
	[Vector2(-8,-38),Vector2(-13,-38),Vector2(-20,-34),Vector2(-22,-25),Vector2(-19,-19),Vector2(-14,-18),Vector2(-11,-23),Vector2(-8,-30)],
]

const WAIST_EDGES := [Vector2i(-13,13),Vector2i(-12,9),Vector2i(-9,13),Vector2i(-12,13)]

static func detach_arms(body: Image, foot: Vector2i, direction: int, keep_free_arm: bool, chest: Image, chest_origin: Vector2i) -> void:
	var standing: Image = body.duplicate()
	var weapon_arm := PackedVector2Array(WEAPON_ARM[direction])
	var free_arm := PackedVector2Array(FREE_ARM[direction])
	var edges: Vector2i = WAIST_EDGES[direction]
	var plate_bounds := Rect2i(chest_origin,chest.get_size()) if chest != null else Rect2i()
	for y in range(-38,-11):
		for x in range(-23,23):
			var local := Vector2i(x,y)
			var sample := Vector2(local)+Vector2(0.5,0.5)
			var free := Geometry2D.is_point_in_polygon(sample,free_arm)
			if free and keep_free_arm:
				continue
			var moving := free or Geometry2D.is_point_in_polygon(sample,weapon_arm)
			var point := foot+local
			var original := standing.get_pixelv(point)
			var waist_core := y >= -29 and x >= -6 and x < 6
			if not moving and (not waist_core or original.a >= 0.96):
				continue
			var repair := Color.TRANSPARENT
			# The profile artwork includes a cuff on the lower half of the chest crop.
			if moving and plate_bounds.has_point(local) and (direction in [0,3] or y < -32):
				repair = chest.get_pixelv(local-chest_origin)
			var inside := x >= edges.x and x <= edges.y
			if repair.a < 1.0 and inside:
				var cloth := clothing_at(standing,foot,y,x,direction,weapon_arm,free_arm)
				repair = cloth.blend(repair)
			body.set_pixelv(point,repair)

static func clothing_at(standing: Image, foot: Vector2i, y: int, x: int, direction: int, weapon_arm: PackedVector2Array, free_arm: PackedVector2Array) -> Color:
	# Continue the belt and skirt trim from the same row of the original costume.
	var start := x
	if direction in [1,2] and y >= -32:
		var opposite := -1 if x > 0 or (x == 0 and direction == 1) else 1
		start = opposite*clampi(absi(x),3,8)
	for offset in range(18):
		var candidate := start+offset*(-1 if start >= 0 else 1)
		if absi(candidate) > 12:
			continue
		var sample := Vector2(candidate+0.5,y+0.5)
		if Geometry2D.is_point_in_polygon(sample,weapon_arm) or Geometry2D.is_point_in_polygon(sample,free_arm):
			continue
		var pixel := standing.get_pixelv(foot+Vector2i(candidate,y))
		if pixel.a > 0.9 and pixel.get_luminance() > 0.10:
			pixel.a = 1.0
			return pixel.darkened(0.12 if absi(x) > 8 else 0.0)
	var middle := standing.get_pixelv(foot+Vector2i(0,y))
	middle.a = 1.0
	return middle
