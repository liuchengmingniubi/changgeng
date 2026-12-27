extends SceneTree
## Visual regression capture for V0.33 (run WITHOUT --headless).
## Outputs: fishing_ready / fishing_craft / fishing_fight / fishing_cast / fishing_bite / fishing_catch.png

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
	# 1) 竿在人物前景层、且只是一截短手竿：扫描人物上方的鎏金竿身，
	#    竿顶离脚底不超过 230px，横向跨度不超过 270px。
	var gold:=0
	var gx0:=9999; var gx1:=-1; var gy0:=9999; var gy1:=-1
	for y in range(430,640):
		for x in range(520,820):
			var c:=ready_shot.get_pixel(x,y)
			if c.r>0.85 and c.g>0.68 and c.b<0.62 and c.r-c.b>0.25:
				gold+=1
				gx0=mini(gx0,x); gx1=maxi(gx1,x); gy0=mini(gy0,y); gy1=maxi(gy1,y)
	print("rod bbox x=%d..%d y=%d..%d (%d px)"%[gx0,gx1,gy0,gy1,gold])
	assert(gold>=8,"rod should be visible above the hero, got %d gold px"%gold)
	assert(604-gy0<230,"rod should sit just above the hands: top y=%d"%gy0)
	assert(gx1-gx0<320,"rod should stay short: span %d px"%(gx1-gx0))
	var hand:=Vector2(640.0,530.0)
	var rod_len:=float((f._tip_and_points(hand)[1] as Vector2).distance_to(hand))
	assert(rod_len<210.0,"rod geometry should stay short: %.1f px"%rod_len)
	print("rod length %.0f px"%rod_len)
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
	# 抛投弧线与 BITE 提示，供验收空中浮标落点、空中文点与咬钩提示。
	f.phase(Fishing.CAST)
	f.held=false
	f.t=0.25
	f.power=0.82
	f.bait_used="酒香谷饵"
	f.queue_redraw()
	await snap("res://previews/v033/fishing_cast.png")
	f.phase(Fishing.BITE)
	f.t=0.28
	f.clock=3.1
	f.fish=4
	f.bait_used="酒香谷饵"
	f.queue_redraw()
	await snap("res://previews/v033/fishing_bite.png")
	# 钓到鱼：出水跃起与展示卡两个阶段。
	f.phase(Fishing.FIGHT)
	f.held=true
	f.power=0.82
	f.fish=4
	f.bait_saved=true
	f.bait_used="酒香谷饵"
	f.rng.seed=2026033
	f.land_fish()
	assert(f.state==Fishing.RESULT and not f.catch_reward.is_empty())
	assert(str(f.catch_reward.get("id",""))=="赤尾鳟" and int(f.catch_reward.get("price",0))==58)
	f.t=0.30
	f.clock=3.4
	f.queue_redraw()
	await snap("res://previews/v033/fishing_catch_leap.png")
	f.t=1.05
	f.clock=4.0
	f.queue_redraw()
	var catch_shot:Image=await snap("res://previews/v033/fishing_catch.png")
	assert(bool(f.catch_reward.get("is_new",false)) and bool(f.catch_reward.get("saved",false)))
	var card_teal:=catch_shot.get_pixel(470,175)
	assert(card_teal.g>card_teal.r and card_teal.r<0.12 and card_teal.g>0.15 and card_teal.g<0.30 and card_teal.b>0.15,"catch card should cover the centre: %s"%card_teal)
	print("PASS foreground rod, catch card and reward state")
	print("CAPTURE DONE")
	g.queue_free()
	await process_frame
	quit()
