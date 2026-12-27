extends SceneTree
const Interiors = preload("res://npc_interiors.gd")
const CLOSED_POINTS := {
	"home_potter": [Vector2(1048, 686), Vector2(1250, 730), Vector2(1409, 758)],
	"home_elder": [Vector2(139, 649), Vector2(321, 741), Vector2(431, 740)],
	"home_smith": [Vector2(1290, 493), Vector2(1380, 816), Vector2(1267, 683)],
	"clinic": [Vector2(1330, 647), Vector2(1390, 546), Vector2(1145, 717)],
}

func _initialize() -> void:
	call_deferred("run")

func press_f(game: Node, target: String) -> void:
	assert(game.nearby_targets().any(func(actor): return actor.id == target), "Missing reachable target: " + target)
	game.interaction_target = target
	var key := InputEventKey.new()
	key.keycode = KEY_F
	key.pressed = true
	game._unhandled_input(key)

func wait_for_transition(game: Node) -> void:
	while game.transition:
		await process_frame

func walkable(game: Node, at: Vector2) -> bool:
	return game.movement_bounds().has_point(at) and not game.blocked(at)

func reachable_floor(game: Node, start: Vector2) -> Array[Vector2]:
	var seen := {start: true}
	var queue: Array[Vector2] = [start]
	var bounds: Rect2 = game.movement_bounds()
	var i := 0
	while i < queue.size():
		var at := queue[i]
		i += 1
		for step in [Vector2(10, 0), Vector2(-10, 0), Vector2(0, 10), Vector2(0, -10)]:
			var next: Vector2 = at + step
			if not seen.has(next) and walkable(game, next) and (game.sweep_move(at, step, bounds) as Vector2).is_equal_approx(next):
				seen[next] = true
				queue.append(next)
	return queue

func assert_reachable(game: Node, floor: Array[Vector2], at: Vector2, label: String) -> void:
	assert(walkable(game, at), "Blocked anchor: " + label)
	assert(floor.any(func(pos: Vector2): return pos.distance_to(at) < 13.0), "Unreachable anchor: " + label)

func run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	while game.dialogue_panel.visible:
		game.next_dialog()
	game.time_minutes = 600
	game.step = 11
	game.flags.training_done = true
	game.scene_id = "village"
	game.setup_scene()
	var doors := {0: "home", 1: "home_farmer", 6: "home_elder", 8: "home_innkeeper", 9: "home_merchant", 10: "home_smith",
		11: "home_leather", 12: "home_potter", 14: "clinic", 16: "home_embroiderer"}
	for index in doors:
		var target: String = doors[index]
		game.player = game.world_layout.door(index)
		press_f(game, "home" if index == 0 else "house_" + str(index))
		await wait_for_transition(game)
		assert(game.scene_id == target and game.interiors.texture != null, "Room art missing: " + target)
		assert(game.player.is_equal_approx(Interiors.entry(target)) and walkable(game, game.player), "Unsafe doorway: " + target)
		var room: Dictionary = game.interiors.room
		var floor := reachable_floor(game, game.player)
		for raw: Vector2 in CLOSED_POINTS.get(target, []):
			var at := Interiors.OFFSET + raw * Interiors.SCALE
			assert(game.blocked(at), "Still able to walk through the furniture or narrow gap: " + target)
		if target == "home_potter":
			assert_reachable(game, floor, Interiors.OFFSET + Vector2(1178, 796) * Interiors.SCALE, "Potter's rug")
		if target == "home_elder":
			assert_reachable(game, floor, Interiors.OFFSET + Vector2(335, 540) * Interiors.SCALE, "Behind the elder's table")
		if target in ["home_smith", "clinic"]:
			var start: Vector2 = Vector2(997, 627) if target == "home_smith" else Vector2(976, 646)
			start = Interiors.OFFSET + start * Interiors.SCALE
			var stop: Vector2 = game.sweep_move(start, Vector2(240, 0), game.movement_bounds())
			assert(walkable(game, start) and walkable(game, stop) and stop.x < start.x + 65.0, "Crossed the sealed work bay: " + target)
		for at in room.anchors.values():
			assert_reachable(game, floor, at, target)
		for owner in game.npc_life.INDOOR_POSTS:
			if game.npc_life.work_scene(owner) != target:
				continue
			var at: Vector2 = game.npc_life.work_post(owner)
			assert_reachable(game, floor, at, owner + " work counter")
			assert(game.actors.any(func(actor): return actor.id == owner and actor.pos == at))
			assert(game.npc_life.service_open(owner, game))
			if owner == "innkeeper":
				assert(at.is_equal_approx(Interiors.OFFSET + Vector2(744, 411) * Interiors.SCALE))
				game.player = game.npc_life.counter_position()
				assert(game.player.distance_to(at) > 68.0)
				assert(game.gifting.near_npc(owner, game))
				var rest: Vector2 = Interiors.rest_at(target)
				game.npc_life.live.innkeeper = game.npc_life.at_post({"scene": target, "pos": rest, "status": "休息"})
				for step in range(220):
					game.npc_life.tick(0.05, game)
				assert(game.npc_life.live.innkeeper.pos.distance_to(at) < 0.5, "Innkeeper must reach the exact post when the shift begins")
				assert(game.npc_life.live.innkeeper.facing == Vector2.DOWN)
				press_f(game, owner)
				while game.dialogue_panel.visible:
					game.next_dialog()
				assert(game.modal.visible, "Innkeeper must speak to the player from the front of the counter")
				game.modal.hide()
			if owner == "merchant":
				game.player = at
				press_f(game, owner)
				while game.dialogue_panel.visible:
					game.next_dialog()
				assert(game.modal.visible)
				var trade: Button
				for button in game.modal_body.find_children("*", "Button", true, false):
					if button.text == "办正事":
						trade = button
						break
				assert(trade != null)
				trade.pressed.emit()
				assert(game.modal.visible and game.commerce.service_error(game, owner).is_empty())
				game.modal.hide()
		for wall in room.front:
			assert(not Geometry2D.triangulate_polygon(wall.vertices).is_empty(), "Invalid front wall: " + target)
		for prop in room.furniture:
			assert(not Geometry2D.triangulate_polygon(prop.vertices).is_empty(), "Invalid furniture occlusion: " + target)
		for solid in game.obstacles:
			assert(game.blocked(solid.get_center()), "Furniture does not block walking: " + target)
			var approach: Vector2 = Vector2(solid.get_center().x, solid.end.y + 13.0)
			if walkable(game, approach):
				var stop: Vector2 = game.sweep_move(approach, Vector2(0, -solid.size.y - 30.0), game.movement_bounds())
				assert(stop.y >= solid.end.y, "Long step crossed furniture: " + target)
		if target == "home":
			assert(str(room.texture).ends_with("room-table-v3.png"))
			for action in ["chest", "letter", "kitchen", "bed"]:
				var matches: Array = game.actors.filter(func(actor): return actor.id == action)
				assert(matches.size() == 1)
				game.player = matches[0].pos
				press_f(game, action)
				if action in ["chest", "kitchen"]:
					assert(game.modal.visible)
					game.modal.hide()
				elif action == "letter":
					assert(game.dialogue_panel.visible)
					while game.dialogue_panel.visible:
						game.next_dialog()
					assert(game.flags.letter_read)
				else:
					assert(game.dialogue_panel.visible and game.name_label.text == "夜间休息")
					var cancel := InputEventKey.new()
					cancel.keycode = KEY_ESCAPE
					cancel.pressed = true
					game._unhandled_input(cancel)
					assert(not game.dialogue_panel.visible)
			# A position from the old, smaller room can now be outside the walkable floor.
			game.player = Vector2(440, 220)
			assert(game.save_game())
			game.load_game()
			assert(game.scene_id == "home" and game.player.is_equal_approx(Interiors.entry("home")))
		if Interiors.WORKSHOPS.has(index):
			var exhibit: Dictionary = room.exhibits[0]
			game.player = exhibit.pos
			press_f(game, exhibit.id)
			assert(game.dialogue_panel.visible, "Workshop item could not be inspected")
			while game.dialogue_panel.visible:
				game.next_dialog()
			assert(game.save_game())
			game.load_game()
			assert(game.scene_id == target and walkable(game, game.player), "Workshop save did not reopen safely")
		if target == "clinic":
			var treatment: Array = game.actors.filter(func(actor): return actor.id == "clinic_treatment")
			assert(treatment.size() == 1)
			assert_reachable(game, floor, treatment[0].pos, "clinic treatment")
			game.player = Interiors.OFFSET + CLOSED_POINTS.clinic[0] * Interiors.SCALE
			assert(game.save_game())
			game.load_game()
			assert(game.scene_id == target and game.player.is_equal_approx(Interiors.entry(target)), "Legacy save inside the sealed bay must reopen at the door")
		var exit_id: String = {"clinic": "clinic_exit", "home": "exit"}.get(target, "resident_exit")
		var exit_at := Interiors.exit_at(target)
		assert_reachable(game, floor, exit_at, target + " exit")
		game.player = exit_at
		press_f(game, exit_id)
		await wait_for_transition(game)
		assert(game.scene_id == "village" and game.interiors.texture == null and walkable(game, game.player))
		assert(game.player.distance_to(game.world_layout.door(index)) <= 32.0)
	game.time_minutes = 1140
	game.player = game.world_layout.door(9)
	press_f(game, "house_9")
	assert(game.scene_id == "village" and game.dialogue_panel.visible and not game.transition)
	while game.dialogue_panel.visible:
		game.next_dialog()
	game.time_minutes = 360
	game.step = 2
	game.inventory.erase("《材料大全》")
	game.player = game.world_layout.door(10)
	press_f(game, "house_10")
	await wait_for_transition(game)
	assert(game.scene_id == "home_smith")
	assert(game.npc_life.live.smith.status == "等候任务" and not game.npc_life.service_open("smith", game))
	game.player = game.npc_life.work_post("smith")
	press_f(game, "smith")
	assert(game.dialogue_panel.visible)
	while game.dialogue_panel.visible:
		game.next_dialog()
	assert(game.inventory.has("《材料大全》") and game.step == 3)
	print("PASS home and nine furnished NPC rooms, reachable anchors and exits, collision and occlusion, home actions and legacy saves")
	game.queue_free()
	await process_frame
	quit()
