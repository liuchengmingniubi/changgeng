extends SceneTree
const Shoes=preload("res://last_shoes.gd")
const Fishing=preload("res://village_fishing.gd")
const Duel=preload("res://wolf_duel.gd")
var g: Node
func _initialize() -> void: call_deferred("run")
func dialog() -> void:
	while g.dialogue_panel.visible: g.next_dialog()

func click(text: String) -> void:
	for b in g.modal.find_children("*","Button",true,false):
		if b.text==text and not b.disabled:
			b.pressed.emit()
			dialog()
			return
	assert(false,text)

func run() -> void:
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	dialog()
	g.step=11
	g.time_minutes=630
	g.flags={"training_done":true,"search_stage":6,"village_weather":{"day":g.farming.day,"start":-1,"finish":-1}}
	g.scene_id="village"
	g.setup_scene()
	assert(Shoes.stage(g)==-1)
	g.flags.search_stage=7
	g.interact("leather")
	click("问问这双鞋")
	g.interact("innkeeper")
	dialog()
	assert(Shoes.stage(g)==2)
	g.player=Fishing.PIERS[1][1]*1.5
	g.interact("fish_1")
	var f=g.modal.find_child("Fishing",true,false)
	f.phase(Fishing.FIGHT)
	f.land_fish()
	assert(Shoes.stage(g)==3)
	g.modal.hide()
	g.interact("leather")
	click("照针脚理线")
	for c in ["朱","玄","青","白","黄"]: click(c)
	assert(Shoes.stage(g)==3)
	click("重来")
	for c in ["青","白","玄","朱","黄"]: click(c)
	assert(Shoes.stage(g)==4)
	g.scene_id="desert_deep"
	g.player=g.frontier.CAVE_APPROACH
	g.setup_scene()
	g.interact("cave_entry")
	dialog()
	if "--capture" in OS.get_cmdline_user_args():
		await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png("res://previews/dongsha-v0320/puzzle.png")==OK)
	var buttons: Array=g.modal.find_children("*","Button",true,false)
	for index in [2,3,4]: buttons[index].pressed.emit()
	dialog()
	assert(Shoes.stage(g)==5)
	Duel.open(g)
	g.modal.find_child("WolfDuel",true,false).enter(Duel.WIN)
	assert(Shoes.stage(g)==5)
	g.modal.hide()
	g.interact("cave_entry")
	click("拔剑迎战")
	var duel=g.modal.find_child("WolfDuel",true,false)
	assert(duel.story)
	duel.enter(Duel.WIN)
	assert(Shoes.stage(g)==6)
	g.modal.hide()
	g.scene_id="village"
	g.player=g.world_layout.HOME_RETURN
	g.setup_scene()
	g.interact("innkeeper")
	dialog()
	assert(Shoes.stage(g)==7 and g.save_game())
	for meal in [true,false]:
		g.load_game()
		dialog()
		assert(Shoes.stage(g)==7)
		g.interact("leather")
		click("先讲那碗面" if meal else "先把纸条念给他")
		assert(Shoes.stage(g)==8 and g.flags.shoe_meal==meal and not Shoes.talk(g,"leather"))
		g.farming.day+=1
		g.interact("leather")
		dialog()
		assert(Shoes.stage(g)==9 and not Shoes.talk(g,"leather"))
	g.time_minutes=1135
	for id in ["farmer","leather"]:
		var evening: Dictionary=g.npc_life.desired(id,g)
		assert(evening.status=="广场纳凉" and not g.blocked(evening.pos))
	g.flags.village_weather={"day":g.farming.day,"start":1100,"finish":1150}
	assert(g.npc_life.desired("leather",g).status=="休息")
	print("PASS two puzzles, both endings, next morning, save restore, independent trial, evening and rain")
	g.queue_free()
	await process_frame
	quit()
