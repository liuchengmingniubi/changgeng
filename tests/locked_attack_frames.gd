extends SceneTree

const Locked = preload("res://locked_attack_renderer.gd")
const Cels = preload("res://hero_attack_frame_data.gd")
const Model = preload("res://wardrobe_model.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	while g.dialogue_panel.visible: g.next_dialog()
	var visual = g.actor_visual
	var renderer := Locked.new()
	var model: Model = visual.wardrobe_finish
	var presets := [[]] + Model.OUTFITS
	for set_id in range(presets.size()):
		for spec in Cels.SETS.values():
			assert(FileAccess.file_exists(Locked.ROOT+"%d/%s.png" % [set_id,spec[0]]))
		var worn: Dictionary = {}
		for item in presets[set_id]:
			worn[g.CraftCatalog.ARMOR[item].slot] = item
		model.set_equipment(worn)
		assert(renderer.prepare("iron_sword",model) and renderer.preset_id() == set_id)
		assert(renderer.atlas.get_size() == renderer.cell*Vector2(14,12))
		var packed := Image.load_from_file(Locked.ROOT+"%d/iron_sword.png" % set_id)
		var layers := Locked.ROOT+"layers/"
		var sleeve := Image.load_from_file(layers+"sleeve-iron_sword.png")
		var grip := Image.load_from_file(layers+"grip-iron_sword.png")
		var back := Image.load_from_file(layers+"back-iron_sword.png")
		for direction in range(4):
			var pose := direction*4+1
			var region: Rect2 = visual.map_regions[pose]
			var sole: float = visual.map_sole_rows[pose]-region.position.y
			var idle := model.locked_body(visual.map_texture,region,sole,visual.MAP_PIXEL_SCALE,direction,false)
			var body := model.locked_body(visual.map_texture,region,sole,visual.MAP_PIXEL_SCALE,direction,true,true)
			var cover := model.attack_cover(body,direction)
			var head := Rect2i(0,0,96,60)
			assert(idle.get_region(head).get_data()==body.get_region(head).get_data(),"Head and helmet must share the same idle and attack position")
			var waist := Rect2i(Model.BODY_FOOT+Vector2i(-6,-29),Vector2i(12,17))
			var belt_x := -5 if direction==1 else (5 if direction==2 else 0)
			var waist_center := Rect2i(Model.BODY_FOOT+Vector2i(belt_x,-27),Vector2i(1,14))
			assert(idle.get_region(waist_center).get_data()==body.get_region(waist_center).get_data(),"The original belt and hem must carry into the swing")
			var free_arm := PackedVector2Array(Model.AttackTorso.FREE_ARM[direction])
			for y in range(-38,-17):
				for x in range(-23,23):
					if Geometry2D.is_point_in_polygon(Vector2(x+0.5,y+0.5),free_arm):
						var point := Model.BODY_FOOT+Vector2i(x,y)
						assert(idle.get_pixelv(point)==body.get_pixelv(point),"Sword off hand changed position")
			var bounds := body.get_used_rect()
			for stage in range(3):
				for frame in range(1,14):
					var at := Vector2i(Vector2(frame,stage*4+direction)*renderer.cell+renderer.anchor)-Model.BODY_FOOT
					for y in range(waist.position.y,waist.end.y):
						for x in range(waist.position.x,waist.end.x):
							assert(packed.get_pixelv(at+Vector2i(x,y)).a>=0.96,"Gap between the chest and hips in a packed attack frame")
					var locked_pixels := 0
					for y in range(bounds.position.y,bounds.end.y,2):
						for x in range(bounds.position.x,bounds.end.x,2):
							var expected := body.get_pixel(x,y)
							var point := at+Vector2i(x,y)
							var sleeve_covered := sleeve.get_pixelv(point).a==0.0 or cover.get_pixel(x,y).a==1.0
							if expected.a>0.0 and sleeve_covered and grip.get_pixelv(point).a==0.0 and (expected.a==1.0 or back.get_pixelv(point).a==0.0):
								var actual := packed.get_pixelv(point)
								assert(actual==expected,"Outfit %d direction %d stage %d frame %d at %s differs: %s vs %s" % [set_id,direction,stage,frame,Vector2i(x,y),actual,expected])
								locked_pixels += 1
					assert(locked_pixels>50,"Outfit %d direction %d stage %d frame %d has only %d exposed samples" % [set_id,direction,stage,frame,locked_pixels])
	model.set_equipment({"头盔":"岩鳞盔","护甲":"蝎壳护甲","护腿":"厚甲护腿"})
	assert(renderer.prepare("iron_sword",model) and renderer.preset_id() == -1 and renderer.atlas == null)
	assert(renderer.back != null and renderer.sleeve != null and renderer.grip != null)
	model.set_equipment({"手套":"普通皮革手套","腰带":"普通皮革腰带","鞋靴":"普通皮革鞋靴"})
	assert(renderer.prepare("iron_sword",model) and renderer.preset_id()==0 and not model.has_model())
	print("PASS 78 atlases, armor occlusion, locked sword body and free arm, mixed model and invisible accessories")
	g.queue_free()
	await process_frame
	quit()
