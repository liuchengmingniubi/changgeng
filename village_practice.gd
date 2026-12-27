extends Control

const DURATION := 0.30
const TARGET_Y := 192.0
var archery := true
var art: Texture2D
var font: Font
var phase := -1.25
var flight := 0.0
var impact := Vector2.ZERO
var hits: Array[int] = []
var points := 0
var record := 0
var record_key: String
var game: Node

func setup(g: Node, use_bow: bool) -> void:
	game = g
	archery = use_bow
	font = g.font
	art = g.world_layout.desert_decor.get_texture("archery" if archery else "cuju")
	record_key = "archery_best" if archery else "cuju_best"
	record = int(g.flags.get(record_key,0))
	custom_minimum_size = Vector2(600,455)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func target() -> Vector2:
	var dx: float = (mini(2,hits.size())-1)*144.0 if archery else 0.0
	return Vector2(size.x/2+dx,TARGET_Y)

func sight() -> Vector2:
	return target()+Vector2(sin(phase)*92,cos(phase*2.0+0.6)*6)

func shoot() -> void:
	if flight > 0: return
	if hits.size() == 3:
		hits.clear()
		points = 0
		phase = -1.25
		return
	impact = sight()
	flight = DURATION
	game.play_sound("sword" if archery else "step")

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or is_queued_for_deletion(): return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_F,KEY_SPACE]:
		get_viewport().set_input_as_handled()
		shoot()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		shoot()

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	if flight > 0:
		flight = maxf(0,flight-delta)
		if flight == 0:
			var distance := impact.distance_to(target())
			var result := maxi(0,10-floori(distance/6.5)) if archery else (10 if distance <= 21 else 0)
			hits.append(result)
			points += result
			if result > 0: game.play_sound("hit")
			if hits.size()==3 and points > record:
				record=points
				game.flags[record_key]=record
				game.mark_dirty()
			phase = -1.25
	elif hits.size()<3:
		phase += delta*(1.7+hits.size()*0.36)
	queue_redraw()

func caption(text: String,y: float,px: int,color: Color) -> void:
	draw_string(font,Vector2(0,y),text,HORIZONTAL_ALIGNMENT_CENTER,size.x,px,color)

func _draw() -> void:
	var center := Vector2(size.x/2,TARGET_Y)
	var cream := Color("ffeaba")
	var jade := Color("223e36")
	draw_rect(Rect2(Vector2.ZERO,size),jade)
	draw_rect(Rect2(Vector2.ONE*6,size-Vector2.ONE*12),Color("ad8b4e"),false,1.5)
	caption("第 %d / 3 回合        得分 %d / 30        最佳 %d" % [mini(hits.size()+1,3),points,record],38,18,cream)
	if art != null:
		if archery:
			# Match the three centres at x=62, 158, 254 in the original rack.
			draw_texture_rect(art,Rect2(center-Vector2(237,126),art.get_size()*1.5),false)
		else:
			draw_texture_rect_region(art,Rect2(center-Vector2(155,122),Vector2(310,193)),Rect2(0,0,310,193))
			for side in [0,212]:
				draw_texture_rect_region(art,Rect2(center+Vector2(side-155,71),Vector2(98,41)),Rect2(side,193,98,41))
	if hits.size() < 3:
		var aim := sight()
		var dot := target()
		draw_arc(dot,74 if archery else 38,0,TAU,64,Color("f4bf57"),2,true)
		draw_colored_polygon(PackedVector2Array([dot+Vector2(-7,-88),dot+Vector2(7,-88),dot+Vector2(0,-78)]),cream)
		if flight > 0:
			var p := Vector2(center.x,340).lerp(impact,1.0-flight/DURATION)
			if archery:
				var v := (impact-Vector2(center.x,340)).normalized()
				draw_line(p,p-v*40,cream,3)
				draw_colored_polygon(PackedVector2Array([p+v*6,p-v*7+v.orthogonal()*5,p-v*7-v.orthogonal()*5]),Color.WHITE)
			elif art: draw_texture_rect_region(art,Rect2(p-Vector2(14,14),Vector2(28,28)),Rect2(104,193,44,41))
		else:
			for w in [4.0,2.0]:
				var c := Color("141e1b") if w==4 else Color("92fff0")
				draw_arc(aim,12,0,TAU,24,c,w,true)
				draw_line(aim-Vector2(17,0),aim+Vector2(17,0),c,w)
				draw_line(aim-Vector2(0,17),aim+Vector2(0,17),c,w)
	var marks := PackedStringArray()
	for i in range(3):
		marks.append("第%d次  %s" % [i+1,str(hits[i])+" 分" if i<hits.size() else "—"])
	caption("      ".join(marks),369,16,cream)
	var hint := "瞄准金圈内的靶心，按 F、空格或点击放箭" if archery else "瞄准风流眼，按 F、空格或点击踢球"
	if hits.size()==3: hint = "本轮 %d 分    ·    按 F 或点击再练一轮" % points
	caption(hint,420,19,Color("bce3ce"))
