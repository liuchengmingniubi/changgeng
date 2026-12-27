extends Control
const Catalog = preload("res://craft_catalog.gd")
const ItemArt = preload("res://item_art.gd")
var hero: Texture2D
var region:=Rect2()
var font: Font
var owner_game: Node
var accessories_open:=false
signal slot_clicked(slot: String)
const Wood=preload("res://jade_theme.gd")
const SLOT_NAMES := ["头盔","护甲","护腿","手套","鞋靴","时装","腰带","项链","戒指","手环"]
const ACCESSORIES := Rect2(34,511,306,46)

func _ready() -> void:
	custom_minimum_size=Vector2(374,590)
	mouse_filter=Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND

func slot_rect(i: int) -> Rect2:
	return Rect2(30+(i%5)*64,365+(i/5)*65,56,56)

func visible_slot(i: int) -> bool: return i<5 or accessories_open

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
		if ACCESSORIES.has_point(event.position): accessories_open=not accessories_open; queue_redraw(); accept_event(); return
		for i in range(SLOT_NAMES.size()):
			if visible_slot(i) and slot_rect(i).has_point(event.position): slot_clicked.emit(SLOT_NAMES[i]); accept_event()
func _get_tooltip(at: Vector2) -> String:
	if ACCESSORIES.has_point(at): return "显示或收起全部装备"
	for i in range(SLOT_NAMES.size()):
		if visible_slot(i) and slot_rect(i).has_point(at):
			var item: String=str(owner_game.equipment.worn.get(SLOT_NAMES[i],"")) if owner_game else ""
			return SLOT_NAMES[i]+("（空）" if item=="" else "："+item+"\n"+owner_game.equipment.description(item)+"\n点击卸下")
	return ""
func _make_custom_tooltip(text: String) -> Object:
	var helper=load("res://item_slot.gd").new()
	helper.icon_font=font; helper.tooltip_text=text
	var panel: Object=helper._make_custom_tooltip(text)
	helper.free()
	return panel
func centered(value: String,x: int,y: int,width: int,px: int,color: Color=Wood.INK) -> void:
	draw_string(font,Vector2(x,y),value,HORIZONTAL_ALIGNMENT_CENTER,width,px,color)

func _draw() -> void:
	draw_style_box(Wood.box(Color("9d562c"),Wood.EDGE,3,9),Rect2(Vector2.ZERO,size))
	draw_style_box(Wood.box(Color("ffe2a6"),Wood.HONEY),Rect2(Vector2.ZERO,size).grow(-10))
	centered("陆承安",72,54,138,25)
	centered("Lv. %d" % owner_game.level,216,54,66,19,Color("92532a"))
	Wood.vignette(self,Rect2(33,80,308,266))
	if hero and region.size.y>0: draw_character()
	for i in range(SLOT_NAMES.size()):
		if not visible_slot(i): continue
		var rect:=slot_rect(i)
		var item:=str(owner_game.equipment.worn.get(SLOT_NAMES[i],""))
		draw_style_box(Wood.box(Color("ecab60"),Wood.EDGE),rect)
		draw_style_box(Wood.box(Color.TRANSPARENT,Wood.HONEY,1),rect.grow(-4))
		if item.is_empty():
			centered(SLOT_NAMES[i],int(rect.position.x),int(rect.position.y)+33,56,14)
		else:
			ItemArt.draw(self,item,rect.grow(-6),false)
	if not accessories_open:
		var values:=["%d / %d" % [owner_game.hp,owner_game.max_hp],str(owner_game.attack_power),str(owner_game.defense)]
		for i in range(3):
			var x:=28+106*i
			centered(["生命","攻击","防御"][i],x,452,106,16)
			centered(values[i],x,482,106,19)
			if i: draw_line(Vector2(x,444),Vector2(x,480),Color("c58d50"),2)
	draw_style_box(Wood.box(Wood.TEAL,Wood.EDGE),ACCESSORIES)
	draw_line(Vector2(40,515),Vector2(334,515),Color("78bda0"),2)
	centered("收起装备栏" if accessories_open else "查看全部装备",34,541,306,18,Wood.CREAM)

func draw_character() -> void:
	var center := 187.0
	var renderer = owner_game.actor_visual if owner_game != null else null
	if renderer == null or renderer.map_texture != hero:
		var width := region.size.x/region.size.y*218.0
		draw_texture_rect_region(hero,Rect2(center-width/2,104,width,218),region)
		return
	var wardrobe = renderer.wardrobe_finish
	wardrobe.set_equipment(owner_game.equipment.worn)
	var pixel_scale: float = renderer.MAP_PIXEL_SCALE
	var size_ := region.size*pixel_scale
	var sole: float = (renderer.map_sole_rows[1]-region.position.y)*pixel_scale
	var target := Rect2(Vector2(-size_.x*0.5,-sole),size_)
	var foot := Vector2(center,324)
	draw_set_transform(foot,0.0,Vector2.ONE*2.42)
	if wardrobe.has_model():
		wardrobe.draw_walk(self,hero,target,region,Vector2.ZERO,0,1,false)
	else:
		draw_texture_rect_region(hero,target,region)
	draw_set_transform(Vector2.ZERO)
	var weapon: String = owner_game.quickbar[owner_game.quickbar_index]
	if Catalog.WEAPONS.has(weapon) and int(owner_game.inventory.get(weapon,0))>0:
		var kind: String = Catalog.WEAPONS[weapon].kind
		ItemArt.draw_swing(self,weapon,kind,foot+Vector2(-16,-31)*2.42,-2.37 if kind == "战锤" else -2.08,1.78)
