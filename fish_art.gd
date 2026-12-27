extends RefCounted
const COLORS:={"银沙鲫":"c0dedc","青鳞鲤":"6fb9a9","石斑鳅":"cca875","月牙鲶":"888ebc","赤尾鳟":"eb8660","金背鲤":"ffbe44"}
static func paint(c: CanvasItem,id: String,p: Vector2,k: float,shadow:=false) -> void:
	var col:=Color(COLORS[id]) if not shadow else Color("08314997")
	var ink:=col.darkened(0.65)
	var fin:=Color("de6f39") if id in ["金背鲤","赤尾鳟"] else col.darkened(0.3)
	var edge:=PackedVector2Array([Vector2(-23,-2),Vector2(-15,-8),Vector2(-6,-9),Vector2(-3,-14),Vector2(8,-11),Vector2(7,-7),Vector2(14,-3),Vector2(24,-10),Vector2(21,0),Vector2(24,10),Vector2(14,3),Vector2(4,8),Vector2(5,13),Vector2(-5,9),Vector2(-15,7),Vector2(-23,2)])
	var points:=Transform2D(0,Vector2(k,k*(0.65 if id in ["石斑鳅","月牙鲶"] else 1.0)),0,p)*edge
	c.draw_colored_polygon(points,col if shadow else fin)
	if shadow: return
	c.draw_polyline(points,ink,k*1.7)
	c.draw_colored_polygon(PackedVector2Array([points[0],points[1],points[2],points[5],points[6],points[10],points[11],points[13],points[14],points[15]]),col)
	c.draw_line(p+Vector2(-12,4)*k,p+Vector2(6,2)*k,col.lightened(0.55),3*k)
	for i in range(4):
		c.draw_circle(p+Vector2(i*4-6,(i%2)*2-3)*k,k*1.6,col.darkened(0.27))
	c.draw_circle(p+Vector2(-15,-1)*k,k*2.7,ink)
	c.draw_circle(p+Vector2(-16,-2)*k,k,Color.WHITE)
