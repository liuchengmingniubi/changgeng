extends Node2D

const Wood=preload("res://jade_theme.gd")

func _ready() -> void:
	z_index=5
	get_parent().resized.connect(queue_redraw)

func _draw() -> void:
	var area: Vector2=get_parent().size
	if area.x<50 or area.y<35: return
	var compact: bool=get_parent().has_meta("compact_hud") or area.y<100
	var outer:=Rect2(Vector2.ZERO,area)
	draw_style_box(Wood.box(Color.TRANSPARENT,Color("994f25"),3 if compact else 8,7),outer.grow(-3))
	draw_style_box(Wood.box(Color.TRANSPARENT,Color("ffcf6d"),1 if compact else 3,6),outer.grow(-4))
	if not compact:
		draw_style_box(Wood.box(Color.TRANSPARENT,Wood.EDGE,2),outer.grow(-11))
		for x in [area.x*0.32,area.x*0.68]:
			draw_style_box(Wood.box(Color("a4551e"),Wood.EDGE,3),Rect2(x-32,-5,64,20))
			draw_style_box(Wood.box(Color("f1ac47"),Wood.EDGE,1,3),Rect2(x-23,-2,46,12))
			draw_line(Vector2(x-22,0),Vector2(x+22,0),Color("ffda7c"),2)
	var d:=7 if compact else 12
	for x in [d,area.x-d]:
		for y in [d,area.y-d]:
			Wood.rivet(self,Vector2(x,y),3 if compact else 6)
