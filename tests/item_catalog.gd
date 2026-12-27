extends SceneTree

const Art = preload("res://item_preview_art.gd")
const Outfit = preload("res://outfit_preview.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	while g.dialogue_panel.visible:
		g.next_dialog()
	var inventory: Dictionary = g.inventory.duplicate(true)
	var worn: Dictionary = g.equipment.worn.duplicate(true)
	var held: String = g.current_weapon_name()
	var catalog = g.inventory_ui.catalog
	catalog.show(g,"蝎尾长枪")
	await process_frame
	await process_frame
	assert(g.modal.size.x <= 1280 and g.modal.size.y <= 736)
	var items: Array = catalog.all_items()
	for item in g.CraftCatalog.WEAPONS.keys() + g.CraftCatalog.ARMOR.keys() + ["粗布","沙金麦","清水","《材料大全》","制作书·岩鳞剑"]:
		assert(items.has(item), "Missing codex entry: " + item)
	var list: ItemList = g.modal.find_children("*","ItemList",true,false)[0]
	assert(list.get_item_text(list.get_selected_items()[0]) == "蝎尾长枪")
	assert(catalog.stat_rows("蝎尾长枪").has(["基础攻击",str(g.CraftCatalog.WEAPONS["蝎尾长枪"].attack)]))
	assert(catalog.stat_rows("草药饼").has(["食用效果","精力 +%d" % g.cooking.ENERGY["草药饼"]]))
	for path in [Art.EXTRA_ATLAS,Art.OUTFIT_ATLAS]:
		assert(Art.atlas(path) != null, "Missing sprite atlas: " + path)
	catalog.show_outfits(g,"岩鳞护甲")
	await process_frame
	await process_frame
	assert(g.modal.size.x <= 1280 and g.modal.size.y <= 736)
	var pickers: Array = g.modal.find_children("*","OptionButton",true,false)
	assert(pickers[0].get_item_text(pickers[0].selected) == "岩鳞套装")
	assert(pickers[0].item_count == Outfit.SETS.size() and pickers[1].item_count == 1 + g.CraftCatalog.WEAPONS.size())
	for armor in range(pickers[0].item_count):
		pickers[0].item_selected.emit(armor)
		for weapon in range(pickers[1].item_count):
			pickers[1].item_selected.emit(weapon)
	assert(g.inventory == inventory and g.equipment.worn == worn and g.current_weapon_name() == held, "Trying on equipment must not alter gameplay")
	print("PASS item catalog: %d entries, live stats, textures, search selection and %d loadout previews" % [items.size(),pickers[0].item_count * pickers[1].item_count])
	g.queue_free()
	await process_frame
	quit()
