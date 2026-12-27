extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	while game.dialogue_panel.visible: game.next_dialog()
	var ground=game.ground_layer
	ground.set_process(false)
	game.scene_id="village"
	game.time_minutes=640
	game.flags.village_weather={"day":game.farming.day,"start":650,"finish":700}
	game.setup_scene()
	ground._process(0.0)
	assert(ground.has_village_sand() and not ground.rainy)
	var sand: Sprite2D=ground.sand_layer
	var bounds: Rect2=game.world_layout.WORLD_RECT
	assert(sand.position==bounds.position and sand.texture.get_size()*sand.scale==bounds.size)
	assert(sand.show_behind_parent)
	var detail=game.world_layout.ground_detail
	var bodies: Array=game.obstacles.duplicate()
	detail.prepare(game.world_layout,game.HOUSE_DATA)
	var first: ArrayMesh=detail.soil
	var second: ArrayMesh=detail.finishing
	for mesh: ArrayMesh in [first,second]:
		assert(mesh.surface_get_array_len(0)>0 and mesh.surface_get_array_len(0)%3==0)
		assert(mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR].size()==mesh.surface_get_array_len(0))
	game.camera_offset+=Vector2(1213,320)
	game.time_minutes=660
	ground._process(0.3)
	assert(ground.rainy and ground.rain_layer.visible and ground.sand_layer==sand)
	assert(game.obstacles==bodies)
	game.scene_id="clinic"
	game.setup_scene()
	ground._process(0.0)
	assert(not ground.has_village_sand() and not ground.rain_layer.visible)
	game.scene_id="village"
	game.setup_scene()
	ground._process(0.0)
	detail.prepare(game.world_layout,game.HOUSE_DATA)
	assert(ground.sand_layer==sand and ground.has_village_sand() and ground.rainy)
	assert(detail.soil==first and detail.finishing==second)
	print("PASS v0.30.1: full coverage, cached geometry, rain, room visibility and return")
	game.queue_free()
	await process_frame
	quit()
