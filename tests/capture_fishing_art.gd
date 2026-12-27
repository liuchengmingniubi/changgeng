extends SceneTree
## Art review capture for the V0.33 fishing scene (run WITHOUT --headless).
## Writes world-only screenshots (no status strip / item panel / catch card):
##   previews/v033/art_day.png  art_dusk.png  art_night.png  art_rain.png
## Also asserts the three things the art pass is judged on:
##   smooth sky gradient, plank-by-plank dock variation, sun/moon reflection on water.

const Fishing=preload("res://village_fishing.gd")

func _initialize() -> void: call_deferred("run")

func snap(path: String) -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	assert(img!=null and not img.is_empty())
	assert(img.save_png(path)==OK)
	print("CAPTURE ",path," ",img.get_size())
	return img

func lum(c: Color) -> float:
	return c.r*0.299+c.g*0.587+c.b*0.114

func run() -> void:
	OS.set_environment("FISHING_CLEAN_SHOT","1")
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
	for item in ["金背名匠竿","酒香谷饵","铜锭","粗布","皮革","蝎尾","蝎壳","岩鳞","厚甲片","白银","黄金","蝠翼","沙麦","基础草药","甘草","麦糠团","草虫团"]:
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
	f.rain=false
	f.bait_id="酒香谷饵"
	f.queue_redraw()
	var day: Image=await snap("res://previews/v033/art_day.png")

	# 1) 天空渐变要顺，不能出现平台带：取左上角无云无日的一列（避开木框顶条）。
	var prev:=day.get_pixel(430,20)
	var worst:=0.0
	var sky_colors:={}
	for y in range(20,76):
		var cur:=day.get_pixel(430,y)
		sky_colors[cur]=true
		worst=maxf(worst,absf(lum(cur)-lum(prev)))
		prev=cur
	assert(worst<0.045,"sky gradient should not band: worst step %.3f"%worst)
	assert(sky_colors.size()>=4,"sky should be a real gradient, got %d tones"%sky_colors.size())
	# 2) 木板逐块色差：同一横排上左右相邻像素应出现多次跳变。
	var row: Array[Color]=[]
	for x in range(320,960):
		row.append(day.get_pixel(x,486))
	var seams:=0
	for i in range(1,row.size()):
		if absf(lum(row[i])-lum(row[i-1]))>0.030:
			seams+=1
	assert(seams>=10,"dock planks should be individually shaded: %d seams"%seams)
	# 3) 日/月倒影：光柱那一列的水面亮度应高于旁边的普通水面。
	var beam:=0.0
	var beam_x:=0
	for x in range(850,1000):
		var l:=lum(day.get_pixel(x,404))
		if l>beam: beam=l; beam_x=x
	var plain:=0.0
	for x in range(620,760): plain+=lum(day.get_pixel(x,404))
	plain/=140.0
	assert(beam>plain+0.035,"water reflection beam missing: %.3f vs %.3f" % [beam,plain])
	print("PASS day art: sky %.3f step, %d plank seams, beam %.3f vs %.3f at x=%d" % [worst,seams,beam,plain,beam_x])

	# 黄昏 / 夜晚 / 雨天三种状态。
	g.time_minutes=1020
	f.clock=5.0
	f.queue_redraw()
	var dusk: Image=await snap("res://previews/v033/art_dusk.png")
	var dusk_horizon:=dusk.get_pixel(640,150)
	assert(dusk_horizon.r>dusk_horizon.b-0.02,"dusk sky should warm up near the horizon: %s"%dusk_horizon)
	g.time_minutes=1290
	f.clock=6.5
	f.queue_redraw()
	var night: Image=await snap("res://previews/v033/art_night.png")
	var night_lum:=0.0
	for x in range(200,1000,16): night_lum+=lum(night.get_pixel(x,320))
	night_lum/=50.0
	assert(night_lum<0.30,"night water should read dark: %.3f"%night_lum)
	g.time_minutes=660
	f.rain=true
	f.clock=3.6
	f.queue_redraw()
	await snap("res://previews/v033/art_rain.png")
	print("PASS dusk / night / rain variants")
	print("CAPTURE DONE")
	g.queue_free()
	await process_frame
	quit()
