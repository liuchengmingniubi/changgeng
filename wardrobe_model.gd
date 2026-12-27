extends RefCounted

const ROOT := "res://assets/art/wardrobe_models/"
const FRONT := preload("res://item_preview_art.gd")
const AttackTorso := preload("res://attack_torso_art.gd")
const MODELS := {"破旧铁":0,"甲壳":1,"蝎壳":2,"厚甲":3,"岩鳞":4}
const MODEL_SLOTS := ["头盔","护甲","护腿"]
const OUTFITS := [
	["破旧铁甲"],
	["甲壳盔","甲壳护甲","甲壳护腿"],
	["蝎壳盔","蝎壳护甲","蝎壳护腿"],
	["厚甲盔","厚甲护甲","厚甲护腿"],
	["岩鳞盔","岩鳞护甲","岩鳞护腿"],
]
const PADDING := Vector2i(12,10)
# All garments fit the approved cloth body in gameplay pixels. These are foot-relative
# attachment points; the character's face, stance and weapon anchors come from the cel.
const HEAD_TOP := -92
const SHOULDERS := -45
const GREAVES := -18
const PIECE_WIDTH := 60
const BODY_CANVAS := Vector2i(96,116)
const BODY_FOOT := Vector2i(48,104)
const SHOULDER_METAL := [Color("9a8170"), Color("b59a52"), Color("c48b49"), Color("9c8a72"), Color("859088")]
# Offsets in game pixels from the approved idle joints, measured on each walk cel.
# Columns are gait poses, rows are down/left/right/up. The feet are tracked separately.
const WALK_TORSO := [
	[Vector2i(2,-1),Vector2i.ZERO,Vector2i(2,-1),Vector2i(0,1)],
	[Vector2i(-3,2),Vector2i.ZERO,Vector2i(-3,2),Vector2i(-2,0)],
	[Vector2i(-2,-1),Vector2i.ZERO,Vector2i(-3,-2),Vector2i(-3,-1)],
	[Vector2i(-2,-1),Vector2i.ZERO,Vector2i(0,-3),Vector2i(0,-1)],
]
const WALK_LEFT_FOOT := [
	[Vector2i(0,1),Vector2i.ZERO,Vector2i(1,0),Vector2i.ZERO],
	[Vector2i(-5,0),Vector2i.ZERO,Vector2i(-5,-1),Vector2i.ZERO],
	[Vector2i(-7,0),Vector2i.ZERO,Vector2i(-7,0),Vector2i(1,0)],
	[Vector2i(3,-1),Vector2i.ZERO,Vector2i(4,-1),Vector2i(3,-1)],
]
const WALK_RIGHT_FOOT := [
	[Vector2i(-1,-1),Vector2i.ZERO,Vector2i.ZERO,Vector2i.ZERO],
	[Vector2i(5,0),Vector2i.ZERO,Vector2i(5,0),Vector2i(-2,0)],
	[Vector2i(3,0),Vector2i.ZERO,Vector2i(5,-2),Vector2i(-2,0)],
	[Vector2i(3,0),Vector2i.ZERO,Vector2i(3,0),Vector2i(3,0)],
]
const WALK_HEAD := [
	[Vector2i.ZERO,Vector2i.ZERO,Vector2i.ZERO,Vector2i(0,1)],
	[Vector2i(0,1),Vector2i.ZERO,Vector2i(0,1),Vector2i.ZERO],
	[Vector2i.ZERO,Vector2i.ZERO,Vector2i(0,1),Vector2i.ZERO],
	[Vector2i(0,-1),Vector2i.ZERO,Vector2i(0,-1),Vector2i(0,-1)],
]
var worn: Dictionary = {}
var equipped: Dictionary = {}
var pieces: Dictionary = {}
var sheets: Dictionary = {}
var masks: Dictionary = {}
var original_images: Dictionary = {}
var frames: Dictionary = {}
var flash_frames: Dictionary = {}
var poses: Dictionary = {}
var active_stem := ""

func set_equipment(next: Dictionary) -> void:
	var visual_items: Dictionary = {}
	for slot in MODEL_SLOTS:
		if next.has(slot):
			visual_items[slot] = next[slot]
	if worn == visual_items:
		return
	worn = visual_items
	equipped.clear()
	for slot in worn:
		for prefix in MODELS:
			if str(worn[slot]).begins_with(prefix):
				equipped[slot] = MODELS[prefix]
				break
	frames.clear()
	flash_frames.clear()

func has_model() -> bool:
	return not equipped.is_empty()

func locked_body(texture: Texture2D, source: Rect2, sole: float, pixel_scale: float, direction: int, arms_removed: bool, keep_free_arm: bool = false) -> Image:
	var raw := image_for(texture).get_region(Rect2i(source))
	var dims := Vector2i((source.size*pixel_scale).round())
	raw.resize(dims.x,dims.y,Image.INTERPOLATE_LANCZOS)
	var foot := Vector2i(roundi(source.size.x*pixel_scale*0.5),roundi(sole*pixel_scale))
	var body := assemble(raw,foot,direction,1,false,null,Vector2.ZERO) if has_model() else raw
	var inset := PADDING if has_model() else Vector2i.ZERO
	var result := Image.create(BODY_CANVAS.x,BODY_CANVAS.y,false,Image.FORMAT_RGBA8)
	result.blit_rect(body,Rect2i(Vector2i.ZERO,body.get_size()),BODY_FOOT-foot-inset)
	if arms_removed:
		var chest: Image
		if equipped.has("护甲"):
			chest = part_image(equipped["护甲"],direction,"护甲")
		AttackTorso.detach_arms(result,BODY_FOOT,direction,keep_free_arm,chest,Vector2i(-PIECE_WIDTH/2,SHOULDERS))
	return result

func attack_cover(body: Image, direction: int) -> Image:
	var cover := Image.create(BODY_CANVAS.x,BODY_CANVAS.y,false,Image.FORMAT_RGBA8)
	var head := Rect2i(0,0,BODY_CANVAS.x,BODY_FOOT.y-39)
	cover.blit_rect(body,head,Vector2i.ZERO)
	if equipped.has("护甲"):
		var chest := part_image(equipped["护甲"],direction,"护甲")
		if chest != null:
			var shoulder := Rect2i(BODY_FOOT+Vector2i(-PIECE_WIDTH/2,SHOULDERS+4),Vector2i(PIECE_WIDTH,10))
			cover.blit_rect(body,shoulder,shoulder.position)
	return cover

func sheet_for(direction: int) -> Image:
	var view := "front" if direction == 0 else ("back" if direction == 3 else "side")
	if not sheets.has(view):
		var path := FRONT.OUTFIT_ATLAS if view == "front" else ROOT + view + ".png"
		sheets[view] = Image.load_from_file(path) if FileAccess.file_exists(path) else null
	return sheets[view]

func model_image(index: int, direction: int) -> Image:
	var key := "%d:%d:model" % [index,direction]
	if pieces.has(key):
		return pieces[key]
	var sheet := sheet_for(direction)
	if sheet == null:
		return null
	var region := Rect2i(FRONT.OUTFIT_REGIONS[index])
	if not Rect2i(Vector2i.ZERO,sheet.get_size()).encloses(region):
		return null
	var model := sheet.get_region(region)
	if direction == 1:
		model.flip_x()
	model.resize(PIECE_WIDTH,96,Image.INTERPOLATE_LANCZOS)
	pieces[key] = model
	return model

func draw_walk(canvas: CanvasItem, texture: Texture2D, target: Rect2, source: Rect2, foot: Vector2, direction: int, pose: int, moving: bool, flash: bool = false) -> void:
	var key := "walk:%d:%d:%s" % [direction,pose,moving]
	if not frames.has(key):
		var image := image_for(texture).get_region(Rect2i(source))
		var dimensions := Vector2i(maxi(1,roundi(target.size.x)),maxi(1,roundi(target.size.y)))
		image.resize(dimensions.x,dimensions.y,Image.INTERPOLATE_LANCZOS)
		var local_foot := Vector2i(foot.round()-target.position)
		var sprite := assemble(image,local_foot,direction,pose,moving,null,Vector2.ZERO)
		frames[key] = ImageTexture.create_from_image(sprite)
	draw_cached(canvas,key,target.position,flash)

func draw_attack(canvas: CanvasItem, texture: Texture2D, target: Rect2, source: Rect2, anchor: Vector2, direction: int, clip: String, frame: int, stem: String, flash: bool = false) -> void:
	if active_stem != stem:
		for old_key in frames.keys():
			if str(old_key).begins_with("attack:"):
				frames.erase(old_key)
				flash_frames.erase(old_key)
		active_stem = stem
		masks.clear()
	var key := "attack:%s:%s" % [stem,source.position]
	if not frames.has(key):
		if not masks.has(stem):
			var path := ROOT + "mask-" + stem + ".png"
			masks[stem] = Image.load_from_file(path) if FileAccess.file_exists(path) else null
		var mask: Image = masks[stem]
		if mask == null:
			canvas.draw_texture_rect_region(texture,target,source)
			return
		if poses.is_empty():
			var data = JSON.parse_string(FileAccess.get_file_as_string(ROOT+"attack-poses.json"))
			if data is Dictionary:
				poses = data
		var shift := Vector2.ZERO
		if poses.has(clip):
			var offset: Array = poses[clip][direction][frame]
			shift = Vector2(offset[0],offset[1])
		var image := image_for(texture).get_region(Rect2i(source))
		var tags := mask.get_region(Rect2i(source))
		frames[key] = ImageTexture.create_from_image(assemble(image,Vector2i(anchor),direction,1,false,tags,shift))
	draw_cached(canvas,key,target.position,flash)

func draw_cached(canvas: CanvasItem, key: String, origin: Vector2, flash: bool) -> void:
	var texture: Texture2D = frames[key]
	if flash:
		if not flash_frames.has(key):
			var white := texture.get_image()
			white.adjust_bcs(1.0,0.0,0.0)
			white.adjust_bcs(2.0,1.0,1.0)
			flash_frames[key] = ImageTexture.create_from_image(white)
		texture = flash_frames[key]
	canvas.draw_texture(texture,origin-Vector2(PADDING))

func image_for(texture: Texture2D) -> Image:
	var id := texture.get_instance_id()
	if not original_images.has(id):
		if original_images.size() >= 4:
			original_images.clear()
		var image := texture.get_image()
		if image.is_compressed():
			image.decompress()
		image.convert(Image.FORMAT_RGBA8)
		original_images[id] = image
	return original_images[id]

func blank_with_padding(source: Image) -> Image:
	var size_ := source.get_size() + PADDING * 2
	return Image.create(size_.x,size_.y,false,Image.FORMAT_RGBA8)

func assemble(source: Image, foot: Vector2i, direction: int, pose: int, moving: bool, tags: Image, shift: Vector2) -> Image:
	var result := blank_with_padding(source)
	result.blit_rect(source,Rect2i(Vector2i.ZERO,source.get_size()),PADDING)
	var area := Rect2i(foot-Vector2i(49,110),Vector2i(98,115)).intersection(Rect2i(Vector2i.ZERO,source.get_size()))
	var protect := Image.create(area.size.x,area.size.y,false,Image.FORMAT_RGBA8)
	var face_rows: Array[Rect2i] = []
	var head_shift := Vector2i(shift)
	var chest_shift := Vector2i(shift*0.63)
	var preserve_face: bool = equipped.has("头盔") or equipped.get("护甲",-1)==MODELS["破旧铁"]
	if moving:
		head_shift = WALK_HEAD[direction][pose]
		chest_shift = WALK_TORSO[direction][pose]
	for y in range(area.position.y,area.end.y):
		var face := face_span(source,area,y,foot+head_shift,direction) if preserve_face else Vector2i(-1,-1)
		if face.x >= 0 and face.x <= face.y:
			face_rows.append(Rect2i(face.x,y,face.y-face.x+1,1))
		for x in range(area.position.x,area.end.x):
			var pixel := source.get_pixel(x,y)
			if pixel.a <= 0.0:
				continue
			var foreground := false
			if tags != null:
				var tag := tags.get_pixel(x,y)
				foreground = tag.a > 0.0 and minf(tag.r,minf(tag.g,tag.b)) > 0.8
			else:
				var height := y-foot.y
				foreground = height > -43 and height < -18 and abs(x-foot.x)>9 and pixel.r>0.58 and pixel.r>pixel.g+0.13 and pixel.g>0.26
			if foreground:
				protect.set_pixel(x-area.position.x,y-area.position.y,pixel)
	var center := foot + PADDING
	var left := -PIECE_WIDTH/2
	if equipped.has("护腿"):
		draw_leg_piece(result,part_image(equipped["护腿"],direction,"护腿"),center+Vector2i(left,GREAVES),direction,pose,moving)
	if equipped.has("护甲"):
		var plate := part_image(equipped["护甲"],direction,"护甲")
		draw_chest(result,plate,center+Vector2i(left,SHOULDERS)+chest_shift,tags)
	if equipped.has("头盔"):
		var helmet_at := center+Vector2i(left,HEAD_TOP)+head_shift
		var helmet := part_image(equipped["头盔"],direction,"头盔")
		if helmet != null:
			var fitted_helmet := helmet.duplicate()
			var source_bounds := Rect2i(Vector2i.ZERO,source.get_size())
			for y in range(24,helmet.get_height()):
				for x in range(helmet.get_width()):
					var point := helmet_at-PADDING+Vector2i(x,y)
					var coverage := source.get_pixelv(point).a if source_bounds.has_point(point) else 0.0
					var pixel := helmet.get_pixel(x,y)
					pixel.a *= lerpf(1.0,coverage,smoothstep(24.0,34.0,float(y)))
					fitted_helmet.set_pixel(x,y,pixel)
			blend(result,fitted_helmet,helmet_at)
	result.blit_rect_mask(protect,protect,Rect2i(Vector2i.ZERO,protect.get_size()),area.position+PADDING)
	for row in face_rows:
		result.blit_rect(source,row,row.position+PADDING)
	return result

func draw_leg_piece(destination: Image, part: Image, at: Vector2i, direction: int, pose: int, moving: bool) -> void:
	if part == null:
		return
	var split := part.get_width()/2
	if direction == 1: split -= 2
	if direction == 2: split += 2
	var left_shift: Vector2i = WALK_LEFT_FOOT[direction][pose] if moving else Vector2i.ZERO
	var right_shift: Vector2i = WALK_RIGHT_FOOT[direction][pose] if moving else Vector2i.ZERO
	var bounds := Rect2i(Vector2i.ZERO,destination.get_size())
	for y in range(part.get_height()):
		for x in range(part.get_width()):
			var point := at+Vector2i(x,y)+(left_shift if x < split else right_shift)
			if not bounds.has_point(point):
				continue
			var under := destination.get_pixelv(point)
			var plate := part.get_pixel(x,y)
			if under.a > 0.0 and plate.a > 0.0:
				var shaded := under.lerp(plate,plate.a)
				shaded.a = under.a
				destination.set_pixelv(point,shaded)

func draw_chest(destination: Image, plate: Image, at: Vector2i, tags: Image) -> void:
	if plate == null:
		return
	if tags == null:
		blend(destination,plate,at)
		return
	var clipped := plate.duplicate()
	var tag_bounds := Rect2i(Vector2i.ZERO,tags.get_size())
	for y in range(plate.get_height()):
		for x in range(plate.get_width()):
			var point := at-PADDING+Vector2i(x,y)
			if not tag_bounds.has_point(point):
				clipped.set_pixel(x,y,Color.TRANSPARENT)
				continue
			var tag := tags.get_pixelv(point)
			if tag.a < 0.45 or tag.g < 0.78 or maxf(tag.r,tag.b) > 0.35:
				clipped.set_pixel(x,y,Color.TRANSPARENT)
	blend(destination,clipped,at)

func face_span(source: Image, area: Rect2i, y: int, head_anchor: Vector2i, direction: int) -> Vector2i:
	if direction == 3 or y < head_anchor.y-64 or y >= head_anchor.y-38:
		return Vector2i(-1,-1)
	var span := Vector2i(source.get_width(),-1)
	for x in range(maxi(area.position.x,head_anchor.x-25),mini(area.end.x,head_anchor.x+26)):
		var c := source.get_pixel(x,y)
		if c.a > 0.55 and c.r > 0.58 and c.r > c.g+0.12 and c.g > 0.29:
			span.x = mini(span.x,x)
			span.y = maxi(span.y,x)
	return span

func blend(destination: Image, part: Image, at: Vector2i) -> void:
	if part != null:
		destination.blend_rect(part,Rect2i(Vector2i.ZERO,part.get_size()),at)

func part_image(index: int, direction: int, part: String) -> Image:
	var key := "%d:%d:%s" % [index,direction,part]
	if pieces.has(key):
		return pieces[key]
	var model := model_image(index,direction)
	if model == null:
		return null
	var result: Image
	match part:
		"头盔":
			result = model.get_region(Rect2i(0,0,PIECE_WIDTH,47))
			# The paper doll wears the visor. Its face always comes from the gameplay cel.
			if direction != 3:
				for y in range(29,47):
					var opening := 12 if y < 32 else 16
					var first := 30-opening
					var last := 30+opening
					if direction == 2: first = 27; last = PIECE_WIDTH
					if direction == 1: first = 0; last = 33
					for x in range(first,last):
						result.set_pixel(x,y,Color.TRANSPARENT)
		"护甲":
			result = model.get_region(Rect2i(0,44,PIECE_WIDTH,32))
			var side := direction in [1,2]
			var mid := 30 + (2 if direction == 2 else (-2 if direction == 1 else 0))
			var idle_arm := PackedVector2Array(AttackTorso.WEAPON_ARM[direction])
			for y in range(result.get_height()):
				if index == MODELS["破旧铁"] and y < 5:
					# The top of the reference crop contains the chin and collar.
					result.fill_rect(Rect2i(0,y,PIECE_WIDTH,1),Color.TRANSPARENT)
					continue
				var width := 8 if y < 5 else (11 if y < 16 else (13 if y < 25 else 14))
				if side: width -= 2
				for x in range(PIECE_WIDTH):
					# The profile reference contains a resting cuff and fist inside the chest crop.
					# The walk frame already supplies that hand at its current gait position.
					var baked_hand := side and y >= 13 and y < 29 and Geometry2D.is_point_in_polygon(Vector2(x-PIECE_WIDTH/2+0.5,y+SHOULDERS+0.5),idle_arm)
					if abs(x-mid)>width or baked_hand:
						result.set_pixel(x,y,Color.TRANSPARENT)
			draw_shoulder_caps(result,index,direction,mid)
		"护腿":
			# Crop only the upper plate. The original pose provides both boots.
			result = model.get_region(Rect2i(0,78,PIECE_WIDTH,7))
	pieces[key] = result
	return result

func draw_shoulder_caps(plate: Image, index: int, direction: int, mid: int) -> void:
	var metal: Color = SHOULDER_METAL[index]
	var side := direction in [1,2]
	var outline := PackedVector2Array([Vector2(0,2),Vector2(3,0),Vector2(7,2),Vector2(10,6),Vector2(9,9),Vector2(5,10),Vector2(1,8),Vector2(0,5)])
	for sign_: int in [-1,1]:
		if side and sign_ == (-1 if direction == 1 else 1):
			continue
		var start := mid+sign_*(5 if side else 7)
		for y in range(10):
			for x in range(10):
				var point := Vector2(x+0.5,y+0.5)
				if not Geometry2D.is_point_in_polygon(point,outline):
					continue
				var rim := y-x*0.39
				var shade := metal.darkened(0.23+float(x)*0.018+float(y)*0.018)
				if rim >= 0.6 and rim < 1.8:
					shade = metal.lightened(0.14)
				elif rim >= 4.0 and rim < 5.2:
					shade = metal.lightened(0.04)
				if y >= 9 or x >= 9:
					shade = shade.darkened(0.39)
				plate.set_pixel(start+sign_*x,4+y,shade)

