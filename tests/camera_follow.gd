extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	# No scene setup: exercise the production camera without input, UI or saves.
	var game = load("res://main.gd").new()
	game.scene_id = "village"
	var target := Vector2(100.25, 75.5)
	game.player = target + Vector2(640, 400)
	var one_second: Array[Vector2] = []
	for fps in [30, 60, 120]:
		game.camera_offset = Vector2.ZERO
		for frame in range(fps * 3):
			game.update_camera(false, 1.0 / float(fps))
			if frame == fps - 1:
				one_second.append(game.camera_offset)
		assert(game.camera_offset.distance_to(target) < 0.001, "Camera must settle without a rounding dead zone")
		assert(game.position.is_equal_approx(-game.camera_offset), "World transform must use the same camera state")
	for position_after_second in one_second:
		assert(position_after_second.distance_to(one_second[0]) < 0.001, "Equal elapsed time must give equal tracking across frame rates")
	game.update_camera(true)
	assert(game.camera_offset.is_equal_approx(target), "Snap must keep fractional targets exact")
	game.player += Vector2(0.125, 0.125)
	game.update_camera(false, 1.0 / 120.0)
	assert(game.camera_offset.x > target.x and game.camera_offset.y > target.y, "Small movement must not be rounded away")
	var limits: Rect2 = game.world_layout.WORLD_RECT
	game.player = limits.position - Vector2(1000, 1000)
	game.update_camera(true)
	assert(game.camera_offset.is_equal_approx(limits.position), "Village minimum bounds")
	game.player = limits.end + Vector2(1000, 1000)
	game.update_camera(true)
	assert(game.camera_offset.is_equal_approx(limits.end - Vector2(1280, 800)), "Village maximum bounds")
	game.scene_id = "field"
	game.player = Vector2(100000, 100000)
	game.update_camera(true)
	assert(game.camera_offset.is_equal_approx(game.frontier.SIZES.field - Vector2(1280, 800)), "Frontier maximum bounds")
	game.player = Vector2(-1000, -1000)
	game.update_camera(true)
	assert(game.camera_offset.is_equal_approx(Vector2.ZERO), "Frontier minimum bounds")
	game.scene_id = "home"
	game.update_camera(true)
	assert(game.camera_offset.is_equal_approx(Vector2.ZERO), "Fixed room camera")
	game.free()
	print("PASS: smooth camera convergence, frame-rate independence, subpixel tracking, snap and scene bounds")
	quit()
