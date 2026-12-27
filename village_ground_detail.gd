extends RefCounted

# Static, walkable details in the same coordinates as the building footprints.
# Build two batches once, so moving the camera never regenerates the scatter.
var soil: ArrayMesh
var finishing: ArrayMesh
var vertices:=PackedVector2Array()
var colors:=PackedColorArray()
var rng:=RandomNumberGenerator.new()

func triangle(a: Vector2,b: Vector2,c: Vector2,tint: Color,fade:=false) -> void:
	vertices.append(a)
	vertices.append(b)
	vertices.append(c)
	colors.append(tint)
	colors.append(Color(tint,0.0) if fade else tint)
	colors.append(Color(tint,0.0) if fade else tint)

func batch() -> ArrayMesh:
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=vertices
	data[Mesh.ARRAY_COLOR]=colors
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{},Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	vertices=PackedVector2Array()
	colors=PackedColorArray()
	return mesh

func patch(center: Vector2,radii: Vector2,tint: Color) -> void:
	var first:=center+Vector2(radii.x,0)
	var last:=first
	for i in range(1,13):
		var edge:=center+Vector2.from_angle(TAU*i/12.0)*radii*rng.randf_range(0.81,1.19)
		if i==12: edge=first
		triangle(center,last,edge,tint,true)
		last=edge

func gravel(p: Vector2,r: float) -> void:
	var tilt:=rng.randf_range(-0.23,0.23)
	var x:=Vector2.from_angle(tilt)*r
	var y:=Vector2(0,r*rng.randf_range(0.47,0.69))
	var a:=p-x
	var b:=p-y-x*0.24
	var c:=p+x*0.64-y*0.69
	var d:=p+x
	var e:=p+y*0.82+x*0.32
	var f:=p-x*0.67+y*0.60
	var top:=Color("bb8054").lerp(Color("e4b17c"),rng.randf())
	triangle(a,d+x*0.91+y*0.47,e+y*0.84,Color("7f412776"))
	triangle(a,f,e,top.darkened(0.28))
	triangle(a,b,c,top.lightened(0.30))
	triangle(a,c,e,top)
	triangle(c,d,e,top.darkened(0.17))
	triangle(a,b,b+x*0.48,Color("ffe5ab"))

func scatter(p: Vector2,r: float,tuft: bool) -> void:
	patch(p,Vector2(r*5,r*2),Color("a853283f"))
	for i in range(7):
		var at:=p+Vector2(rng.randf_range(-3.6,3.6),rng.randf_range(-1.15,1.15))*r
		gravel(at,rng.randf_range(0.12,0.52)*r)
	gravel(p,r)
	if tuft:
		var root:=p-Vector2(r*1.5,1)
		for i in range(9):
			var foot:=root+Vector2(rng.randf_range(-4,4),rng.randf_range(-1,1))
			var tip:=foot+Vector2(rng.randf_range(-7,8),-rng.randf_range(3,10))
			triangle(foot-Vector2(1,0),tip,foot+Vector2(1,1),Color("82612a"))
			triangle(foot,tip,foot-Vector2(1.3,0.6),Color("e4c24c"))

# Warm reflected light along the right wall, and a denser contact edge at the sill.
func foundation(r: Rect2) -> void:
	var w:=r.size.x
	var h:=r.size.y
	var foot:=Vector2(r.get_center().x,r.end.y)
	patch(foot+Vector2(14,2),Vector2(w*0.79,47),Color("76341e5a"))
	for k in range(4):
		var pad:=2.8*k
		var a:=foot-Vector2(w*0.46+pad,12)
		var b:=foot+Vector2(w*0.46+pad,-12)
		var fall:=Vector2(clampf(h*0.21,20,42)+pad,clampf(h*0.14,17,29)+pad)
		var c:=b+fall
		var d:=a+fall
		var shade:=Color("642b1811")
		triangle(a,b,c,shade)
		triangle(a,c,d,shade)
		triangle(b-Vector2(0,h*0.52),b,c,shade)
	patch(foot,Vector2(w*0.60,10),Color("50261485"))
	for side in [-1.0,1.0]:
		scatter(foot+Vector2(side*w*0.46,rng.randf_range(2,8)),rng.randf_range(3,6),true)

func verge(a: Vector2,b: Vector2,depth: float,stone: bool) -> void:
	var length:=a.distance_to(b)
	var horizontal:=absf(a.x-b.x)>absf(a.y-b.y)
	for i in range(0,int(length),9):
		var at:=a.lerp(b,i/length)+Vector2(rng.randf_range(-3,3),rng.randf_range(-3,3))
		var size:=Vector2(rng.randf_range(13,32),depth*rng.randf_range(0.45,1.15))
		patch(at,size if horizontal else Vector2(size.y,size.x),Color("ffbd70a2") if stone else Color("99451b3b"))
		if rng.randf()<0.11: scatter(at,rng.randf_range(1.6,4.4),not stone)

# Scuffed ground and broken wheel tracks follow the existing walkable lanes.
func footpath(points: Array) -> void:
	for i in range(1,points.size()):
		var a: Vector2=points[i-1]
		var b: Vector2=points[i]
		var along:=a.direction_to(b)
		var across:=along.orthogonal()
		var length:=a.distance_to(b)
		for step in range(0,int(length),9):
			var t:=step/length
			var bend:=sin(t*PI)*(sin(step*0.021)*5.0+sin(step*0.008)*11.0)
			var pos:=a.lerp(b,t)+across*bend
			patch(pos,Vector2(34,27),Color("b7692d1c"))
			for side in [-1,1]:
				var rut: Vector2=pos+across*(side*10.0+rng.randf_range(-1,1))
				if rng.randf()<0.70:
					triangle(rut-across*1.5,rut+across*1.4,rut+along*16.0,Color("98451c22"))
				if rng.randf()<0.15:
					scatter(rut+across*side*9.0,rng.randf_range(1.5,3.6),false)

func prepare(layout: RefCounted,houses: Array) -> void:
	if soil!=null: return
	rng.seed=301
	for bank: Rect2 in layout.ROCK_BANKS:
		if bank.size.x>bank.size.y:
			var y:=bank.end.y if bank.position.y<0 else bank.position.y+28.0
			verge(Vector2(bank.position.x,y),Vector2(bank.end.x,y),39,false)
		else:
			verge(bank.position+Vector2(36,0),Vector2(bank.position.x+36,bank.end.y),66,false)
	for i in range(440):
		var at: Vector2=layout.BASE_RECT.position+layout.BASE_RECT.size*Vector2(rng.randf(),rng.randf())
		if layout.Home.FRAME.has_point(at) or absf(at.x-layout.river_x(at.y))<106: continue
		var margin:=minf(minf(at.y+280,2172-at.y),2896-at.x)
		var rim:=margin<215
		if rim or rng.randf()<0.44:
			scatter(at,rng.randf_range(2,8 if rim else 5),rng.randf()<0.39)
	for path in layout.SAND_LANES: footpath(path)
	soil=batch()
	var plaza: Rect2=layout.PLAZA.grow(-38)
	for rect: Rect2 in [layout.ROAD_RECTS[0],plaza]:
		var tr:=Vector2(rect.end.x,rect.position.y)
		var bl:=Vector2(rect.position.x,rect.end.y)
		verge(rect.position,tr,18,true)
		verge(bl,rect.end,18,true)
		if rect==plaza:
			verge(rect.position,bl,18,true)
			verge(tr,rect.end,18,true)
	for i in range(1,houses.size()):
		foundation(layout.house_footprint(i,houses[i][1]))
	foundation(layout.MILL_RECT)
	# Use placed feet rather than the source tables; this includes the chess tables
	# and avoids casting a shadow where the placement pass rejected a prop.
	for item in layout.props:
		if item.kind not in ["desert_decor","north_detail","anvil","cart","rack","noticeboard"]: continue
		var base: Rect2=item.rect
		var p: Vector2=item.get("at",Vector2(base.get_center().x,base.end.y))
		var width:=maxf(16.0,base.size.x)
		if item.get("sprite","")=="lantern":
			triangle(p-Vector2(6,0),p+Vector2(7,0),p+Vector2(49,15),Color("75391950"))
		patch(p+Vector2(8,2),Vector2(width*0.89,16),Color("6e311a77"))
		patch(p,Vector2(width*0.54,8),Color("4d271456"))
	finishing=batch()
