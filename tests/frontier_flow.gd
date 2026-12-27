extends SceneTree
func _initialize() -> void: call_deferred("run")
func reachable(g: Node,start: Vector2,goal: Vector2) -> bool:
	var queue: Array=[Vector2i(roundi(start.x/20),roundi(start.y/20))]
	var seen: Dictionary={queue[0]:true}
	var index:=0
	while index<queue.size():
		var cell: Vector2i=queue[index]
		index+=1
		var p:=Vector2(cell)*20
		if p.distance_to(goal)<60: return true
		for offset in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var next: Vector2i=cell+offset
			var point:=Vector2(next)*20
			if not seen.has(next) and g.movement_bounds().has_point(point) and not g.blocked(point):
				seen[next]=true
				queue.append(next)
	return false
func close_dialog(g: Node) -> void:
	while g.dialogue_panel.visible: g.next_dialog()
func run() -> void:
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	close_dialog(g)
	g.flags={"field_tutorial":true}
	g.step=11
	for id in ["wall","barracks","field"]:
		g.scene_id=id
		g.player={"wall":Vector2(200,825),"barracks":Vector2(990,350),"field":Vector2(550,805)}[id]
		g.setup_scene()
		assert(g.world_layout!=null,"native layered scene renderer exists")
		for actor in g.actors:
			assert(reachable(g,g.player,actor.pos),"unreachable "+id+"/"+actor.id)
		g.player=Vector2(1200,850)
		g.update_camera(true)
		assert(g.camera_offset.x>0 and g.camera_offset.y>0,"outdoor tracking")
	g.scene_id="barracks"
	g.player=Vector2(500,1000)
	g.setup_scene()
	var fixed: Vector2=g.camera_offset
	g.player=Vector2(700,1020)
	g.update_camera(true)
	assert(g.camera_offset==fixed,"bedroom camera fixed")
	g.scene_id="home"
	g.update_camera(true)
	assert(g.camera_offset==Vector2.ZERO)
	g.scene_id="wall"
	g.step=8
	g.grant_enlistment_gear()
	g.equipment.wear("破旧铁甲",g)
	g.frontier.begin_training(g)
	await create_timer(.65).timeout
	close_dialog(g)
	assert(g.scene_id == "desert_road" and g.combat.enemies.size() == 3)
	for enemy in g.combat.enemies:
		assert(not g.combat.present(enemy, g.scene_id))
	g.interact("road_to_field")
	await create_timer(.75).timeout
	close_dialog(g)
	assert(g.scene_id=="field" and g.combat.enemies.size()==3)
	g.swing_power=999
	for enemy in g.combat.enemies:
		assert(enemy.kind=="甲壳虫")
		g.combat.hit_enemy(enemy,g)
		close_dialog(g)
	assert(g.step==9 and g.flags.training_kills==3)
	g.save_game()
	g.load_game()
	assert(g.flags.training_done and g.step==9)
	assert(g.camera_offset.x>=0)
	var habitats := {"沙蝎": 0, "蝙蝠": 0, "岩背蜥": 0, "荒漠狼": 0}
	for enemy in g.combat.enemies:
		if habitats.has(enemy.kind):
			habitats[enemy.kind] += 1
			var habitat: String = g.combat.habitat(enemy.kind)
			g.scene_id = habitat
			g.setup_scene()
			var start := Vector2(240, 960) if habitat == "field" else Vector2(240, 1080)
			assert(not g.blocked(enemy.home) and reachable(g, start, enemy.home), "Monster spawn must be reachable")
	for kind in habitats:
		assert(habitats[kind] == 2, "Missing field population: " + kind)
	assert(reachable(g, Vector2(240, 1080), g.frontier.CAVE_APPROACH))
	g.scene_id = "field"
	g.setup_scene()
	var new_enemy: Dictionary = g.combat.enemies.filter(func(e: Dictionary): return e.kind == "沙蝎")[0]
	var enemy_id: int = new_enemy.id
	g.swing_power = 999
	g.combat.hit_enemy(new_enemy, g)
	assert(new_enemy.hp <= 0 and g.combat.loot.back().materials.has("蝎壳"))
	assert(g.flags.training_kills == 3 and g.flags.beetle_kills == 3)
	g.save_game()
	g.load_game()
	assert(g.combat.enemies.filter(func(e: Dictionary): return e.id == enemy_id)[0].hp == 0)
	assert(g.combat.loot.any(func(drop: Dictionary): return drop.materials.has("蝎壳")))
	var old_save: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(g.SAVE))
	old_save.map_revision = 4
	old_save.player = [900, 120]
	old_save.combat.loot[0].pos = [900, 120]
	var output := FileAccess.open(g.SAVE, FileAccess.WRITE)
	output.store_string(JSON.stringify(old_save))
	output.close()
	g.load_game()
	assert(g.player == g.frontier.FIELD_ARRIVAL and not g.blocked(g.player))
	assert(not g.blocked(g.combat.loot[0].pos), "Old loot must stay reachable after the cliffs move")
	assert(g.combat.enemies.filter(func(e: Dictionary): return e.id == enemy_id)[0].hp == 0)
	old_save.map_revision = 6
	old_save.scene = "desert_road"
	old_save.player = [3265, 800]
	output = FileAccess.open(g.SAVE, FileAccess.WRITE)
	output.store_string(JSON.stringify(old_save))
	output.close()
	g.load_game()
	assert(g.scene_id == "desert_road" and not g.blocked(g.player))
	assert(g.player.x > 2300 and g.player.x < g.frontier.ROAD_EAST.x)
	g.scene_id = "desert_deep"
	g.flags["patrol_active"] = true
	g.npc_life.live.scout.scene = "desert_deep"
	g.setup_scene()
	assert(g.npc_life.live.scout.scene == "wall")
	assert(not g.actors.any(func(a: Dictionary): return a.id == "scout"))
	print("PASS: frontier routes, three-kill training, four habitats, cave approach, loot and map migration")
	quit()
