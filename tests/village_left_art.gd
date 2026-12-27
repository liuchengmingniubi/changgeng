extends SceneTree
var failures:=0
class SurfaceProbe extends Node:
	var polygons:=0
	var invalid:=0
	func draw_polygon(points: PackedVector2Array,_colors: PackedColorArray,uv: PackedVector2Array,_texture: Texture2D) -> void:
		polygons+=1
		if Geometry2D.triangulate_polygon(points).is_empty() or uv.size()!=points.size():invalid+=1
func _initialize() -> void:call_deferred("run")
func check(value: bool,message: String) -> void:
	if not value:push_error(message);failures+=1
func run() -> void:
	var g=load("res://main.tscn").instantiate();root.add_child(g);await process_frame;g.set_process(false)
	while g.dialogue_panel.visible:g.next_dialog()
	g.step=11;g.flags.training_done=true;g.scene_id="village";g.setup_scene()
	var art=g.world_layout.left_art
	check(art.setup(),"Painted art assets failed to load")
	check(art.house_regions.size()==6 and art.prop_regions.size()==8 and art.crop_regions.size()==4,"Incomplete atlas")
	for file in ["houses-clean.png","props.png","crops.png"]:
		var image:=Image.load_from_file(art.ROOT+file)
		check(image.get_pixel(0,0).a==0,"Opaque atlas background")
	check(art.workshops != null, "Missing workshop exterior sprites")
	check(not art.WORKSHOP_SOURCES[12].region.intersects(art.WORKSHOP_SOURCES[16].region), "Workshop atlas regions overlap")
	var architecture=g.world_layout.architecture
	architecture.setup()
	var building_bounds: Array[Rect2]=[]
	for index in range(g.HOUSE_DATA.size()):
		var raw: Rect2=g.HOUSE_DATA[index][1];var solid: Rect2=g.world_layout.North.footprint(index,Rect2(raw.position*2,raw.size*2))
		var door: Vector2=g.world_layout.base_door(index)
		var slices: Array=[]
		var anchor: float
		if architecture.has_house(index):
			var data: Dictionary=architecture.ELDER if index==6 else architecture.FACADES[index]
			var source: Rect2=data.region
			slices=[{"source":source,"target":architecture.house_target(solid,index)}]
			anchor=(float(data.door)-source.position.x)/source.size.x
		else:
			slices=art.house_slices(solid,index,door)
			anchor=art.door_fraction(index)
		check(slices.size()==1,"The complete house must use a single uniform scale: "+str(index))
		for slice in slices:
			var target: Rect2=slice.target
			var source: Rect2=slice.source
			building_bounds.append(target)
			if g.world_layout.North.HOUSE_PLOTS.has(index):
				check(not target.intersects(g.world_layout.Home.FRAME),"North house is clipped by the home exterior: "+str(index))
				check(g.blocked(solid.get_center()*g.world_layout.SCALE),"North house base lacks collision: "+str(index))
			check(slice.target.has_area() and slice.source.has_area(),"Invalid atlas slice")
			check(absf(target.size.aspect()-source.size.aspect())<0.001,"House aspect ratio distorted: "+str(index))
			# Lintel-to-threshold height as a share of each painted facade.
			if index in [6,11]:
				var door_height := target.size.y * (0.325 if index == 6 else 0.297)
				check(door_height*g.world_layout.SCALE >= g.actor_visual.BASE_POSE_HEIGHT,"Door shorter than the standing hero: "+str(index))
			var visible_door: Vector2=architecture.zhao_porch(solid) if index==4 else door
			check(absf(target.position.x+target.size.x*anchor-visible_door.x)<0.01,"Painted doorway moved away from interaction anchor: "+str(index))
			check(absf(target.size.x-solid.size.x-20.0)<0.01,"House width moved away from its collision footprint")
			for neighbor in range(g.HOUSE_DATA.size()):
				if neighbor==index: continue
				var neighbor_door: Vector2 = g.world_layout.base_door(neighbor)
				check(not slice.target.has_point(neighbor_door),"House %d art covers the door of house %d" % [index,neighbor])
		check(not g.blocked(door*1.5),"Door blocked")
	for index in range(building_bounds.size()):
		for neighbor in range(index+1,building_bounds.size()):
			check(not building_bounds[index].intersects(building_bounds[neighbor]),"House art overlaps between %d and %d" % [index,neighbor])
	check(art.pond_street != null, "Missing pond street facades")
	check(g.world_layout.north_art.stall_textures.size()==3,"Missing high-resolution north market stalls")
	var count := 0
	var canopy_anchors: Array[Vector2] = []
	for prop in g.world_layout.props:
		if prop.kind == "north_detail":
			check(g.blocked(prop.rect.get_center()*g.world_layout.SCALE),"North decoration lacks its collision footprint")
		if prop.kind != "desert_decor": continue
		count += 1
		if prop.sprite in ["canopy","awning"]: canopy_anchors.append(prop.at)
		if not prop.rect.has_area(): continue
		check(g.blocked(prop.rect.get_center()*1.5),"Large desert prop is missing its collider")
		for lane in g.world_layout.ROAD_RECTS:
			check(not lane.intersects(prop.rect),"Desert prop blocks a main road")
	var planned_count: int = g.world_layout.desert_decor.ITEMS.size()+g.world_layout.leisure.STATIONS.size()
	check(count==planned_count,"Expected %d decorations, found %d" % [planned_count,count])
	for entry in g.world_layout.desert_decor.ITEMS:
		check(g.world_layout.props.any(func(prop: Dictionary): return prop.get("at")==entry[1]),"Planned decoration missing at "+str(entry[1]))
	check(canopy_anchors.size()==3,"A market stall is missing")
	if canopy_anchors.size()==3:
		check(canopy_anchors[1]-canopy_anchors[0]==Vector2(250,0) and canopy_anchors[2]-canopy_anchors[1]==Vector2(250,0),"Market stalls must be evenly spaced in one row")
	check(not g.blocked(Vector2(1660,795)*1.5),"Old pond still blocks the open market passage")
	var well_count:=0;var fence_count:=0
	for prop in g.world_layout.props:
		if prop.kind=="well":well_count+=1
		if prop.kind=="fence":fence_count+=1
	check(well_count==1 and fence_count==g.world_layout.fences.size(),"Well/fences missing from depth order")
	for path in g.world_layout.SAND_LANES:
		for i in range(path.size()-1):
			var a: Vector2=path[i]*1.5;var b: Vector2=path[i+1]*1.5
			var steps:=maxi(1,int(ceil(a.distance_to(b)/4)))
			for k in range(steps+1):check(not g.blocked(a.lerp(b,float(k)/steps)),"Painted path crosses solid at "+str(a.lerp(b,float(k)/steps)/1.5))
	var probe:=SurfaceProbe.new();root.add_child(probe)
	for path in g.world_layout.SAND_LANES:
		var points:=PackedVector2Array()
		for p in path:points.append(p)
		art.stroke(probe,points,30.0,true)
	check(probe.polygons>0 and probe.invalid==0,"Road shoulder mesh cannot be triangulated")
	probe.queue_free()
	if failures==0:print("PASS village art: 19 complete proportional facades, aligned doors, no overlapping buildings, ordered market props, clear lanes and valid terrain meshes")
	g.queue_free();await process_frame;quit(1 if failures>0 else 0)

