extends RefCounted

const ROOT := "res://assets/art/locked_attacks/"
const Model = preload("res://wardrobe_model.gd")
var layout: Dictionary = {}
var worn: Dictionary = {}
var active_stem := ""
var cell := Vector2.ZERO
var anchor := Vector2.ZERO
var atlas: Texture2D
var flash_atlas: Texture2D
var back: Image
var sleeve: Image
var grip: Image
var mixed_bodies: Dictionary = {}
var mixed_covers: Dictionary = {}
var mixed_frames: Dictionary = {}
var flash_frames: Dictionary = {}
var ready := false

func prepare(stem: String, wardrobe: Model) -> bool:
	if stem == active_stem and worn == wardrobe.worn:
		return ready
	if layout.is_empty() and FileAccess.file_exists(ROOT+"layout.json"):
		var data = JSON.parse_string(FileAccess.get_file_as_string(ROOT+"layout.json"))
		if data is Dictionary:
			layout = data
	active_stem = stem
	worn = wardrobe.worn.duplicate()
	ready = false
	atlas = null
	flash_atlas = null
	back = null
	sleeve = null
	grip = null
	mixed_bodies.clear()
	mixed_covers.clear()
	mixed_frames.clear()
	flash_frames.clear()
	if not layout.has(stem):
		return false
	var entry: Dictionary = layout[stem]
	cell = Vector2(entry.cell[0],entry.cell[1])
	anchor = Vector2(entry.anchor[0],entry.anchor[1])
	var preset := preset_id()
	if preset >= 0:
		atlas = read_texture(ROOT+"%d/%s.png" % [preset,stem])
		ready = atlas != null
	else:
		back = read_image(ROOT+"layers/back-"+stem+".png")
		sleeve = read_image(ROOT+"layers/sleeve-"+stem+".png")
		grip = read_image(ROOT+"layers/grip-"+stem+".png")
		ready = back != null and sleeve != null and grip != null
	return ready

func preset_id() -> int:
	if worn.is_empty():
		return 0
	var items := worn.values()
	for i in range(Model.OUTFITS.size()):
		var preset: Array = Model.OUTFITS[i]
		if items.size() == preset.size() and preset.all(func(item): return item in items):
			return i+1
	return -1

func read_image(path: String) -> Image:
	var image: Image
	if ResourceLoader.exists(path,"Texture2D"):
		var texture: Texture2D = load(path)
		image = texture.get_image()
	elif FileAccess.file_exists(path):
		image = Image.load_from_file(path)
	if image != null:
		if image.is_compressed():
			image.decompress()
		image.convert(Image.FORMAT_RGBA8)
	return image

func read_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path,"Texture2D"):
		return load(path)
	var image := read_image(path)
	return ImageTexture.create_from_image(image) if image != null and not image.is_empty() else null

func make_flash(texture: Texture2D) -> Texture2D:
	var image := texture.get_image()
	if image.is_compressed():
		image.decompress()
	image.adjust_bcs(1.0,0.0,0.0)
	image.adjust_bcs(2.0,1.0,1.0)
	return ImageTexture.create_from_image(image)

func draw_frame(canvas: Node, destination: Rect2, source: Rect2, visual, direction: int, index: int, clip: String, flash: bool) -> void:
	if atlas != null:
		if flash and flash_atlas == null:
			flash_atlas = make_flash(atlas)
		canvas.draw_texture_rect_region(flash_atlas if flash else atlas,destination,source)
		return
	var key := Vector2i(source.position)
	if not mixed_frames.has(key):
		var body_key := Vector2i(direction,0 if index == 0 else (1 if clip.begins_with("sword") else 2))
		if not mixed_bodies.has(body_key):
			var pose := direction*4+1
			var region: Rect2 = visual.map_regions[pose]
			var sole: float = visual.map_sole_rows[pose]-region.position.y
			mixed_bodies[body_key] = visual.wardrobe_finish.locked_body(visual.map_texture,region,sole,visual.MAP_PIXEL_SCALE,direction,index>0,body_key.y==1)
			mixed_covers[body_key] = visual.wardrobe_finish.attack_cover(mixed_bodies[body_key],direction)
		var image := back.get_region(Rect2i(source))
		var body: Image = mixed_bodies[body_key]
		var body_origin := Vector2i(anchor)-Model.BODY_FOOT
		image.blend_rect(body,Rect2i(Vector2i.ZERO,body.get_size()),body_origin)
		if index > 0:
			var covered_sleeve := sleeve.get_region(Rect2i(source))
			clip_sleeve(covered_sleeve,mixed_covers[body_key],body_origin)
			image.blend_rect(covered_sleeve,Rect2i(Vector2i.ZERO,covered_sleeve.get_size()),Vector2i.ZERO)
		image.blend_rect(grip,Rect2i(source),Vector2i.ZERO)
		mixed_frames[key] = ImageTexture.create_from_image(image)
	var texture: Texture2D = mixed_frames[key]
	if flash:
		if not flash_frames.has(key):
			flash_frames[key] = make_flash(texture)
		texture = flash_frames[key]
	canvas.draw_texture_rect_region(texture,destination,Rect2(Vector2.ZERO,cell))

func clip_sleeve(arm: Image, cover: Image, origin: Vector2i) -> void:
	var used := cover.get_used_rect()
	for y in range(used.position.y,used.end.y):
		for x in range(used.position.x,used.end.x):
			var point := origin+Vector2i(x,y)
			var pixel := arm.get_pixelv(point)
			if pixel.a > 0.0:
				pixel.a *= 1.0-cover.get_pixel(x,y).a
				arm.set_pixelv(point,pixel)
