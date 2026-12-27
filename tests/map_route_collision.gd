extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var g=load("res://main.tscn").instantiate(); root.add_child(g); await process_frame; g.set_process(false)
	while g.dialogue_panel.visible: g.next_dialog()
	g.flags.training_done=true;g.step=11
	g.flags.search_stage = 5
	for scene in ["village","wall","barracks","desert_road","field","desert_deep"]:
		g.scene_id=scene;g.setup_scene()
		var start: Vector2={"village":g.world_layout.HOME_RETURN,"wall":Vector2(200,820),"barracks":Vector2(1000,360),"field":Vector2(240,960),"desert_road":Vector2(240,800),"desert_deep":Vector2(240,1080)}[scene]
		assert(not g.blocked(start))
		var queue: Array[Vector2]=[start];var visited: Dictionary={start:true};var cursor:=0
		while cursor<queue.size():
			var p: Vector2=queue[cursor];cursor+=1
			for d in [Vector2(20,0),Vector2(-20,0),Vector2(0,20),Vector2(0,-20)]:
				var q: Vector2=p+d
				if visited.has(q) or not g.movement_bounds().has_point(q) or g.blocked(q):continue
				if g.sweep_move(p,d,g.movement_bounds()).distance_to(q)>0.01:continue
				visited[q]=true;queue.append(q)
		for actor in g.actors:
			var reached:=false
			for p in queue:
				if p.distance_to(actor.pos)<(38 if str(actor.id).begins_with("farm_") else 68):reached=true;break
			assert(reached,scene+" unreachable actor "+str(actor.id))
		if scene=="village":
			var scale_: float = g.world_layout.SCALE
			var bounds: Rect2 = g.movement_bounds()
			var exit: Vector2 = g.world_layout.SOUTH_EXIT
			var before := (exit-Vector2(0,40))*scale_
			var past := (exit+Vector2(0,30))*scale_
			assert(g.sweep_move(before,past-before,bounds).is_equal_approx(past), "South valley approach is blocked")
			for dx in [-85.0,85.0]:
				assert(g.blocked((exit+Vector2(dx,10))*scale_), "Rock banks must close the sides of the valley exit")
			var zhao: Dictionary = g.actors.filter(func(a: Dictionary): return a.id == "house_4")[0]
			assert(zhao.has("talk_at") and not g.blocked(zhao.talk_at), "Painted porch has no usable approach")
			g.player = zhao.talk_at
			g.interaction_target = ""
			assert(g.nearest().id == "house_4", "The porch does not select the correct house")
			var bridge: Rect2 = g.world_layout.BRIDGE
			var west := Vector2(bridge.position.x+12,bridge.get_center().y)*scale_
			var east := Vector2(bridge.end.x+220,bridge.get_center().y)*scale_
			assert(g.sweep_move(west,east-west,bounds).is_equal_approx(east), "Bridge does not connect to the main street")
			for y in [bridge.position.y-25,bridge.end.y+25]:
				assert(g.blocked(Vector2(g.world_layout.river_x(y),y)*scale_), "The river is fordable outside the bridge")
			var yard: Rect2 = g.world_layout.HOME_YARD
			var yard_path_start := Vector2(g.world_layout.HOME_GATE_X,yard.end.y+35)*scale_
			var yard_path_end := Vector2(g.world_layout.HOME_GATE_X,yard.end.y-44)*scale_
			assert(g.sweep_move(yard_path_start,yard_path_end-yard_path_start,bounds).is_equal_approx(yard_path_end))
			assert(g.blocked(Vector2(yard.position.x+22,yard.end.y-4)*scale_), "The fenced yard has an extra opening")
			check_home_reference(g)
			var plaza: Rect2 = g.world_layout.PLAZA.grow(-116)
			for y in range(int(plaza.position.y),int(plaza.end.y),18):
				for x in range(int(plaza.position.x),int(plaza.end.x),18):
					assert(not g.blocked(Vector2(x,y)*scale_), "A decoration interrupts the open plaza")
			for lane in g.world_layout.ROAD_RECTS:
				var length: float=maxf(lane.size.x,lane.size.y)
				for i in range(int(ceil(length/6.0))+1):
					var t: float=minf(1,float(i)*6/length)
					var p: Vector2=lane.position+(Vector2(lane.size.x*t,lane.size.y*0.5) if lane.size.x>=lane.size.y else Vector2(lane.size.x*0.5,lane.size.y*t))
					assert(not g.blocked(p*g.world_layout.SCALE),"Road center blocked")
		if scene == "wall":
			var west := Vector2(90,825)
			var east := Vector2(1830,825)
			assert(g.sweep_move(west,east-west,g.movement_bounds()).is_equal_approx(east), "The through road in camp is blocked")
			var yard = g.frontier.Yard
			assert(not g.blocked(yard.ROSTER_ACCESS) and not g.blocked(yard.BARRACKS_RETURN))
			g.player=Vector2(yard.BARRACKS_ENTRY.x,825)
			assert(g.sweep_move(g.player,yard.BARRACKS_ENTRY-g.player,g.movement_bounds()).is_equal_approx(yard.BARRACKS_ENTRY))
			for prop in yard.PROPS:
				if prop[0] not in ["dummy","post"]: continue
				assert(g.blocked(prop[1]) and not g.blocked(prop[1]+Vector2(0,60)))
			var dummy: Vector2 = yard.PROPS.filter(func(prop: Array): return prop[0]=="dummy")[0][1]
			g.player=dummy+Vector2(0,55)
			g.facing=Vector2.UP
			g.swing_weapon=g.CraftCatalog.WEAPONS["军用旧铁剑"]
			g.combo=1
			g.combat.serial_hits.clear()
			g.combat.hit_practice_targets(g,"剑")
			assert(g.combat.serial_hits.has(dummy) and not g.combat.numbers.is_empty(),"Training dummy does not show damage")
		if scene == "desert_road":
			var start_at := Vector2(120, 800)
			var end_at: Vector2 = g.frontier.ROAD_EAST
			assert(g.sweep_move(start_at, end_at - start_at, g.movement_bounds()).distance_to(end_at) < 0.01)
			assert(g.sweep_move(end_at, start_at - end_at, g.movement_bounds()).distance_to(start_at) < 0.01)
			assert(g.blocked(Vector2(1800, 560)) and g.blocked(Vector2(1800, 1040)))
			for enemy in g.combat.enemies:
				assert(not g.combat.present(enemy, scene))
		if scene in g.frontier.COMBAT_MAPS:
			for enemy in g.combat.enemies:
				if not g.combat.present(enemy, scene):
					continue
				assert(not g.blocked(enemy.home), "Blocked monster spawn")
				assert((enemy.kind in ["甲壳虫", "厚甲甲壳虫", "沙蝎"]) == (scene == "field"))
		if scene == "desert_deep":
			var south: Vector2 = g.frontier.SOUTH_EXIT
			var end_at := Vector2(south.x, 2110)
			assert(g.sweep_move(south, end_at - south, g.movement_bounds()).distance_to(end_at) < 0.01)
			assert(g.blocked(Vector2(2600, 2070)) and g.blocked(Vector2(3180, 2070)))
			g.player = south
			g.interaction_target = ""
			assert(g.nearest().id == "field_south")
			g.interact("field_south")
			assert(g.scene_id == scene and not g.transition and g.dialogue_panel.visible)
		print("PASS native map route ",scene)
	while g.dialogue_panel.visible: g.next_dialog()
	g.scene_id = "wall"
	g.time_minutes = 600
	g.player = g.frontier.Yard.BARRACKS_ENTRY
	g.setup_scene()
	assert(g.nearest().id=="barracks_entry")
	g.interact("barracks_entry")
	await create_timer(0.7).timeout
	assert(g.scene_id=="barracks" and not g.blocked(g.player))
	g.player=Vector2(990,140)
	assert(g.nearest().id=="barracks_exit")
	g.interact("barracks_exit")
	await create_timer(0.7).timeout
	assert(g.scene_id=="wall" and g.player==g.frontier.Yard.BARRACKS_RETURN and not g.blocked(g.player))
	g.player = Vector2(1830, 825)
	g.setup_scene()
	for crossing in [
		["gate", "desert_road"], ["station_entry", "road_station"], ["station_exit", "desert_road"],
		["road_to_field", "field"],
		["field_to_deep", "desert_deep"], ["deep_to_field", "field"],
		["field_to_road", "desert_road"], ["return_gate", "wall"],
	]:
		var actor: Dictionary = g.actors.filter(func(a: Dictionary): return a.id == crossing[0])[0]
		g.player = actor.pos
		g.interaction_target = actor.id
		assert(g.nearest().id == crossing[0])
		g.interact(g.nearest().id)
		await create_timer(.8).timeout
		while g.dialogue_panel.visible: g.next_dialog()
		assert(g.scene_id == crossing[1] and not g.blocked(g.player) and not g.transition)
		if g.scene_id == "road_station":
			var ledger: Dictionary = g.actors.filter(func(a: Dictionary): return a.id == "station_ledger")[0]
			assert(not g.blocked(ledger.pos))
			g.player = ledger.pos
			assert(g.nearest().id == ledger.id)
			g.interact(ledger.id)
			while g.dialogue_panel.visible: g.next_dialog()
			assert(g.flags.get("station_ledger_read", false))
			var records: int = g.flags.journal.size()
			g.interact(ledger.id)
			while g.dialogue_panel.visible: g.next_dialog()
			assert(g.flags.journal.size() == records)
	print("PASS east gate, empty road, shallow and deep bidirectional transitions")
	g.queue_free();quit()

func check_home_reference(game: Node) -> void:
	var layout = game.world_layout
	assert(layout.home_reference.texture != null)
	var probes := {
		Vector2(397,540): "river",
		Vector2(130,282): "boulder base",
		Vector2(1212,408): "house foundation",
		Vector2(640,504): "waterwheel base",
		Vector2(1443,650): "well base",
	}
	for pixel: Vector2 in probes:
		assert(game.blocked(layout.Home.to_world(pixel)*layout.SCALE), "Player stepped into the painted "+probes[pixel])
	assert(not game.blocked(layout.Home.to_world(Vector2(488,469))*layout.SCALE), "Dry east bank has an invisible blocker")
	assert(not game.blocked(layout.HOME_DOOR*layout.SCALE), "House step is blocked")
	assert(not game.blocked(layout.WELL_POINT*layout.SCALE), "Well approach is blocked")
	assert(game.farming.plots.size() == 15)
	for plot in game.farming.plots:
		assert(not game.blocked(plot.pos), "A home plot center is blocked")
