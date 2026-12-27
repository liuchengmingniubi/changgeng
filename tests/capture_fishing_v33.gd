extends SceneTree
## Visual regression capture for V0.33 (run WITHOUT --headless).
## Outputs: previews/v033/fishing_ready.png, fishing_craft.png, fishing_fight.png

const Fishing=preload("res://village_fishing.gd")
const Gear=preload("res://fishing_gear.gd")

func _initialize() -> void: call_deferred("run")

func snap(path: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	assert(img!=null and not img.is_empty())
	assert(img.save_png(path)==OK)
	print("CAPTURE ",path," ",img.get_size())

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://previews/v033"))
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	while g.dialogue_panel.visible: g.next_dialog()
	g.step=11
	g.flags={"training_done":true,"village_weather":{"day":g.farming.day,"start":-1,"finish":-1}}
	g.scene_id="village"; g.time_minutes=660
	g.setup_scene()
	g.inventory.clear()
	for item in ["金背名匠竿","麦糠团","草虫团","酒香谷饵","铜锭","粗布","皮革","蝎尾","蝎壳","岩鳞","厚甲片","白银","黄金","蝠翼","沙麦","基础草药","甘草"]:
		g.inventory[item]=2
	g.flags["fishing_rod"]="金背名匠竿"; g.flags["fishing_bait"]="酒香谷饵"
	g.player=Fishing.PIERS[0][1]*g.world_layout.SCALE
	g.interact("fish_0")
	var f=g.modal.find_child("Fishing",true,false)
	assert(f!=null)
	f.set_process(false)
	f.intro=0.65
	f.clock=2.4
	f.t=0.0
	f.bait_id="酒香谷饵"
	f.power=0.82
	f.queue_redraw()
	await snap("res://previews/v033/fishing_ready.png")

	f.toggle_craft()
	await snap("res://previews/v033/fishing_craft.png")

	f.toggle_craft()
	f.phase(Fishing.FIGHT)
	f.held=true
	f.power=0.78
	f.tension=0.56
	f.stamina=0.58
	f.fish=4
	f.bait_used="酒香谷饵"
	f.queue_redraw()
	f.step(0.22,0.0)
	await snap("res://previews/v033/fishing_fight.png")
	print("CAPTURE DONE")
	g.queue_free()
	await process_frame
	quit()
