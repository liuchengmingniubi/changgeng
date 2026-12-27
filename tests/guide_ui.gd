extends SceneTree

const Book=preload("res://travel_book.gd")
const Places=preload("res://guide_places.gd")
var callbacks:=0

func _initialize() -> void:
	call_deferred("run")

func key(g: Node,code: Key) -> void:
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	g._unhandled_input(event)

func mouse(point: Vector2,button:=MOUSE_BUTTON_LEFT,down:=true) -> void:
	var event:=InputEventMouseButton.new()
	event.position=point
	event.global_position=point
	event.button_index=button
	event.pressed=down
	root.push_input(event,true)

func click(at: Vector2) -> void:
	var motion:=InputEventMouseMotion.new()
	motion.position=at
	motion.global_position=at
	root.push_input(motion,true)
	mouse(at)
	mouse(at,MOUSE_BUTTON_LEFT,false)

func run() -> void:
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.sound_enabled=false
	while g.dialogue_panel.visible: g.next_dialog()
	g.scene_id="village"
	g.time_minutes=600
	g.step=3
	g.setup_scene()
	g.refresh_quickbar()
	await process_frame
	await process_frame
	var open: Button=g.ui.find_child("OpenGuide",true,false)
	click(open.get_global_rect().get_center())
	await process_frame
	await process_frame
	assert(g.modal.visible)
	var book: Book=g.modal.find_child("TravelBook",true,false)
	assert(book.section==Book.VILLAGE and book.map.marker==g.player)
	var map:=book.map
	var at:=map.map_point(book.sites.house_14.at)
	var mouse_at:=map.global_position+at
	mouse(mouse_at,MOUSE_BUTTON_WHEEL_UP)
	mouse(mouse_at,MOUSE_BUTTON_WHEEL_UP,false)
	assert(map.zoom>1.0 and map.base_point(at).distance_to(book.sites.house_14.at)<0.1)
	click(mouse_at)
	assert(book.selection=="house_14")
	var before:=map.offset
	mouse(mouse_at)
	var drag:=InputEventMouseMotion.new()
	drag.relative=Vector2(24,16)
	drag.position=mouse_at+drag.relative
	drag.button_mask=MOUSE_BUTTON_MASK_LEFT
	root.push_input(drag,true)
	mouse(drag.position,MOUSE_BUTTON_LEFT,false)
	assert(map.offset!=before and book.selection=="house_14")
	await process_frame
	click(book.sidebar.find_child("Pin",true,false).get_global_rect().get_center())
	assert(g.guide_pin.get("at")==book.sites.house_14.at)
	g.player=g.guide_pin.at*Places.Layout.SCALE
	g.update_bearing()
	assert(g.bearing.text.contains("附近"))
	for tab in [Book.ROUTES,Book.NOTES,Book.PEOPLE,Book.TASKS,Book.VILLAGE]:
		click(book.tabs[tab].get_global_rect().get_center())
		await process_frame
		await process_frame
		assert(book.section==tab)
	assert(book.selection=="house_14" and book.map.flag==g.guide_pin.at)
	assert(book.region_images.size()==7)
	book.switch(Book.TASKS)
	book.find_child("TaskDestination",true,false).pressed.emit()
	assert(book.section==Book.PEOPLE and book.selection=="doctor")
	book.find_child("ShowPersonPlace",true,false).pressed.emit()
	assert(book.section==Book.VILLAGE and book.selection=="house_14")
	for id in g.npc_life.PEOPLE:
		book.switch(Book.PEOPLE,id)
		assert(book.selection==id and book.find_child("ShowPersonPlace",true,false)!=null)
	book.switch(Book.VILLAGE)
	await process_frame
	var close: Button
	for node in book.get_parent().get_children():
		if node is Button and node.text=="×": close=node
	click(close.get_global_rect().get_center())
	await process_frame
	await process_frame
	assert(not g.modal.visible and g.bearing.is_visible_in_tree())
	assert(g.bearing.get_parent().get_parent().size.y<=120)
	var rooms:={"home":"house_0","clinic":"house_14","mill":"mill","home_smith":"house_10","home_potter":"house_12"}
	for room in rooms:
		g.scene_id=room
		g.update_bearing()
		assert(not g.bearing.visible)
		key(g,KEY_M)
		book=g.modal.find_child("TravelBook",true,false)
		assert(book.map.show_player)
		var id: String=Places.doorway(g,room)
		assert(id==rooms[room])
		assert(book.map.marker==book.sites[id].at*Places.Layout.SCALE)
		book.clear_pin()
		key(g,KEY_ESCAPE)
	g.scene_id="field"
	key(g,KEY_M)
	book=g.modal.find_child("TravelBook",true,false)
	assert(book.section==Book.ROUTES and book.selection=="field")
	book.switch(Book.VILLAGE)
	assert(not book.map.show_player)
	key(g,KEY_J)
	assert(g.modal.find_child("TravelBook",true,false).section==Book.PEOPLE)
	g.step=11
	g.flags.search_stage=1
	g.flags.search_flask=true
	key(g,KEY_K)
	book=g.modal.find_child("TravelBook",true,false)
	assert(book.section==Book.TASKS and book.main_destination()==[Book.ROUTES,"desert_deep"])
	g.flags.search_stage=7
	book.switch(Book.TASKS)
	book.find_child("TaskDestination",true,false).pressed.emit()
	assert(book.section==Book.NOTES)
	key(g,KEY_ESCAPE)
	var long_line:="风穿过屋檐，扫去一行脚印。".repeat(28)+"\n\n明日再出发。"
	g.show_dialog([["许素问",long_line],["陆承安","明天见。"]],func(): callbacks+=1)
	assert(g.dialogue_view.pages.size()>1 and g.dialogue_view.speaker_id=="doctor")
	var read_back:=""
	while g.dialog_index==0:
		read_back+=g.dialogue_text.text
		await process_frame
		assert(g.dialogue_text.get_line_count()<=4 and g.dialogue_text.size.y<=124, "line count %d; actual %s; min %s" % [g.dialogue_text.get_line_count(),g.dialogue_text.size,g.dialogue_text.get_minimum_size()])
		assert(callbacks==0)
		key(g,KEY_F)
	assert(read_back.replace("\n","")==long_line.replace("\n","") and g.dialogue_view.speaker_id=="hero")
	click(Vector2(920,624))
	assert(callbacks==1 and not g.dialogue_panel.visible)
	g.show_dialog([["夜间休息","休息吗？"]],func(): callbacks+=1)
	key(g,KEY_ESCAPE)
	assert(callbacks==1 and not g.dialogue_panel.visible)
	print("PASS guide UI: HUD and close click, zoom, drag, pin, tab changes, 13 people, indoor and outdoor maps, tasks, dialogue and cancel")
	g.queue_free()
	await process_frame
	quit()
