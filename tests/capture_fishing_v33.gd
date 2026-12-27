extends SceneTree
## Visual regression capture for V0.33 (run WITHOUT --headless).
## Outputs: previews/v033/fishing_ready.png, fishing_craft.png, fishing_fight.png

const Fishing=preload("res://village_fishing.gd")
const Gear=preload("res://fishing_gear.gd")

func _initialize() -> void: call_deferred("run")

func snap(path: String) -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	assert(img!=null and not img.is_empty())
	assert(img.save_png(path)==OK)
	print("CAPTURE ",path," ",img.get_size())
	return img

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
	var ready_shot: Image=await snap("res://previews/v033/fishing_ready.png")
	# 持竿与抬高机位的像素回归（1280x800、白昼、最终机位）：
	# 1) 右手掌中心是恢复后的肤色，不是原先直接盖在手上的金色竿身。
	var palm:=ready_shot.get_pixel(677,659)
	assert(palm.r>190.0/255.0 and palm.r-palm.g>36.0/255.0 and palm.g-palm.b>30.0/255.0,"grip should cover rod with palm skin: %s"%palm)
	# 2) 世界整体上提 82px：旧水面高度 y=340 上方、现 y=260 已是蓝绿色河水而非天空。
	var upper_water:=ready_shot.get_pixel(400,260)
	assert(upper_water.b>upper_water.r+35.0/255.0,"raised waterline not visible at y=260: %s"%upper_water)
	# 3) 木台前沿也上提到约 y=518（原 603），且同一列 y=518..524 为木台描边。
	var dock_edge:=ready_shot.get_pixel(400,518)
	assert(dock_edge.r<90.0/255.0 and dock_edge.g<70.0/255.0 and dock_edge.b<50.0/255.0,"raised dock edge missing: %s"%dock_edge)
	print("PASS raised camera and right-hand grip pixels")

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
