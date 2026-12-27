extends RefCounted

const Wood=preload("res://jade_theme.gd")
const Art=preload("res://item_art.gd")

static func identify(g: Node,speaker: String) -> String:
	if speaker=="陆承安": return "hero"
	for id in g.npc_life.PEOPLE:
		if speaker.get_slice(" · ",0)==g.npc_life.PEOPLE[id].name: return id
	for vendor in g.Market.ROSTER:
		if speaker==vendor.name: return vendor.skin
	return ""

static func draw_figure(c: Control,g: Node,id: String,rect: Rect2) -> void:
	var height:=rect.size.y*0.89
	var foot:=rect.get_center()+Vector2(0,height*0.5)
	if id=="hero" and g.actor_visual.map_texture and not g.actor_visual.map_regions.is_empty():
		var region: Rect2=g.actor_visual.map_regions[1]
		var width:=height*region.size.x/region.size.y
		c.draw_texture_rect_region(g.actor_visual.map_texture,Rect2(foot-Vector2(width/2,height),Vector2(width,height)),region)
		return
	var sprite: Dictionary=g.actor_visual.npc_art.sprites.get(id,{})
	if not sprite.is_empty():
		var scale:=Vector2.ONE*height/float(sprite.height)
		c.draw_mesh(sprite.poses[0][0],sprite.texture,Transform2D(0.0,scale,0.0,foot))

static func portrait(c: Control,g: Node,id: String) -> void:
	var rect:=Rect2(Vector2.ZERO,c.size)
	Wood.vignette(c,rect)
	c.draw_rect(rect,Color("ffce7b29"))
	draw_figure(c,g,id,rect)

static func meter(c: Control,amount: float) -> void:
	var width:=(c.size.x-36)/10.0
	for i in range(10):
		var rect:=Rect2(i*(width+4),0,width,10)
		c.draw_style_box(Wood.box(Color("deb077"),Color("be8447"),1,3),rect)
		rect.size.x*=clampf(amount/10.0-i,0.0,1.0)
		if rect.size.x>0: c.draw_style_box(Wood.box(Wood.TEAL,Wood.TEAL,0,3),rect)

static func add_meter(g: Node,body: Control,id: String,rect: Rect2) -> void:
	add_meter_value(body,rect,float(g.hearts.get(id,0)))

static func add_meter_value(body: Control,rect: Rect2,value: float) -> void:
	var meter_bar:=Control.new()
	Wood.place(body,meter_bar,rect)
	meter_bar.draw.connect(meter.bind(meter_bar,value))

static func conversation(g: Node,id: String,heading: String) -> VBoxContainer:
	var board:=Wood.board(g,Vector2(904,576),heading)
	var person: Dictionary=g.npc_life.PEOPLE[id]
	var picture:=Control.new()
	Wood.place(board,picture,Rect2(32,87,282,305))
	picture.draw.connect(portrait.bind(picture,g,id))
	var title: Label=g.label(person.name+"  ·  "+person.job,23)
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	Wood.place(board,title,Rect2(10,407,326,38))
	var bond: Label=g.label("亲密度   %.1f / 100" % float(g.hearts.get(id,0)),16)
	bond.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	Wood.place(board,bond,Rect2(23,449,300,30))
	add_meter(g,board,id,Rect2(54,489,238,10))
	var menu:=VBoxContainer.new()
	menu.add_theme_constant_override("separation",9)
	Wood.place(board,menu,Rect2(355,74,480,440))
	return menu

static func choice(g: Node,menu: VBoxContainer,title: String,action: Callable,primary:=false) -> Button:
	var b: Button=g.button(title,action)
	b.custom_minimum_size.y=46
	b.add_theme_font_size_override("font_size",17)
	if primary: Wood.button(b,"primary")
	menu.add_child(b)
	return b
