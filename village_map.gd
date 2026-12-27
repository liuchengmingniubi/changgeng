extends Control

const Layout = preload("res://world_layout.gd")
const Places = preload("res://guide_places.gd")
const Wood = preload("res://jade_theme.gd")
const MAP_PATH := "res://assets/art/village_layout_v2/village-mini.png"
const SIZE := Vector2(620,450)
const SCALE := SIZE / Layout.BASE_RECT.size
static var picture: Texture2D
var marker := Vector2.ZERO
var show_player := true
var sites: Dictionary={}
var tags: Dictionary={}
var selected:=""
var flag:=Vector2.INF
var picked:=Vector2.ZERO
var zoom:=1.0
var offset:=Vector2.ZERO
var dragging:=false
var origin:=Vector2.ZERO
var moved:=false
var labels:=true
signal picked_site(key: String)
signal scale_changed(value: float)

func map_rect(r: Rect2) -> Rect2:
	return Rect2(map_point(r.position),r.size*size/Layout.BASE_RECT.size*zoom)

func map_point(point: Vector2) -> Vector2:
	return (point-Layout.BASE_RECT.position)*size/Layout.BASE_RECT.size*zoom+offset

func base_point(point: Vector2) -> Vector2:
	return (point-offset)*Layout.BASE_RECT.size/(size*zoom)+Layout.BASE_RECT.position

func door_point(index: int,footprint: Rect2) -> Vector2:
	return map_point(Layout.Architecture.zhao_porch(footprint) if index==4 else Layout.base_door(index))

func _ready() -> void:
	custom_minimum_size=SIZE
	if size==Vector2.ZERO: size=SIZE
	clip_contents=true
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	if not picture:
		if ResourceLoader.exists(MAP_PATH,"Texture2D"):
			picture=load(MAP_PATH)
		elif FileAccess.file_exists(MAP_PATH):
			picture=ImageTexture.create_from_image(Image.load_from_file(MAP_PATH))
	if sites.is_empty(): sites=Places.places()

func constrain() -> void:
	tags.clear()
	offset=offset.clamp(size*(1.0-zoom),Vector2.ZERO)
	queue_redraw()

func magnify(factor: float,focus: Vector2) -> void:
	var next:=clampf(zoom*factor,1.0,3.0)
	offset=focus-(focus-offset)*next/zoom
	zoom=next
	constrain()
	scale_changed.emit(zoom)

func focus_site(key: String) -> void:
	selected=key
	if zoom>1.0:
		offset=size/2-(sites[key].at-Layout.BASE_RECT.position)*size/Layout.BASE_RECT.size*zoom
	constrain()

func key_at(at: Vector2) -> String:
	for key in tags:
		if tags[key].has_point(at): return key
	var point:=base_point(at)
	for key in sites:
		if sites[key].has("door_name") and sites[key].bounds.has_point(point): return key
	var nearest:=""
	var distance:=13.0
	for key in sites:
		var d:=map_point(sites[key].at).distance_to(at)
		if d<distance:
			nearest=key
			distance=d
	if nearest!="": return nearest
	for key in sites:
		if sites[key].bounds.has_point(point): return key
	return ""

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			magnify(1.25 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 0.8,event.position)
			accept_event()
		if event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:
				origin=event.position
				dragging=true
				moved=false
			elif dragging:
				dragging=false
				mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
				if not moved and Rect2(Vector2.ZERO,size).has_point(event.position):
					selected=key_at(event.position)
					picked=base_point(event.position)
					picked_site.emit(selected)
					queue_redraw()
			accept_event()
	if event is InputEventMouseMotion and dragging:
		if origin.distance_to(event.position)>5: moved=true
		if moved:
			mouse_default_cursor_shape=Control.CURSOR_DRAG
			offset+=event.relative
			constrain()
			accept_event()

func _get_tooltip(at: Vector2) -> String:
	var key:=key_at(at)
	if key=="": return ""
	var data: Dictionary=sites[key]
	if data.has("door_name"): return data.kind+"  ·  "+data.door_name
	return data.title+"  ·  "+data.kind

# Keep captions away from neighbouring roofs, other labels and doors.
func caption_rect(key: String,p: Vector2,w: float) -> Rect2:
	var box:=Vector2(w,24)
	var choices:=[Vector2(-w/2,6),Vector2(9,-12),Vector2(-w-9,-12),Vector2(-w/2,-32)]
	for shift in choices:
		var pos: Vector2=p+shift
		var r:=Rect2(Vector2(clampf(pos.x,4,size.x-w-4),pos.y),box)
		if r.end.y>size.y-4 or r.position.y<4 or r.has_point(p): continue
		var busy:=false
		for other in tags.values():
			if other.grow(2).intersects(r):
				busy=true
				break
		if busy: continue
		for id in sites:
			if id==key: continue
			var site: Dictionary=sites[id]
			if r.grow(4).has_point(map_point(site.at)) or (site.has("door_name") and map_rect(site.bounds).intersects(r)):
				busy=true
				break
		if not busy: return r
	return Rect2()

func flag_at(p: Vector2) -> void:
	draw_line(p,p-Vector2(0,33),Color("55240e"),4)
	draw_line(p,p-Vector2(0,33),Color("ffda7a"),1.5)
	var top:=p-Vector2(0,31)
	var points:=PackedVector2Array([top,top+Vector2(24,0),top+Vector2(18,8),top+Vector2(24,16),top+Vector2(0,16)])
	draw_colored_polygon(points,Wood.TEAL)
	points.append(top)
	draw_polyline(points,Wood.CREAM,1.5)
	Wood.rivet(self,top-Vector2(0,2),3)

func _draw() -> void:
	if picture: draw_texture_rect(picture,Rect2(offset,size*zoom),false)
	tags.clear()
	var font:=get_theme_default_font()
	for key in sites:
		var data: Dictionary=sites[key]
		var p:=map_point(data.at)
		if key==selected:
			draw_circle(p,12,Color("245e51"),false,4,true)
			draw_circle(p,12,Color("fff4c0"),false,1.5,true)
		draw_circle(p,3.7,Color("613615"),true,-1,true)
		draw_circle(p,2.3,Color("ffedb7"),true,-1,true)
		if not labels or data.label=="": continue
		var w:=font.get_string_size(data.label,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+16
		if not Rect2(Vector2.ZERO,size).has_point(p): continue
		var r:=caption_rect(key,p,w)
		if not r.has_area(): continue
		tags[key]=r
		draw_style_box(Wood.box(Wood.TEAL if key==selected else Color("542712ec"),Color("ffcd73"),1,5),r)
		draw_string(font,r.position+Vector2(0,17),data.label,HORIZONTAL_ALIGNMENT_CENTER,w,14,Wood.CREAM)
	if selected.is_empty() and picked!=Vector2.ZERO:
		draw_circle(map_point(picked),9,Wood.TEAL,false,3)
	if flag.is_finite(): flag_at(map_point(flag))
	if show_player:
		var here:=map_point(marker/Layout.SCALE)
		var pos:=here-Vector2(0,13)
		draw_colored_polygon(PackedVector2Array([pos+Vector2(-7,1),pos+Vector2(7,1),here]),Color("a63220"))
		draw_circle(pos,9,Color("fff0c2"),true,-1,true)
		draw_circle(pos,7,Color("b53622"),true,-1,true)
		draw_circle(pos,2.5,Color("fff0c2"),true,-1,true)
	draw_rect(Rect2(Vector2.ZERO,size),Color("855527"),false,4)
