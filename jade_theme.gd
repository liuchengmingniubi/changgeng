extends RefCounted

# Shared wood, parchment and brass for the inventory and village controls.
const INK := Color("512713")
const CREAM := Color("fff1bc")
const EDGE := Color("622e17")
const HONEY := Color("f6bd66")
const TEAL := Color("267963")
static var landscape: Texture2D

static func box(fill: Color, edge: Color, width: int=2, radius: int=6) -> StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=fill
	s.border_color=edge
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.corner_detail=4
	s.set_content_margin_all(0)
	return s

static func card(bg: String="fbd088",border: String="743918",radius: int=9) -> StyleBoxFlat:
	var s:=box(Color(bg),Color(border),3,radius)
	s.shadow_color=Color("31150765")
	s.shadow_size=5
	s.shadow_offset=Vector2(0,4)
	s.set_content_margin_all(10)
	return s

static func frame(compact:=false) -> StyleBoxFlat:
	var s:=card("fbd088","48200f")
	s.set_content_margin_all(10 if compact else 18)
	s.border_width_bottom=5
	return s

static func button(b: Button, kind: String="normal") -> void:
	var strong:=kind in ["primary","close","active"]
	var fill:=TEAL if strong else HONEY
	if kind=="close": fill=Color("bf4a24")
	for state in ["normal","hover","pressed","disabled","hover_pressed"]:
		var tint:=fill
		if state=="hover": tint=fill.lightened(0.1 if strong else 0.3)
		if state in ["pressed","hover_pressed"]: tint=fill.darkened(0.12)
		if state=="disabled": tint=Color("e2b87e")
		var s:=box(tint,Color("a8713c") if state=="disabled" else EDGE,2)
		s.border_width_bottom=2 if state in ["pressed","hover_pressed"] else 4
		s.content_margin_left=9
		s.content_margin_right=9
		s.content_margin_top=3
		s.content_margin_bottom=5
		if kind=="tab" and state=="normal":
			s.bg_color=Color.TRANSPARENT
			s.set_border_width_all(0)
		b.add_theme_stylebox_override(state,s)
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
		b.add_theme_color_override(state,CREAM if strong else INK)
	b.add_theme_color_override("font_disabled_color",Color("80502c"))
	b.add_theme_stylebox_override("focus",box(Color.TRANSPARENT,Color("ffef93")))
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND

static func install(panel: Control) -> void:
	if panel.has_meta("bronze_trim"): return
	panel.set_meta("bronze_trim",true)
	panel.add_child(load("res://bronze_trim.gd").new())

static func rivet(c: CanvasItem,p: Vector2,r: float) -> void:
	c.draw_circle(p,r+1,Color("56260f"))
	c.draw_circle(p,r,Color("b06521"))
	c.draw_circle(p-Vector2(0,1),r*0.82,Color("ffcd64"))
	c.draw_circle(p-Vector2.ONE*r*0.35,r*0.36,Color("fff8ca"))

static func coin(c: CanvasItem,p: Vector2) -> void:
	rivet(c,p,10)
	c.draw_circle(p,7,Color("c17929"),false,1)
	c.draw_rect(Rect2(p-Vector2(3,3),Vector2(6,6)),EDGE)

static func vignette(c: CanvasItem,rect: Rect2) -> void:
	if not landscape:
		landscape=load("res://assets/art/village_layout_v2/home-reference-exterior.png")
	c.draw_style_box(box(EDGE,EDGE),rect.grow(4))
	if landscape:
		c.draw_texture_rect_region(landscape,rect,Rect2(322,19,519,450))
		c.draw_rect(rect,Color("ffcd704a"))

static func plaque(canvas: Control,title: String,font: Font,w: int=214) -> void:
	var r:=Rect2(0,0,w,62)
	canvas.draw_style_box(card("7e3e1d","3a180c"),r)
	canvas.draw_style_box(box(Color("904921"),Color("e9a342")),r.grow(-6))
	for y in range(8,54):
		var tone:=Color("ac5d29").lerp(Color("612907"),(y-8.0)/46.0)
		canvas.draw_line(Vector2(10,y),Vector2(w-10,y),tone,1)
	for i in range(12):
		var start:=float((i*67)%(w-80))+10
		var level:=12.0+float((i*11)%39)
		canvas.draw_line(Vector2(start,level),Vector2(start+62,level+1),Color("ffbb5826"),1)
	canvas.draw_line(Vector2(10,10),Vector2(w-10,10),Color("df8c3b"),2)
	for x in [18,w-18]: rivet(canvas,Vector2(x,31),5)
	canvas.draw_string_outline(font,Vector2(0,41),title,HORIZONTAL_ALIGNMENT_CENTER,w,26,4,Color("4c210e"))
	canvas.draw_string(font,Vector2(0,41),title,HORIZONTAL_ALIGNMENT_CENTER,w,26,CREAM)

# Fine flecks are tiled inside the drawer. Keep the texture out of the HUD.
static var paper: Texture2D
static func grain(canvas: Control) -> void:
	if not paper:
		var image:=Image.create_empty(160,128,false,Image.FORMAT_RGBA8)
		var rng:=RandomNumberGenerator.new()
		rng.seed=208
		for i in range(270):
			var at:=Vector2i(rng.randi_range(0,157),rng.randi_range(0,126))
			image.fill_rect(Rect2i(at,Vector2i(1+i%2,1)),Color("a4531917") if i%3 else Color("fffae038"))
		paper=ImageTexture.create_from_image(image)
	canvas.draw_texture_rect(paper,Rect2(Vector2.ZERO,canvas.size),true)

static func modal_theme(font: Font) -> Theme:
	var t:=Theme.new()
	t.default_font=font
	t.default_font_size=16
	for state in ["normal","focus","read_only"]:
		var field:=box(Color("fff0c1"),TEAL if state=="focus" else EDGE)
		field.set_content_margin_all(6)
		t.set_stylebox(state,"LineEdit",field)
	for key in ["font_color","caret_color","font_readonly_color"]:
		t.set_color(key,"LineEdit",INK)
	for key in ["slider","grabber_area","grabber_area_highlight"]:
		var rail:=box(TEAL if key!="slider" else Color("b4763e"),EDGE,1,4)
		rail.set_content_margin_all(4)
		t.set_stylebox(key,"HSlider",rail)
	for kind in ["VScrollBar","HScrollBar"]:
		for state in ["scroll","grabber","grabber_pressed","grabber_highlight"]:
			var s:=box(Color("dda262") if state=="scroll" else Color("a25a2a"),Color("87491b"),1)
			s.set_content_margin_all(5)
			t.set_stylebox(state,kind,s)
	return t

static func place(parent: Control,child: Control,rect: Rect2) -> void:
	parent.add_child(child)
	child.position=rect.position
	child.size=rect.size

static func board(g: Node,dimensions: Vector2,title: String,back:=Callable()) -> Control:
	g.modal.position=(Vector2(1280,800)-dimensions)*0.5
	g.modal.size=dimensions
	g.modal_body.get_child(0).hide()
	var content:=Control.new()
	content.draw.connect(grain.bind(content))
	content.size_flags_vertical=Control.SIZE_EXPAND_FILL
	g.modal_body.add_child(content)
	var sign:=Control.new()
	sign.mouse_filter=Control.MOUSE_FILTER_IGNORE
	sign.z_index=7
	place(content,sign,Rect2(30,-40,214,62))
	sign.draw.connect(plaque.bind(sign,title,g.font))
	var close: Button=g.button("×",back if back.is_valid() else g.modal.hide)
	close.custom_minimum_size=Vector2(38,38)
	close.add_theme_font_size_override("font_size",23)
	button(close,"close")
	close.z_index=7
	place(content,close,Rect2(dimensions.x-70,-6,38,38))
	return content
