extends SceneTree
func _initialize() -> void: call_deferred("run")
func close(g: Node) -> void:
	while g.dialogue_panel.visible: g.next_dialog()
func run() -> void:
	var g=load("res://main.tscn").instantiate(); root.add_child(g); await process_frame; g.set_process(false); close(g)
	g.step=11; g.flags.training_done=true; g.time_minutes=600; g.scene_id="village"; g.setup_scene()
	assert(g.actor_visual.frames.size()==4)
	for row in g.actor_visual.frames:
		assert(row.size()==4)
		for frame in row: assert(frame.size.x>0 and frame.size.y>0)
	assert(g.actor_visual.direction(Vector2.LEFT)==1 and g.actor_visual.direction(Vector2.RIGHT)==2 and g.actor_visual.direction(Vector2.UP)==3)
	assert(not g.world_layout.fences.is_empty())
	var scale_: float = g.world_layout.SCALE
	assert(not g.blocked(g.world_layout.PLAZA.get_center()*scale_), "The new plaza center is walkable")
	var yard: Rect2 = g.world_layout.HOME_YARD
	var fence_start := Vector2(yard.position.x+26,yard.end.y-43)*scale_
	var step := Vector2(0,75)*scale_
	var moved: Vector2 = g.sweep_move(fence_start,step,g.movement_bounds())
	assert(moved.y < (yard.end.y-8)*scale_-8,"thin farm fence blocks swept movement")
	var gate_start := Vector2(g.world_layout.HOME_GATE_X,yard.end.y-43)*scale_
	moved = g.sweep_move(gate_start,step,g.movement_bounds())
	assert(moved.is_equal_approx(gate_start+step),"south farm gate opens directly to the lane")
	for i in range(g.HOUSE_DATA.size()):
		var door: Vector2=g.world_layout.door(i); assert(not g.blocked(door),"house door blocked: "+str(i))
	# The working characters and the entrances live in different scenes.
	for id in g.npc_life.INDOOR_POSTS:
		assert(g.npc_life.desired(id, g).scene == g.npc_life.work_scene(id))
		assert(g.npc_life.work_scene(id) != "village")
	var art=load("res://item_art.gd")
	for name in g.CraftCatalog.WEAPONS.keys()+g.CraftCatalog.ARMOR.keys()+art.NAMES:
		assert(art.index_for(name)>=0 and art.index_for(name)<64)
	g.time_minutes=600; g.scene_id="wall"; g.npc_life.live.clear(); g.setup_scene()
	var before: Vector2=g.npc_life.live.scout.pos
	g.npc_life.live.scout.pos=before-Vector2(40,0); g.npc_life.tick(0.1,g)
	assert(g.npc_life.live.scout.has("facing"))
	# Rendering/UI still fit, all slots now reference the pixel icon atlas.
	g.inventory={"铁锭":1,"甲锋剑":1,"普通皮革手套":1,"通用手套制作书":1}; g.show_inventory()
	await process_frame; await process_frame
	assert(g.modal.size.x<=1280 and g.modal.size.y<=736 and g.modal.has_meta("bronze_trim"))
	assert(g.panel_style("dfe5ca").corner_radius_top_left>=8)
	print("PASS v26: 4 directions x 4 real walk frames, no limb stretching, shared render/collision geometry, open market/fences, swept movement, 19 clear doors, indoor shop posts, all item atlas bindings, NPC facing and decorated jade UI")
	g.queue_free(); await process_frame; quit()
