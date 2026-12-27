extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	while g.dialogue_panel.visible: g.next_dialog()
	g.inventory={"回血药水":6,"基础草药":18,"馒头":4,"《草药大全》":1,"《材料大全》":1}
	g.flags.quickbar_initialized=true
	g.flags.quickbar=["回血药水","","","","",""]
	g.refresh_quickbar()
	var open_button: Button=g.quickbar_panel.find_child("OpenBag",true,false)
	assert(open_button!=null)
	open_button.pressed.emit()
	await process_frame
	await process_frame
	var grid: GridContainer=g.modal.find_child("BagGrid",true,false)
	assert(grid.columns==6 and grid.get_child_count()==18)
	assert(g.modal.get_global_rect().encloses(grid.get_global_rect()))
	assert(grid.get_child(0).size==Vector2(96,96))
	assert(grid.get_global_rect().end.y<g.inventory_ui.item_heading.global_position.y)
	var profile: Control
	for node in g.modal.find_children("*","Control",true,false):
		if node.get_script()==preload("res://inventory_profile.gd"): profile=node
	assert(profile!=null and not profile.visible_slot(9))
	assert(not profile.get_global_rect().intersects(grid.get_global_rect()))
	var click:=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	click.position=profile.ACCESSORIES.get_center()
	profile._gui_input(click)
	assert(profile.visible_slot(9))
	for i in range(10):
		assert(Rect2(Vector2.ZERO,profile.size).encloses(profile.slot_rect(i)))
		assert(not profile.slot_rect(i).intersects(profile.ACCESSORIES))
	g.modal.hide()
	g.scene_id="village"
	g.time_minutes=600
	g.setup_scene()
	for actor in g.actors:
		if actor.id=="stall_1": g.player=actor.pos
	g.coins=60
	g.commerce.show(g,"stall_1")
	g.modal.find_child("Product1",true,false).pressed.emit()
	var quantity: SpinBox=g.modal.find_child("TradeQuantity",true,false)
	var confirm: Button=g.modal.find_child("ConfirmTrade",true,false)
	quantity.value=4
	assert(confirm.disabled)
	quantity.value=3
	assert(not confirm.disabled)
	confirm.pressed.emit()
	assert(g.inventory["馒头"]==7 and g.coins==12)
	print("PASS wood UI: HUD entry, 18 large cells, equipment expansion and changing product, overdraft, total")
	g.queue_free()
	await process_frame
	quit()
