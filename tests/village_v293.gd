extends SceneTree

const Market = preload("res://village_market.gd")
const Practice = preload("res://village_practice.gd")
const Map = preload("res://village_map.gd")

func _initialize() -> void: call_deferred("run")

func key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	return event

func approach(g:Node, id:String) -> void:
	var actors: Array = g.actors.filter(func(a):return a.id==id)
	assert(actors.size()==1,id)
	g.player=actors[0].pos
	assert(not g.blocked(g.player) and g.nearest().get("id")==id,id)

func run() -> void:
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	while g.dialogue_panel.visible: g.next_dialog()
	g.step=11
	g.flags={"training_done":true}
	g.scene_id="village"
	g.time_minutes=420
	g.setup_scene()
	var layout=g.world_layout
	for spec in layout.Home.FIXTURE_FEET:
		if not str(spec[0]).begins_with("round") and not str(spec[0]).begins_with("cactus"): continue
		assert(layout.Home.SILHOUETTES.has(spec[0]))
		assert(g.blocked(layout.Home.to_world(spec[1].get_center())*layout.SCALE))
	assert(g.blocked(layout.Home.to_world(Vector2(713,911))*layout.SCALE))
	assert(not g.blocked(layout.Home.to_world(Vector2(713,878))*layout.SCALE))
	var map := Map.new()
	root.add_child(map)
	assert(map.picture!=null and map.picture.get_size()==Vector2(1240,900))
	assert(map._get_tooltip(map.map_point(layout.leisure.LINE)).contains("射箭"))
	map.queue_free()
	g.coins=10000
	var names := {}
	for season in range(4):
		g.farming.day=season*28+1
		for i in range(3):
			var id := "stall_"+str(i)
			approach(g,id)
			var data := Market.vendor(g,id)
			assert(not names.has(data.name) and g.actor_visual.npc_art.sprites.has(data.skin))
			names[data.name]=true
			for t in [419,420,1079,1080]:
				g.time_minutes=t
				var available: bool=t==420 or t==1079
				assert(g.commerce.stock(g,id).size()==(3 if available else 0))
				assert(g.commerce.service_error(g,id).is_empty()==available)
			assert(not g.commerce.transact(g,id,data.items.keys()[0],1))
			g._unhandled_input(key(KEY_F))
			assert(g.modal.visible and g.modal_body.get_child(0).text.contains("四季租摊簿"))
			assert(g.modal_body.get_child(2).get_child_count()==52)
			g.modal.hide()
			g.time_minutes=420
			g._unhandled_input(key(KEY_F))
			assert(g.modal.visible and g.modal_body.get_child(0).text.contains(data.name))
			var item: String=data.items.keys()[0]
			var previous: int=g.inventory.get(item,0)
			var cash: int=g.coins
			g.modal_body.find_child("Product0",true,false).pressed.emit()
			var count = g.modal_body.find_child("TradeQuantity",true,false)
			assert(count!=null)
			count.value=2
			var confirm: Button = g.modal_body.find_child("ConfirmTrade",true,false)
			assert(not confirm.disabled)
			confirm.pressed.emit()
			assert(g.inventory[item]==previous+2 and g.coins==cash-data.items[item]*2)
			g.modal.hide()
			g.player+=Vector2(150,0)
			assert(not g.commerce.transact(g,id,item,1))
	assert(Market.season(113)==0 and Market.season(28)==0)
	assert(layout.props.filter(func(p):return p.get("sprite","")=="cuju").size()==2)
	for id in ["leisure_archery","leisure_cuju","leisure_cuju_south"]:
		approach(g,id)
		g._unhandled_input(key(KEY_F))
		var panel = g.modal_body.get_child(1)
		assert(g.modal.visible and panel is Practice)
		assert(panel.archery==(id=="leisure_archery"))
		for i in range(3):
			panel.phase=0.0
			panel._input(key(KEY_SPACE))
			panel._input(key(KEY_F))
			panel._process(0.31)
			assert(panel.hits.size()==i+1 and panel.points==10*(i+1))
		assert(g.flags[panel.record_key]==30)
		panel.shoot()
		assert(panel.hits.is_empty())
		panel.phase=PI/2
		panel.shoot()
		panel._process(0.4)
		assert(panel.hits==[0])
		g._unhandled_input(key(KEY_ESCAPE))
		assert(not g.modal.visible)
	assert(g.save_game())
	g.flags.erase("archery_best")
	g.flags.erase("cuju_best")
	g.load_game()
	assert(g.flags.archery_best==30 and g.flags.cuju_best==30)
	print("PASS cacti, real map, 12 vendors, hours, purchases and distance, both goals and three-arrow practice, record, miss, retry and exit")
	g.queue_free()
	await process_frame
	quit()
