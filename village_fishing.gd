extends Control
## V0.33 沙河垂钓：主角身后第三人称实机钓景、自制钓竿与鱼饵、动态出鱼概率。
## 玩法接口（press / step / phase / land_fish / pick）保持可测试；视觉完全由矢量绘制，不改动任何美术素材。
const Art=preload("res://fish_art.gd")
const Wood=preload("res://jade_theme.gd")
const Data=preload("res://fishing_data.gd")
const Gear=preload("res://fishing_gear.gd")
const ItemArt=preload("res://item_art.gd")
const PIERS=preload("res://village_quarters.gd").PIERS
enum {READY,CHARGE,CAST,WAIT,BITE,FIGHT,RESULT}
const PIER_OFFSETS:=[-155,0,142]
const CRAFT_ROW_H:=58.0
## 背身持竿机位：脚底、缩放与右手（atlas region 局部坐标）。
const HERO_FOOT:=Vector2(640.0,732.0)
const HERO_ZOOM_NEAR:=2.0
const HERO_ZOOM_FAR:=2.5
const FISH_GRIP_LOCAL:=Vector2(182.0,240.0)
## 抬高机位：远山、岸线、河面、木台等世界图元一起上提，天空与 UI 保持原位。
const WORLD_LIFT:=82.0

var g: Node
var pier:=0
var state:=READY
var t:=0.0
var clock:=0.0
var power:=0.0
var wait_time:=0.0
var tension:=0.4
var stamina:=1.0
var steer:=0.0
var pull:=0.0
var held:=false
var fish:=0
var result:=""
var catch_reward:Dictionary={}
var rain:=false
var rng:=RandomNumberGenerator.new()

## V0.33 新增
var intro:=0.0
var bait_id:=""
var bait_used:=""
var bait_saved:=false
var craft_open:=false
var craft_ui: Control
var craft_buttons: Array[Button]=[]
var ui_buttons: Array[Button]=[]
var craft_msg:=""
var _hero_region:=Rect2()
var _hero_destination:=Rect2()

static func open(game: Node,index: int) -> void:
	if game.scene_id!="village" or index<0 or index>=PIERS.size(): return
	if game.player.distance_to(PIERS[index][1]*game.world_layout.SCALE)>=68: return
	game.clear_modal("垂钓")
	var modal: PanelContainer=game.modal
	# 改造为铺满 1280x800 的实机画布；原木匣样式用于内部卡片。
	modal.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	modal.position=Vector2.ZERO
	modal.size=Vector2(1280,800)
	for c in game.modal_body.get_children():
		game.modal_body.remove_child(c)
		c.queue_free()
	Gear.ensure_save(game)
	var panel:=new()
	panel.name="Fishing"
	panel.g=game
	panel.rain=bool(game.ground_layer.village_rain_now())
	panel.pier=index
	panel.bait_id=Gear.active_bait(game)
	panel.custom_minimum_size=Vector2(1280,800)
	panel.size=Vector2(1280,800)
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical=Control.SIZE_EXPAND_FILL
	game.modal_body.add_child(panel)
	panel._build_ui()
	panel.queue_redraw()

func _build_ui() -> void:
	var leave: Button=g.button("离开 [Esc]",func(): g.modal.hide())
	leave.name="FishingLeave"
	leave.focus_mode=Control.FOCUS_NONE
	leave.position=Vector2(1146,14)
	leave.size=Vector2(112,38)
	Wood.button(leave,"close")
	add_child(leave)
	ui_buttons.append(leave)
	var make: Button=g.button("渔具制作 [C]",func(): toggle_craft())
	make.name="FishingGearButton"
	make.focus_mode=Control.FOCUS_NONE
	make.position=Vector2(44,324)
	make.size=Vector2(286,40)
	add_child(make)
	ui_buttons.append(make)
	craft_ui=Control.new()
	craft_ui.name="FishingGearCraft"
	craft_ui.position=Vector2.ZERO
	craft_ui.size=Vector2(1280,800)
	craft_ui.mouse_filter=Control.MOUSE_FILTER_STOP
	craft_ui.visible=false
	add_child(craft_ui)
	craft_ui.draw.connect(_draw_craft_ui)

func phase(next: int) -> void:
	state=next
	t=0
	# 离开结算画面时同时清空鱼获展示数据，避免下一轮操作误用上一尾鱼。
	if next!=RESULT:
		catch_reward={}

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if event is InputEventKey and not event.echo:
		if event.keycode in [KEY_SPACE,KEY_F]:
			if not craft_open:
				press(event.pressed)
				get_viewport().set_input_as_handled()
		elif event.pressed and event.keycode==KEY_ESCAPE:
			if craft_open: toggle_craft()
			else: g.modal.hide()
			get_viewport().set_input_as_handled()
		elif event.pressed and event.keycode==KEY_C:
			toggle_craft()
			get_viewport().set_input_as_handled()
		elif event.pressed and event.keycode==KEY_B:
			if not craft_open and state in [READY,RESULT]: cycle_bait()
			get_viewport().set_input_as_handled()
		elif event.pressed and event.keycode==KEY_R:
			if not craft_open and state in [READY,RESULT]: cycle_rod()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if craft_open: return
		if _hits_ui(get_global_mouse_position()): return
		if Rect2(Vector2.ZERO,size).has_point(get_local_mouse_position()) or (held and not event.pressed):
			press(event.pressed)
			get_viewport().set_input_as_handled()

func _hits_ui(global_point: Vector2) -> bool:
	for b in ui_buttons:
		if is_instance_valid(b) and b.is_visible_in_tree() and b.get_global_rect().has_point(global_point):
			return true
	if craft_ui and craft_ui.visible and craft_ui.get_global_rect().has_point(global_point):
		return true
	return false

func _missing_reason() -> String:
	if Gear.active_rod(g)=="":
		return "还没有钓竿。按 C 制作，或到康裕商铺购买。"
	if Gear.active_bait(g)=="":
		return "还没有鱼饵。按 C 制作，或到康裕商铺购买。"
	return ""

func _effective_power() -> float:
	var rod:=Gear.active_rod(g)
	if rod=="": return clampf(power,0.0,1.0)
	return clampf(power*(1.0+float(Gear.stats(rod).reach)/100.0),0.0,1.0)

func effective_power() -> float:
	return _effective_power()

func _weights_now(source_bait: String = "") -> Array[float]:
	var rod:=Gear.active_rod(g)
	var lure:=int(Gear.stats(rod).lure) if rod!="" else 0
	var bait:=bait_id
	if source_bait!="":
		# 显式传入的是“这一竿已经用掉的饵”：最后一枚饵抛出后库存为 0，
		# 仍必须按这枚饵计算本竿的出鱼权重。
		bait=source_bait
	elif bait=="" or int(g.inventory.get(bait,0))<=0:
		bait=""
	return Data.weights(pier,Data.is_deep(_effective_power()),rain,Data.is_night(int(g.time_minutes)),bait,lure)

func cycle_rod() -> void:
	if craft_open or state not in [READY,RESULT]: return
	var picked:=Gear.cycle_rod(g)
	if state==RESULT:
		phase(READY); result=""; power=0
	if picked=="":
		g.toast("行囊里还没有鱼竿；按 C 制作，或到康裕商铺购买。")
	else:
		g.toast("换用鱼竿："+picked)
	queue_redraw()

func cycle_bait() -> void:
	if craft_open or state not in [READY,RESULT]: return
	var picked:=Gear.cycle_bait(g)
	bait_id=Gear.active_bait(g)
	if state==RESULT:
		phase(READY); result=""; power=0
	if picked=="":
		g.toast("行囊里还没有鱼饵；按 C 制作，或到康裕商铺购买。")
	else:
		g.toast("换用鱼饵：%s ×%d" % [picked,int(g.inventory.get(picked,0))])
	queue_redraw()

func toggle_craft() -> void:
	if craft_open:
		craft_open=false
		craft_ui.visible=false
		Gear.ensure_save(g)
		bait_id=Gear.active_bait(g)
		queue_redraw()
		return
	if state not in [READY,RESULT]:
		g.toast("鱼线还在水里，先收竿再整理钓具。")
		return
	craft_open=true
	craft_msg=""
	craft_ui.visible=true
	_refresh_craft_ui()
	g.play_sound("open")

func _refresh_craft_ui() -> void:
	for c in craft_ui.get_children():
		craft_ui.remove_child(c)
		c.queue_free()
	craft_buttons.clear()
	var all: Array=Gear.ROD_ORDER+Gear.BAIT_ORDER
	var close: Button=g.button("收起 [C]",func(): toggle_craft())
	close.name="FishingCraftClose"
	close.focus_mode=Control.FOCUS_NONE
	close.position=Vector2(824,92)
	close.size=Vector2(122,36)
	Wood.button(close,"close")
	craft_ui.add_child(close)
	craft_buttons.append(close)
	for i in range(all.size()):
		var item: String=str(all[i])
		var check:=Gear.can_craft(g,item)
		var b: Button=g.button("制作",func(): craft(item))
		b.name="FishingCraft_%s" % item
		b.focus_mode=Control.FOCUS_NONE
		b.position=Vector2(852,176+i*CRAFT_ROW_H+6)
		b.size=Vector2(96,38)
		b.disabled=not bool(check.ok)
		b.tooltip_text=str(check.msg) if not bool(check.ok) else "消耗材料，制作 %s" % item
		if bool(check.ok): Wood.button(b,"primary")
		craft_ui.add_child(b)
		craft_buttons.append(b)
	craft_ui.queue_redraw()

func craft(item: String) -> Dictionary:
	var res:=Gear.craft(g,item)
	craft_msg=str(res.get("msg",""))
	if bool(res.ok):
		Gear.ensure_save(g)
		bait_id=Gear.active_bait(g)
		g.bag_stacks.sync(g)
		g.play_sound("pickup")
		g.update_hud()
		g.mark_dirty()
		if state==RESULT:
			phase(READY); result=""; power=0
		g.toast(craft_msg+" · 已自动选用")
	else:
		g.toast(craft_msg)
	_refresh_craft_ui()
	queue_redraw()
	return res

func press(down: bool) -> void:
	if down==held: return
	held=down
	if down:
		match state:
			READY,RESULT:
				var missing:=_missing_reason()
				if missing!="":
					finish(missing)
					return
				power=0
				phase(CHARGE)
			WAIT: finish("提早了，鱼还在试饵")
			BITE:
				stamina=1
				tension=0.45
				steer=0
				pull=0
				phase(FIGHT)
				g.play_sound("open")
	elif state==CHARGE:
		var rod:=Gear.active_rod(g)
		var bait:=Gear.active_bait(g)
		if rod=="": finish("还没有钓竿。按 C 制作，或到康裕商铺购买。"); return
		if bait=="": finish("还没有鱼饵。按 C 制作，或到康裕商铺购买。"); return
		bait_used=bait
		var stats:=Gear.stats(rod)
		bait_saved=rng.randf()<float(stats.save)/100.0
		if not bait_saved:
			var consumed:=Gear.consume_bait(g,bait)
			if consumed:
				# 抛竿扣饵后立即同步分页背包与 HUD，保证界面不显示旧数量、存档不滞后。
				g.bag_stacks.sync(g)
				g.update_hud()
				g.mark_dirty()
		bait_id=Gear.active_bait(g)
		fish=pick(bait_used)
		wait_time=rng.randf_range(1.8,4.1)
		phase(CAST)

func pick(bait: String = "") -> int:
	var w: Array[float]=_weights_now(bait)
	return Data.pick(rng,w)

func finish(message: String, reward: Dictionary = {}) -> void:
	result=message
	catch_reward=reward
	phase(RESULT)
	queue_redraw()

func land_fish() -> void:
	if state!=FIGHT: return
	var id: String=Art.COLORS.keys()[fish]
	if g.equipment.count_items(g)>=42 and int(g.inventory.get(id,0))==0:
		finish("行囊已满，鱼已放生")
		return
	var cm:=rng.randi_range(11,26)+fish*5+roundi(power*10)
	var book: Dictionary=g.flags.get("river_book",{})
	var entry: Array=book.get(id,[0,0])
	var was_new:=int(entry[0])<=0
	var was_record:=not was_new and cm>int(entry[1])
	var reward:={
		"id":id,
		"index":fish,
		"cm":cm,
		"price":Data.price(fish),
		"is_new":was_new,
		"is_record":was_record,
		"saved":bait_saved,
		"at":_bobber_target(),
	}
	book[id]=[int(entry[0])+1,maxi(int(entry[1]),cm)]
	g.flags.river_book=book
	g.inventory[id]=int(g.inventory.get(id,0))+1
	g.bag_stacks.sync(g)
	g.play_sound("pickup")
	finish("钓到%s  ·  %d 厘米%s"%[id,cm,"  ·  省饵" if bait_saved else ""],reward)
	if pier==1 and g.story_events.Shoes.stage(g)==2:
		g.story_events.Shoes.advance(g,2,"钓线钩起一包油布，内有五色蜡线。带给冯厚。")
		finish("鱼线带起油布包，交给冯厚",reward)
	g.update_hud()
	g.mark_dirty()

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	var axis:=float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A))
	step(minf(delta,0.06),axis)
	queue_redraw()

func step(dt: float,axis: float) -> void:
	t+=dt
	clock+=dt
	intro=minf(0.65,intro+dt)
	match state:
		CHARGE: power=pingpong(t*0.85,1.0)
		CAST:
			if t>=0.52: phase(WAIT)
		WAIT:
			if t>=wait_time:
				phase(BITE)
				g.play_sound("pickup")
		BITE:
			if t>1.35-fish*0.08: finish("浮标又冒出来了，鱼已脱钩")
		FIGHT:
			pull=sin(t*(1.6+fish*0.14))*0.82
			steer=move_toward(steer,axis,dt*3.3)
			var strain:=absf(pull+steer)
			var stats:=Gear.stats(Gear.active_rod(g))
			var reel:=float(stats.reel)/100.0
			var calm:=float(stats.calm)/100.0
			var rate:=((0.32+fish*0.021) if held else -0.42)+strain*0.15
			if rate>0.0: rate*=1.0-calm
			tension+=dt*rate
			if tension>=1.0 or tension<=0.0:
				finish("线绷断了，适时松开" if tension>=1.0 else "线太松，鱼跑了")
				return
			if held and tension>0.18 and tension<0.85:
				stamina-=dt*(0.61-0.044*fish)*(1.0+reel)/(1.0+strain)
			if stamina<=0.0: land_fish()
			elif t>26: finish("鱼钻进了石缝")

# ─── 绘制工具 ────────────────────────────────────────────────
func words(p: Vector2,msg: String,sz:=17,col: Color=Color("fbe9ba"),width: float=-1.0) -> void:
	draw_string(g.font,p,msg,HORIZONTAL_ALIGNMENT_LEFT,width,sz,col)

func centered(msg: String,y: float,sz: int,col: Color,left: float=0.0,width: float=1280.0) -> void:
	draw_string(g.font,Vector2(left,y),msg,HORIZONTAL_ALIGNMENT_CENTER,width,sz,col)

func bar(at: Vector2,length: float,amount: float,col: Color,thin: float=1.0) -> void:
	draw_rect(Rect2(at,Vector2(length,10.0*thin)),Color("10262a"))
	draw_rect(Rect2(at,Vector2(length*clampf(amount,0.0,1.0),10.0*thin)),col)
	draw_rect(Rect2(at,Vector2(length,10.0*thin)),Color("dbb273"),false,1)

func _rod_palette(id: String) -> Dictionary:
	match id:
		"皮缠韧竿": return {"main":Color("b27b4a"),"light":Color("e2b079"),"wrap":Color("6b4028"),"accent":Color("9c4d35")}
		"蝎尾远投竿": return {"main":Color("c88e4c"),"light":Color("f0c878"),"wrap":Color("8c5a32"),"accent":Color("f1c16a")}
		"岩鳞硬竿": return {"main":Color("6d876f"),"light":Color("b1c5a7"),"wrap":Color("4e5f4e"),"accent":Color("9bb494")}
		"金背名匠竿": return {"main":Color("d5a844"),"light":Color("fff0a3"),"wrap":Color("8d4d2c"),"accent":Color("f6dc7d")}
		_: return {"main":Color("cda363"),"light":Color("f0d693"),"wrap":Color("8a5c2d"),"accent":Color("c1924d")}

static func _quad(a: Vector2,b: Vector2,c: Vector2,t: float) -> Vector2:
	return a.lerp(b,t).lerp(b.lerp(c,t),t)

func _tip_and_points(hand: Vector2) -> Array:
	var deg := -66.0
	var length := 308.0
	var bend := 12.0
	match state:
		CHARGE:
			deg=-122.0+power*58.0
			length=318.0
			bend=-10.0+power*20.0
		CAST:
			var k:=clampf(t/0.52,0.0,1.0)
			deg=lerpf(-78.0,-37.0,sin(k*PI*0.5))
			bend=-16.0*sin(k*PI)
		WAIT:
			deg=-63.0+sin(clock*1.7)*1.2
			bend=10.0+sin(clock*2.3)*3.0
		BITE:
			deg=-64.0+sin(clock*24.0)*2.4
			bend=22.0+sin(clock*21.0)*7.0
		FIGHT:
			deg=-67.0+pull*10.0
			bend=18.0+tension*18.0+sin(clock*4.0)*5.0
		_:
			deg=-66.0+sin(clock*1.25)*1.1
			bend=13.0+sin(clock*1.9)*2.0
	var a:=deg_to_rad(deg)
	var dir:=Vector2(cos(a),sin(a))
	var tip:=hand+dir*length
	var perp:=Vector2(-dir.y,dir.x)
	var ctrl:=hand.lerp(tip,0.48)+perp*bend
	var pts: Array[Vector2]=[]
	for i in range(15):
		pts.append(_quad(hand,ctrl,tip,float(i)/14.0))
	return [pts,tip,dir]

func _draw_rod(hand: Vector2) -> Vector2:
	var rod:=Gear.active_rod(g)
	if rod=="": return hand
	var palette:=_rod_palette(rod)
	var built:=_tip_and_points(hand)
	var pts: Array=built[0]
	var tip: Vector2=built[1]
	var dir: Vector2=built[2]
	var butt:=hand-dir*44.0
	# 竿整体压在人物前景之上：先投一层偏右下的软影，保持握柄与竿身的前后层次。
	for i in range(pts.size()-1):
		var shadow_k:=1.0-float(i)/(pts.size()-1)*0.62
		draw_line(pts[i]+Vector2(3.8,5.2),pts[i+1]+Vector2(3.8,5.2),Color(0.04,0.05,0.05,0.30),7.8*shadow_k+1.6,true)
	draw_line(butt+Vector2(3.6,4.8),hand+Vector2(3.6,4.8),Color(0.04,0.05,0.05,0.24),9.5,true)
	# 手后握柄：从掌心向下探出一截，竿不再“凭空长在手上”。
	draw_line(butt,hand,Color("2c2118"),8.8,true)
	draw_line(butt,hand,palette.wrap,6.2,true)
	draw_line(butt-Vector2(1.0,0.8),hand-Vector2(1.0,0.8),palette.light,1.35,true)
	draw_circle(butt,4.6,Color("2c2118"))
	draw_circle(butt,3.4,palette.accent)
	draw_circle(butt-Vector2(0.8,0.8),1.5,palette.light)
	# 深色描边 + 由粗到细的竿身。
	for i in range(pts.size()-1):
		var k:=1.0-float(i)/(pts.size()-1)*0.62
		draw_line(pts[i],pts[i+1],Color("2c2118"),7.2*k+0.8,true)
	for i in range(pts.size()-1):
		var k:=1.0-float(i)/(pts.size()-1)*0.62
		draw_line(pts[i],pts[i+1],palette.main,4.8*k+0.3,true)
		draw_line(pts[i]+Vector2(-0.7,-0.7),pts[i+1]+Vector2(-0.7,-0.7),palette.light,1.2*k+0.2,true)
	# 握柄缠绕与专属细节。
	var wrap=palette.wrap
	if rod=="短竹手竿":
		for i in range(1,5):
			var p: Vector2=pts[0].lerp(pts[8],float(i)/6.0)
			draw_line(p+Vector2(-3.5,3.0),p+Vector2(3.5,-3.0),Color("7a5329"),2.2,true)
		draw_circle(pts[1],3.1,palette.accent)
	elif rod=="皮缠韧竿":
		draw_line(pts[0].lerp(hand+ (tip-hand)*0.18,0.0),pts[3],Color("613d2a"),8.0,true)
		for i in range(4):
			var p: Vector2=pts[0].lerp(pts[3],float(i)/3.0)
			draw_line(p+Vector2(-4.5,3.5),p+Vector2(4.5,-3.5),Color("b1764e"),1.6,true)
		draw_line(pts[3],pts[5],Color("a84336"),2.2,true)
	elif rod=="蝎尾远投竿":
		for i in range(2,pts.size()-2):
			draw_circle(pts[i],2.6,Color("8e5d32"))
			draw_circle(pts[i],1.4,palette.light)
		draw_line(pts[pts.size()-2],tip,palette.accent,3.4,true)
	elif rod=="岩鳞硬竿":
		for i in range(4):
			var p: Vector2=pts[3+i*2]
			var tri:=PackedVector2Array([p+Vector2(-4,3),p+Vector2(0,-4),p+Vector2(4,3)])
			draw_colored_polygon(tri,palette.light if i%2==0 else palette.main)
		draw_circle(pts[1],3.5,palette.wrap)
	elif rod=="金背名匠竿":
		draw_line(pts[3],pts[12],palette.light,2.6,true)
		draw_circle(pts[1],4.2,palette.wrap)
		draw_rect(Rect2(pts[1]-Vector2(2.2,2.2),Vector2(4.4,4.4)),Color("f6d88b"),false,1.3)
		for i in range(3):
			draw_circle(pts[8+i*2]+Vector2(4,-2),1.3,Color("fff2b5"))
	draw_arc(tip,3.1,-PI*0.5,PI*1.5,12,Color("ead7a2"),1.5,true)
	if state==BITE:
		var pulse:=0.5+0.5*sin(clock*24.0)
		draw_circle(tip,10.0+4.0*pulse,Color(1.0,0.86,0.45,0.18))
		_sparkle(tip,7.0+5.0*pulse,Color(1.0,0.92,0.62,0.92),clock*0.8)
	elif state==FIGHT:
		draw_circle(tip,7.0,Color(1.0,0.86,0.45,0.12))
	return tip

func _bobber_target() -> Vector2:
	var deep:=_effective_power()
	# 落点始终在水面内：近投贴近钓台，深投靠近对岸。
	var water_top:=340.0-WORLD_LIFT
	return Vector2(640.0+float(PIER_OFFSETS[pier])+(power-0.5)*64.0,lerpf(565.0-WORLD_LIFT,water_top+26.0,deep))

func _draw_line_and_bobber(tip: Vector2) -> void:
	if state in [READY,RESULT]: return
	var target:=_bobber_target()
	var pos:=target
	var cast_k:=0.0
	if state==CAST:
		cast_k=clampf(t/0.52,0.0,1.0)
		pos=tip.lerp(target,cast_k)-Vector2(0,112.0*sin(cast_k*PI))
	elif state==WAIT:
		pos+=Vector2(sin(clock*2.1)*2.2,sin(t*5.0)*3.0+maxf(0.0,sin(t*9.0))*5.0)
	elif state==BITE:
		pos+=Vector2(sin(clock*19.0)*3.0,17.0+sin(clock*16.0)*2.4)
	elif state==FIGHT:
		pos+=Vector2(pull*82.0,sin(clock*3.2)*5.0)
	var sag:=22.0 if state in [WAIT,BITE] else (16.0+18.0*(1.0-clampf(tension,0.0,1.0)) if state==FIGHT else 6.0)
	var mid:=tip.lerp(pos,0.52)+Vector2(0,sag)
	var line_color:=Color("fff8dac0")
	if state==FIGHT:
		line_color=Color("fff4d2").lerp(Color("ffbf6e"),0.35*clampf(tension,0.0,1.0))
	draw_polyline(PackedVector2Array([tip,mid,pos]),line_color,1.7,true)
	if state==CAST:
		# 抛投拖尾：只跟随飞行中的浮标。
		for i in range(1,4):
			var trail_k:=clampf(cast_k-float(i)*0.045,0.0,1.0)
			var trail:=tip.lerp(target,trail_k)-Vector2(0,112.0*sin(trail_k*PI))
			draw_circle(trail+Vector2(0,-10),5.0-float(i)*1.25,Color(0.98,0.93,0.78,0.22-float(i)*0.05))
		# 浮标仍在线弧上时，水圈只出现在落点，作为提前荡开的落水预兆。
		var land:=clampf((cast_k-0.68)/0.32,0.0,1.0)
		if land>0.0:
			_draw_ripple(target,land,1.0)
			if land<1.0:
				for i in range(6):
					var sx:=float(i)*17.0-42.5
					var hop:=sin(land*PI)*16.0*(0.6+float(i%3)*0.25)
					draw_circle(target+Vector2(sx,-hop),2.6-float(i%2)*0.6,Color(0.86,0.97,1.0,0.75*(1.0-land)))
	# 浮标（飞行、等待、咬钩与搏鱼都画）。
	draw_line(pos-Vector2(0,30),pos-Vector2(0,7),Color("f3ead6"),4.5,true)
	draw_circle(pos-Vector2(0,18),7.0,Color("e84f30"))
	draw_circle(pos-Vector2(0,27),5.5,Color("fff2d0"))
	draw_circle(pos-Vector2(0,18),7.0,Color("6e261d"),false,1.3)
	if state in [WAIT,BITE,FIGHT]:
		# 只有浮标真正入水才画涟漪；CAST 的浮标还在空中，不能套水圈。
		var wake:=1.0
		if state==BITE: wake=1.35
		elif state==FIGHT: wake=1.25+0.25*clampf(tension,0.0,1.0)
		for i in range(2 if state==WAIT else 3):
			var a:=fposmod(clock*(1.15+(0.4 if state==BITE else 0.0))+i*0.5,1.0)
			_draw_ripple(pos,a,wake*0.82)
		draw_arc(pos+Vector2(0,12),14,0.15*PI,0.85*PI,12,Color(0.9,1,1,0.55),2.0,true)
	if state in [FIGHT,WAIT,BITE]:
		# 水面下若隐若现的鱼影。
		var shadow_pos:=pos+Vector2(pull*36.0+sin(clock*1.7)*9.0,22.0+sin(clock*2.4)*4.0)
		Art.paint(self,Data.NAMES[fish],shadow_pos,1.42,true)
	if state==FIGHT:
		Art.paint(self,Data.NAMES[fish],pos+Vector2(pull*26.0,31.0),1.25)
		# 搏鱼水花：张力越高，浮标周围飞溅的水珠越密。
		for i in range(6):
			var wave:=0.5+0.5*sin(clock*8.0+i*1.9)
			var drop:=pos+Vector2(float(i%3)*13.0-13.0+sin(clock*4.0+i)*3.0,-18.0-wave*22.0-float(i%2)*5.0)
			draw_circle(drop,1.8+0.6*wave,Color(0.88,0.97,1.0,0.35+0.4*wave))
		for i in range(4):
			var side:=float(i)-1.5
			var fan:=pos+Vector2(side*22.0+sin(clock*3.0+i)*3.0,21.0+absf(side)*3.0)
			draw_line(fan,fan+Vector2(side*15.0,-16.0-6.0*sin(clock*7.0+i)),Color(0.92,0.98,1.0,0.35+0.25*tension),2.0,true)
	if state==BITE:
		var pulse:=0.5+0.5*sin(clock*24.0)
		draw_circle(pos+Vector2(0,8),18.0+pulse*7.0,Color(1.0,0.86,0.45,0.16))
		var banner_y:=pos.y-106.0+sin(clock*24.0)*3.0
		var banner:=Rect2(pos.x-84.0,banner_y,168,44)
		draw_style_box(Wood.card("4f2717","ffd56e",11),banner)
		draw_string(g.font,Vector2(banner.position.x,banner.position.y+32.0),"咬 钩 了 ！",HORIZONTAL_ALIGNMENT_CENTER,168,26,Color("ffe6a0"))
	if state==WAIT:
		words(pos+Vector2(26,-34),"试饵…",15,Color("e8f2df"))

func _draw_ripple(at: Vector2, a: float, strength: float = 1.0) -> void:
	if a<0.0 or a>=1.0: return
	draw_set_transform(at,0,Vector2(1,0.38))
	draw_arc(Vector2.ZERO,9.0+52.0*a*strength,0,TAU,30,Color(0.9,1,1,0.65*(1.0-a)*minf(strength,1.2)),2.2+0.7*strength,true)
	draw_set_transform(Vector2.ZERO)

func _draw_scene() -> void:
	var night:=Data.is_night(int(g.time_minutes))
	var sky_top:=Color("16233a") if night else (Color("5a717e") if rain else Color("81b1c0"))
	var sky_bottom:=Color("4d5368") if night else (Color("9ba9ab") if rain else Color("d8d8b8"))
	for i in range(12):
		var k:=float(i)/11.0
		draw_rect(Rect2(0,float(i)*23.0,1280,24),sky_top.lerp(sky_bottom,k))
	if night:
		for i in range(36):
			var sx:=fposmod(i*173.0+37.0,1240.0)+20.0
			var sy:=fposmod(i*59.0+13.0,196.0)+12.0
			var tw:=0.45+0.35*sin(clock*1.5+i)
			draw_circle(Vector2(sx,sy),1.1+0.5*sin(i),Color(0.9,0.93,1.0,tw))
		draw_circle(Vector2(1060,86),32,Color("d5d0b5"))
		draw_circle(Vector2(1072,76),29,sky_top.lerp(sky_bottom,0.2))
	else:
		draw_circle(Vector2(1080,78),34,Color("f6e2a0"))
		draw_circle(Vector2(1080,78),48,Color(0.98,0.9,0.65,0.16))
	for i in range(4):
		var cx:=fposmod(clock*5.0+i*337.0,1450.0)-100.0
		var cy:=54.0+i*31.0
		draw_circle(Vector2(cx,cy),38.0+i*6,Color(0.88,0.92,0.9,0.12))
		draw_circle(Vector2(cx+46,cy+6),30.0+i*5,Color(0.88,0.92,0.9,0.1))
	# 机位抬高：天空留在原处，远山以下的水岸世界整体上移。
	draw_set_transform(Vector2(0.0,-WORLD_LIFT))
	# 远山与对岸。
	var far:=Color("1c2c3d") if night else (Color("536a6d") if rain else Color("567b83"))
	var near:=Color("223a3b") if night else (Color("46625d") if rain else Color("446b68"))
	draw_colored_polygon(PackedVector2Array([Vector2(0,278),Vector2(110,206),Vector2(206,240),Vector2(340,174),Vector2(468,246),Vector2(606,204),Vector2(740,252),Vector2(876,188),Vector2(1002,240),Vector2(1136,180),Vector2(1280,238),Vector2(1280,314),Vector2(0,314)]),far)
	draw_colored_polygon(PackedVector2Array([Vector2(0,298),Vector2(168,252),Vector2(290,276),Vector2(430,236),Vector2(590,284),Vector2(760,246),Vector2(906,280),Vector2(1082,238),Vector2(1280,286),Vector2(1280,330),Vector2(0,330)]),near)
	draw_rect(Rect2(0,304,1280,42),Color("243d33") if night else Color("3e5a45"))
	# 对岸芦苇。
	for i in range(30):
		var rx:=float((i*97+41)%1280)
		var base_y:=336.0-float((i*29)%16)
		var h:=30.0+float((i*17)%42)
		draw_line(Vector2(rx,base_y),Vector2(rx+sin(clock*1.2+i)*4.0,base_y-h),Color("254b3a") if not night else Color("183126"),2.0,true)
		draw_line(Vector2(rx+5,base_y),Vector2(rx+8+sin(clock*1.1+i)*4.0,base_y-h*0.78),Color("4f6e4f") if not night else Color("2b4637"),1.5,true)
		if i%3==0:
			draw_circle(Vector2(rx+sin(clock*1.2+i)*4.0,base_y-h),4.0,Color("9b7f4e") if not night else Color("675d44"))
	# 河水与波纹。
	var water_top:=Color("143445") if night else (Color("426b73") if rain else Color("4a8c9c"))
	var water_bottom:=Color("0b2734") if night else (Color("234c55") if rain else Color("245b69"))
	for i in range(10):
		var k:=float(i)/9.0
		draw_rect(Rect2(0,340.0+float(i)*30.0,1280,31),water_top.lerp(water_bottom,k))
	for i in range(28):
		var y:=350.0+i*10.2
		var x:=fposmod(i*157.0+clock*(7.0+float(i%4)*2.0),1400.0)-80.0
		var w:=28.0+float((i*13)%52)
		draw_line(Vector2(x,y),Vector2(x+w,y),Color(0.83,0.95,0.96,0.12+0.05*sin(clock*1.3+i)),1.4,true)
	for i in range(8):
		var y:=392.0+i*24.0
		var cx:=fposmod(clock*11.0+i*213.0,1480.0)-100.0
		draw_arc(Vector2(cx,y),18.0+float(i)*3,0.15,PI-0.15,18,Color(0.8,0.95,0.96,0.13),1.3,true)
	# 雨丝保持全屏；只有打在抬高水面上的雨纹跟着水面上移。
	draw_set_transform(Vector2.ZERO)
	if rain:
		for i in range(64):
			var rx:=fposmod(i*97.0+clock*188.0,1360.0)-30.0
			var ry:=fposmod(i*61.0+clock*255.0,720.0)
			draw_line(Vector2(rx,ry),Vector2(rx-8.0,ry+24.0),Color("c5eef280"),1.2,true)
		for i in range(12):
			var q:=Vector2(fposmod(i*137.0+37.0,1180.0)+40.0,390.0-WORLD_LIFT+fposmod(i*53.0,180.0))
			draw_set_transform(q,0,Vector2(1,0.38))
			draw_arc(Vector2.ZERO,7.0+float(i%4)*4.0,0,TAU,16,Color(0.85,0.97,1.0,0.36),1.5,true)
			draw_set_transform(Vector2.ZERO)
	# 木钓台（向远处收束的木板）。
	var dock_top:=603.0-WORLD_LIFT
	draw_colored_polygon(PackedVector2Array([Vector2(304,dock_top),Vector2(976,dock_top),Vector2(1280,800),Vector2(0,800)]),Color("6a4529"))
	draw_colored_polygon(PackedVector2Array([Vector2(304,dock_top+6),Vector2(976,dock_top+6),Vector2(1280,800),Vector2(0,800)]),Color("8a5c36"))
	for i in range(9):
		var k:=float(i)/8.0
		var yy:=lerpf(dock_top+7.0,792.0,pow(k,1.15))
		draw_line(Vector2(0,yy),Vector2(1280,yy),Color(0.23,0.15,0.1,0.45),2.2,true)
		draw_line(Vector2(0,yy+3),Vector2(1280,yy+3),Color(0.95,0.74,0.45,0.14),1.0,true)
	for i in range(13):
		var tx:=float(i)/12.0
		var topx:=lerpf(310.0,970.0,tx)
		var botx:=lerpf(-80.0,1360.0,tx)
		draw_line(Vector2(topx,dock_top+8),Vector2(botx,800),Color(0.24,0.15,0.1,0.33),1.5,true)
	draw_line(Vector2(304,dock_top),Vector2(976,dock_top),Color("3b2416"),7.0,true)
	draw_line(Vector2(304,dock_top-5),Vector2(976,dock_top-5),Color("d8a760"),2.2,true)
	# 两侧木桩。
	for sx in [292.0,990.0]:
		draw_rect(Rect2(sx-9,dock_top-64,18,96),Color("4a2d1b"))
		draw_rect(Rect2(sx-6,dock_top-66,11,94),Color("a47447"))
		draw_circle(Vector2(sx,dock_top-66),9,Color("6f4529"))
		draw_circle(Vector2(sx,dock_top-66),4,Color("e0b373"))
		draw_line(Vector2(sx,dock_top-44),Vector2(sx+28,dock_top-30),Color("b68a55"),2.4,true)
		draw_line(Vector2(sx,dock_top-44),Vector2(sx-28,dock_top-30),Color("b68a55"),2.4,true)
	# 主角脚下的软阴影。
	draw_set_transform(HERO_FOOT,0,Vector2(1,0.30))
	draw_circle(Vector2.ZERO,88,Color(0.05,0.05,0.04,0.34))
	draw_set_transform(Vector2.ZERO)

func _draw_hero() -> Vector2:
	var av=g.actor_visual
	var dir:=3
	var pose:=1
	var ease_k:=clampf(intro/0.55,0.0,1.0)
	var zoom:=lerpf(HERO_ZOOM_NEAR,HERO_ZOOM_FAR,1.0-pow(1.0-ease_k,3.0))
	if av.map_texture==null or av.map_regions.size()<=dir*4+pose:
		_hero_region=Rect2()
		_hero_destination=Rect2()
		return Vector2(677,660)
	var region: Rect2=av.map_regions[dir*4+pose]
	var scale_: float=av.MAP_PIXEL_SCALE*zoom
	var size_:=region.size*scale_
	var sole_height: float=(float(av.map_sole_rows[dir*4+pose])-region.position.y)*scale_
	var foot:=HERO_FOOT
	var destination:=Rect2((foot-Vector2(roundi(size_.x*0.5),roundi(sole_height))).round(),size_)
	_hero_region=region
	_hero_destination=destination
	# 右手掌在背身帧内，而不是旧武器锚点的左手。
	var hand:=destination.position+FISH_GRIP_LOCAL*scale_
	if av.wardrobe_finish.has_model():
		av.wardrobe_finish.set_equipment(g.equipment.worn)
		av.wardrobe_finish.draw_walk(self,av.map_texture,destination,region,foot,dir,pose,false,false)
	else:
		draw_texture_rect_region(av.map_texture,destination,region)
	return hand

func _sparkle(at: Vector2, r: float, col: Color, rot: float = 0.0) -> void:
	var pts:=PackedVector2Array()
	for i in range(8):
		var ang:=rot+float(i)*PI*0.25
		var rr:=r if i%2==0 else r*0.24
		pts.append(at+Vector2(cos(ang),sin(ang))*rr)
	draw_colored_polygon(pts,col)

func _draw_catch_splash(at: Vector2, tt: float) -> void:
	# 鱼被提出水面：同心水纹、白色水沫与飞溅的水珠。
	var splash:=clampf(tt/0.95,0.0,1.0)
	if splash<1.0:
		for i in range(3):
			var ring_a:=clampf(splash*1.15-float(i)*0.14,0.0,0.985)
			if ring_a>0.0:
				_draw_ripple(at,ring_a,1.25-float(i)*0.15)
		var foam:=1.0-splash
		draw_set_transform(at,0,Vector2(1,0.4))
		draw_circle(Vector2.ZERO,16.0+32.0*splash,Color(0.9,0.98,1.0,0.30*foam))
		draw_set_transform(Vector2.ZERO)
	var drop_k:=clampf(tt/0.85,0.0,1.0)
	if drop_k<1.0:
		for i in range(12):
			var side:=float(i)/11.0-0.5
			var vx:=side*205.0+sin(float(i)*1.7)*20.0
			var vy:=-150.0-float(i%4)*28.0+30.0*absf(side)
			var p:=at+Vector2(vx*drop_k,vy*drop_k+330.0*drop_k*drop_k)
			if p.y<at.y+14.0:
				draw_circle(p,2.0+float(i%3)*0.5,Color(0.86,0.97,1.0,0.85*(1.0-drop_k)))

func _draw_catch_feedback() -> void:
	# 钓获的结算演出：由水面跃起 → 收入木匣式鱼获卡 → 展示名称、体长、市价与纪录。
	if state!=RESULT or catch_reward.is_empty():
		return
	var fish_id:=str(catch_reward.get("id",""))
	if not Art.COLORS.has(fish_id):
		return
	var tt:=t
	var at: Vector2=catch_reward.get("at",Vector2(640,360))
	var center:=Vector2(640,298)
	var appear:=smoothstep(0.34,0.64,tt)
	# 压暗背景，让鱼获成为视觉焦点。
	draw_rect(Rect2(0,0,1280,800),Color(0.02,0.08,0.1,0.16*appear))
	# 金橙色放射光在木匣后缓慢转动，约两秒后收束为常驻展示卡。
	if appear>0.0:
		var ray_alpha:=0.20*clampf(1.0-clampf((tt-1.2)/1.0,0.0,1.0),0.0,1.0)*appear
		if ray_alpha>0.001:
			for i in range(18):
				var ang:=float(i)*TAU/18.0+sin(clock*0.35+i*0.7)*0.06
				var inner:=184.0+10.0*sin(tt*2.0+i*1.1)
				var outer:=inner+56.0+34.0*(0.5+0.5*sin(i*1.9+tt*2.4))
				var dir:=Vector2(cos(ang),sin(ang))
				var side:=Vector2(-dir.y,dir.x)
				var ray_col:=Color(1.0,0.86,0.5,ray_alpha) if i%2==0 else Color(1.0,0.69,0.32,ray_alpha*0.75)
				draw_colored_polygon(PackedVector2Array([center+dir*inner-side*5.0,center+dir*inner+side*5.0,center+dir*outer+side*15.0,center+dir*outer-side*15.0]),ray_col)
	# 出水水花与跃起的鱼。
	_draw_catch_splash(at,tt)
	var fly:=clampf(tt/0.48,0.0,1.0)
	if fly<1.0:
		var e:=1.0-pow(1.0-fly,2.4)
		var p:=at.lerp(center+Vector2(0,-14.0),e)+Vector2(0,-sin(fly*PI)*118.0)
		draw_circle(p,52.0,Color(1.0,0.87,0.45,0.13*(1.0-fly*0.45)))
		draw_set_transform(p,lerp(-0.85,0.10,e)+sin(clock*8.0)*0.04,Vector2.ONE)
		Art.paint(self,fish_id,Vector2.ZERO,2.6-fly*0.35)
		draw_set_transform(Vector2.ZERO)
	if appear<=0.0:
		return
	# 弹入的木匣卡片。卡内边线、铜钉与青底金边沿用现有“市井木匣”视觉语言。
	var pop:=0.88+0.12*appear+0.03*sin(clampf((tt-0.34)/0.4,0.0,1.0)*PI)
	var half:=Vector2(218.0,154.0)*pop
	var card:=Rect2(center-half,half*2.0)
	draw_circle(center,176.0,Color(1.0,0.82,0.4,0.055*appear))
	draw_style_box(Wood.card("123437","edc372",18),card)
	draw_rect(card.grow(-9.0),Color(0.95,0.78,0.46,0.28),false,1.0)
	Wood.rivet(self,card.position+Vector2(22,22),4.2)
	Wood.rivet(self,Vector2(card.end.x-22,card.position.y+22),4.2)
	Wood.rivet(self,Vector2(card.position.x+22,card.end.y-22),4.2)
	Wood.rivet(self,card.end-Vector2(22,22),4.2)
	if appear<0.55:
		return
	var alpha:=clampf((appear-0.55)/0.45,0.0,1.0)
	# 标题。
	var title_x:=card.position.x
	var title_y:=card.position.y+52.0
	draw_string_outline(g.font,Vector2(title_x,title_y),"上 钩 了 ！",HORIZONTAL_ALIGNMENT_CENTER,card.size.x,31,5,Color(0.12,0.06,0.03,alpha))
	draw_string(g.font,Vector2(title_x,title_y),"上 钩 了 ！",HORIZONTAL_ALIGNMENT_CENTER,card.size.x,31,Color(1.0,0.86,0.5,alpha))
	draw_line(Vector2(card.position.x+52.0,card.position.y+67.0),Vector2(card.end.x-52.0,card.position.y+67.0),Color(0.93,0.76,0.44,0.55*alpha),1.6,true)
	# 首次收录 / 新纪录徽记。
	var badge:=""
	if bool(catch_reward.get("is_new",false)):
		badge="首次收录"
	elif bool(catch_reward.get("is_record",false)):
		badge="新纪录"
	if badge!="":
		var badge_rect:=Rect2(card.end.x-126.0,card.position.y+22.0,102.0,28.0)
		draw_style_box(Wood.box(Color(0.77,0.37,0.17,alpha),Color(1.0,0.85,0.55,alpha),1,8),badge_rect)
		draw_string(g.font,Vector2(badge_rect.position.x,badge_rect.position.y+20.0),badge,HORIZONTAL_ALIGNMENT_CENTER,102.0,16,Color(1.0,0.93,0.72,alpha))
	# 鱼图与光环。
	var halo:=Vector2(640.0,card.position.y+131.0)
	draw_circle(halo,68.0,Color(1.0,0.88,0.51,0.08*alpha))
	draw_arc(halo,68.0+2.0*sin(tt*4.0),0,TAU,48,Color(1.0,0.88,0.53,0.20*alpha),1.4,true)
	var bounce:=sin(tt*4.2)*2.4*(1.0-clampf((tt-1.2)/1.0,0.0,1.0))
	Art.paint(self,fish_id,Vector2(640.0,card.position.y+129.0+bounce),3.25)
	# 鱼名、体长与市价。
	var fish_name:=str(Data.NAMES[clampi(int(catch_reward.get("index",fish)),0,Data.NAMES.size()-1)])
	var name_y:=card.position.y+211.0
	draw_string_outline(g.font,Vector2(title_x,name_y),fish_name,HORIZONTAL_ALIGNMENT_CENTER,card.size.x,30,4,Color(0.08,0.04,0.02,alpha))
	draw_string(g.font,Vector2(title_x,name_y),fish_name,HORIZONTAL_ALIGNMENT_CENTER,card.size.x,30,Color(1.0,0.92,0.7,alpha))
	var detail:="体长 %d 厘米   ·   市价 %d 文"%[int(catch_reward.get("cm",0)),int(catch_reward.get("price",0))]
	centered(detail,card.position.y+246.0,20,Color(1.0,0.9,0.65,alpha),title_x,card.size.x)
	draw_line(Vector2(card.position.x+62.0,card.position.y+260.0),Vector2(card.end.x-62.0,card.position.y+260.0),Color(0.93,0.76,0.44,0.35*alpha),1.2,true)
	# 说明行与下一竿提示。
	var footer:="已录入《沙河鱼谱》"
	if bool(catch_reward.get("is_new",false)):
		footer="首次收录   ·   已录入《沙河鱼谱》"
	elif bool(catch_reward.get("is_record",false)):
		footer="新纪录   ·   已录入《沙河鱼谱》"
	if bool(catch_reward.get("saved",false)):
		footer+="   ·   省下一枚饵"
	centered(footer,card.position.y+284.0,15,Color(1.0,0.87,0.56,alpha),title_x,card.size.x)
	if not result.begins_with("钓到"):
		centered(result,card.position.y+304.0,15,Color(1.0,0.79,0.48,alpha),title_x,card.size.x)
	else:
		centered("再按 空格 / 左键 抛下一竿",card.position.y+302.0,14,Color(0.93,0.9,0.76,0.78*alpha),title_x,card.size.x)
	# 围绕卡片闪烁的金屑与四角星光。
	var spark_a:=appear*(1.0-smoothstep(2.0,2.8,tt))
	if spark_a>0.001:
		for i in range(18):
			var ang:=float(i)*2.39996+0.35*sin(clock*0.6+i)
			var rad:=184.0+26.0*sin(float(i)*1.7)+18.0*sin(tt*1.5+i)
			var p:=center+Vector2(cos(ang),sin(ang)*0.84)*rad
			var tw:=0.35+0.65*pow(0.5+0.5*sin(clock*3.2+i*1.9),2.0)
			var spark_col:=Color(1.0,0.9,0.58,0.8*spark_a*tw)
			if i%3==0:
				_sparkle(p,5.0+tw*4.0,spark_col,clock*0.35)
			else:
				draw_circle(p,1.6+tw*1.4,spark_col)

func _hint() -> String:
	if state==READY:
		var missing:=_missing_reason()
		return missing if missing!="" else "长按 空格 / 左键 蓄力 · 松开抛竿"
	if state==RESULT:
		if not catch_reward.is_empty() and result.begins_with("钓到"):
			return "鱼获已入囊 · 再按 空格 / 左键 抛下一竿"
		return result if result!="" else "再按 空格 / 左键 抛下一竿"
	match state:
		CHARGE: return "蓄力中 · 松开抛竿"
		CAST: return "落线…"
		WAIT: return "看漂 · 轻啄时别急"
		BITE: return "咬钩了！快按 空格 / 左键 提竿"
		FIGHT: return "按住收线 · 松开放线 · A / D 稳压鱼线"
	return ""

func _draw_status() -> void:
	var sr:=Rect2(366,62,546,62)
	draw_style_box(Wood.card("173536","a77b45",10),sr)
	if state==CHARGE:
		words(Vector2(390,100),"蓄力 %d%%" % roundi(power*100),19,Color("ffe3a0"))
		bar(Vector2(506,84),360,power,Color("ffc160"),1.2)
	elif state==FIGHT:
		var tension_col:=Color("e46b4c") if tension>0.84 or tension<0.18 else Color("75d3a4")
		words(Vector2(384,83),"线",15,Color("f5e4b4"))
		bar(Vector2(410,72),200,tension,tension_col,1.1)
		words(Vector2(650,83),"鱼",15,Color("f5e4b4"))
		bar(Vector2(678,72),198,stamina,Color("ffc160"),1.1)
		words(Vector2(386,104),"按住收线 · 松开放线 · A / D 稳压鱼线",16,Color("e9e0b7"))
	else:
		var txt:=_hint()
		var col:=Color("ffe17b") if state==BITE else Color("f8e9bb")
		if state==RESULT and (result.begins_with("还没有") or result.contains("行囊已满")): col=Color("ffd08a")
		var fsz:=20 if txt.length()<=25 else 18
		centered(txt,100,fsz,col,378,522)

func display_bait() -> String:
	# 最后一枚饵抛出后库存会归零，但这一竿仍要用抛竿时的饵显示概率与数量。
	if state in [CAST,WAIT,BITE,FIGHT] and bait_used!="":
		return bait_used
	return Gear.active_bait(g)

func _draw_hud() -> void:
	var rod:=Gear.active_rod(g)
	var bait:=display_bait()
	var book: Dictionary=g.flags.get("river_book",{})
	var deep:=Data.is_deep(_effective_power())
	var night:=Data.is_night(int(g.time_minutes))
	var boss:=Gear.stats(rod) if rod!="" else {"reel":0,"calm":0,"reach":0,"lure":0,"save":0}
	var pct:=Data.percentages(Data.weights(pier,deep,rain,night,bait,int(boss.lure)))
	# 顶部标题带。
	draw_rect(Rect2(0,0,1280,56),Color(0.04,0.11,0.13,0.82))
	draw_line(Vector2(0,56),Vector2(1280,56),Color("c69a59"),2.0)
	draw_string(g.font,Vector2(430,41),"沙 河 垂 钓",HORIZONTAL_ALIGNMENT_CENTER,420,31,Color("ffe6a8"))
	draw_string_outline(g.font,Vector2(430,41),"沙 河 垂 钓",HORIZONTAL_ALIGNMENT_CENTER,420,31,4,Color("3a2113"))
	draw_string(g.font,Vector2(430,41),"沙 河 垂 钓",HORIZONTAL_ALIGNMENT_CENTER,420,31,Color("ffe6a8"))
	var info:="%s · %s · %s" % [str(PIERS[pier][0]),"细雨" if rain else "晴",str(g.clock_label.text)]
	draw_string(g.font,Vector2(770,38),info,HORIZONTAL_ALIGNMENT_RIGHT,352,16,Color("e8dab2"))
	# 左侧钓具卡。
	var lr:=Rect2(24,76,326,300)
	draw_style_box(Wood.card("163839","ad7f46",12),lr)
	words(Vector2(44,108),"当 前 钓 具",19,Color("ffd48a"))
	draw_line(Vector2(44,118),Vector2(330,118),Color("b7894e"),1.4)
	if rod!="":
		words(Vector2(44,143),"鱼竿",14,Color("b9cbb5"))
		words(Vector2(92,144),rod,21,Color("fff0c6"))
		words(Vector2(44,171),"收线 +%d%%   控线 +%d%%   远投 +%d%%" % [int(boss.reel),int(boss.calm),int(boss.reach)],14,Color("e3d8ac"))
		words(Vector2(44,193),"引鱼 +%d%%   省饵 +%d%%" % [int(boss.lure),int(boss.save)],14,Color("e3d8ac"))
	else:
		words(Vector2(44,143),"鱼竿  尚未制作",20,Color("ffd08a"))
		words(Vector2(44,171),"按 C 手作，或去康裕商铺购买。",14,Color("d8c9a0"))
		words(Vector2(44,193),"先有竿，才能抛线。",14,Color("a9bdaf"))
	draw_line(Vector2(44,208),Vector2(330,208),Color("b7894e"),1.4)
	if bait!="":
		var bd: Dictionary=Gear.BAITS[bait]
		words(Vector2(44,233),"鱼饵",14,Color("b9cbb5"))
		words(Vector2(92,234),bait,21,Color("fff0c6"))
		words(Vector2(214,234),"×%d" % int(g.inventory.get(bait,0)),18,Color("ffd48a"))
		words(Vector2(44,258),str(bd.hint),14,Color("d8c9a0"),286)
	else:
		words(Vector2(44,233),"鱼饵  尚未备好",20,Color("ffd08a"))
		words(Vector2(44,258),"按 C 制作，或去康裕商铺购买。",14,Color("d8c9a0"))
	words(Vector2(44,303),"R 换竿    B 换饵    每次抛竿消耗一枚饵",13,Color("a9bdaf"),290)
	# 右侧鱼谱。
	var rr:=Rect2(928,74,328,622)
	draw_style_box(Wood.card("efd8a7","5e3520",12),rr)
	words(Vector2(950,108),"沙 河 鱼 谱",21,Wood.INK)
	words(Vector2(1144,108),"%d / 6" % book.size(),16,Color("79603a"),82)
	draw_line(Vector2(950,118),Vector2(1236,118),Color("9e784a"),1.4)
	for i in range(6):
		var name: String=str(Data.NAMES[i])
		var y0:=143.0+float(i)*80.0
		var rec: Array=book.get(name,[0,0])
		Art.paint(self,name,Vector2(968,y0+7),0.92)
		words(Vector2(998,y0),"鱼名" if false else name,18,Wood.INK)
		words(Vector2(1120,y0-1),("%.1f%%" % pct[i]) if pct[i]<10.0 else ("%d%%" % roundi(pct[i])),18,Color("1e6b58"),68)
		words(Vector2(1192,y0),"价",13,Color("79603a"),18)
		words(Vector2(1208,y0-1),"%d文" % Data.price(i),15,Color("7a381c"),32)
		if rec[0]>0:
			words(Vector2(998,y0+27),"共 %d 尾 · 最长 %d 厘米" % [int(rec[0]),int(rec[1])],14,Color("5f5237"),236)
		else:
			words(Vector2(998,y0+27),Data.NOTES[i],14,Color("6a5a3c"),236)
		if i<5: draw_line(Vector2(950,y0+60),Vector2(1236,y0+60),Color(0.52,0.38,0.22,0.26),1.0)
	draw_line(Vector2(950,626),Vector2(1236,626),Color("9e784a"),1.4)
	words(Vector2(950,650),"当前鱼况",15,Color("6b4424"))
	words(Vector2(950,674),"天气：%s    时段：%s" % ["细雨" if rain else "晴","入夜" if night else "白昼"],14,Color("4f432c"))
	words(Vector2(950,696),"距离：%s    鱼饵：%s" % ["深投" if deep else "近投",bait if bait!="" else "未选"],14,Color("4f432c"))
	words(Vector2(950,716),"出鱼率随天气、时段、抛投、鱼饵与鱼竿实时估算。",12,Color("776241"),250)
	# 底部操作条。
	draw_rect(Rect2(0,752,1280,48),Color(0.04,0.11,0.13,0.88))
	draw_line(Vector2(0,752),Vector2(1280,752),Color("c69a59"),1.6)
	draw_string(g.font,Vector2(0,783),"空格 / 左键  抛竿·提竿·收线      A / D  稳压鱼线      B  换饵      R  换竿      C  渔具制作      Esc  离开",HORIZONTAL_ALIGNMENT_CENTER,1280,16,Color("f4e0af"))
func _draw() -> void:
	_draw_scene()
	var hand:=_draw_hero()
	var tip: Vector2=hand
	if Gear.active_rod(g)!="":
		tip=_draw_rod(hand)
	_draw_line_and_bobber(tip)
	_draw_status()
	_draw_hud()
	_draw_catch_feedback()
	# 镜头落入身后视角的开场淡入。
	if intro<0.4:
		draw_rect(Rect2(0,0,1280,800),Color(0.02,0.05,0.06,0.55*(1.0-intro/0.4)))

func _recipe_text(item: String) -> String:
	var r: Dictionary=Gear.RECIPES.get(item,{})
	if r.is_empty(): return ""
	var parts: Array[String]=[]
	for mat in r.materials:
		parts.append("%s×%d（持有%d）" % [str(mat),int(r.materials[mat]),int(g.inventory.get(mat,0))])
	var fee:=int(r.fee)
	var cost:=" · 工钱%d文" % fee if fee>0 else ""
	return "、".join(parts)+cost

func _draw_craft_ui() -> void:
	craft_ui.draw_rect(Rect2(0,0,1280,800),Color(0.015,0.04,0.05,0.78))
	var card:=Rect2(286,66,708,660)
	craft_ui.draw_style_box(Wood.card("f0d9a6","5b2e18",14),card)
	craft_ui.draw_string(g.font,Vector2(322,112),"东沙渔具 · 手作",HORIZONTAL_ALIGNMENT_LEFT,-1,31,Color("5c2d15"))
	craft_ui.draw_string(g.font,Vector2(322,138),"用现有材料手制鱼竿与鱼饵；制成后自动选用，性能即时生效。",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("5f4a2d"))
	craft_ui.draw_line(Vector2(322,150),Vector2(958,150),Color("9a7143"),1.5)
	var all: Array=Gear.ROD_ORDER+Gear.BAIT_ORDER
	for i in range(all.size()):
		var item: String=str(all[i])
		var y0:=176.0+float(i)*CRAFT_ROW_H
		ItemArt.draw(craft_ui,item,Rect2(322,y0+3,42,42))
		var name_line:=item
		if Gear.is_rod(item):
			var s:=Gear.stats(item)
			name_line="%s    收%d  控%d  远%d  引%d  省%d" % [item,int(s.reel),int(s.calm),int(s.reach),int(s.lure),int(s.save)]
		else:
			name_line="%s    %s" % [item,str(Gear.BAITS[item].hint)]
		var check:=Gear.can_craft(g,item)
		var name_color:=Color("4b2d17") if bool(check.ok) else Color("80452e")
		craft_ui.draw_string(g.font,Vector2(374,y0+23),name_line,HORIZONTAL_ALIGNMENT_LEFT,-1,16,name_color)
		var recipe_color:=Color("5f4a2d") if bool(check.ok) else Color("9a3d2b")
		craft_ui.draw_string(g.font,Vector2(374,y0+44), _recipe_text(item),HORIZONTAL_ALIGNMENT_LEFT,466,13,recipe_color)
		if i<all.size()-1:
			craft_ui.draw_line(Vector2(322,y0+52),Vector2(958,y0+52),Color(0.42,0.3,0.17,0.3),1.0)
	craft_ui.draw_line(Vector2(322,646),Vector2(958,646),Color("9a7143"),1.5)
	if craft_msg!="":
		craft_ui.draw_string(g.font,Vector2(322,674),craft_msg,HORIZONTAL_ALIGNMENT_LEFT,636,18,Color("27604e"))
	else:
		craft_ui.draw_string(g.font,Vector2(322,674),"制作所得会立刻进入行囊。材料或铜钱不足的条目会变灰。",HORIZONTAL_ALIGNMENT_LEFT,636,16,Color("5f4a2d"))
	craft_ui.draw_string(g.font,Vector2(322,700),"长按抛投越久，落点越远；有效距离达到 72% 进入深水区，稀有鱼权重提高。",HORIZONTAL_ALIGNMENT_LEFT,636,14,Color("705a3b"))
	craft_ui.draw_string(g.font,Vector2(322,720),"水边也可去康裕商铺购买现成的鱼竿和鱼饵（价格略高）。",HORIZONTAL_ALIGNMENT_LEFT,636,14,Color("705a3b"))
