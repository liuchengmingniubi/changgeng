extends SceneTree
func _initialize() -> void:call_deferred("run")
func run() -> void:
	var g=load("res://main.tscn").instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var helper=load("res://village_art_finish.gd")
	var rec=load("res://tests/previews/canvas_recorder.gd").new();rec.game=g;root.add_child(rec)
	for i in range(g.HOUSE_DATA.size()):
		var source: Rect2=g.HOUSE_DATA[i][1]
		var solid:=Rect2(source.position*2,source.size*2)
		rec.commands.clear();helper.facade(rec,solid,i,g.world_layout.base_door(i))
		assert(helper.palette(i).size()==5)
		for command in rec.commands:
			if command.kind=="rect":
				var r: Array=command.rect
				assert(solid.encloses(Rect2(r[0],r[1],r[2],r[3])),"Decoration extends beyond solid footprint: "+str(i))
			elif command.kind=="line":
				assert(solid.has_point(Vector2(command.a[0],command.a[1])))
				assert(solid.has_point(Vector2(command.b[0],command.b[1])))
	print("PASS 19 facade details remain inside existing solid footprints")
	rec.queue_free();g.queue_free();quit()
