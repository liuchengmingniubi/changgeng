extends Button
var item_name := ""
var quantity := 0
var unavailable := false
var icon_font: Font
var selected := false
var jade := false
var golden := false
var number := 0
const Wood = preload("res://jade_theme.gd")
var slot_minimum := Vector2(92,68)
var drag_payload := {}
signal dropped(payload: Dictionary)
signal context_requested
signal quantity_requested
static var atlas: Texture2D
const ICONS := {"镐子":Rect2(56,167,351,375),"斧子":Rect2(467,171,371,371),"父母遗书":Rect2(897,213,363,293),"初始种子":Rect2(1330,203,364,312),"锄头":Rect2(1769,166,353,376)}
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_RIGHT:
			context_requested.emit(); accept_event()
		elif event.button_index==MOUSE_BUTTON_LEFT and event.shift_pressed:
			quantity_requested.emit(); accept_event()

func _make_custom_tooltip(_for_text: String) -> Object:
	var panel:=PanelContainer.new()
	var style:=StyleBoxFlat.new(); style.bg_color=Color("fff0c1"); style.border_color=Wood.EDGE; style.set_border_width_all(2); style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel",style)
	var text:=RichTextLabel.new(); text.bbcode_enabled=true; text.fit_content=true; text.custom_minimum_size.x=360
	text.add_theme_color_override("default_color",Wood.INK); text.add_theme_font_size_override("normal_font_size",14)
	if icon_font: text.add_theme_font_override("normal_font",icon_font)
	text.text=tooltip_text; panel.add_child(text); return panel

func _get_drag_data(_position: Vector2) -> Variant:
	if item_name=="" or drag_payload.is_empty(): return null
	var preview:=Label.new()
	preview.text=item_name+" ×"+str(quantity)
	if icon_font: preview.add_theme_font_override("font",icon_font)
	set_drag_preview(preview)
	return drag_payload
func _can_drop_data(_position: Vector2,data: Variant) -> bool:
	return data is Dictionary and data.has("key") and not drag_payload.get("locked",false)
func _drop_data(_position: Vector2,data: Variant) -> void:
	dropped.emit(data)

func _ready() -> void:
	preload("res://item_art.gd").setup()
	custom_minimum_size = slot_minimum
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if item_name!="" else Control.CURSOR_ARROW
	if tooltip_text.is_empty(): tooltip_text = item_name+" ×"+str(quantity) if item_name!="" else "空格"
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
func _draw() -> void:
	var active:=selected or has_focus()
	var fill:=Color("f1b567") if golden else Color("e4a45e")
	if item_name.is_empty(): fill=Color("dea368")
	if is_hovered(): fill=Color("ffcd7c")
	if active: fill=Color("ffe099")
	var r:=Rect2(Vector2.ZERO,size)
	draw_style_box(Wood.box(fill,Wood.EDGE,3),r)
	draw_style_box(Wood.box(Color.TRANSPARENT,Color("ffce75"),1,4),r.grow(-4))
	draw_line(Vector2(6,size.y-6),size-Vector2(6,6),Color("b76837"),2)
	if active:
		draw_style_box(Wood.box(Color.TRANSPARENT,Color("fff370"),3),r.grow(1))
		for x in [1,size.x-1]:
			for y in [1,size.y-1]: draw_circle(Vector2(x,y),3,Color("fff8b2"))
	if number and icon_font:
		draw_colored_polygon(PackedVector2Array([Vector2(3,3),Vector2(24,3),Vector2(3,24)]),Color("90441c"))
		draw_string(icon_font,Vector2(5,14),str(number),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.WHITE)
	if item_name.is_empty():
		draw_circle(size/2,2,Color("ae6a38"))
		return
	var side:=minf(size.x,size.y)*0.78
	var target:=Rect2((size-Vector2.ONE*side)*0.5,Vector2.ONE*side)
	preload("res://item_art.gd").draw(self,item_name,target)
	if unavailable: draw_rect(target,Color("37130888"))
	if icon_font and quantity>1:
		var at:=Vector2(0,size.y-6)
		draw_string_outline(icon_font,at,str(quantity),HORIZONTAL_ALIGNMENT_RIGHT,size.x-7,16,5,Color("451e0d"))
		draw_string(icon_font,at,str(quantity),HORIZONTAL_ALIGNMENT_RIGHT,size.x-7,16,Color("fff8da"))
