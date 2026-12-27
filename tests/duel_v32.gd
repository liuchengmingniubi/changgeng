extends SceneTree
const Duel=preload("res://wolf_duel.gd")
func _initialize() -> void: call_deferred("run")

func snap(id: String) -> void:
	if "--capture" not in OS.get_cmdline_user_args(): return
	root.get_child(root.get_child_count()-1).modal.find_child("WolfDuel",true,false).queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("res://previews/dongsha-v0320/"+id+".png")==OK)

func run() -> void:
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	while g.dialogue_panel.visible: g.next_dialog()
	var before: Array=[g.hp,g.energy,g.inventory.duplicate(true),g.player]
	g.show_menu()
	g.modal.find_children("*","Button",true,false).filter(func(b): return b.text.contains("首领挑战"))[0].pressed.emit()
	assert(g.modal.find_child("BossHall",true,false))
	g.modal.find_children("*","Button",true,false).filter(func(b): return b.text.contains("狼将"))[0].pressed.emit()
	var f=g.modal.find_child("WolfDuel",true,false)
	assert(f and f.cave and f.sheet)
	f.set_process(false)
	for i in range(36): f.step(0.04,Vector2.ZERO)
	assert(f.state==Duel.AIM)
	await snap("aim")
	for i in range(23): f.step(0.04,Vector2.ZERO)
	await snap("leap")
	for i in range(6): f.step(0.04,Vector2.ZERO)
	assert(f.hp==78 and f.state==Duel.RECOVER)
	f.attack()
	for i in range(5): f.step(0.04,Vector2.ZERO)
	assert(f.boss==136)
	await snap("sword")
	var roar:=false
	for i in range(1500):
		if f.state==Duel.HOWL:
			if not roar: await snap("howl")
			roar=true
		if f.state==Duel.AIM and f.timer>=f.aim_time()-0.06:
			f.dodge()
		elif f.hero.distance_to(f.wolf)<110: f.attack()
		f.step(0.02,f.hero.direction_to(f.wolf) if f.hero.distance_to(f.wolf)>75 else Vector2.ZERO)
		if f.state in [Duel.WIN,Duel.LOSE]: break
	assert(roar and f.state==Duel.WIN and g.flags.wolf_trial)
	assert([g.hp,g.energy,g.inventory,g.player]==before)
	Duel.open(g)
	f=g.modal.find_child("WolfDuel",true,false)
	f.set_process(false)
	for i in range(1000): f.step(0.04,Vector2.ZERO)
	assert(f.state==Duel.LOSE and f.hp==0)
	g.boss_back.call()
	assert(g.modal.find_child("BossHall",true,false))
	g.modal.find_child("Codex",true,false).pressed.emit()
	assert(g.modal.find_child("WolfDuel",true,false).portrait)
	await snap("eclipse")
	print("PASS v32 Duel: menu, aim, charge, contact, stagger, enrage, evade, victory, defeat, hero isolation and codex")
	g.queue_free()
	await process_frame
	quit()
