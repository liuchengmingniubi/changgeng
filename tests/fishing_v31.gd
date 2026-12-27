extends SceneTree

const Fishing=preload("res://village_fishing.gd")
const Gear=preload("res://fishing_gear.gd")
func _initialize() -> void: call_deferred("run")

func run() -> void:
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	while g.dialogue_panel.visible: g.next_dialog()
	g.step=11
	g.flags={"training_done":true,"village_weather":{"day":g.farming.day,"start":-1,"finish":-1}}
	g.inventory[Gear.ROD_ORDER[0]]=1
	g.inventory[Gear.BAIT_ORDER[0]]=50
	g.flags["fishing_rod"]=Gear.ROD_ORDER[0]
	g.flags["fishing_bait"]=Gear.BAIT_ORDER[0]
	g.scene_id="village"
	g.time_minutes=630
	g.setup_scene()
	for prop in g.world_layout.quarters.extras:
		if prop.sprite=="tower": print("tower ",prop.at)
		assert(g.blocked(prop.rect.get_center()*g.world_layout.SCALE))
	for i in range(3):
		var id:="fish_"+str(i)
		g.player=Fishing.PIERS[i][1]*g.world_layout.SCALE
		print("pier ",i," blocked ",g.blocked(g.player))
		assert(not g.blocked(g.player) and g.nearest().id==id)
		g.interact(id)
		var f=g.modal.find_child("Fishing",true,false)
		assert(f and f.visible)
		f.rng.seed=777+i
		f.press(true)
		f.step(1,0)
		f.press(false)
		assert(f.state==Fishing.CAST and f.power>0.8)
		f.step(0.55,0)
		assert(f.state==Fishing.WAIT)
		f.step(5,0)
		assert(f.state==Fishing.BITE)
		f.press(true)
		assert(f.state==Fishing.FIGHT)
		if "--capture" in OS.get_cmdline_user_args() and i==0:
			f.set_process(false)
			f.step(0.36,0)
			await process_frame
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_png("res://previews/dongsha-v0320/fishing.png")==OK)
		for n in range(1000):
			if f.tension>0.67: f.press(false)
			if f.tension<0.33: f.press(true)
			f.step(0.02,-signf(f.pull))
			if f.state==Fishing.RESULT: break
		var item: String=Fishing.Art.COLORS.keys()[f.fish]
		assert(g.inventory.get(item,0)>0 and f.result.contains("钓到"))
		var reward:Dictionary=f.catch_reward
		assert(not reward.is_empty() and str(reward.get("id",""))==item)
		assert(int(reward.get("cm",0))>0 and int(reward.get("price",0))==Fishing.Data.price(f.fish))
		assert(reward.has("is_new") and reward.has("is_record") and reward.get("at") is Vector2, "钓获反馈数据应包含鱼种、纪录、价格与水面起点")
		var count: int=g.inventory[item]
		f.land_fish()
		assert(g.inventory[item]==count)
		f.phase(Fishing.FIGHT)
		assert(f.catch_reward.is_empty())
		f.held=true
		f.tension=0.999
		f.step(0.03,0)
		assert(f.result.contains("绷断") and g.inventory[item]==count)
		assert(f.catch_reward.is_empty(), "脱钩失败不应残留上一尾鱼的结算数据")
		g.modal.hide()
		var before: float=f.clock
		f._process(0.1)
		assert(f.clock==before)
		g.player=Vector2(0,1000)
		Fishing.open(g,i)
		assert(not g.modal.visible)
	assert(g.save_game())
	var old: Dictionary=g.flags.river_book.duplicate(true)
	g.load_game()
	assert(JSON.parse_string(JSON.stringify(old))==g.flags.river_book)
	g.scene_id="home_merchant"
	g.setup_scene()
	g.npc_life.live.merchant=g.npc_life.at_post(g.npc_life.desired("merchant",g))
	g.player=g.npc_life.live.merchant.pos
	g.inventory["银沙鲫"]=2
	g.inventory["《材料大全》"]=1
	g.inventory["面粉"]=1
	var coins: int=g.coins
	assert(g.commerce.transact(g,"merchant","银沙鲫",1,true))
	assert(g.coins==coins+10 and g.inventory["银沙鲫"]==1)
	assert(g.cooking.make("河鲜饼",g) and g.inventory["银沙鲫"]==0)
	g.energy=20
	assert(g.cooking.finish_eating("河鲜饼",g) and g.energy==60)
	g.scene_id="village"
	g.setup_scene()
	g.player=Fishing.PIERS[1][1]*g.world_layout.SCALE
	Fishing.open(g,1)
	var full=g.modal.find_child("Fishing",true,false)
	g.inventory.clear()
	for i in range(42): g.inventory[str(i)]=1
	full.phase(Fishing.FIGHT)
	full.land_fish()
	assert(full.result.contains("放生") and g.inventory.size()==42)
	full.phase(Fishing.BITE)
	full.step(2,0)
	assert(full.state==Fishing.RESULT and full.result.contains("脱钩"))
	print("PASS 3 piers, casts, fights, escape, journal, save, sale, recipe, use, full inventory, missed bite")
	g.queue_free()
	await process_frame
	quit()
