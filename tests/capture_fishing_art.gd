extends SceneTree
## Art review capture for the V0.33 fishing scene (run WITHOUT --headless).
## Writes world-only screenshots (no status strip / item panel / catch card):
##   previews/v033/art_day.png  art_dusk.png  art_night.png  art_rain.png
## Also asserts the things the desert art pass is judged on:
##   flat sky bands (原版画风), sand framing on both sides, desert-bank tones,
##   plank-by-plank dock variation, short rod and the hero standing at the waterline.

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

	# 1) 天空按原版画风分带平涂：找一列最干净的，色变次数应只有几处（不是逐行渐变）。
	var band_steps:=999
	var band_tones:=0
	var band_col:=0
	# 只取 16..186 的纯天空区（沙埂从 192 开始），避开景物边缘。
	for x in range(80,1210,10):
		var changes:=0
		var tones:={}
		var prev:=day.get_pixel(x,16)
		tones[prev]=true
		for y in range(17,186):
			var cur:=day.get_pixel(x,y)
			tones[cur]=true
			if absf(lum(cur)-lum(prev))>0.004:
				changes+=1
			prev=cur
		if changes<band_steps:
			band_steps=changes
			band_tones=tones.size()
			band_col=x
	assert(band_steps<=8,"sky should be a few flat bands, cleanest column has %d steps"%band_steps)
	# 三档平涂：顶上一档蓝、地平线一档暖沙，中间留一档过渡。
	var s_top: Color=day.get_pixel(60,24)
	var s_low: Color=day.get_pixel(560,156)
	assert(s_top.b>s_top.r and s_top.b>0.45,"top sky band should read blue: %s"%s_top)
	assert(s_low.r>s_low.b and s_low.r>0.70,"horizon band should read warm sand: %s"%s_low)
	# 2) 沙漠为主：两侧下角是沙嘴，对岸是沙埂，不能是绿色草地。
	for x in [60,1220]:
		var spit:=day.get_pixel(x,400)
		assert(spit.r>spit.b+0.10 and spit.r>0.45,"both sides should be sand: %s"%spit)
	var dune:=day.get_pixel(200,236)
	assert(dune.r>dune.b+0.08,"far bank should read as sand dunes: %s"%dune)
	assert(dune.g<dune.r+0.030,"far bank should not be grass green: %s"%dune)
	# 3) 水面仍在水线位置，且是河水色。
	var water:=day.get_pixel(400,260)
	assert(water.b>water.r+0.05,"water band missing at the waterline: %s"%water)
	# 2) 木板逐块色差：同一横排上左右相邻像素应出现多次跳变。
	var row: Array[Color]=[]
	for x in range(320,960):
		row.append(day.get_pixel(x,600))
	var seams:=0
	for i in range(1,row.size()):
		if absf(lum(row[i])-lum(row[i-1]))>0.030:
			seams+=1
	assert(seams>=10,"dock planks should be individually shaded: %d seams"%seams)
	# 4) 钓竿缩短：竿尖离手不超过 210px，并站在水线附近（脚底 <= 620）。
	var hand:=Vector2(600,480)
	var built: Array=f._tip_and_points(hand)
	var rod_len:=float((built[1] as Vector2).distance_to(hand))
	assert(rod_len<210.0,"rod should stay short: %.1f px"%rod_len)
	assert(Fishing.HERO_FOOT.y<=620.0,"hero should stand near the waterline: %.1f"%Fishing.HERO_FOOT.y)
	print("PASS day art: %d band steps / %d tones at x=%d, %d plank seams, rod %.0fpx, hero foot y=%.0f" % [band_steps,band_tones,band_col,seams,rod_len,Fishing.HERO_FOOT.y])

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
