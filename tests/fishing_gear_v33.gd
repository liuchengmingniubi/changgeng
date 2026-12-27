extends SceneTree
## V0.33 fishing gear / dynamic catch-rate regression test.
## Covers: gear data, recipes, bag cap, shop buy/sell, rod attributes, bait
## consumption/display, probability model, selection fallback and save/load.

const Fishing=preload("res://village_fishing.gd")
const Gear=preload("res://fishing_gear.gd")
const Data=preload("res://fishing_data.gd")

func _initialize() -> void: call_deferred("run")

func share(weights: Array[float], from_i: int, to_i: int) -> float:
	var total:=0.0
	for w in weights: total+=w
	var part:=0.0
	for i in range(from_i,to_i): part+=weights[i]
	return part/total

func node_has_text(node: Node, term: String) -> bool:
	var value: Variant=node.get("text")
	if value is String and str(value).contains(term):
		return true
	for child in node.get_children():
		if node_has_text(child,term): return true
	return false

func cast_count_saves(f, g: Node, rod: String, times: int) -> int:
	g.flags["fishing_rod"]=rod
	g.flags["fishing_bait"]=Gear.BAIT_ORDER[0]
	g.inventory[Gear.BAIT_ORDER[0]]=5000
	f.rng.seed=2468
	f.phase(Fishing.READY); f.held=false
	var saved:=0
	for i in range(times):
		f.phase(Fishing.READY)
		f.held=false
		f.press(true)
		f.press(false)
		if f.bait_saved: saved+=1
	f.held=false
	return saved

func run() -> void:
	# ── 1. 静态数据：六鱼价、全条件权重与鱼饵/鱼竿偏好 ────────────────
	assert(Data.NAMES.size()==6 and Data.PRICES==[10,18,26,40,58,96])
	var old_prices:=[8,13,15,21,26,38]
	for i in range(6):
		assert(Data.price(i)>old_prices[i], "每种鱼的售价都应高于旧价")
	var plain:=Data.weights(0,false,false,false,"",0)
	assert(absf(share(plain,0,6)-1.0)<0.0001)
	var deep:=Data.weights(0,true,false,false,"",0)
	assert(share(deep,0,1)<share(plain,0,1), "深投应降低银沙鲫占比")
	var night:=Data.weights(0,false,false,true,"",0)
	assert(share(night,3,4)>share(plain,3,4), "入夜应提高月牙鲶占比")
	var rainy:=Data.weights(0,false,true,false,"",0)
	assert(share(rainy,3,4)>share(plain,3,4), "细雨应提高月牙鲶占比")
	var grain:=Data.weights(0,false,false,false,"麦糠团",0)
	var grass:=Data.weights(0,false,false,false,"草虫团",0)
	var wine:=Data.weights(0,false,false,false,"酒香谷饵",0)
	assert(share(grain,0,1)>share(plain,0,1), "麦糠团应偏银沙鲫")
	assert(share(grass,1,2)>share(plain,1,2), "草虫团应偏青鳞鲤")
	assert(share(wine,4,6)>share(plain,4,6), "酒香谷饵应偏赤尾鳟/金背鲤")
	var lure:=Data.weights(0,false,false,false,"",20)
	assert(share(lure,3,6)>share(plain,3,6), "引鱼属性应提高稀有权重")
	for row in Data.BASE_WEIGHTS:
		for w in row: assert(w>0.0)
	for w in Data.weights(2,true,true,true,"酒香谷饵",50): assert(w>0.0)
	print("PASS fishing prices and conditional probability weights")

	# ── 2. 新工区启动，清空初始装备后没有竿/饵不能抛竿 ────────────────
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	while g.dialogue_panel.visible: g.next_dialog()
	g.step=11
	g.flags={"training_done":true,"village_weather":{"day":g.farming.day,"start":-1,"finish":-1}}
	g.scene_id="village"; g.time_minutes=630; g.setup_scene()
	g.inventory.clear(); g.coins=0
	assert(Gear.active_rod(g)=="" and Gear.active_bait(g)=="")
	g.player=Fishing.PIERS[0][1]*g.world_layout.SCALE
	g.interact("fish_0")
	var f=g.modal.find_child("Fishing",true,false)
	assert(f and f.visible)
	f.press(true)
	assert(f.state==Fishing.RESULT and f.result.contains("还没有钓竿"))
	f.held=false
	g.inventory["铜锭"]=1; g.inventory["粗布"]=1; g.coins=10
	f.toggle_craft()
	assert(f.craft_open and f.craft_ui.visible and f.craft_buttons.size()==9)
	var make_btn: Button=f.craft_ui.find_child("FishingCraft_短竹手竿",true,false)
	assert(make_btn and not make_btn.disabled)
	make_btn.emit_signal("pressed")
	assert(g.inventory.get("短竹手竿",0)==1 and g.inventory.get("铜锭",0)==0)
	assert(g.inventory.get("粗布",0)==0 and g.coins==7)
	assert(Gear.active_rod(g)=="短竹手竿" and g.flags.fishing_rod=="短竹手竿")
	assert(f.craft_msg.contains("制作获得"))
	f.toggle_craft()
	assert(not f.craft_open)
	# 有竿无饵仍不可抛。
	f.phase(Fishing.READY); f.held=false; f.result=""
	f.press(true)
	assert(f.state==Fishing.RESULT and f.result.contains("还没有鱼饵"))
	print("PASS missing gear gate and craft-panel button")

	# ── 3. 配方与属性/工钱/袋子容量 ──────────────────────────────────
	for item in Gear.ROD_ORDER+Gear.BAIT_ORDER:
		assert(Gear.has_item(item) and Gear.description(item)!="" and Gear.recipe(item).size()>0)
	g.inventory.clear(); g.coins=0
	var r0:=Gear.craft(g,"短竹手竿")
	assert(not r0.ok and str(r0.msg).contains("材料不足"))
	g.inventory["铜锭"]=1; g.inventory["粗布"]=1
	var r1:=Gear.craft(g,"短竹手竿")
	assert(not r1.ok and str(r1.msg).contains("工钱不足"))
	g.coins=20
	var r2:=Gear.craft(g,"短竹手竿")
	assert(r2.ok and g.coins==17 and int(g.inventory["短竹手竿"])==1)
	# 鱼饵一次制作两份，不扣工钱并自动选用。
	g.inventory["沙麦"]=1
	var r3:=Gear.craft(g,"麦糠团")
	assert(r3.ok and int(g.inventory["麦糠团"])==2 and not g.inventory.has("沙麦") and g.coins==17)
	assert(g.flags.fishing_bait=="麦糠团")
	g.inventory["沙麦"]=1; g.inventory["基础草药"]=1
	assert(Gear.craft(g,"草虫团").ok and int(g.inventory["草虫团"])==2)
	g.inventory["沙麦"]=2; g.inventory["甘草"]=1
	assert(Gear.craft(g,"酒香谷饵").ok and int(g.inventory["酒香谷饵"])==2)
	g.inventory["沙麦"]=2; g.inventory["甘草"]=1
	assert(Gear.craft(g,"酒香谷饵").ok and int(g.inventory["酒香谷饵"])==4)
	# 背包满时不能增加新品类；已有品类可继续叠放。
	g.inventory.clear(); g.coins=100
	g.inventory["麦糠团"]=1
	for i in range(38): g.inventory["占位%d"%i]=1
	g.inventory["铜锭"]=1; g.inventory["粗布"]=1
	g.inventory["沙麦"]=1
	assert(Gear.bag_used(g)==42)
	var full_check:=Gear.can_craft(g,"短竹手竿")
	assert(not full_check.ok and str(full_check.msg).contains("背包已满"))
	assert(Gear.can_craft(g,"麦糠团").ok)
	assert(Gear.craft(g,"麦糠团").ok and int(g.inventory["麦糠团"])==3)
	g.inventory.clear()
	# 《》藏书是与 equipment / bag_stacks 一致的“非行囊格”。
	g.inventory.clear(); g.coins=100
	for i in range(39): g.inventory["占位%d"%i]=1
	g.inventory["《沙河见闻》"]=1
	g.inventory["铜锭"]=1; g.inventory["粗布"]=1
	assert(Gear.bag_used(g)==41 and g.equipment.count_items(g)==41)
	assert(Gear.can_craft(g,"短竹手竿").ok, "藏书不应让渔具制作虚报背包已满")
	g.inventory.clear()
	# 五种竿各有五项数值，高配竿至少一项严格更高且整体更强。
	for item in Gear.ROD_ORDER:
		var s:=Gear.stats(item)
		assert(s.reel>0 and s.calm>0 and s.reach>0 and s.lure>=0 and s.save>=0)
		assert(Gear.stats_text(item).contains("收线") and Gear.description(item).contains("自制"))
	assert(Gear.stats("金背名匠竿").reel>Gear.stats("短竹手竿").reel)
	print("PASS recipes, craft cost, stack size, bag cap and rod stats")

	# ── 4. 远投/收线/控线/省饵/引鱼在玩法中生效 ─────────────────────
	g.inventory.clear(); g.coins=1000
	for item in Gear.ROD_ORDER+Gear.BAIT_ORDER: g.inventory[item]=100
	g.flags.fishing_rod="短竹手竿"; g.flags.fishing_bait="麦糠团"
	f.phase(Fishing.READY); f.power=0.60; f.bait_id="麦糠团"
	var short_reach: float=f.effective_power()
	assert(absf(short_reach-0.672)<0.0001 and not Data.is_deep(short_reach))
	g.flags.fishing_rod="金背名匠竿"
	var long_reach: float=f.effective_power()
	assert(absf(long_reach-0.90)<0.0001 and Data.is_deep(long_reach))
	assert(long_reach>short_reach)
	# 同样一秒图：名匠竿收线更快、控线更稳。
	g.flags.fishing_rod="短竹手竿"
	f.phase(Fishing.FIGHT); f.t=0; f.tension=0.45; f.stamina=1; f.held=true; f.steer=0; f.fish=1
	for i in range(6): f.step(0.05,0)
	var short_tension: float=f.tension
	var short_stamina: float=f.stamina
	assert(f.state==Fishing.FIGHT)
	g.flags.fishing_rod="金背名匠竿"
	f.phase(Fishing.FIGHT); f.t=0; f.tension=0.45; f.stamina=1; f.held=true; f.steer=0; f.fish=1
	for i in range(6): f.step(0.05,0)
	assert(f.state==Fishing.FIGHT)
	assert(f.tension<short_tension and f.stamina<short_stamina)
	# 省饵：短竹0%从不省；名匠18%在同样种子的200竿里明显更常省饵。
	f.phase(Fishing.READY); f.held=false
	var short_saved:=cast_count_saves(f,g,"短竹手竿",200)
	var best_saved:=cast_count_saves(f,g,"金背名匠竿",200)
	assert(short_saved==0 and best_saved>15 and best_saved<75)
	f.phase(Fishing.READY); f.held=false
	print("PASS rod attributes affect reach, reel, calm and bait saving")

	# ── 5. 鱼饵是消耗品；最后一枚用完后当前这竿仍显示所用鱼饵 ─────────
	g.inventory.clear(); g.coins=100
	g.inventory["短竹手竿"]=1; g.inventory["麦糠团"]=1
	g.flags.fishing_rod="短竹手竿"; g.flags.fishing_bait="麦糠团"
	f.phase(Fishing.READY); f.held=false; f.power=0; f.bait_used=""
	f.rng.seed=31415
	f.press(true); assert(f.state==Fishing.CHARGE)
	f.press(false)
	assert(f.state==Fishing.CAST and f.bait_used=="麦糠团")
	assert(int(g.inventory.get("麦糠团",0))==0 and Gear.active_bait(g)=="")
	assert(f.display_bait()=="麦糠团")
	var used_weights:Array[float]=f._weights_now(f.bait_used)
	var expected_weights:Array[float]=Data.weights(f.pier,Data.is_deep(f.effective_power()),f.rain,Data.is_night(int(g.time_minutes)),"麦糠团",int(Gear.stats("短竹手竿").lure))
	assert(used_weights.size()==6 and used_weights==expected_weights, "最后一枚饵抛出后仍须按所用饵计算这一竿的权重")
	assert(used_weights!=f._weights_now(), "饵耗尽后按空饵计算会丢掉本竿的饵偏好")
	# 扣饵后分页背包和 HUD 立即同步，不应等到下一次制作/钓起才更新。
	var synced_snapshot:=JSON.stringify(g.flags.get("bag_stacks",[]))
	var fresh_cells:Array=g.bag_stacks.sync(g)
	assert(JSON.stringify(fresh_cells)==synced_snapshot, "抛竿扣饵后应立刻同步分页背包")
	f.held=false; f.phase(Fishing.READY); f.result=""
	f.press(true)
	assert(f.state==Fishing.RESULT and f.result.contains("还没有鱼饵"))
	# 切换：跳过没有库存的竿/饵。
	f.held=false; g.inventory.clear()
	for item in Gear.ROD_ORDER+Gear.BAIT_ORDER: g.inventory[item]=1
	g.flags.fishing_rod="短竹手竿"; g.flags.fishing_bait="麦糠团"
	assert(Gear.cycle_rod(g)=="皮缠韧竿" and g.flags.fishing_rod=="皮缠韧竿")
	assert(Gear.cycle_bait(g)=="草虫团" and g.flags.fishing_bait=="草虫团")
	g.inventory.erase("皮缠韧竿")
	assert(Gear.active_rod(g)=="短竹手竿")
	Gear.ensure_save(g)
	assert(g.flags.fishing_rod=="短竹手竿")
	print("PASS bait consumption, zero-stock HUD bait and selection fallback")

	# ── 6. 康裕商铺：五种竿三种饵在售、可购买并回收，界面有条目 ─────────
	g.inventory.clear(); g.coins=10000
	g.scene_id="home_merchant"; g.time_minutes=630; g.setup_scene()
	g.npc_life.live.merchant=g.npc_life.at_post(g.npc_life.desired("merchant",g))
	g.player=g.npc_life.live.merchant.pos
	var stock: Dictionary=g.commerce.stock(g,"merchant")
	for item in Gear.ROD_ORDER+Gear.BAIT_ORDER:
		assert(stock.has(item) and int(stock[item].price)==Gear.buy_price(item))
		assert(Gear.buy_price(item)>Gear.sell_price(item) and Gear.sell_price(item)>0)
	var c0:int=g.coins
	assert(g.commerce.transact(g,"merchant","短竹手竿",1,false))
	assert(g.coins==c0-48 and int(g.inventory.get("短竹手竿",0))==1)
	assert(g.commerce.transact(g,"merchant","酒香谷饵",2,false))
	assert(g.coins==c0-48-28 and int(g.inventory.get("酒香谷饵",0))==2)
	assert(g.commerce.transact(g,"merchant","短竹手竿",1,true))
	assert(g.coins==c0-76+24 and int(g.inventory.get("短竹手竿",0))==0)
	assert(not g.commerce.transact(g,"merchant","木杆",1,true))
	g.commerce.show(g,"merchant")
	assert(node_has_text(g.modal_body,"短竹手竿"))
	assert(node_has_text(g.modal_body,"麦糠团"))
	assert(node_has_text(g.modal_body,"金背名匠竿"))
	g.commerce.transact(g,"merchant","短竹手竿",1,false)
	g.commerce.transact(g,"merchant","麦糠团",1,false)
	g.commerce.show(g,"merchant")
	assert(node_has_text(g.modal_body,"出售短竹手竿"))
	assert(node_has_text(g.modal_body,"出售麦糠团"))
	print("PASS merchant listings, purchase, sale and shop UI entries")

	# ── 7. 钓具与当前选择写入存档，读档恢复 ──────────────────────────
	g.flags.fishing_rod="短竹手竿"; g.flags.fishing_bait="麦糠团"
	assert(g.save_game())
	g.inventory.clear(); g.flags["fishing_rod"]=""; g.flags["fishing_bait"]=""
	g.load_game()
	assert(int(g.inventory.get("短竹手竿",0))>=1 and int(g.inventory.get("麦糠团",0))>=1)
	assert(g.flags.fishing_rod=="短竹手竿" and g.flags.fishing_bait=="麦糠团")
	print("PASS fishing gear save/load roundtrip")

	print("PASS V0.33 prices, recipes, shop, rod attributes, bait, probabilities, save")
	g.queue_free()
	await process_frame
	quit()
