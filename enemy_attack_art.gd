extends RefCounted

const SAND_SHADOW := Color("71402e")
const SAND_RIM := Color("efbf83")
const SAND_CHIP := Color("c88752")
const DUST_TAIL := 0.24
const ATLAS_PATH := "res://assets/art/frontier_v1/enemy-sand-effects.png"
const GUST := Rect2(29, 218, 682, 294)
const SWEEP := Rect2(788, 67, 632, 558)
const PUFF := Rect2(1561, 124, 527, 469)
var atlas: Texture2D
var loaded := false

func setup() -> void:
	if loaded: return
	loaded = true
	if ResourceLoader.exists(ATLAS_PATH, "Texture2D"):
		atlas = load(ATLAS_PATH)
	elif FileAccess.file_exists(ATLAS_PATH):
		var source := Image.load_from_file(ATLAS_PATH)
		if source != null and not source.is_empty():
			atlas = ImageTexture.create_from_image(source)

func footprint(origin: Vector2, forward: Vector2, attack: Dictionary, rush_end: Vector2) -> PackedVector2Array:
	var kind: String = attack.attack
	var radius := float(attack.width)
	if kind == "sting" or kind == "claw":
		var tip := origin + forward * float(attack.reach)
		var edge := forward.orthogonal() * radius
		return PackedVector2Array([origin - edge, tip - edge, tip + edge, origin + edge])
	if kind == "slam" or origin.is_equal_approx(rush_end):
		var circle := PackedVector2Array()
		if kind == "slam": radius = float(attack.reach)
		for i in range(40):
			circle.append(origin + Vector2.from_angle(TAU * float(i) / 40.0) * radius)
		return circle
	var heading := (rush_end - origin).angle()
	var lane := PackedVector2Array()
	for i in range(13):
		lane.append(origin + Vector2.from_angle(heading + PI * (0.5 + float(i) / 12.0)) * radius)
	for i in range(13):
		lane.append(rush_end + Vector2.from_angle(heading + PI * (-0.5 + float(i) / 12.0)) * radius)
	return lane

func draw_warning(canvas: Node2D, points: PackedVector2Array, charge: float, opacity: float = 1.0) -> void:
	var strength := lerpf(0.65,1.0,charge)*opacity
	match points.size():
		4:
			draw_sand_trace(canvas,PackedVector2Array([points[0],points[1]]),strength)
			draw_sand_trace(canvas,PackedVector2Array([points[1],points[2]]),strength)
			draw_sand_trace(canvas,PackedVector2Array([points[2],points[3]]),strength)
		26:
			draw_sand_trace(canvas,PackedVector2Array([points[12],points[13]]),strength)
			draw_sand_trace(canvas,points.slice(13,26),strength)
			draw_sand_trace(canvas,PackedVector2Array([points[25],points[0]]),strength)
			draw_sand_trace(canvas,points.slice(0,13),strength*0.78)
		40:
			for i in range(4):
				draw_sand_trace(canvas,points.slice(i*10,i*10+10),strength)

func draw_sand_trace(canvas: Node2D, path: PackedVector2Array, strength: float) -> void:
	var last := path[0]
	for i in range(1,17):
		var t := float(i)/16.0
		var along := t*float(path.size()-1)
		var segment := mini(int(along),path.size()-2)
		var tangent := path[segment+1]-path[segment]
		var point := path[segment]+tangent*(along-float(segment))
		point += tangent.normalized().orthogonal()*(sin(float(i)*2.2)*0.58)
		var taper := smoothstep(0.0,0.22,t-0.025)*(1.0-smoothstep(0.78,1.04,t))
		var alpha := taper*strength
		canvas.draw_line(last+Vector2(0,0.8),point+Vector2(0,0.8),Color(SAND_SHADOW,alpha*0.9),1.2+taper,true)
		canvas.draw_line(last,point,Color(SAND_RIM,alpha*(0.76 if i%4 == 0 else 0.94)),1.1,true)
		last = point

func sand_grains(canvas: Node2D, at: Vector2, heading: float, width: float, travel: float, fade: float, count: int) -> void:
	var forward := Vector2.from_angle(heading)
	var side := forward.orthogonal()
	for i in range(count):
		var lane := float(posmod(i * 13, 19) - 9) / 9.0
		var gap := float(posmod(i * 17, 23)) / 22.0
		var ground := at + forward * (gap * travel) + side * (lane * width)
		var point := (ground - Vector2(0, float(i % 4) * travel * 0.09)).round()
		var shade := SAND_RIM if i % 3 == 0 else SAND_CHIP
		canvas.draw_rect(Rect2(point, Vector2(2 + i % 2, 1 + i % 2)), Color(shade, fade * 0.85))

func cloud(canvas: Node2D, region: Rect2, center: Vector2, size: Vector2, angle: float, alpha: float, mirror: bool = false) -> void:
	if atlas == null or alpha <= 0.0: return
	canvas.draw_set_transform(center, angle, Vector2(1.0, -1.0 if mirror else 1.0))
	canvas.draw_texture_rect_region(atlas, Rect2(-size * 0.5, size), region, Color(1.0, 1.0, 1.0, alpha))
	canvas.draw_set_transform(Vector2.ZERO)

func draw_release(canvas: Node2D, origin: Vector2, at: Vector2, forward: Vector2, attack: Dictionary, age: float) -> void:
	var active := float(attack.active)
	var length := active + DUST_TAIL
	var fade := smoothstep(0.0, 0.048, age) * (1.0 - smoothstep(active * 0.58, length, age))
	var spread := 1.0 - pow(1.0 - clampf(age / length, 0.0, 1.0), 2.0)
	var side := forward.orthogonal()
	var heading := forward.angle()
	var reach := float(attack.reach)
	match str(attack.attack):
		"slam":
			cloud(canvas, PUFF, origin, Vector2(73.0, 43.0) * (0.68 + spread), 0.0, fade * 0.48)
			for i in range(7):
				var ray := float(i) * TAU / 7.0 + 0.19 + float(i % 3) * 0.09
				var direction := Vector2.from_angle(ray)
				var center := origin + direction * (10.0 + reach * spread * (0.58 + (i % 3) * 0.10))
				var width := 52.0 + (i % 3) * 9.0 + spread * 22.0
				cloud(canvas, PUFF, center, Vector2(width, width * 0.53), ray * 0.45, fade * (0.70 + (i % 3) * 0.11), i % 2 == 0)
				sand_grains(canvas, center, ray, 10.0, 14.0 + spread * 19.0, fade, 5)
		"sting":
			var tip := origin + forward * (reach * lerpf(0.34, 0.83, spread))
			cloud(canvas, GUST, tip - forward * 13.0, Vector2(74.0 + spread * 35.0, 29.0 + spread * 8.0), heading, fade)
			cloud(canvas, PUFF, tip + forward * 8.0, Vector2(31.0, 23.0) * (0.8 + spread), heading, fade * 0.72)
			sand_grains(canvas, tip, heading, 8.0 + spread * 8.0, 13.0 + spread * 14.0, fade, 9)
		"claw":
			var arc := heading + lerpf(-0.46, 0.43, spread)
			var center := origin + forward * (26.0 + spread * 17.0) + side * lerpf(-13.0, 13.0, spread)
			cloud(canvas, SWEEP, center, Vector2(74.0 + spread * 21.0, 47.0 + spread * 18.0), arc, fade)
			cloud(canvas, PUFF, center + side * 9.0, Vector2(43.0, 28.0) * (0.7 + spread), arc, fade * 0.51)
			sand_grains(canvas, center, arc, 15.0 + spread * 13.0, 16.0 + spread * 12.0, fade, 10)
		"rush":
			var trail := origin.lerp(at, 0.56) - forward * (12.0 + spread * 11.0)
			var trail_width := 72.0 + origin.distance_to(at) * 0.80
			cloud(canvas, GUST, trail, Vector2(trail_width, 35.0 + spread * 17.0), heading, fade)
			cloud(canvas, PUFF, trail - side * 13.0, Vector2(44.0, 28.0) * (0.75 + spread), heading + 0.32, fade * 0.68, true)
			cloud(canvas, PUFF, at + side * 13.0 - forward * 21.0, Vector2(52.0, 34.0) * (0.63 + spread), heading - 0.46, fade * 0.73)
			sand_grains(canvas, trail, heading + PI, 19.0 + spread * 9.0, 36.0 + spread * 23.0, fade, 12)
