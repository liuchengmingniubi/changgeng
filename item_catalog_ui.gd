extends RefCounted

const ItemArt = preload("res://item_art.gd")
const Catalog = preload("res://craft_catalog.gd")
const Motion = preload("res://weapon_motion.gd")
const Outfit = preload("res://outfit_preview.gd")
const CATEGORIES := ["全部","兵器","防具","工具","材料","补给","种子","文书"]
const ADDITIONAL_ITEMS := [
	"清水","沙金麦","《材料大全》","《草药大全》","旧军扣","写给姐姐的信","刻名水壶","旧线轴","麻绳",
	"通用手套制作书","通用腰带制作书","通用鞋靴制作书",
]
const STORY_ITEMS := ["父母遗书","军籍腰牌","《材料大全》","《草药大全》","旧军扣","写给姐姐的信","刻名水壶","旧线轴"]
const STORIES := {
	"父母遗书":"父母留在陆家旧宅的遗书。",
	"《材料大全》":"郭成给的手册，记着食物合成所需的材料。",
	"《草药大全》":"许素问给的手册，用于解锁回血药水合成。",
	"旧军扣":"田伯留下的旧军扣，和陆定山的往事有关。",
	"写给姐姐的信":"写给姐姐的私信。",
	"刻名水壶":"旧巡逻线上的水壶，壶身刻着小川的名字。",
	"旧线轴":"旧巡逻线上的制革线轴，冯厚可以辨认。",
	"沙金麦":"稀有种子收获的麦穗。",
}
var game: Node
var category_filter := "全部"
var query := ""
var current := ""
var selected_outfit := "布衣"
var selected_weapon := ""

func all_items() -> Array[String]:
	var found: Dictionary = {}
	var sources: Array = [
		ItemArt.NAMES, ADDITIONAL_ITEMS, Catalog.WEAPONS.keys(), Catalog.ARMOR.keys(),
		game.TOOL_SWINGS.keys(), game.cooking.RECIPES.keys(), game.farming.CROPS.keys(),
		game.inventory.keys(), game.equipment.worn.values(), game.flags.get("storage", {}).keys(),
		game.flags.get("pending_items", {}).keys(), game.commerce.stock(game, "merchant").keys(),
		game.commerce.stock(game, "leather").keys(),
	]
	for recipe in Catalog.RECIPES.values():
		sources.append(recipe.materials.keys())
		if not str(recipe.book).is_empty():
			found[recipe.book] = true
	for recipe in game.cooking.RECIPES.values():
		sources.append(recipe.materials.keys())
	for drop in Catalog.DROPS.values():
		sources.append(drop.materials.keys())
	for crop in game.farming.CROPS.values():
		found[crop.harvest] = true
	for group in sources:
		for item in group:
			if item is String and not item.is_empty() and item not in ["制作书","手套","腰带","鞋靴","项链","戒指","手环"]:
				found[item] = true
	var items: Array[String] = []
	items.assign(found.keys())
	items.sort_custom(func(a: String, b: String):
		return a.naturalnocasecmp_to(b) < 0 if category(a) == category(b) else CATEGORIES.find(category(a)) < CATEGORIES.find(category(b)))
	return items

func category(item: String) -> String:
	if Catalog.WEAPONS.has(item): return "兵器"
	if Catalog.ARMOR.has(item): return "防具"
	if game.TOOL_SWINGS.has(item): return "工具"
	if game.farming.CROPS.has(item) or item == "肥料": return "种子"
	if game.cooking.RECIPES.has(item) or item in ["回息药水","解毒药","止血绷带"]: return "补给"
	if item in STORY_ITEMS or item.contains("制作书"): return "文书"
	return "材料"

func stat_rows(item: String) -> Array:
	if Catalog.WEAPONS.has(item):
		var w: Dictionary = Catalog.WEAPONS[item]
		var area := "%d" % int(w.reach)
		if w.kind == "战锤":
			area = "半径 %d" % Motion.HAMMER_RADIUS
		elif w.kind == "长枪":
			area += "  ·  宽 %d" % (int(w.half_width) * 2)
		var combo := "下劈／前刺／上劈" if w.kind == "剑" else "%d 段" % w.combo
		return [["类型",w.kind],["基础攻击",str(w.attack)],["暴击率","%.0f%%" % (w.crit * 100.0)],["出招用时","%.2f 秒" % w.duration],["攻击范围",area],["破甲","%.0f%%" % (w.pierce * 100.0)],["连击",combo]]
	if Catalog.ARMOR.has(item):
		var a: Dictionary = Catalog.ARMOR[item]
		return [["部位",a.slot],["攻击","%+d" % a.attack],["防御","%+d" % a.defense],["生命上限","%+d" % a.hp]]
	if game.cooking.ENERGY.has(item):
		return [["食用效果","精力 +%d" % game.cooking.ENERGY[item]]]
	if item == "回血药水":
		return [["使用效果",game.item_description(item)]]
	if game.farming.CROPS.has(item):
		var crop: Dictionary = game.farming.CROPS[item]
		return [["作物",crop.name],["生长期","%d 天" % crop.days],["收获","%s ×%d" % [crop.harvest,crop.yield]]]
	if game.TOOL_SWINGS.has(item):
		return [["耐久","无限"]]
	return []

func related_rows(item: String) -> Array:
	var rows: Array = []
	var craft: Dictionary = Catalog.RECIPES.get(item, game.cooking.RECIPES.get(item, {}))
	if not craft.is_empty():
		var ingredients := PackedStringArray()
		for material in craft.materials:
			ingredients.append("%s ×%d" % [material,craft.materials[material]])
		rows.append(["制作材料","、".join(ingredients)])
		if str(craft.get("book","")) != "":
			rows.append(["所需手册",craft.book])
	if item.begins_with("制作书·"):
		rows.append(["可制作",item.trim_prefix("制作书·")])
	var drops := PackedStringArray()
	for kind in Catalog.DROPS:
		if Catalog.DROPS[kind].materials.has(item):
			drops.append(kind)
	if not drops.is_empty():
		rows.append(["掉落来源","、".join(drops)])
	if game.commerce.SELL.has(item):
		rows.append(["商铺收购","%d 文" % game.commerce.SELL[item]])
	var uses := PackedStringArray()
	for recipes in [Catalog.RECIPES,game.cooking.RECIPES]:
		for product in recipes:
			if recipes[product].materials.has(item):
				uses.append(product)
	if not uses.is_empty():
		rows.append(["制作去向","、".join(uses)])
	return rows

func draw_range(canvas: Control, w: Dictionary) -> void:
	var center := Vector2(70, canvas.size.y * 0.5)
	var scale_ := 0.68
	var reach := float(w.reach) * scale_
	var fill := Color("acbb91")
	var rim := Color("697854")
	match w.kind:
		"剑":
			var sector := PackedVector2Array([center])
			var angle := acos(float(w.cone))
			for i in range(17):
				sector.append(center + Vector2.from_angle(lerpf(-angle,angle,float(i)/16.0)) * reach)
			canvas.draw_colored_polygon(sector,fill)
			sector.append(center)
			canvas.draw_polyline(sector,rim,1.5,true)
			var half_width := Motion.THRUST_HALF_WIDTH*scale_
			var thrust := Rect2(center-Vector2(0,half_width),Vector2(reach,half_width*2.0))
			canvas.draw_rect(thrust,Color("6f8f665a"))
			canvas.draw_rect(thrust,Color("4e6a50"),false,1)
		"长枪":
			var half_width := float(w.half_width) * scale_
			var band := Rect2(center-Vector2(0,half_width),Vector2(reach,half_width*2.0))
			canvas.draw_rect(band,fill)
			canvas.draw_rect(band,rim,false,1.5)
		"战锤":
			var radius := Motion.HAMMER_RADIUS * scale_
			var impact := center + Vector2(reach-radius,0)
			canvas.draw_circle(impact,radius,fill)
			canvas.draw_arc(impact,radius,0,TAU,30,rim,1.5,true)
	canvas.draw_circle(center,4,Color("30483d"))

func title_button(text: String, callback: Callable) -> Button:
	return game.inventory_ui.jb(text, callback)

func theme_picker(picker: OptionButton) -> void:
	picker.add_theme_font_override("font",game.font)
	picker.add_theme_font_size_override("font_size",17)
	picker.custom_minimum_size.y = 42
	for state in ["normal","hover","pressed","focus"]:
		picker.add_theme_stylebox_override(state,game.inventory_ui.style("ffe5a9" if state=="hover" else "f5bf72","955128"))
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		picker.add_theme_color_override(state,Color("512713"))
	var popup := picker.get_popup()
	popup.add_theme_font_override("font",game.font)
	popup.add_theme_font_size_override("font_size",16)
	popup.add_theme_color_override("font_color",Color("512713"))
	popup.add_theme_color_override("font_hover_color",Color("173a30"))
	popup.add_theme_stylebox_override("panel",game.inventory_ui.style("ffe2a6","955128"))
	popup.add_theme_stylebox_override("hover",game.inventory_ui.style("edac59","955128"))

func add_row(parent: VBoxContainer, key: String, value: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",12)
	var caption: Label = game.label(key, 15, "72572f")
	caption.custom_minimum_size.x = 92
	row.add_child(caption)
	var data: Label = game.label(value, 16)
	data.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	data.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(data)
	parent.add_child(row)

func show(g: Node, preferred: String = "") -> void:
	game = g
	if not preferred.is_empty():
		current = preferred
		category_filter = "全部"
		query = ""
	game.inventory_ui.prepare(game, "物品图鉴")
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation",18)
	game.modal_body.add_child(columns)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 338
	columns.add_child(left)
	var filter := OptionButton.new()
	theme_picker(filter)
	for name_ in CATEGORIES:
		filter.add_item(name_)
	filter.selected = CATEGORIES.find(category_filter)
	left.add_child(filter)
	var search := LineEdit.new()
	search.add_theme_font_override("font",game.font)
	search.add_theme_font_size_override("font_size",16)
	search.add_theme_color_override("font_color",Color("512713"))
	search.add_theme_color_override("font_placeholder_color",Color("7d4c2b"))
	search.add_theme_color_override("caret_color",Color("512713"))
	search.add_theme_stylebox_override("normal",game.inventory_ui.style("fff0c1","bd7636"))
	search.add_theme_stylebox_override("focus",game.inventory_ui.style("fff0c1","945022"))
	search.placeholder_text = "搜索物品"
	search.text = query
	search.custom_minimum_size.y = 42
	left.add_child(search)
	var list := ItemList.new()
	list.add_theme_font_override("font",game.font)
	list.add_theme_font_size_override("font_size",17)
	list.add_theme_color_override("font_color",Color("512713"))
	list.add_theme_color_override("font_selected_color",Color("ffebc2"))
	list.add_theme_stylebox_override("panel",game.inventory_ui.style("fff0c1","bd7636"))
	list.add_theme_stylebox_override("selected",game.inventory_ui.style("267963","749373"))
	list.add_theme_stylebox_override("selected_focus",game.inventory_ui.style("226351","b18b4c"))
	list.add_theme_constant_override("v_separation",7)
	list.custom_minimum_size.y = 440
	left.add_child(list)
	var panel := PanelContainer.new()
	panel.name = "ItemCatalogCard"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel",game.inventory_ui.style("ffe2a6","9f5627"))
	columns.add_child(panel)
	var detail := VBoxContainer.new()
	detail.add_theme_constant_override("separation",10)
	panel.add_child(detail)
	var footer := HBoxContainer.new()
	game.modal_body.add_child(footer)
	footer.add_child(title_button("返回行囊",func(): game.inventory_ui.show_bag(game)))
	footer.add_child(title_button("套装试穿",func(): show_outfits(game,current)))
	var items := all_items()
	var update := func():
		list.clear()
		var initial := -1
		for item in items:
			if (category_filter != "全部" and category(item) != category_filter) or (not query.is_empty() and item.findn(query) < 0):
				continue
			var index := list.add_item(item)
			if item == current: initial = index
		if list.item_count == 0:
			current = ""
		else:
			initial = maxi(0,initial)
			list.select(initial)
			list.ensure_current_is_visible()
			current = list.get_item_text(initial)
		show_item(detail, current)
	list.item_selected.connect(func(index: int):
		current = list.get_item_text(index)
		show_item(detail, current))
	filter.item_selected.connect(func(index: int):
		category_filter = CATEGORIES[index]
		update.call())
	search.text_changed.connect(func(value: String):
		query = value.strip_edges()
		update.call())
	update.call()

func show_item(detail: VBoxContainer, item: String) -> void:
	for child in detail.get_children():
		detail.remove_child(child)
		child.queue_free()
	if item.is_empty():
		detail.add_child(game.label("没有符合条件的物品", 18))
		return
	detail.add_child(game.label(item, 26))
	var count: int = game.inventory.get(item,0)
	detail.add_child(game.label("%s  ·  随身持有 %d" % [category(item),count],15))
	var middle := HBoxContainer.new()
	middle.add_theme_constant_override("separation",14)
	detail.add_child(middle)
	var picture := Control.new()
	picture.custom_minimum_size = Vector2(254,240)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.draw.connect(func():
		picture.draw_rect(Rect2(Vector2.ZERO,picture.size),Color("f1bc76"))
		picture.draw_rect(Rect2(Vector2(5,5),picture.size-Vector2(10,10)),Color("a45b25"),false,1)
		picture.draw_circle(picture.size*0.5,88,Color("ffdf99"))
		ItemArt.draw(picture,item,Rect2(picture.size*0.5-Vector2(98,98),Vector2(196,196)),false)
		if item.contains("制作书"):
			var product := item.trim_prefix("制作书·")
			if item.begins_with("通用"):
				product = "普通皮革" + item.trim_prefix("通用").trim_suffix("制作书")
			if Catalog.RECIPES.has(product) or Catalog.ARMOR.has(product):
				var seal := Rect2(picture.size-Vector2(84,76),Vector2(70,62))
				picture.draw_rect(seal,Color("f7b459"))
				picture.draw_rect(seal,Color("8d7547"),false,2)
				ItemArt.draw(picture,product,seal.grow(-5),false))
	middle.add_child(picture)
	var stats := VBoxContainer.new()
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.add_child(stats)
	var rows := stat_rows(item)
	if rows.is_empty():
		var description: Label = game.label(STORIES.get(item,game.item_description(item)),16)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stats.add_child(description)
	else:
		for row in rows:
			add_row(stats,row[0],row[1])
	if Catalog.WEAPONS.has(item):
		var diagram := Control.new()
		diagram.custom_minimum_size.y = 130
		diagram.draw.connect(func(): draw_range(diagram,Catalog.WEAPONS[item]))
		var range_title := "命中范围 · 劈斩／前刺" if Catalog.WEAPONS[item].kind == "剑" else "命中范围示意"
		stats.add_child(game.label(range_title,14,"72572f"))
		stats.add_child(diagram)
	for row in related_rows(item):
		add_row(detail,row[0],row[1])
func show_outfits(g: Node, item: String = "") -> void:
	game = g
	if Catalog.WEAPONS.has(item):
		selected_weapon = item
	elif Catalog.ARMOR.has(item):
		for set_ in Outfit.SETS:
			if item in Outfit.SETS[set_] or item.replace("破旧皮革","普通皮革") in Outfit.SETS[set_]:
				selected_outfit = set_
				break
	game.inventory_ui.prepare(game, "套装试穿")
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation",22)
	game.modal_body.add_child(columns)
	var figure := Outfit.new()
	figure.name = "OutfitPortrait"
	figure.custom_minimum_size = Vector2(570,503)
	var hero = game.actor_visual
	if hero.map_texture != null and hero.map_regions.size() > 1:
		figure.base_texture = hero.map_texture
		figure.base_region = hero.map_regions[1]
		figure.base_grip = (Vector2(256,0) + hero.MAP_GRIPS[0][1] - figure.base_region.position) / figure.base_region.size
		figure.base_sole = hero.map_sole_rows[1]-figure.base_region.position.y
		figure.base_scale = hero.MAP_PIXEL_SCALE
	elif hero.walk != null and not hero.frames.is_empty():
		figure.base_texture = hero.walk
		figure.base_region = hero.frames[0][1]
	columns.add_child(figure)
	var controls := VBoxContainer.new()
	controls.add_theme_constant_override("separation",10)
	controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(controls)
	var outfit_picker := OptionButton.new()
	var weapons: Array = [""] + Catalog.WEAPONS.keys()
	var weapon_picker := OptionButton.new()
	for name_ in Outfit.SETS:
		outfit_picker.add_item(name_)
	for name_ in weapons:
		weapon_picker.add_item("空手" if name_ == "" else name_)
	outfit_picker.selected = Outfit.SETS.keys().find(selected_outfit)
	weapon_picker.selected = weapons.find(selected_weapon)
	for picker in [outfit_picker, weapon_picker]:
		theme_picker(picker)
		controls.add_child(game.label("套装" if picker == outfit_picker else "手持武器",16))
		controls.add_child(picker)
	var details := VBoxContainer.new()
	controls.add_child(details)
	var refresh := func():
		figure.outfit = selected_outfit
		figure.weapon = selected_weapon
		figure.queue_redraw()
		for child in details.get_children():
			details.remove_child(child)
			child.queue_free()
		var equipped: Array = Outfit.SETS[selected_outfit]
		var totals := {"attack":0,"defense":0,"hp":0}
		for key in equipped:
			for stat in totals: totals[stat] += int(Catalog.ARMOR[key][stat])
		add_row(details,"套装部件","、".join(equipped) if not equipped.is_empty() else "布衣")
		add_row(details,"装备加成","攻击 %+d　防御 %+d　生命 %+d" % [totals.attack,totals.defense,totals.hp])
		if not selected_weapon.is_empty():
			var w: Dictionary = Catalog.WEAPONS[selected_weapon]
			add_row(details,"武器基础","攻击 %d　暴击 %.0f%%　出招 %.2f 秒" % [w.attack,w.crit*100.0,w.duration])
		if not equipped.is_empty() or not selected_weapon.is_empty():
			var pieces := equipped.duplicate()
			if not selected_weapon.is_empty():
				pieces.append(selected_weapon)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation",6)
			details.add_child(row)
			for key in pieces:
				var part := VBoxContainer.new()
				part.custom_minimum_size.x = 112
				row.add_child(part)
				var icon = preload("res://item_slot.gd").new()
				icon.item_name = key
				icon.slot_minimum = Vector2(112,72)
				icon.jade = true
				icon.disabled = true
				part.add_child(icon)
				var name_: Label = game.label(key,14)
				name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				part.add_child(name_)
	outfit_picker.item_selected.connect(func(index: int):
		selected_outfit = outfit_picker.get_item_text(index)
		refresh.call())
	weapon_picker.item_selected.connect(func(index: int):
		selected_weapon = weapons[index]
		refresh.call())
	refresh.call()
	var footer := HBoxContainer.new()
	game.modal_body.add_child(footer)
	footer.add_child(title_button("返回行囊",func(): game.inventory_ui.show_bag(game)))
	footer.add_child(title_button("物品图鉴",func(): show(game)))
