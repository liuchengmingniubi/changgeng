extends RefCounted
const SIGNS:=["drying","herbs","quiver","tower","scarecrow","hay","stele","brazier"]
const DARK:=Color("492217")
const WOOD:=Color("a04c25")
const GOLD:=Color("ffca68")
const TILE:=Color("414053")

static func beam(c: Node,a: Vector2,b: Vector2,w:=6.0,tone:=WOOD) -> void:
	c.draw_line(a,b,DARK,w+2,true)
	c.draw_line(a,b,tone,w,true)
	c.draw_line(a-Vector2(1,1),b-Vector2(1,1),tone.lightened(0.34),w*0.29,true)

static func draw(c: Node,id: String,p: Vector2,width: float) -> void:
	var h:=width/2
	match id:
		"drying","herbs":
			for s in [-1,1]:
				var x: float=(h-6)*s
				beam(c,p+Vector2(x,0),p+Vector2(x,-62))
				c.draw_circle(p+Vector2(x,-55),3,GOLD)
			beam(c,p+Vector2(-h,-55),p+Vector2(h,-55),4)
			if id=="drying":
				for i in range(2):
					var r:=Rect2(p+Vector2(-h+12+i*(h-9),-56),Vector2(h-15,36+i*6))
					var col:=Color("ebbc78") if i==0 else Color("397679")
					c.draw_rect(r.grow(1),DARK)
					c.draw_rect(r,col)
					for j in range(4):
						var at:=r.position+Vector2((j+0.5)*r.size.x/4,0)
						c.draw_line(at,at+Vector2(1,r.size.y),col.darkened(0.14),3)
					for y in [3,7]:
						c.draw_line(Vector2(r.position.x,r.end.y-y),r.end-Vector2(0,y),GOLD,1)
			else:
				beam(c,p+Vector2(-h,-21),p+Vector2(h,-21))
				for i in range(7):
					var q:=p+Vector2((i-3)*(width-30)/6,-54)
					for j in range(-3,4):
						c.draw_line(q,q+Vector2(j*2,17+posmod(i*3+j,8)),[Color("655229"),Color("98a831"),Color("dda12d")][posmod(i+j,3)],2.8)
					c.draw_circle(q+Vector2(0,4),2,GOLD)
					c.draw_circle(q+Vector2(0,27),5,Color("a64320"))
		"quiver":
			for i in range(-3,4):
				var tip:=p+Vector2(4*i,-56+i*2)
				beam(c,p+Vector2(i,0),tip,1.7)
				c.draw_line(tip,tip+Vector2(-2,9),Color("b13721"),3)
			beam(c,p,p-Vector2(0,28),18)
			for y in [4,26]: beam(c,p+Vector2(-10,-y),p+Vector2(10,-y),2,GOLD)
		"tower":
			for s in [-1,1]:
				var x: float=s*0.28*width
				beam(c,p+Vector2(x,0),p+Vector2(-x,-73),6)
				beam(c,p+Vector2(x,0),p+Vector2(x,-123),11)
				beam(c,p+Vector2(x-8,0),p+Vector2(x+8,0),10,TILE)
			for i in range(-4,5): beam(c,p+Vector2(i*10,-74),p+Vector2(i*10,-96),4)
			for y in [73,96]: beam(c,p+Vector2(-45,-y),p+Vector2(45,-y),8)
			for i in range(-11,12):
				var x:=i*4.0
				beam(c,p+Vector2(x*0.72,-148),p+Vector2(x*1.34,-118-0.003*x*x),5,TILE)
			beam(c,p+Vector2(-36,-148),p+Vector2(36,-148),7)
			for s in [-1,1]:
				var q:=p+Vector2(48*s,-108)
				c.draw_circle(q,8,DARK)
				c.draw_circle(q,7,Color("e74213"))
				c.draw_circle(q,4,GOLD)
		"stele":
			beam(c,p,p-Vector2(0,96),58,Color("796451"))
			for y in [5,17,90,100]:
				var k:=42 if y in [5,100] else 36
				beam(c,p+Vector2(-k,-y),p+Vector2(k,-y),10,Color("aa8364"))
			c.draw_rect(Rect2(p-Vector2(23,82),Vector2(46,56)),DARK)
			for i in range(2): c.draw_string(c.font,p+Vector2(-10,-59+i*25),"东沙"[i],HORIZONTAL_ALIGNMENT_LEFT,-1,20,GOLD)
		"scarecrow":
			beam(c,p,p-Vector2(0,80))
			beam(c,p-Vector2(h,51),p+Vector2(h,-48),5)
			beam(c,p-Vector2(0,52),p-Vector2(0,20),24,Color("337779"))
			c.draw_circle(p-Vector2(0,67),12,Color("d49851"))
			for x in [-4,4]: c.draw_circle(p+Vector2(x,-67),1.8,DARK)
			for i in range(8): beam(c,p+Vector2(-20+i*2,-74-i*1.5),p+Vector2(20-i*2,-74-i*1.5),2,Color("d89038"))
		"hay":
			for i in range(3):
				var at:=p+Vector2([-28,28,0][i],-18 if i<2 else -49)
				for j in range(-9,10):
					var w:=sqrt(90-j*j)*2.8
					beam(c,at+Vector2(-w,j*2),at+Vector2(w,j*2),2.5,Color("d99532").lightened(posmod(j*7,5)*0.065))
				for x in [-12,12]: beam(c,at+Vector2(x,-17),at+Vector2(x,17),2)
		"brazier":
			for i in [-1,1]: beam(c,p+Vector2(i*18,0),p+Vector2(-i*15,-26),5,TILE)
			beam(c,p+Vector2(-22,-27),p+Vector2(22,-27),13,TILE)
			for i in range(-4,5):
				var base:=p+Vector2(i*4,-32)
				var tip:=base+Vector2(3,-17+sin(c.elapsed*6+i)*8)
				c.draw_line(base,tip,Color("ed5114"),6)
				c.draw_line(base,tip.lerp(base,0.46),GOLD,4)
				c.draw_circle(tip-Vector2(3,fmod(c.elapsed*22+i*6+40,30)),1.1,GOLD)

static func bridge(g: Node,span: Rect2,view: Rect2) -> void:
	if not view.intersects(span): return
	g.world_layout.north_art.district.bridge(g,g.world_layout.left_art,span)
	for y in [span.position.y+4,span.end.y-4]:
		for i in range(8):
			var q:=Vector2(span.position.x+9+i*55,y)
			beam(g,q,q-Vector2(0,21),9)
			beam(g,q-Vector2(6,21),q+Vector2(6,-21),4,GOLD)
			if i!=7:
				beam(g,q-Vector2(0,13),q+Vector2(55,-13),4)

static func pier(g: Node,p: Vector2) -> void:
	for i in range(10):
		var q:=p-Vector2(79-i*10,0)
		beam(g,q-Vector2(0,30),q+Vector2(0,30),9,Color("a45d2b").lightened(posmod(i*7,5)*0.055))
		for y in [-24,24]: g.draw_circle(q+Vector2(0,y),1.2,DARK)
	for x in [-77,-29]:
		for y in [-27,27]:
			var q:=p+Vector2(x,y)
			beam(g,q+Vector2(0,6),q-Vector2(0,10),8)
			g.draw_circle(q-Vector2(0,10),4,GOLD)
	beam(g,p+Vector2(-32,-29),p+Vector2(-73,-58),2,Color("ce8a36"))
	g.draw_line(p+Vector2(-73,-59),p+Vector2(-93,-17),Color("ffe8ac"),1)
	g.draw_circle(p+Vector2(-93,-17),3,Color("eb4822"))

static func channels(g: Node,view: Rect2) -> void:
	if not view.intersects(Rect2(-160,1180,680,580)): return
	for path in [[Vector2(-125,1454),Vector2(201,1454)],[Vector2(201,1216),Vector2(201,1690)],[Vector2(201,1454),Vector2(467,1454)]]:
		beam(g,path[0],path[1],13,Color("9e6537"))
		beam(g,path[0],path[1],8,Color("277e89"))
		for i in range(15):
			var at: Vector2=path[0].lerp(path[1],i/15.0)
			g.draw_line(at,at+(path[1]-path[0]).normalized()*6,Color("98e6dd"),1)
	for x in [-43,201,430]:
		for i in range(-2,3): beam(g,Vector2(x+i*7,1442),Vector2(x+i*7,1467),6)

static func court(g: Node,l: RefCounted,view: Rect2) -> void:
	if not view.intersects(l.PLAZA): return
	var center: Vector2=l.PLAZA.get_center()
	for pad in [50,55,62]:
		g.draw_rect(l.PLAZA.grow(-pad),Color("88502e95") if pad!=55 else Color("ffdea6"),false,2)
	for radius in [194,181,166]:
		var ring: PackedVector2Array=l.north_art.district.ellipse(center,radius,0.77)
		g.draw_polyline(ring,Color("875034b8"),4,true)
		g.draw_polyline(ring,Color("f4cc8c"),2,true)
	for i in range(24):
		var v:=Vector2.from_angle(i*PI/12)
		var p:=center+v*Vector2(173,133)
		g.draw_circle(p,3,Color("8b4929"))
		g.draw_circle(p-Vector2.ONE,1.5,GOLD)
	l.north_art.district.plaza_carving(g,l.left_art,l.PLAZA)
