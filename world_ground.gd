extends Node2D
const RainShader := preload("res://village_rain.gdshader")
const RAIN_CHANCE := 0.32
var game: Node
var last_scene: String=""
var last_cell:=Vector2i(-999,-999)
var refresh:=0.0
var sand_layer: Sprite2D
var river_layer: Node2D
var reference_layer: Node2D
var rain_layer: CanvasLayer
var rainy := false
var weather_rng := RandomNumberGenerator.new()
func _get(key: StringName) -> Variant: return game.get(key)
func movement_bounds() -> Rect2: return game.movement_bounds()
func text_at(p: Vector2,value: String,size_: int=16,color: Color=Color("efc888")) -> void:
	draw_string(game.font,p,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size_,color)
func _process(delta: float) -> void:
	if game==null: return
	var cell:=Vector2i(game.camera_offset/24)
	refresh+=delta
	var scene_changed: bool = last_scene != game.scene_id
	if scene_changed:
		if game.scene_id=="village" and river_layer==null:
			sand_layer = make_sand_layer(game.world_layout.WORLD_RECT,game.world_layout.SCALE)
			add_child(sand_layer)
			var plate: Sprite2D = game.world_layout.home_reference.create_plate()
			river_layer=game.world_layout.build_river_layer()
			add_child(river_layer)
			if plate != null:
				reference_layer = Node2D.new()
				reference_layer.scale = Vector2.ONE * game.world_layout.SCALE
				reference_layer.add_child(plate)
				add_child(reference_layer)
		if sand_layer!=null:
			sand_layer.visible=game.scene_id=="village"
		if river_layer!=null:
			river_layer.visible=game.scene_id=="village"
		if reference_layer!=null:
			reference_layer.visible=game.scene_id=="village"
	var raining_now := village_rain_now()
	if scene_changed or raining_now != rainy:
		rainy = raining_now
		update_weather_visuals()
	if last_scene!=game.scene_id or cell!=last_cell or (refresh>=0.25 and not game.modal.visible):
		last_scene=game.scene_id; last_cell=cell; refresh=0; queue_redraw()
func make_sand_layer(bounds: Rect2, scale_factor: float) -> Sprite2D:
	var lookup:=Image.create_empty(128,128,false,Image.FORMAT_RGB8)
	var rng:=RandomNumberGenerator.new()
	rng.seed=301
	for y in range(128):
		for x in range(128):
			lookup.set_pixel(x,y,Color(rng.randf(),rng.randf(),rng.randf()))
	var layer:=Sprite2D.new()
	layer.name="VillageSand"
	layer.show_behind_parent=true
	layer.texture=ImageTexture.create_from_image(lookup)
	layer.centered=false
	layer.position=bounds.position
	layer.scale=bounds.size/128.0
	layer.texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
	layer.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	var shader_material:=ShaderMaterial.new()
	shader_material.shader=preload("res://village_sand.gdshader")
	shader_material.set_shader_parameter("origin",bounds.position/scale_factor)
	shader_material.set_shader_parameter("extent",bounds.size/scale_factor)
	layer.material=shader_material
	return layer

func has_village_sand() -> bool:
	return sand_layer!=null and sand_layer.visible

func has_river_layer() -> bool:
	return river_layer!=null and river_layer.visible

func village_rain_now() -> bool:
	if game.scene_id != "village":
		return false
	var day: int = game.farming.day
	var weather: Dictionary = game.flags.get("village_weather", {})
	# Save a day's forecast with the existing flags so entering the village never rerolls it.
	if int(weather.get("day", -1)) != day:
		weather = {"day": day, "start": -1, "finish": -1}
		if weather_rng.randf() < RAIN_CHANCE:
			weather.start = weather_rng.randi_range(420, 1020)
			weather.finish = int(weather.start) + weather_rng.randi_range(48, 125)
		game.flags["village_weather"] = weather
	return float(weather.start) <= game.time_minutes and game.time_minutes < float(weather.finish)

func update_weather_visuals() -> void:
	var show_rain: bool = rainy and game.scene_id == "village"
	if river_layer != null:
		var material: ShaderMaterial = river_layer.get_node("Water").material
		material.set_shader_parameter("raining", show_rain)
	if reference_layer != null:
		var plate_material: ShaderMaterial = reference_layer.get_node("HomeReference").material
		plate_material.set_shader_parameter("raining", show_rain)
	if show_rain and rain_layer == null:
		rain_layer = CanvasLayer.new()
		rain_layer.layer = 0
		add_child(rain_layer)
		var rain := ColorRect.new()
		rain.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var material := ShaderMaterial.new()
		material.shader = RainShader
		rain.material = material
		rain_layer.add_child(rain)
		rain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if rain_layer != null:
		rain_layer.visible = show_rain

func _draw() -> void:
	texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	if game!=null:
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE*(game.world_layout.SCALE if game.scene_id=="village" else 1.0))
		game.world_layout.ground(self)
