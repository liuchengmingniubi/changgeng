extends SceneTree

const Actor = preload("res://actor_visual.gd")
const Cels = preload("res://hero_attack_frame_data.gd")
const Catalog = preload("res://craft_catalog.gd")
const ItemArt = preload("res://item_art.gd")
const Motion = preload("res://weapon_motion.gd")
const DIRECTIONS := [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP]

class CanvasProbe extends Node:
	var swing_item := ""
	var combo := 1
	var hurt_flash := 0.0
	var source := Rect2()
	var destination := Rect2()
	var sprite_calls := 0
	var contact := Vector2.INF
	var impact_boundary := Vector2.INF

	func draw_texture_rect_region(_texture: Texture2D, dest: Rect2, region: Rect2) -> void:
		source = region
		destination = dest
		sprite_calls += 1

	func draw_set_transform(at: Vector2, _angle: float = 0.0, scale_: Vector2 = Vector2.ONE) -> void:
		if is_equal_approx(scale_.y, 0.56):
			contact = at

	func draw_circle(_at: Vector2, _radius: float, _color: Color) -> void:
		pass

	func draw_arc(at: Vector2, radius: float, _start: float, _end: float, _steps: int, _color: Color, _width: float, _aa: bool) -> void:
		if is_equal_approx(radius, Motion.HAMMER_RADIUS):
			impact_boundary = at

	func draw_rect(_rect: Rect2, _color: Color) -> void:
		pass

	func draw_colored_polygon(points: PackedVector2Array, _color: Color) -> void:
		assert(not Geometry2D.triangulate_polygon(points).is_empty())


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var visual := Actor.new()
	var probe := CanvasProbe.new()
	var foot := Vector2(300, 280)
	assert(Cels.STARTS.spear[visual.attack_frame("spear", Motion.SPEAR_EXTENDED)] == Motion.SPEAR_EXTENDED)
	assert(Cels.STARTS.hammer[visual.attack_frame("hammer", Motion.HAMMER_IMPACT)] == Motion.HAMMER_IMPACT)
	assert(Catalog.WEAPONS.keys().all(func(item): return Cels.SETS.has(item)))
	var total := 0
	for item: String in Cels.SETS:
		probe.swing_item = item
		var spec: Array = Cels.SETS[item]
		assert(visual.locked_attacks.prepare(spec[0],visual.wardrobe_finish))
		var cell: Vector2 = visual.locked_attacks.cell
		var anchor: Vector2 = visual.locked_attacks.anchor
		var atlas: Image = visual.locked_attacks.atlas.get_image()
		if atlas.is_compressed():
			atlas.decompress()
		var combos := 3 if spec[1] == "sword" else 1
		assert(atlas.get_size() == Vector2i(cell * Vector2(Cels.STARTS[spec[1]].size(), 4 * combos)))
		for combo in range(1, combos + 1):
			probe.combo = combo
			var clip: String = Motion.sword_clip(combo) if spec[1] == "sword" else spec[1]
			var times: Array = Cels.STARTS[clip]
			for dir in range(4):
				var previous := PackedByteArray()
				for index in range(times.size()):
					var progress := float(times[index])
					probe.sprite_calls = 0
					probe.contact = Vector2.INF
					probe.impact_boundary = Vector2.INF
					assert(visual.draw_map_attack(probe, foot, dir, progress))
					assert(probe.sprite_calls == 1, "Each pose must render one complete cel")
					assert(probe.destination.position + anchor == foot)
					assert(probe.source.position == Vector2(index, dir + (combo - 1) * 4) * cell)
					var art := atlas.get_region(Rect2i(probe.source))
					assert(art.get_used_rect().size.y >= 78, "Missing body in atlas")
					var pixels := art.get_data()
					assert(pixels != previous, "Adjacent attack drawings must differ")
					previous = pixels
					if spec[1] == "sword":
						var window := Motion.hit_window("剑",combo)
						if progress >= window.x and progress <= window.y:
							var heading := deg_to_rad(Cels.ANGLES[clip][dir][index])
							assert(absf(angle_difference(DIRECTIONS[dir].angle(), heading)) < (0.04 if combo == 2 else 1.08))
					if clip == "spear" and progress >= Motion.SPEAR_EXTENDED and progress <= Motion.SPEAR_RETRACT:
						assert(absf(angle_difference(DIRECTIONS[dir].angle(), deg_to_rad(Cels.ANGLES[clip][dir][index]))) < 0.002)
					if clip == "hammer" and progress >= Motion.HAMMER_IMPACT:
						var forward: Vector2 = DIRECTIONS[dir]
						var weapon: Dictionary = Catalog.WEAPONS[item]
						var center := Motion.impact_center(foot, forward, weapon)
						assert(probe.contact.distance_to(center) <= Motion.HAMMER_RADIUS + 0.1)
						assert(probe.impact_boundary == center)
						assert(Motion.contains(foot, forward, weapon, foot + forward * 85))
						assert(not Motion.contains(foot, forward, weapon, foot + forward * 87))
						assert(Motion.contains(foot, forward, weapon, center + forward.orthogonal() * 33))
						assert(not Motion.contains(foot, forward, weapon, center + forward.orthogonal() * 35))
					total += 1
	var sword: Dictionary = Catalog.WEAPONS["军用旧铁剑"]
	assert(Motion.contains(foot,Vector2.RIGHT,sword,foot+Vector2(75,12),2))
	assert(not Motion.contains(foot,Vector2.RIGHT,sword,foot+Vector2(75,26),2))
	assert(Motion.contains(foot,Vector2.RIGHT,sword,foot+Vector2(75,26),3))
	probe.hurt_flash = 0.25
	assert(visual.draw_map_attack(probe, foot, 0, 0.42))
	assert(visual.locked_attacks.flash_atlas != null)
	probe.free()
	print("PASS %d drawn cels, fixed foot pivot, four directions, hit frames and damage flash" % total)
	quit()
