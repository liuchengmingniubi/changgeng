extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func close_dialog(g: Node) -> void:
	while g.dialogue_panel.visible:
		g.next_dialog()

func approach(g: Node, id: String) -> bool:
	for actor in g.actors:
		if actor.id != id:
			continue
		var point: Vector2 = actor.pos
		if g.blocked(point) or not g.movement_bounds().has_point(point):
			return false
		g.player = point
		g.interaction_target = ""
		return g.nearby_targets().any(func(a: Dictionary): return a.id == id)
	return false

func cross(g: Node, id: String, destination: String) -> void:
	assert(approach(g, id), "Cannot interact with " + id)
	g.interact(id)
	assert(g.transition, "No transition for " + id)
	while g.transition:
		await process_frame
	close_dialog(g)
	assert(g.scene_id == destination, "Wrong destination for " + id)
	assert(g.movement_bounds().has_point(g.player) and not g.blocked(g.player), "Blocked arrival from " + id)

func local_species(g: Node) -> Array:
	var kinds: Array = []
	for enemy in g.combat.enemies:
		if g.combat.present(enemy, g.scene_id) and not kinds.has(enemy.kind):
			kinds.append(enemy.kind)
	kinds.sort()
	return kinds

func investigate(g: Node, id: String) -> void:
	assert(approach(g, id), "Cannot inspect " + id)
	g.interact(id)
	assert(g.dialogue_panel.visible, "Missing dialogue for " + id)
	close_dialog(g)

func run() -> void:
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	close_dialog(g)
	g.step = 11
	g.flags = {"training_done": true, "training_returned": true, "field_tutorial": true}
	g.time_minutes = 660
	g.scene_id = "wall"
	g.setup_scene()
	await cross(g, "gate", "desert_road")
	assert(local_species(g).is_empty(), "Desert road must stay peaceful")
	await cross(g, "station_entry", "road_station")
	assert(local_species(g).is_empty())
	investigate(g, "station_ledger")
	investigate(g, "station_mark")
	assert(g.flags.get("station_ledger_read", false))
	var read_count: int = g.flags.journal.size()
	investigate(g, "station_ledger")
	assert(g.flags.journal.size() == read_count, "Re-reading the dispatch duplicates the journal")

	# A save from before the new mine clue has the old ledger flag but no mine flag.
	assert(g.save_game())
	g.load_game()
	assert(g.scene_id == "road_station" and g.flags.station_ledger_read)
	assert(not g.flags.has("station_mine_checked"))
	await cross(g, "station_exit", "desert_road")
	await cross(g, "road_to_field", "field")
	var shallow := ["甲壳虫", "厚甲甲壳虫", "沙蝎"]
	shallow.sort()
	assert(local_species(g) == shallow, "Unexpected shallow desert species")
	await cross(g, "field_to_deep", "desert_deep")
	var deep := ["荒漠狼", "蝙蝠", "岩背蜥"]
	deep.sort()
	assert(local_species(g) == deep, "Unexpected deep desert species")
	investigate(g, "field_south")
	assert(g.scene_id == "desert_deep" and not g.transition, "The future southern route must remain closed")
	investigate(g, "field_mine")
	assert(g.flags.get("station_mine_checked", false) and not g.flags.has("station_reported"), "Reporting to Han is optional")
	assert(g.save_game())
	g.load_game()
	assert(g.scene_id == "desert_deep" and g.flags.station_mine_checked)
	var mine_count: int = g.flags.journal.size()
	investigate(g, "field_mine")
	assert(g.flags.journal.size() == mine_count, "Revisiting the mine duplicates the journal")
	investigate(g, "cave_entry")
	assert(int(g.flags.get("search_stage", 0)) == 0, "Visiting early must not skip the search")

	g.flags["search_stage"] = 5
	investigate(g, "cave_entry")
	assert(g.flags.search_stage == 6)
	var cave_count: int = g.flags.journal.size()
	investigate(g, "cave_entry")
	assert(g.flags.journal.size() == cave_count, "The reconnaissance must only be recorded once")
	await cross(g, "deep_to_field", "field")
	await cross(g, "field_to_road", "desert_road")
	await cross(g, "return_gate", "wall")
	investigate(g, "scout")
	assert(g.flags.station_reported)
	investigate(g, "captain")
	assert(g.flags.search_stage == 7)
	await cross(g, "gate", "desert_road")
	await cross(g, "road_to_field", "field")
	await cross(g, "field_to_deep", "desert_deep")
	investigate(g, "cave_entry")
	assert(g.flags.search_stage == 7, "Revisiting the cave must not reopen the finished search")
	print("PASS: frontier round trip, monster habitats, station clue and save, cave completion")
	quit()
