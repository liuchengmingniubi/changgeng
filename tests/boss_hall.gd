extends SceneTree
func _initialize() -> void: call_deferred("run")

func key(g: Node,code: Key) -> void:
	var e:=InputEventKey.new()
	e.pressed=true
	e.keycode=code
	g._unhandled_input(e)

func run() -> void:
	var g=load("res://main.tscn").instantiate()
	g.boss_only=true
	root.add_child(g)
	await process_frame
	assert(not g.dialogue_panel.visible and g.modal.visible)
	var hall=g.modal.find_child("BossHall",true,false)
	assert(hall and hall.fang and hall.cave and hall.king)
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		var pic:=root.get_texture().get_image()
		pic.resize(1280,800,Image.INTERPOLATE_LANCZOS)
		assert(pic.save_png("res://previews/dongsha-v0320/hall.png")==OK)
	for code in [KEY_I,KEY_F5,KEY_F6,KEY_J,KEY_M]: key(g,code)
	assert(g.modal.visible and hall.is_inside_tree())
	hall.get_node("Fight").pressed.emit()
	assert(g.modal.find_child("WolfDuel",true,false))
	key(g,KEY_ESCAPE)
	g.modal.find_child("Codex",true,false).pressed.emit()
	assert(g.modal.find_child("WolfDuel",true,false).portrait)
	key(g,KEY_ESCAPE)
	assert(g.modal.find_child("BossHall",true,false))
	print("PASS boss hall: isolated startup, fight, codex and return")
	g.queue_free()
	await process_frame
	quit()
