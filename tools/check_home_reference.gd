extends SceneTree
## Standalone geometry contract for WB; no player save writes.
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var scene = load("res://previews/home_reference_preview.gd").new()
	root.add_child(scene)
	scene.set_process(false)
	assert(not scene.blocked(scene.pos), "Spawn must be clear")
	# Flood fill uses the same swept collision as the playable scene.
	var start := Vector2(760, 810)
	var queue: Array[Vector2] = [start]
	var seen := {start: true}
	var cursor := 0
	while cursor < queue.size():
		var p: Vector2 = queue[cursor]
		cursor += 1
		for d in [Vector2(10, 0), Vector2(-10, 0), Vector2(0, 10), Vector2(0, -10)]:
			var next: Vector2 = p + d
			if seen.has(next) or scene.blocked(next): continue
			if scene.sweep_move(p, d).distance_to(next) > 0.01: continue
			seen[next] = true
			queue.append(next)
	for obj in scene.objects:
		var r: Rect2 = scene.rect(obj.footprint)
		assert(scene.blocked(r.get_center()), "Furniture must be solid: " + str(obj.id))
		if not obj.has("interaction"): continue
		var goal: Vector2 = scene.point(obj.interaction)
		assert(not scene.blocked(goal), "Interaction point blocked: " + str(obj.id))
		var reachable := false
		for p in queue:
			if p.distance_to(goal) < 16: reachable = true; break
		assert(reachable, "No route to " + str(obj.id))
		print("REACHABLE ", obj.id, " at ", goal)
	# Long frames cannot tunnel across the tea table or narrow partition.
	var moved: Vector2 = scene.sweep_move(Vector2(1065, 800), Vector2(0, -250))
	assert(moved.y >= 768, "Cannot cross tea table in a long step")
	moved = scene.sweep_move(Vector2(960, 600), Vector2(160, 0))
	assert(moved.distance_to(Vector2(1120, 600)) < 0.01, "Removed partition must not block walking")
	# Confirm visible desk occlusion and front-of-desk ordering use the foot anchor.
	for obj in scene.objects:
		if obj.id == "tea_table":
			assert(590.0 < float(obj.sort) and 790.0 > float(obj.sort))
	scene.pos = Vector2(699, 825)
	assert(scene.nearest_interaction().is_empty(), "Exit must override nearby furniture")
	var requests: Array = []
	scene.interaction_requested.connect(func(action, object_id): requests.append([action, object_id]))
	scene.request_interaction()
	assert(requests == [["exit", "home_exit"]], "F at exit must request exit")
	scene.pos = Vector2(1320, 700)
	assert(scene.nearest_interaction().is_empty(), "Removed side desk must not trigger interaction")
	for obj in scene.objects:
		if not obj.has("interaction"): continue
		scene.pos = scene.point(obj.interaction)
		assert(scene.nearest_interaction().get("id", "") == obj.id, "Anchor must select its own object")
	print("PASS home reference: all interaction routes, solid footprints, swept movement; reachable cells=", queue.size())
	scene.queue_free()
	quit(0)
