extends RefCounted
# 地图行走使用原图集，攻击使用包含双手与装备的完整原画帧。
const Hero = preload("res://hero_anim_data.gd")
const ItemArt = preload("res://item_art.gd")
const Motion = preload("res://weapon_motion.gd")
const Catalog = preload("res://craft_catalog.gd")
const AttackFrames = preload("res://hero_attack_frame_data.gd")
const ATTACK_FACING := [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP]

var walk: Texture2D          # 待机图集；背包头像与预览记录仍沿用这个字段
var flash: Texture2D         # 受击白闪
var frames: Array = []       # [朝向][帧] 待机帧区域，保持旧接口
var scale_factor := 1.0
const NPC_IDS := ["elder", "smith", "doctor", "merchant", "farmer", "innkeeper", "leather", "captain", "scout", "soldier", "medic", "guard_day", "guard_night"]
var npc_art = preload("res://npc_visual.gd").new()
const MAP_SHEET := "res://assets/art/hero_home_v4.png"
const MAP_GRIPS := [
	[Vector2(75, 274), Vector2(71, 281), Vector2(82, 266), Vector2(76, 278)],
	[Vector2(189, 262), Vector2(164, 274), Vector2(167, 270), Vector2(166, 269)],
	[Vector2(73, 260), Vector2(92, 269), Vector2(158, 259), Vector2(153, 261)],
	[Vector2(64, 265), Vector2(72, 272), Vector2(68, 262), Vector2(78, 268)],
]
const MAP_HEIGHT := 100.0
# The approved front idle cel used a 373 px crop. Keep its original pixel scale.
const MAP_REFERENCE_CROP := 373.0
const MAP_PIXEL_SCALE := MAP_HEIGHT / MAP_REFERENCE_CROP
const BASE_POSE_HEIGHT := 87.0
const MAP_CELL := Vector2(256, 384)
var map_texture: Texture2D
var map_flash: Texture2D
var map_regions: Array = []
var map_sole_rows: Array[int] = []
var attack_texture: Texture2D
var attack_flash: Texture2D
var attack_item := ""
var attack_sheet_loaded := false
var sheets := {}
var flashes := {}
var wardrobe_finish := preload("res://wardrobe_model.gd").new()
var locked_attacks := preload("res://locked_attack_renderer.gd").new()


func setup() -> void:
	npc_art.setup()
	# 新版二头身图集独立于旧攻击锚点；各帧以透明边界和脚底对齐。
	var atlas := Image.new()
	if atlas.load(MAP_SHEET) == OK:
		map_texture = ImageTexture.create_from_image(atlas)
		var white: Image = atlas.duplicate()
		white.adjust_bcs(1.0, 0.0, 0.0)
		white.adjust_bcs(2.0, 1.0, 1.0)
		map_flash = ImageTexture.create_from_image(white)
		var cell := Vector2i(atlas.get_width() / 4, atlas.get_height() / 4)
		for row in range(4):
			for col in range(4):
				var offset := Vector2i(col, row) * cell
				var frame := atlas.get_region(Rect2i(offset, cell))
				var used := frame.get_used_rect()
				map_regions.append(Rect2(Vector2(offset + used.position), Vector2(used.size)))
				map_sole_rows.append(offset.y + visible_sole_row(frame, used))
	var ok := true
	for kind in ["walk", "attack", "idle"]:
		var path: String = {
			"walk": Hero.WALK_SHEET,
			"attack": Hero.ATTACK_SHEET,
			"idle": Hero.IDLE_SHEET,
		}[kind]
		var source := Image.new()
		if source.load(path) != OK:
			ok = false
			continue
		sheets[kind] = ImageTexture.create_from_image(source)
		var white: Image = source.duplicate()
		white.adjust_bcs(1.0, 0.0, 0.0)
		white.adjust_bcs(2.0, 1.0, 1.0)
		flashes[kind] = ImageTexture.create_from_image(white)
	if not ok:
		return
	walk = sheets["idle"]
	flash = flashes["idle"]
	for row in range(4):
		var list: Array = []
		for col in range(Hero.IDLE_FRAMES):
			list.append(Rect2(col * Hero.CELL.x, row * Hero.CELL.y, Hero.CELL.x, Hero.CELL.y))
		frames.append(list)


func direction(v: Vector2) -> int:
	if absf(v.x) > absf(v.y):
		return 2 if v.x > 0 else 1
	return 3 if v.y < 0 else 0


func sheet_name(kind: String) -> String:
	return {
		"walk": "hero_walk_v28.png",
		"attack": "hero_attack_v28.png",
		"idle": "hero_idle_v28.png",
	}.get(kind, "")


func visible_sole_row(frame: Image, bounds: Rect2i) -> int:
	# Ignore isolated translucent edge pixels below the visible shoes.
	for y in range(bounds.end.y - 1, bounds.position.y, -1):
		var solid_pixels := 0
		for x in range(bounds.position.x, bounds.end.x):
			if frame.get_pixel(x, y).a >= 0.65:
				solid_pixels += 1
		if solid_pixels >= 5:
			return y + 1
	return bounds.end.y

func hero(g: Node, p: Vector2) -> void:
	if not sheets.has("idle"):
		return
	wardrobe_finish.set_equipment(g.equipment.worn)
	var dir := direction(g.facing)
	var attacking: bool = g.attack_time > 0.0
	var moving: bool = g.actual_walk
	var kind := "attack" if attacking else ("walk" if moving else "idle")
	var frame := 0
	var progress := 0.0
	if attacking:
		progress = clampf(1.0 - g.attack_time / maxf(0.001, g.attack_duration), 0.0, 0.999)
		frame = clampi(int(progress * Hero.ATTACK_FRAMES), 0, Hero.ATTACK_FRAMES - 1)
	elif kind == "walk":
		frame = int(g.movement_time * 9.0) % Hero.WALK_FRAMES
	else:
		frame = int(g.elapsed * 2.0) % Hero.IDLE_FRAMES

	if map_texture != null:
		draw_map_hero(g, p, dir, moving, attacking, progress)
		return
	var origin := (p - Vector2(Hero.CELL.x * 0.5, Hero.FOOT_LIFT)).round()
	var region := Rect2(frame * Hero.CELL.x, dir * Hero.CELL.y, Hero.CELL.x, Hero.CELL.y)
	var texture: Texture2D = flashes[kind] if g.hurt_flash > 0 else sheets[kind]
	var tint := Color("ffffff") if g.hurt_flash > 0 else Color("fff7e7")
	var hand: Vector2 = origin + Hero.hand(kind, dir, frame)

	g.draw_ellipse_shadow(p)
	# 背对镜头时剑在身后，先画剑再画人
	if attacking and dir == 3:
		strike(g, origin, dir, frame, progress, hand)
	g.draw_texture_rect_region(texture, Rect2(origin, Hero.CELL), region, tint)
	if attacking:
		if dir != 3:
			strike(g, origin, dir, frame, progress, hand)
	else:
		held(g, p, hand)


func draw_map_hero(g: Node, p: Vector2, dir: int, moving: bool, attacking: bool, progress: float) -> void:
	preload("res://home_art_finish.gd").shadow(g, p, MAP_HEIGHT)
	if attacking:
		# Ease the wind-up and follow-through without moving the planted foot or hit frames.
		var weapon: Dictionary=Catalog.WEAPONS.get(g.swing_item,{})
		var contact:=Motion.hit_window(weapon.get("kind",""),g.combo)
		if progress<contact.x:
			progress=contact.x*pow(progress/contact.x,1.24)
		elif progress>contact.y:
			var recover:=inverse_lerp(contact.y,1.0,progress)
			progress=lerpf(contact.y,1.0,1.0-pow(1.0-recover,1.32))
		if draw_map_attack(g,p,dir,progress): return
	var pose := int(g.movement_time * 9.0) % 4 if moving and not attacking else 1
	var region: Rect2 = map_regions[dir * 4 + pose]
	if region.size.y <= 0:
		return
	var scale_ := MAP_PIXEL_SCALE
	var size := region.size * scale_
	var sole_height := (map_sole_rows[dir * 4 + pose] - region.position.y) * scale_
	var destination := Rect2(p.round() - Vector2(roundi(size.x * 0.5), roundi(sole_height)), size)
	var texture := map_flash if g.hurt_flash > 0 else map_texture
	var cell_origin := Vector2(pose, dir) * MAP_CELL
	var grip: Vector2 = cell_origin + MAP_GRIPS[dir][pose]
	var hand := destination.position + (grip - region.position) * scale_
	var fitted := wardrobe_finish.has_model()
	var sway := cos(float(pose) * PI * 0.5) * deg_to_rad(7.0) if moving else 0.0
	var selected: String = g.quickbar[g.quickbar_index]
	var sword_in_front: bool = dir == 2 and Catalog.WEAPONS.get(selected, {}).get("kind", "") == "剑"
	var hand_tool := selected in ["斧子","镐子"]
	var in_front := sword_in_front or (hand_tool and dir != 3)
	if not in_front:
		held(g, p, hand, false, sway)
	if fitted:
		wardrobe_finish.draw_walk(g, map_texture, destination, region, p, dir, pose, moving and not attacking, g.hurt_flash > 0)
	else:
		g.draw_texture_rect_region(texture, destination, region)
	if in_front and held(g, p, hand, false, sway) and hand_tool:
		# Place the original fingers over the shaft, tracking each walking cel.
		var radius := 12.0 if pose == 1 else 14.0
		var palm := Rect2(grip-Vector2.ONE*radius,Vector2.ONE*radius*2)
		g.draw_texture_rect_region(texture,Rect2(hand-Vector2.ONE*radius*scale_,palm.size*scale_),palm)

func draw_hammer_ripple(g: Node, landing: Vector2, center: Vector2, progress: float) -> void:
	if progress < Motion.HAMMER_IMPACT:
		return
	var time := inverse_lerp(Motion.HAMMER_IMPACT, 1.0, progress)
	var flash := 1.0 - smoothstep(0.0, 0.44, time)
	g.draw_set_transform(landing, 0.0, Vector2(1.0, 0.56))
	g.draw_circle(Vector2.ZERO, 13.0 + 16.0 * time, Color(0.48, 0.25, 0.10, flash * 0.46))
	g.draw_circle(Vector2.ZERO, 9.0 + 13.0 * time, Color(1.0, 0.78, 0.44, flash * 0.52))
	g.draw_set_transform(Vector2.ZERO)
	g.draw_arc(center, Motion.HAMMER_RADIUS, 0.0, TAU, 48, Color(0.97, 0.68, 0.35, flash * 0.8), 2.0, true)
	for ring in range(3):
		var age := (time - ring * 0.14) / (1.0 - ring * 0.14)
		if age < 0.0:
			continue
		var alpha := 1.0 - smoothstep(0.14, 1.0, age)
		var radius := lerpf(13.0 + 3.0 * (2 - ring), Motion.HAMMER_RADIUS - ring * 4.0, 1.0 - pow(1.0 - age, 2.0))
		g.draw_arc(center, radius, 0.0, TAU, 36, Color(0.35, 0.17, 0.07, 0.77 * alpha), 6.0 - ring, true)
		g.draw_arc(center, radius, 0.0, TAU, 36, Color(1.0, 0.75, 0.40, 0.96 * alpha), 3.1 - ring * 0.55, true)
	for i in range(8):
		var axis := Vector2.from_angle(i * TAU / 8.0 + 0.25)
		var dust := landing + axis * (10.0 + 25.0 * time) * Vector2(1.0, 0.55)
		var height := sin(time * PI) * (9.0 + (i % 3) * 3.0)
		var size := 2.0 + (i % 3)
		g.draw_rect(Rect2(dust - Vector2(size / 2.0, height), Vector2(size, size)), Color(0.96, 0.72, 0.42, (1.0 - time) * 0.93))

func draw_spear_trail(g: Node, hand: Vector2, heading: float, strength: float) -> void:
	var forward := Vector2.from_angle(heading)
	var tip := hand + forward * (ItemArt.SPEAR_TIP * ItemArt.SPEAR_WORLD_SCALE)
	var side := forward.orthogonal()
	for i in [-1, 1]:
		var start: Vector2 = tip + side * (i * 4.5)
		g.draw_colored_polygon(PackedVector2Array([
			start - forward * (24.0 * strength), start + side * (i * 1.6), start + forward * 7.0,
		]), Color(0.89, 0.97, 0.94, 0.76 * strength))

func load_attack_sheet(item: String, stem: String) -> bool:
	if attack_sheet_loaded and attack_item == item:
		return attack_texture != null
	attack_item = item
	attack_sheet_loaded = true
	attack_texture = null
	attack_flash = null
	var path := "res://assets/art/hero_attack_cels/%s.png" % stem
	if ResourceLoader.exists(path, "Texture2D"):
		attack_texture = ResourceLoader.load(path, "Texture2D", ResourceLoader.CACHE_MODE_IGNORE)
	else:
		var image := Image.load_from_file(path)
		if image != null and not image.is_empty():
			attack_texture = ImageTexture.create_from_image(image)
	return attack_texture != null


func attack_frame(clip: String, progress: float) -> int:
	var starts: Array = AttackFrames.STARTS[clip]
	for index in range(starts.size() - 1, 0, -1):
		if progress >= float(starts[index]):
			return index
	return 0


func draw_map_attack(g: Node, foot: Vector2, dir: int, progress: float) -> bool:
	var item: String = g.swing_item
	var spec: Array = AttackFrames.SETS.get(item, [])
	if spec.is_empty():
		return false
	var use_locked := locked_attacks.prepare(spec[0],wardrobe_finish)
	if not use_locked and not load_attack_sheet(item,spec[0]):
		return false
	var clip: String = spec[1]
	var row := dir
	if clip == "sword":
		var stage := clampi(g.combo,1,3)
		clip = Motion.sword_clip(stage)
		row += 4 * (stage-1)
	var index := attack_frame(clip, progress)
	var window:=Motion.hit_window(Catalog.WEAPONS.get(item,{}).get("kind",""),g.combo)
	var drive:=smoothstep(window.x*0.6,window.x,progress)*(1.0-smoothstep(window.y,0.96,progress))
	var facing: Vector2=ATTACK_FACING[dir]
	if drive>0.05:
		for n in range(5):
			var age:=clampf((progress-window.x+0.07)*2.5,0,1)
			var fleck:=foot-facing*(10+age*(13+n*3))+Vector2((n-2)*5,-sin(age*PI)*(3+n*2))
			g.draw_circle(fleck,2.6-age,Color(1,0.83,0.57,0.52*drive))
	match clip:
		"sword", "sword_rise":
			draw_sword_qi(g, foot, dir, progress, deg_to_rad(AttackFrames.ANGLES[clip][dir][index]),clip == "sword_rise")
		"hammer":
			var contact_frame := attack_frame(clip, Motion.HAMMER_IMPACT)
			var impact_angle := deg_to_rad(AttackFrames.ANGLES[clip][dir][contact_frame])
			var impact_grip: Vector2 = AttackFrames.GRIPS[clip][dir][contact_frame]
			var landing := foot + impact_grip + ItemArt.hammer_head_offset(item, impact_angle)
			if dir != 3:
				landing.y += 10.0
			var center := Motion.impact_center(foot, ATTACK_FACING[dir], Catalog.WEAPONS[item])
			draw_hammer_ripple(g, landing, center, progress)

	var texture := attack_texture
	if not use_locked and g.hurt_flash > 0.0 and not wardrobe_finish.has_model():
		if attack_flash == null:
			var white := attack_texture.get_image()
			if white.is_compressed():
				white.decompress()
			white.adjust_bcs(1.0, 0.0, 0.0)
			white.adjust_bcs(2.0, 1.0, 1.0)
			attack_flash = ImageTexture.create_from_image(white)
		texture = attack_flash
	var cell: Vector2 = locked_attacks.cell if use_locked else spec[2]
	var anchor: Vector2 = locked_attacks.anchor if use_locked else spec[3]
	var destination := Rect2((foot - anchor).round(), cell)
	var source := Rect2(Vector2(index, row) * cell, cell)
	if use_locked:
		locked_attacks.draw_frame(g,destination,source,self,dir,index,clip,g.hurt_flash > 0.0)
	elif wardrobe_finish.has_model():
		wardrobe_finish.draw_attack(g, attack_texture, destination, source, anchor, dir, clip, index, spec[0], g.hurt_flash > 0)
	else:
		g.draw_texture_rect_region(texture, destination, source)
	if clip == "spear":
		var trail := smoothstep(Motion.SPEAR_AIM, Motion.SPEAR_EXTENDED, progress) * (1.0 - smoothstep(Motion.SPEAR_EXTENDED, 0.62, progress))
		var hand: Vector2 = foot + AttackFrames.GRIPS[clip][dir][index]
		draw_spear_trail(g, hand, deg_to_rad(AttackFrames.ANGLES[clip][dir][index]), trail)
	elif clip == "sword_thrust":
		var strength := smoothstep(0.31,0.40,progress) * (1.0-smoothstep(0.49,0.62,progress))
		var grip: Vector2 = foot + AttackFrames.GRIPS[clip][dir][index]
		draw_sword_thrust(g,grip,deg_to_rad(AttackFrames.ANGLES[clip][dir][index]),strength)
	return true


func sword_qi_alpha(progress: float) -> float:
	if progress <= 0.22 or progress >= 0.78: return 0.0
	return sin((progress - 0.22) / 0.56 * PI)

func draw_sword_qi(g: Node, p: Vector2, dir: int, progress: float, heading: float, rising: bool = false) -> void:
	var alpha := sword_qi_alpha(progress)
	if alpha <= 0: return
	var phase := (progress - 0.22) / 0.56
	var forward: Vector2 = [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP][dir]
	var angle := forward.angle() + clampf(angle_difference(forward.angle(), heading), -1.0, 1.0) * 0.27
	var height := lerpf(-34.0,-50.0,phase) if rising else lerpf(-50.0,-34.0,phase)
	var center := p + Vector2(0,height)
	var radius := BASE_POSE_HEIGHT * (0.70 + phase * 0.12)
	for layer in range(3):
		var width: float = [18.0, 7.0, 2.5][layer]
		var color: Color = [Color(0.48, 0.79, 0.96, 0.20), Color(0.68, 0.91, 1.0, 0.70), Color(0.97, 1.0, 1.0, 0.95)][layer]
		color.a *= alpha
		var points := PackedVector2Array()
		for i in range(25):
			var t := float(i) / 24.0
			var a := angle + lerpf(-1.05, 1.05, t)
			var r := radius + width * sin(t * PI) * 0.5
			points.append(center + Vector2(cos(a) * r, sin(a) * r * 0.68))
		for i in range(23, 0, -1):
			var t := float(i) / 24.0
			var a := angle + lerpf(-1.05, 1.05, t)
			var r := radius - width * sin(t * PI) * 0.5
			points.append(center + Vector2(cos(a) * r, sin(a) * r * 0.68))
		g.draw_colored_polygon(points, color)

func draw_sword_thrust(g: Node, grip: Vector2, heading: float, strength: float) -> void:
	if strength <= 0.0:
		return
	var forward := Vector2.from_angle(heading)
	var side := forward.orthogonal()
	var tip := grip + forward*36.0
	g.draw_colored_polygon(PackedVector2Array([tip-forward*16.0,tip+side*5.0,tip+forward*21.0,tip-side*5.0]),Color(0.53,0.82,0.95,0.48*strength))
	g.draw_colored_polygon(PackedVector2Array([tip-forward*9.0,tip+side*1.5,tip+forward*17.0,tip-side*1.5]),Color(0.94,0.99,1.0,0.85*strength))


func strike(g: Node, origin: Vector2, dir: int, frame: int, progress: float, hand: Vector2) -> void:
	if not g.swing_item.is_empty():
		ItemArt.draw_swing(g, g.swing_item, str(g.swing_weapon.kind), hand, deg_to_rad(Hero.ATTACK_BLADE[dir][frame]))
		return
	var trail := PackedVector2Array()
	for i in range(maxi(0, frame - 2), frame + 1):
		var at: Vector2 = origin + Hero.hand("attack", dir, i)
		trail.append(at + Vector2.from_angle(deg_to_rad(Hero.ATTACK_BLADE[dir][i])) * 50.0)
	g.draw_sword_at(hand, deg_to_rad(Hero.ATTACK_BLADE[dir][frame]), progress, trail)


func held(g: Node, p: Vector2, hand_at: Vector2 = Vector2.INF, draw_palm: bool = true, sway: float = 0.0) -> bool:
	if g.life.waking or g.eating_time > 0:
		return false
	var item: String = str(g.quickbar[g.quickbar_index])
	if item == "" or int(g.inventory.get(item, 0)) <= 0:
		return false
	var side: int = -1 if g.facing.x < 0 else 1
	var hand: Vector2 = hand_at
	if hand_at == Vector2.INF:
		hand = (p + Vector2(side * 17, -32 + sin(g.movement_time * 9))).round()
		g.draw_line(p + Vector2(side * 11, -48), hand, Color("3f6f6c"), 6, false)
	ItemArt.draw_in_hand(g, item, hand, direction(g.facing), sway)
	if draw_palm:
		g.draw_rect(Rect2(hand - Vector2(3, 2), Vector2(6, 5)), Color("e3b78a"))
	return true


func npc(g: Node, p: Vector2, id: String) -> void:
	var state: Dictionary = g.npc_life.live[id]
	var facing: Vector2 = state.get("facing", Vector2.DOWN)
	npc_art.draw_actor(g, id, p, direction(facing), state.get("moving", false), float(state.get("walk_distance", 0.0)))
	g.world_layout.tag(g, p + Vector2(0, -108), g.npc_life.PEOPLE[id].name, true)
