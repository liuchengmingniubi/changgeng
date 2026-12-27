extends SceneTree

const Cels = preload("res://hero_attack_frame_data.gd")
const Model = preload("res://wardrobe_model.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	while g.dialogue_panel.visible:
		g.next_dialog()
	var model: Model = g.actor_visual.wardrobe_finish
	for direction in range(4):
		for index in range(Model.OUTFITS.size()):
			var art := model.model_image(index,direction)
			assert(art != null and art.get_used_rect().size.y >= 90, "Missing directional costume art")
			if index < 5:
				var plate := model.part_image(index,direction,"护甲")
				var seam := Rect2i(0,14,Model.PIECE_WIDTH,plate.get_height()-14)
				assert(plate.get_region(seam).get_used_rect().size.x <= 29,"Chest artwork must end at the armholes below the shoulder caps")
				if direction in [1,2]:
					var cuff_x := 34 if direction==1 else 26
					assert(plate.get_pixel(cuff_x,22).a==0.0,"A chest piece must not add a stationary hand to a walk cel")
				assert(model.part_image(index,direction,"护腿").get_height()==7,"Greaves must end above the boots")
	model.set_equipment({"护甲":"蝎壳护甲"})
	var blank := Image.create(80,120,false,Image.FORMAT_RGBA8)
	var walk_anchor := Vector2i(40,105)
	var standing := model.assemble(blank,walk_anchor,2,1,false,null,Vector2.ZERO)
	var stepping := model.assemble(blank,walk_anchor,2,2,true,null,Vector2.ZERO)
	assert(stepping.get_used_rect().position-standing.get_used_rect().position == Vector2i(-3,-2),
		"Chest plate must follow the side-step torso")
	var arm_tags := Image.create(80,120,false,Image.FORMAT_RGBA8)
	arm_tags.fill(Color.WHITE)
	assert(not model.assemble(blank,walk_anchor,2,1,false,arm_tags,Vector2.ZERO).get_used_rect().has_area(),
		"An arm layer must never receive chest armor")
	model.set_equipment({})
	check_walk_sole(g,model)
	check_old_iron_face(g,model)
	g.inventory = {"岩鳞盔":1,"蝎壳护甲":1,"厚甲护腿":1,"蝎尾长枪":1}
	for item in ["岩鳞盔","蝎壳护甲","厚甲护腿"]:
		assert(g.equipment.wear(item,g))
	g.wield("蝎尾长枪")
	g.facing = Vector2.DOWN
	g.queue_redraw()
	await process_frame
	await process_frame
	assert(model.equipped == {"头盔":4,"护甲":2,"护腿":3}, "Normal-game wear must update the visible model")
	assert(model.frames.has("walk:0:1:false"))
	var original: Image = g.actor_visual.map_texture.get_image().get_region(Rect2i(g.actor_visual.map_regions[1]))
	var original_scale: float = g.actor_visual.MAP_PIXEL_SCALE
	original.resize(roundi(original.get_width()*original_scale),roundi(original.get_height()*original_scale),Image.INTERPOLATE_LANCZOS)
	var mixed: Image = model.frames["walk:0:1:false"].get_image()
	assert(mixed.get_region(Rect2i(Model.PADDING,original.get_size())).get_data() != original.get_data())
	var front_region: Rect2 = g.actor_visual.map_regions[1]
	var idle_foot := Vector2i(original.get_width()/2,roundi((g.actor_visual.map_sole_rows[1]-front_region.position.y)*original_scale))
	var face_pixels := check_face(model,original,mixed,idle_foot,0)
	assert(face_pixels > 55,"The portrait must keep the original standing face")

	var spec: Array = Cels.SETS["蝎尾长枪"]
	assert(g.actor_visual.load_attack_sheet("蝎尾长枪",spec[0]))
	var atlas: Image = model.image_for(g.actor_visual.attack_texture)
	var tag_atlas := Image.load_from_file(Model.ROOT+"mask-"+spec[0]+".png")
	assert(tag_atlas.get_size() == atlas.get_size())
	var anchor := Vector2i(spec[3])
	var cell := Vector2i(spec[2])
	var rect := Rect2i(Vector2i(8,2)*cell,cell)
	var original_cel := atlas.get_region(rect)
	var tags := tag_atlas.get_region(rect)
	var pose_data = JSON.parse_string(FileAccess.get_file_as_string(Model.ROOT+"attack-poses.json"))
	var attack_shift := Vector2(pose_data.spear[2][8][0],pose_data.spear[2][8][1])
	var dressed := model.assemble(original_cel,anchor,2,1,false,tags,attack_shift)
	assert(check_face(model,original_cel,dressed,anchor+Vector2i(attack_shift),2)>25,"The attack must keep the original face")
	var weapon_pixels := 0
	for y in range(anchor.y-43,anchor.y-17):
		for x in range(anchor.x+36,anchor.x+75):
			var tag := tags.get_pixel(x,y)
			if tag.a == 1.0 and minf(tag.r,minf(tag.g,tag.b)) > 0.98 and original_cel.get_pixel(x,y).a == 1.0:
				assert(dressed.get_pixelv(Vector2i(x,y)+Model.PADDING) == original_cel.get_pixel(x,y))
				weapon_pixels += 1
	assert(weapon_pixels > 10, "The new body must leave the original weapon layer visible")
	assert(g.equipment.remove("头盔",g))
	g.queue_redraw()
	await process_frame
	await process_frame
	assert(not model.equipped.has("头盔"), "Unequipping must restore the bare head in normal play")
	print("PASS wardrobe model: campaign wear/remove, mixed geometry, original face in idle and attack, weapon pixels preserved")
	g.queue_free()
	await process_frame
	quit()

func check_walk_sole(g: Node, model: Model) -> void:
	var visual = g.actor_visual
	model.set_equipment({"护腿":"蝎壳护腿","鞋靴":"普通皮革鞋靴"})
	for direction in range(4):
		for pose in range(4):
			var region: Rect2 = visual.map_regions[direction*4+pose]
			var source := model.image_for(visual.map_texture).get_region(Rect2i(region))
			var scale_: float = visual.MAP_PIXEL_SCALE
			source.resize(roundi(region.size.x*scale_),roundi(region.size.y*scale_),Image.INTERPOLATE_LANCZOS)
			var sole: float = (visual.map_sole_rows[direction*4+pose]-region.position.y)*scale_
			var foot := Vector2i(roundi(region.size.x*scale_*0.5),roundi(sole))
			var dressed := model.assemble(source,foot,direction,pose,true,null,Vector2.ZERO)
			for y in range(Model.PADDING.y+foot.y-22,dressed.get_height()):
				for x in range(dressed.get_width()):
					var point := Vector2i(x,y)-Model.PADDING
					var bounds := Rect2i(Vector2i.ZERO,source.get_size())
					var expected := source.get_pixelv(point).a if bounds.has_point(point) else 0.0
					assert(dressed.get_pixel(x,y).a==expected,"Leg armor and footwear must preserve the original step silhouette")
	model.set_equipment({})

func check_old_iron_face(g: Node, model: Model) -> void:
	var visual = g.actor_visual
	model.set_equipment({"护甲":"破旧铁甲"})
	for direction in range(3):
		for pose in range(4):
			var index := direction*4+pose
			var region: Rect2 = visual.map_regions[index]
			var source := model.image_for(visual.map_texture).get_region(Rect2i(region))
			var scale_: float = visual.MAP_PIXEL_SCALE
			source.resize(roundi(region.size.x*scale_),roundi(region.size.y*scale_),Image.INTERPOLATE_LANCZOS)
			var sole: float = (visual.map_sole_rows[index]-region.position.y)*scale_
			var foot := Vector2i(roundi(region.size.x*scale_*0.5),roundi(sole))
			var dressed := model.assemble(source,foot,direction,pose,true,null,Vector2.ZERO)
			var head_shift: Vector2i = Model.WALK_HEAD[direction][pose]
			assert(check_face(model,source,dressed,foot+head_shift,direction)>25,"Old iron chest must leave the face visible")
	model.set_equipment({})

func check_face(model: Model, source: Image, dressed: Image, anchor: Vector2i, direction: int) -> int:
	var count := 0
	var bounds := Rect2i(Vector2i.ZERO,source.get_size())
	for y in range(anchor.y-64,anchor.y-38):
		var span := model.face_span(source,bounds,y,anchor,direction)
		for x in range(maxi(0,span.x),span.y+1):
			var pixel := source.get_pixel(x,y)
			if pixel.a > 0.94:
				assert(dressed.get_pixelv(Vector2i(x,y)+Model.PADDING) == pixel,"Equipment resized or covered the original face")
				count += 1
	return count
