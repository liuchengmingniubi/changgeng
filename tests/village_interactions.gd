extends SceneTree

const VillageMap = preload("res://village_map.gd")
const ROOMS := {
	0:"home", 1:"home_farmer", 6:"home_elder", 8:"home_innkeeper", 9:"home_merchant",
	10:"home_smith", 11:"home_leather", 12:"home_potter", 14:"clinic", 16:"home_embroiderer"
}

func _initialize() -> void:
	call_deferred("run")

func press_f(g: Node) -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_F
	key.pressed = true
	g._unhandled_input(key)

func approach(g: Node, point: Vector2, expected: String) -> String:
	g.player = point
	assert(not g.blocked(point), "Blocked at " + expected + " " + str(point))
	var actor: Dictionary = g.nearest()
	assert(actor.get("id","") == expected, "Expected " + expected + ", got " + str(actor))
	return g.interaction_prompt(actor)

func run() -> void:
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	while g.dialogue_panel.visible: g.next_dialog()
	g.time_minutes = 600
	g.step = 11
	g.flags.training_done = true
	g.scene_id = "village"
	g.setup_scene()
	var layout = g.world_layout
	var map := VillageMap.new()
	root.add_child(map)
	for i in range(g.HOUSE_DATA.size()):
		var plot: Rect2 = layout.house_footprint(i,g.HOUSE_DATA[i][1])
		var name_at_door: String = g.HOUSE_DATA[i][0]
		var point: Vector2 = layout.door(i)
		if i == 4: point = layout.Architecture.zhao_porch(plot)*layout.SCALE
		for at in [plot.get_center(), plot.end-Vector2(2,2), point/layout.SCALE]:
			assert(map._get_tooltip(map.map_point(at)).ends_with(name_at_door), "Map mismatch " + name_at_door)
		var action := approach(g, point, "home" if i == 0 else "house_"+str(i))
		assert(g.blocked(plot.get_center()*layout.SCALE), "No wall collision " + name_at_door)
		press_f(g)
		if ROOMS.has(i):
			assert(action.contains("进入"), action)
			while g.transition: await process_frame
			assert(g.scene_id == ROOMS[i] and not g.blocked(g.player), name_at_door)
			var exit_id: String = {"home":"exit","clinic":"clinic_exit"}.get(g.scene_id,"resident_exit")
			approach(g,g.Interiors.exit_at(g.scene_id),exit_id)
			press_f(g)
			while g.transition: await process_frame
			assert(g.scene_id == "village" and not g.blocked(g.player) and g.player.distance_to(point) <= 32, name_at_door)
		else:
			assert(action.contains("查看门前") and g.dialogue_panel.visible and g.name_label.text == name_at_door, action)
			while g.dialogue_panel.visible: g.next_dialog()
	map.queue_free()
	# Accept at the new board and check the same contract cannot be taken twice.
	g.level = 6
	var job := {"id":"c02","uid":531,"status":"posted","deadline":g.commissions.now(g)+4320,"progress":{},"rewards":{}}
	g.commissions.set_slot(g.commissions.data(g),0,job)
	for id in ["north_board","commission_board","well","garden_storage"]:
		var matches: Array = g.actors.filter(func(a): return a.id == id)
		assert(matches.size() == 1, id)
		if id == "well": g.farming.water = 0
		var action := approach(g, matches[0].pos, id)
		press_f(g)
		if id == "well":
			assert(action.contains("补充") and g.farming.water == 12)
		else:
			assert(g.modal.visible, "No panel for "+id)
			if id.ends_with("board"): assert(g.commissions.near_board(g))
			if id == "north_board":
				assert(g.commissions.accept(g,0,531))
			elif id == "commission_board":
				assert(g.commissions.slot(g,0).status == "active" and not g.commissions.accept(g,0,531))
			g.modal.hide()
	var box: Rect2 = layout.HOME_STORAGE
	for x in [box.position.x,box.end.x]:
		approach(g,Vector2(x,box.end.y+14)*layout.SCALE,"garden_storage")
	for i in range(15):
		var action := approach(g,g.farming.plots[i].pos,"farm_"+str(i))
		assert(action.count("F")==1 and not g.commissions.near_board(g))
		assert(not g.nearby_targets().any(func(a): return a.id=="garden_storage"))
	g.time_minutes = 1380
	var closed := approach(g,layout.door(11),"house_11")
	press_f(g)
	assert(closed.contains("已打烊") and g.name_label.text == "已打烊" and g.dialogue_panel.visible)
	print("PASS 19 map footprints and door prompts, 10 return trips, 9 exterior dialogues, closed shop, both boards, well, garden chest and 15 plots")
	g.queue_free()
	await process_frame
	quit()
