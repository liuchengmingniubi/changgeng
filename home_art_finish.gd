extends RefCounted
## 家中美术收尾：绘制型光影，不改变素材、界面或碰撞。

static func ellipse(canvas: Node2D, center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(32):
		var a := TAU * float(i) / 32.0
		points.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	canvas.draw_colored_polygon(points, color)

static func shadow(canvas: Node2D, foot: Vector2, height: float) -> void:
	var scale_ := height / 148.0
	# A compact contact shadow starts beneath the sole, with a softer edge.
	for layer in [[24.0, 7.0, 0.08], [17.0, 5.0, 0.13], [11.0, 3.0, 0.26]]:
		ellipse(canvas, foot - Vector2(0, 2) * scale_, Vector2(layer[0], layer[1]) * scale_, Color(0.12, 0.075, 0.045, layer[2]))

static func atmosphere(canvas: Node2D, seconds: float) -> void:
	# 窗光仅增加稀疏浮尘，保留原图已烘焙的光束与投影。
	for i in range(14):
		var phase := fposmod(seconds * 0.035 + float(i) * 0.173, 1.0)
		var p := Vector2(197 + fposmod(float(i) * 39.7, 108.0) + phase * 32, 302 + fposmod(float(i) * 53.3, 160.0) - phase * 24)
		var alpha := sin(phase * PI) * 0.28
		canvas.draw_rect(Rect2(p.round(), Vector2(1.5, 1.5)), Color(1.0, 0.86, 0.57, alpha))
	var glow := 0.5 + 0.3 * sin(seconds * 2.1) + 0.2 * sin(seconds * 3.7)
	ellipse(canvas, Vector2(1101, 355), Vector2(27, 18), Color(1.0, 0.48, 0.12, 0.045 + glow * 0.035))
	ellipse(canvas, Vector2(1101, 355), Vector2(15, 10), Color(1.0, 0.71, 0.28, 0.05 + glow * 0.05))
	# 书桌油灯光心轻微呼吸，面积局限于灯罩与桌面。
	ellipse(canvas, Vector2(907, 346), Vector2(20, 30), Color(1.0, 0.75, 0.32, 0.015 + glow * 0.018))
