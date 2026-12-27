extends RefCounted
## V0.33 新钓具的矢量物品图标。只用绘制指令，不涉及任何 PNG/SVG 素材改动。
## item_art.draw 最前面调用本文件；返回 true 表示已经画完。

static func draw_item(canvas: Node, item: String, area: Rect2) -> bool:
	if item in ["短竹手竿", "皮缠韧竿", "蝎尾远投竿", "岩鳞硬竿", "金背名匠竿"]:
		_draw_rod(canvas, item, area)
		return true
	if item == "麦糠团":
		_draw_bait(canvas, area, Color("d6aa5c"), Color("8f5f27"), "wheat")
		return true
	if item == "草虫团":
		_draw_bait(canvas, area, Color("789b5b"), Color("3f5a2d"), "herb")
		return true
	if item == "酒香谷饵":
		_draw_bait(canvas, area, Color("bd7c51"), Color("6e3823"), "wine")
		return true
	return false

static func _pt(area: Rect2, x: float, y: float) -> Vector2:
	var s := minf(area.size.x, area.size.y) / 100.0
	return area.position + area.size * 0.5 + (Vector2(x, y) - Vector2(50, 50)) * s

static func _draw_rod(canvas: Node, item: String, area: Rect2) -> void:
	var s := minf(area.size.x, area.size.y) / 100.0
	var w := maxf(1.4, 6.2 * s)
	var dark := Color("382819")
	var pole := Color("cda363")
	if item == "皮缠韧竿":
		pole = Color("b28451")
	elif item == "蝎尾远投竿":
		pole = Color("d39b54")
	elif item == "岩鳞硬竿":
		pole = Color("70876f")
	elif item == "金背名匠竿":
		pole = Color("e0b95e")
	var points: Array[Vector2] = []
	if item == "蝎尾远投竿":
		for pair in [[18.0, 88.0], [36.0, 68.0], [55.0, 45.0], [72.0, 28.0], [82.0, 18.0], [88.0, 9.0], [92.0, 12.0]]:
			points.append(_pt(area, pair[0], pair[1]))
	else:
		for pair in [[17.0, 87.0], [40.0, 64.0], [64.0, 39.0], [86.0, 14.0]]:
			points.append(_pt(area, pair[0], pair[1]))
	var packed := PackedVector2Array(points)
	canvas.draw_polyline(packed, dark, w + maxf(1.0, 2.6 * s), true)
	# 竿身由粗到细：分段绘制，末端收细。
	for i in range(points.size() - 1):
		var k := 1.0 - float(i) / maxf(1.0, float(points.size() - 1)) * 0.62
		canvas.draw_line(points[i], points[i + 1], pole, maxf(1.2, w * k), true)
		canvas.draw_line(points[i] + Vector2(-0.7, -0.7) * s, points[i + 1] + Vector2(-0.7, -0.7) * s, pole.lightened(0.28), maxf(0.7, 1.2 * s), true)

	if item == "短竹手竿":
		# 竹节与铜箍。
		for i in range(1, 4):
			var p := points[0].lerp(points[3], float(i) / 4.0)
			canvas.draw_line(p + Vector2(-3, 3) * s, p + Vector2(3, -3) * s, Color("7b5329"), maxf(1.0, 2.2 * s), true)
		canvas.draw_circle(points[0].lerp(points[1], 0.28), 3.5 * s, Color("c1924d"))
		canvas.draw_circle(points[0].lerp(points[1], 0.28), 1.6 * s, dark)
	elif item == "皮缠韧竿":
		# 皮革缠柄和红绳。
		var a := points[0].lerp(points[1], 0.04)
		var b := points[0].lerp(points[1], 0.82)
		canvas.draw_line(a, b, Color("5f3c2a"), maxf(2.2, 8.0 * s), true)
		for i in range(4):
			var p := a.lerp(b, float(i) / 3.0)
			canvas.draw_line(p + Vector2(-4.5, 4.2) * s, p + Vector2(4.5, -4.2) * s, Color("aa6e48"), maxf(0.8, 1.6 * s), true)
		canvas.draw_line(b, b.lerp(points[2], 0.12), Color("a84336"), maxf(1.0, 2.2 * s), true)
		canvas.draw_line(points[1].lerp(points[2], 0.05), points[1].lerp(points[2], 0.28), Color("e0c38c"), maxf(0.8, 1.3 * s), true)
	elif item == "蝎尾远投竿":
		# 蝎节纹理与尾钩形弯曲梢。
		for i in range(1, points.size() - 2):
			canvas.draw_circle(points[i], 3.3 * s, Color("8d5b32"))
			canvas.draw_circle(points[i], 2.0 * s, Color("efc57d"))
		canvas.draw_line(points[points.size() - 2], points[points.size() - 1], Color("f1c16a"), maxf(1.5, 3.2 * s), true)
	elif item == "岩鳞硬竿":
		# 岩鳞叠片。
		for i in range(4):
			var p := points[0].lerp(points[3], 0.40 + float(i) * 0.135)
			var tri := PackedVector2Array([p + Vector2(-5, 4) * s, p + Vector2(0, -5) * s, p + Vector2(5, 4) * s])
			canvas.draw_colored_polygon(tri, Color("9eb293") if i % 2 == 0 else Color("536b56"))
			canvas.draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2]]), Color("334b3d"), maxf(0.7, 1.1 * s), true)
		canvas.draw_circle(points[0].lerp(points[1], 0.32), 4.2 * s, Color("7b5d39"))
		canvas.draw_circle(points[0].lerp(points[1], 0.32), 2.0 * s, Color("d5b374"))
	elif item == "金背名匠竿":
		# 金背银线，名匠印记与星点。
		canvas.draw_line(points[0].lerp(points[3], 0.26), points[3], Color("f7dc8b"), maxf(1.2, 2.6 * s), true)
		canvas.draw_line(points[0].lerp(points[1], 0.42), points[0].lerp(points[1], 0.92), Color("e8eee0"), maxf(0.7, 1.3 * s), true)
		var seal := points[0].lerp(points[1], 0.24)
		canvas.draw_circle(seal, 4.4 * s, Color("8d4d2c"))
		canvas.draw_rect(Rect2(seal - Vector2(2.2, 2.2) * s, Vector2(4.4, 4.4) * s), Color("f6d88b"), false, maxf(0.8, 1.4 * s))
		for i in range(3):
			var p := points[2].lerp(points[3], 0.15 + float(i) * 0.22) + Vector2(4, -3) * s
			canvas.draw_circle(p, 1.4 * s, Color("fff2b5"))
	# 竿梢导线环。
	var tip := points[points.size() - 1]
	canvas.draw_arc(tip, 3.0 * s, -PI * 0.5, PI * 1.5, 12, Color("e8d7a2"), maxf(0.9, 1.4 * s), true)

static func _draw_bait(canvas: Node, area: Rect2, fill: Color, shade: Color, kind: String) -> void:
	var s := minf(area.size.x, area.size.y) / 100.0
	var c := area.get_center()
	# 粗布上的一团饵料，外轮廓略带颗粒。
	var blob := PackedVector2Array()
	for i in range(12):
		var a := TAU * float(i) / 12.0
		var r := (27.0 + (3.0 if i % 3 == 0 else (-1.5 if i % 2 == 0 else 1.0))) * s
		blob.append(c + Vector2(cos(a), sin(a)) * r)
	canvas.draw_colored_polygon(blob, shade)
	var inner := PackedVector2Array()
	for i in range(12):
		var a := TAU * float(i) / 12.0
		inner.append(c + Vector2(cos(a), sin(a)) * (21.0 + (2.0 if i % 3 == 0 else 0.0)) * s)
	canvas.draw_colored_polygon(inner, fill)
	# 颗粒。
	for i in range(9):
		var a := float(i) * 2.37
		var rr := (5.0 + float(i % 3) * 4.0) * s
		var p := c + Vector2(cos(a), sin(a) * 0.75) * rr
		canvas.draw_circle(p, (1.6 + float(i % 2) * 0.7) * s, shade.lightened(0.14 if i % 2 == 0 else 0.28))
	if kind == "herb":
		# 两片青草叶。
		for side in [-1.0, 1.0]:
			var a := c + Vector2(side * 8.0, -3.0) * s
			var b := c + Vector2(side * 15.0, -18.0) * s
			canvas.draw_line(a, b, Color("4f7f45"), maxf(1.2, 2.4 * s), true)
			canvas.draw_circle(b, 2.0 * s, Color("89b56d"))
	elif kind == "wine":
		# 酒曲封口的红色小绳与金色谷粒。
		canvas.draw_arc(c, 12.0 * s, -PI * 0.2, PI * 1.15, 16, Color("f0c57b"), maxf(1.0, 2.0 * s), true)
		canvas.draw_circle(c + Vector2(13, -14) * s, 2.6 * s, Color("8f3d2e"))
		canvas.draw_circle(c + Vector2(-11, 8) * s, 2.0 * s, Color("f5d77f"))
	elif kind == "wheat":
		# 麦芒。
		for i in range(3):
			var p := c + Vector2(-11.0 + i * 10.0, -6.0) * s
			canvas.draw_line(p, p + Vector2(-2.0 + i * 2.0, -12.0) * s, Color("f4da8d"), maxf(0.9, 1.6 * s), true)
