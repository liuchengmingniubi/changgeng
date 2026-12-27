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

func _ramp(stops: Array, t: float) -> Color:
	var last:=stops.size()-1
	var f:=clampf(t,0.0,1.0)*float(last)
	var i:=clampi(int(floor(f)),0,last-1)
	return (stops[i] as Color).lerp(stops[i+1] as Color,f-floor(f))

func _sky_stops() -> Array:
	if Data.is_night(int(g.time_minutes)):
		var m:=int(g.time_minutes)
		# 入夜头一小时仍留一点落日的余温，避免 18:00 一刀切成深蓝。
		if m>=1080 and m<1150:
			return [Color("101a30"),Color("27304f"),Color("5b4a5e")]
		return [Color("0b1424"),Color("1d2a44"),Color("44506b")]
	if rain:
		return [Color("475c69"),Color("6b7f88"),Color("9aa7a4")]
	if _is_dusk():
		return [Color("2f4a6b"),Color("8a6a78"),Color("e0a066")]
	return [Color("5c9cb9"),Color("8fbcc8"),Color("d5d8b9")]

func _dusk_k() -> float:
	return clampf((float(int(g.time_minutes))-940.0)/150.0,0.0,1.0) if not Data.is_night(int(g.time_minutes)) else 0.0

func _is_dusk() -> bool:
	return _dusk_k()>0.02

func _cloud(at: Vector2, s: float, col: Color) -> void:
	draw_circle(at+Vector2(-27,5)*s,15.0*s,col)
	draw_circle(at+Vector2(0,-2)*s,22.0*s,col)
	draw_circle(at+Vector2(30,6)*s,14.0*s,col)
	draw_rect(Rect2(at+Vector2(-31,3)*s,Vector2(64,13)*s),col)
	draw_circle(at+Vector2(-6,-10)*s,12.0*s,Color(minf(col.r+0.06,1.0),minf(col.g+0.06,1.0),minf(col.b+0.05,1.0),col.a*0.7))

func _draw_sky(night: bool) -> void:
	var stops:=_sky_stops()
	for i in range(26):
		var k:=float(i)/25.0
		draw_rect(Rect2(0,float(i)*11.0,1280,12),_ramp(stops,k*0.96))
	# 地平线薄雾：山脉与天空之间不再是一条硬直的分界。
	var haze:=stops[2] as Color
	draw_rect(Rect2(0,228,1280,58),Color(haze.r,haze.g,haze.b,0.17))
	if night:
		for i in range(44):
			var sx:=fposmod(float(i)*167.0+41.0,1250.0)+15.0
			var sy:=fposmod(float(i)*53.0+17.0,204.0)+8.0
			var tw:=0.38+0.4*sin(clock*1.4+float(i)*1.7)
			draw_circle(Vector2(sx,sy),1.0+0.6*maxf(0.0,sin(float(i)*2.3)),Color(0.9,0.93,1.0,tw))
	# 太阳在黄昏往下沉，颜色由浅金转橘红；雨天换成一片漫射灰光。
	var dusk:=_dusk_k()
	var sun_at:=Vector2(1074,lerpf(84.0,172.0,dusk))
	if rain:
		for i in range(3):
			draw_circle(Vector2(1074,96),58.0+float(i)*30.0,Color(0.88,0.91,0.92,0.05))
		draw_circle(Vector2(1074,96),40.0,Color(0.86,0.89,0.9,0.22))
	elif night:
		for i in range(4):
			draw_circle(sun_at+Vector2(8,-6),42.0+float(i)*14.0,Color(0.72,0.8,1.0,0.05))
		draw_circle(sun_at+Vector2(8,-6),29.0,Color("ece6cb"))
		draw_circle(sun_at+Vector2(21,-15),26.0,_ramp(stops,0.12))
		for i in range(3):
			draw_circle(sun_at+Vector2(1.0+float(i)*7.0,-1.0-float(i)*5.0),2.3,Color(0.8,0.78,0.7,0.45))
	else:
		var core:=Color("fff6d2").lerp(Color("ffcf8a"),dusk)
		var halo:=Color(1.0,0.93,0.7).lerp(Color(1.0,0.78,0.55),dusk)
		for i in range(4):
			draw_circle(sun_at,34.0+float(i)*(16.0+8.0*dusk),Color(halo.r,halo.g,halo.b,0.06+0.02*dusk))
		draw_circle(sun_at,32.0+4.0*dusk,halo)
		draw_circle(sun_at,25.0,core)
		draw_line(sun_at+Vector2(-54-30*dusk,0),sun_at+Vector2(54+30*dusk,0),Color(1.0,0.95,0.8,0.10+0.10*dusk),3.0,true)
	# 云层：分速度漂移，低层更慢，制造一点空气层次。
	var cloud_col:=Color(0.86,0.9,0.93,0.10 if night else 0.20)
	for i in range(4):
		var cx:=fposmod(clock*(3.4+float(i)*1.5)+float(i)*373.0,1580.0)-150.0
		_cloud(Vector2(cx,44.0+float(i)*29.0),0.8+float(i)*0.22,cloud_col)
	if not night and not rain:
		for i in range(3):
			var bx:=fposmod(clock*8.0+float(i)*437.0,1580.0)-150.0
			var by:=104.0+float(i)*19.0+sin(clock*0.8+float(i))*4.0
			var flap:=sin(clock*3.1+float(i)*1.7)*3.0
			draw_polyline(PackedVector2Array([Vector2(bx-7.0,by+flap),Vector2(bx,by-1.5),Vector2(bx+7.0,by+flap)]),Color(0.14,0.18,0.22,0.42),1.6,true)

func _ridge_bands(crest: PackedVector2Array, offsets: Array, top_col: Color, base_col: Color) -> void:
	# 沿着山脊线平移出多条等深带，一片一片填色，得到有上下渐变的整块山体。
	var n:=crest.size()
	for i in range(offsets.size()-1):
		var d0:=float(offsets[i])
		var d1:=float(offsets[i+1])
		var pts:=PackedVector2Array()
		for k in range(n): pts.append(crest[k]+Vector2(0.0,d0))
		for k in range(n-1,-1,-1): pts.append(crest[k]+Vector2(0.0,d1))
		var t:=float(i)/maxf(1.0,float(offsets.size()-2))
		draw_colored_polygon(pts,top_col.lerp(base_col,pow(t,0.8)))

func _draw_dunes(night: bool) -> void:
	var haze:=_sky_stops()[2] as Color
	var far:=Color("16273a") if night else (Color("4c6569") if rain else Color("5a7d89"))
	var mid:=Color("1a2e37") if night else (Color("3f585c") if rain else Color("476d76"))
	var near:=Color("1c322e") if night else (Color("3a5446") if rain else Color("436a56"))
	# 黄昏给远景统一压一层暖紫，近处留下偏金的受光。
	var dusk:=_dusk_k()
	if dusk>0.0 and not night:
		far=far.lerp(Color("6d5d7a"),dusk*0.42)
		mid=mid.lerp(Color("5b4f5c"),dusk*0.36)
		near=near.lerp(Color("4e463b"),dusk*0.34)
	# 最远山脊：混天空色做空气透视，山体分带渐变而不是一整块平涂。
	var top_far:=PackedVector2Array([Vector2(0,286),Vector2(94,196),Vector2(186,238),Vector2(292,164),Vector2(388,226),Vector2(516,180),Vector2(632,240),Vector2(738,190),Vector2(858,244),Vector2(968,174),Vector2(1088,232),Vector2(1200,188),Vector2(1280,224)])
	_ridge_bands(top_far,[0.0,9.0,26.0,62.0,340.0],far.lerp(haze,0.34),far.lerp(haze,0.66))
	draw_polyline(top_far,far.lerp(Color(1,1,1),0.24),1.8,true)
	# 山体上零散的沟壑阴影，让远山有褶皱感。
	for i in range(11):
		var sx:=56.0+float(i)*118.0+fposmod(float(i)*31.0,44.0)
		var sy:=0.0
		for k in range(top_far.size()-1):
			if sx>=top_far[k].x and sx<=top_far[k+1].x:
				sy=lerpf(top_far[k].y,top_far[k+1].y,(sx-top_far[k].x)/maxf(1.0,top_far[k+1].x-top_far[k].x))
				break
		if sy>0.0:
			draw_line(Vector2(sx,sy+6.0),Vector2(sx+14.0,sy+44.0+float((i*13)%26)),far.lerp(haze,0.72).darkened(0.06),3.0,true)
	# 第二层沙丘：同法分带，顶缘受光更弱。
	var top_mid:=PackedVector2Array([Vector2(0,302),Vector2(138,252),Vector2(266,282),Vector2(400,236),Vector2(554,286),Vector2(704,244),Vector2(840,286),Vector2(998,238),Vector2(1158,282),Vector2(1280,260)])
	_ridge_bands(top_mid,[0.0,8.0,24.0,54.0,120.0],mid.lerp(haze,0.14),mid.lerp(haze,0.34))
	draw_polyline(top_mid,mid.lerp(Color(1,1,1),0.12),1.5,true)
	# 沙丘上的风纹：横向细弧，跟着沙丘走向起伏。
	for i in range(9):
		var ry:=lerpf(246.0,300.0,float(i)/8.0)
		var pts:=PackedVector2Array()
		for k in range(17):
			var px:=float(k)*80.0
			pts.append(Vector2(px,ry+sin(float(k)*0.9+float(i)*1.7)*3.6))
		draw_polyline(pts,mid.lerp(haze,0.30).lightened(0.05),1.4,true)
	draw_rect(Rect2(0,318,1280,32),near)
	# 远岸白杨：细高深色树形，让对岸不是一条空色带。
	var tree:=Color("21382b") if not night else Color("132117")
	for i in range(7):
		var tx:=72.0+float(i)*188.0+fposmod(float(i)*37.0,40.0)
		var th:=52.0+float((i*29)%38)
		draw_line(Vector2(tx,318),Vector2(tx,318-th),tree.darkened(0.3),2.4,true)
		for j in range(4):
			var ty:=318.0-th*0.32-float(j)*th*0.16
			draw_circle(Vector2(tx,ty),5.6-float(j)*0.9,tree.lerp(Color(1,1,1),0.07))

func _draw_bank(night: bool) -> void:
	var grass:=Color("1e372a") if night else (Color("3a5240") if rain else Color("43613e"))
	var lit:=Color("2b4a36") if night else (Color("4e6a4a") if rain else Color("5b7b4c"))
	var soil:=Color("2a2418") if night else (Color("40372a") if rain else Color("4a3a25"))
	var dusk:=_dusk_k()
	if dusk>0.0 and not night:
		grass=grass.lerp(Color("5a5240"),dusk*0.30)
		lit=lit.lerp(Color("77694c"),dusk*0.34)
		soil=soil.lerp(Color("5c4530"),dusk*0.26)
	draw_rect(Rect2(0,330,1280,20),soil)
	# 草叶：位置与高度都由索引决定，保持稳定不闪烁。
	for i in range(168):
		var gx:=float((i*211+53)%1280)
		var gy:=332.0+float((i*37)%18)
		var gh:=4.0+float((i*13)%11)
		var col:=grass.lerp(lit,float((i*29)%100)/100.0)
		draw_line(Vector2(gx,gy),Vector2(gx+sin(clock*1.5+float(i))*1.8,gy-gh),col,1.2,true)
	for i in range(9):
		var bx:=float((i*157+91)%1240)+20.0
		draw_circle(Vector2(bx,332.0),10.0,grass.darkened(0.18))
		draw_circle(Vector2(bx-5.0,331.0),7.0,lit.darkened(0.12))
		draw_circle(Vector2(bx+6.0,333.0),6.0,grass)
	for i in range(11):
		var rx:=float((i*233+37)%1250)+15.0
		draw_circle(Vector2(rx,336.0),3.2,Color("6b6350") if not night else Color("43423a"))
	# 芦苇：主茎、两片侧叶与穗，随风轻摆。
	for i in range(34):
		var rx:=float((i*97+41)%1280)
		var base_y:=338.0-float((i*29)%14)
		var h:=34.0+float((i*17)%46)
		var sway:=sin(clock*1.25+float(i))*4.2
		var stem:=Color("22452f") if not night else Color("16301f")
		draw_line(Vector2(rx,base_y),Vector2(rx+sway,base_y-h),stem,2.2,true)
		draw_line(Vector2(rx+4.0,base_y),Vector2(rx+7.0+sway*0.8,base_y-h*0.72),stem.lerp(lit,0.35),1.7,true)
		draw_line(Vector2(rx-4.0,base_y),Vector2(rx-6.0+sway*0.6,base_y-h*0.6),stem.lerp(lit,0.2),1.5,true)
		if i%3==0:
			draw_circle(Vector2(rx+sway,base_y-h),4.0,Color("a98a55") if not night else Color("6d6147"))

func _draw_water(night: bool) -> void:
	var wtop:=Color("15364a") if night else (Color("3f6a74") if rain else Color("4b93a6"))
	var wmid:=Color("0f2b39") if night else (Color("2c525c") if rain else Color("2f7386"))
	var wdeep:=Color("081d29") if night else (Color("1b3b45") if rain else Color("1d5262"))
	var dusk:=_dusk_k()
	if dusk>0.0 and not night:
		wtop=wtop.lerp(Color("7a6a80"),dusk*0.40)
		wmid=wmid.lerp(Color("54506b"),dusk*0.40)
		wdeep=wdeep.lerp(Color("33304a"),dusk*0.36)
	for i in range(14):
		var k:=float(i)/13.0
		var col:Color
		if k<0.5: col=wtop.lerp(wmid,k*2.0)
		else: col=wmid.lerp(wdeep,(k-0.5)*2.0)
		draw_rect(Rect2(0,340.0+float(i)*16.0,1280,17),col)
	# 岸边阴影与水线：水面靠近对岸处更暗，浪花在交界处提亮一像素带。
	draw_rect(Rect2(0,340,1280,11),Color(0.02,0.06,0.07,0.20))
	draw_line(Vector2(0,340),Vector2(1280,340),Color(0.80,0.93,0.96,0.30),1.4,true)
	# 芦苇与白杨的倒影：只在水面最上层，随波轻微错位。
	for i in range(20):
		var rx:=float((i*137+29)%1240)+20.0
		var rr:=22.0+float((i*17)%26)
		var off:=sin(clock*1.6+float(i)*0.9)*3.0
		draw_line(Vector2(rx+off,342.0),Vector2(rx+off*1.6,342.0-rr),Color(0.06,0.12,0.1,0.18),2.0,true)
	# 日/月光在水面拉出的倒影光柱，是“水”最直观的读法。
	var beam_x:=float(PIER_OFFSETS[pier])+1074.0
	var beam_col:=Color(0.80,0.86,1.0) if night else Color(1.0,0.94,0.72)
	# 倒影光柱：越靠近观众越宽、越碎，由一层柔光与一层实芯叠出来。
	var beam_rows:=54
	for i in range(beam_rows):
		var k:=float(i)/float(beam_rows-1)
		var yy:=344.0+k*176.0
		var bw:=(22.0+k*68.0)*(0.80+0.20*sin(clock*2.1+k*7.0))
		var off:=sin(clock*1.6+k*5.0)*(2.0+k*7.0)
		var flick:=(0.72+0.28*sin(clock*2.3+k*9.0))*(1.0-0.45*k)
		draw_line(Vector2(beam_x-bw*0.5+off,yy),Vector2(beam_x+bw*0.5+off,yy),Color(beam_col.r,beam_col.g,beam_col.b,0.19*flick),2.6,true)
		draw_line(Vector2(beam_x-bw*0.17+off,yy),Vector2(beam_x+bw*0.17+off,yy),Color(1.0,minf(beam_col.g+0.05,1.0),beam_col.b*0.96,0.20*flick),2.2,true)
	# 最高光的一片碎光，落在光柱上端。
	for i in range(7):
		var sy:=348.0+float(i)*5.0
		var sw:=(26.0-float(i)*2.4)*(0.7+0.3*sin(clock*3.0+float(i)))
		draw_line(Vector2(beam_x-sw*0.5+sin(clock*2.0+float(i))*2.0,sy),Vector2(beam_x+sw*0.5,sy),Color(1.0,0.97,0.86,0.30-float(i)*0.03),1.6,true)
	# 移动的波纹：远处短而细，近处长而粗，速度也随距离增加。
	for i in range(42):
		var k:=float(i)/41.0
		var yy:=344.0+k*172.0
		var xx:=fposmod(float(i)*173.0+clock*(6.0+k*10.0),1480.0)-100.0
		var ww:=(18.0+k*66.0)*(0.6+0.4*sin(float(i)*2.1))
		var aa:=0.10+0.07*sin(clock*1.7+float(i)*0.9)
		draw_line(Vector2(xx,yy),Vector2(xx+ww,yy),Color(0.85,0.96,0.98,clampf(aa,0.03,0.22)),0.9+k*1.5,true)
	# 缓行的焦散弧与点状高光。
	for i in range(9):
		var yy:=360.0+float(i)*19.0
		var cx:=fposmod(clock*(9.0+float(i))+float(i)*213.0,1480.0)-100.0
		draw_set_transform(Vector2(cx,yy),0,Vector2(1,0.34))
		draw_arc(Vector2.ZERO,16.0+float(i)*3.4,0.12,PI-0.12,18,Color(0.82,0.96,0.97,0.10),1.2,true)
		draw_set_transform(Vector2.ZERO)
	for i in range(16):
		var sx:=fposmod(float(i)*233.0+61.0,1240.0)+20.0
		var sy:=348.0+fposmod(float(i)*77.0,150.0)
		var tw:=0.5+0.5*sin(clock*(1.5+float(i%3)*0.4)+float(i)*1.3)
		if tw>0.62:
			_sparkle(Vector2(sx,sy),1.8+2.0*tw,Color(0.95,1.0,1.0,0.42*tw),clock*0.5)
	# 零星的自然水花，让水面不只是一层贴图。
	for i in range(5):
		var a:=fposmod(clock*0.30+float(i)*0.23,1.0)
		_draw_ripple(Vector2(fposmod(float(i)*311.0,1080.0)+90.0,362.0+float(i)*27.0),a,0.5)

func _draw_rain() -> void:
	for i in range(72):
		var rx:=fposmod(float(i)*97.0+clock*188.0,1360.0)-30.0
		var ry:=fposmod(float(i)*61.0+clock*255.0,720.0)
		draw_line(Vector2(rx,ry),Vector2(rx-8.0,ry+24.0),Color("c5eef2aa"),1.2,true)
	for i in range(16):
		var q:=Vector2(fposmod(float(i)*137.0+37.0,1180.0)+40.0,350.0-WORLD_LIFT+fposmod(float(i)*53.0,160.0))
		draw_set_transform(q,0,Vector2(1,0.38))
		draw_arc(Vector2.ZERO,6.0+float(i%4)*4.0,0,TAU,16,Color(0.85,0.97,1.0,0.34),1.5,true)
		draw_set_transform(Vector2.ZERO)

func _dock_tint(i: int) -> Color:
	# 每块船板独立的色差：避免整条木台像一块塑料。
	var base:=Color("7a4f2d")
	var vary:=[0.0,0.02,-0.02,0.04,0.01,-0.03,0.05,0.02,-0.01,0.03,-0.02,0.0]
	var d:=float(vary[i%vary.size()])
	var col:=base.lightened(d) if d>0.0 else base.darkened(-d)
	col.r=clampf(col.r+float((i*17)%7)*0.006,0.0,1.0)
	col.b=clampf(col.b-float((i*23)%5)*0.004,0.0,1.0)
	return col

func _draw_dock(night: bool) -> void:
	var dock_top:=603.0-WORLD_LIFT
	var planks:=12
	# 透视船板：每块板单独着色，板缝上暗下亮，形成往前的收束感。
	for i in range(planks):
		var t0:=float(i)/float(planks)
		var t1:=float(i+1)/float(planks)
		var top_a:=lerpf(296.0,984.0,t0)
		var top_b:=lerpf(296.0,984.0,t1)
		var bot_a:=lerpf(-150.0,1430.0,t0)
		var bot_b:=lerpf(-150.0,1430.0,t1)
		var col:=_dock_tint(i)
		if night: col=col.darkened(0.40).lerp(Color("2c3946"),0.22)
		elif rain: col=col.darkened(0.15).lerp(Color("4a5a5c"),0.16)
		draw_colored_polygon(PackedVector2Array([Vector2(top_a,dock_top),Vector2(top_b,dock_top),Vector2(bot_b,800),Vector2(bot_a,800)]),col)
		draw_line(Vector2(top_b,dock_top),Vector2(bot_b,800),Color(0.13,0.08,0.05,0.55),1.7,true)
		draw_line(Vector2(top_b+1.7,dock_top+2.0),Vector2(bot_b+1.7,800),Color(0.96,0.79,0.53,0.10),1.0,true)
		# 板面木纹：顺板缝方向的细长纹路，靠近板边的一道更明显。
		for gi in range(5):
			var u:=0.15+float(gi)*0.175
			var bow:=2.2+float((i+gi)%3)
			var pts:=PackedVector2Array([
				Vector2(lerpf(top_a,top_b,u),dock_top+1.0),
				Vector2(lerpf(top_a,top_b,u)+bow,dock_top+64.0),
				Vector2(lerpf(bot_a,bot_b,u)-bow,700.0),
				Vector2(lerpf(bot_a,bot_b,u),799.0)])
			var gc:=Color(0.20,0.12,0.07,0.16) if gi!=2 else Color(0.98,0.86,0.66,0.07)
			if night: gc=gc.darkened(0.3)
			draw_polyline(pts,gc,1.3,true)
		# 板口上沿的倒角：一条细分的高光让边缘不是硬切。
		draw_line(Vector2(top_a+1.0,dock_top+0.8),Vector2(top_b-1.0,dock_top+0.8),Color(1.0,0.87,0.63,0.10),1.0,true)
	# 横撑：三道，越近越粗，两端带铆钉。
	var beams:=[0.20,0.50,0.82]
	for bi in range(beams.size()):
		var k:=float(beams[bi])
		var yy:=lerpf(dock_top,800.0,k)
		var lx:=lerpf(296.0,0.0,k)
		var rx:=lerpf(984.0,1280.0,k)
		var hh:=3.4+float(bi)*3.6
		draw_rect(Rect2(lx,yy,rx-lx,hh),Color(0.18,0.11,0.07,0.52))
		draw_line(Vector2(lx,yy),Vector2(rx,yy),Color(0.94,0.76,0.49,0.16),1.4,true)
		for n in range(7):
			var nx:=lerpf(lx+16.0,rx-16.0,float(n)/6.0)
			draw_circle(Vector2(nx,yy+hh*0.5),1.5,Color(0.6,0.44,0.26,0.55))
	# 风化痕迹、木结与钉眼。
	for i in range(46):
		var sx:=fposmod(float(i)*173.0+37.0,1280.0)
		var sy:=dock_top+16.0+fposmod(float(i)*97.0,250.0)
		var ln:=12.0+float((i*31)%38)
		if sy+ln<796.0:
			draw_line(Vector2(sx,sy),Vector2(sx+sin(float(i))*3.0,sy+ln),Color(0.17,0.10,0.06,0.15),1.2,true)
	for i in range(9):
		var kx:=fposmod(float(i)*211.0+83.0,1180.0)+50.0
		var ky:=dock_top+44.0+fposmod(float(i)*131.0,220.0)
		draw_set_transform(Vector2(kx,ky),0.0,Vector2(1.0,0.5))
		draw_circle(Vector2.ZERO,4.6,Color(0.93,0.75,0.47,0.12))
		draw_circle(Vector2.ZERO,3.4,Color(0.20,0.12,0.07,0.5))
		draw_set_transform(Vector2.ZERO)
	for i in range(14):
		var nx:=float((i*149+61)%1240)+20.0
		var ny:=dock_top+30.0+fposmod(float(i)*163.0,200.0)
		draw_circle(Vector2(nx,ny),1.3,Color(0.72,0.58,0.36,0.5))
	# 台口前沿：深色主梁压在船板上，保留原深色边缘的读法。
	draw_line(Vector2(296,dock_top),Vector2(984,dock_top),Color("3b2416"),7.0,true)
	draw_line(Vector2(296,dock_top-5),Vector2(984,dock_top-5),Color("d8a760"),2.2,true)
	for i in range(3):
		draw_rect(Rect2(296.0-float(i)*10.0,dock_top+2.0,688.0+float(i)*20.0,3.0),Color(0.05,0.03,0.02,0.10))
	# 两侧木桩与缆绳。
	for sx in [288.0,992.0]:
		var top:=dock_top-70.0
		draw_rect(Rect2(sx-11.0,top+6.0,22.0,100.0),Color(0.08,0.05,0.03,0.32))
		draw_rect(Rect2(sx-9.0,top,18.0,98.0),Color("4a2d1b"))
		draw_rect(Rect2(sx-6.0,top+2.0,11.0,94.0),Color("a47447"))
		draw_rect(Rect2(sx-6.0,top+2.0,4.0,94.0),Color("c9985f"))
		draw_circle(Vector2(sx,top),10.0,Color("6f4529"))
		draw_circle(Vector2(sx,top-2.0),5.0,Color("e0b373"))
		var sag:=9.0
		draw_polyline(PackedVector2Array([Vector2(sx-2.0,top+30.0),Vector2(sx-42.0,top+34.0+sag),Vector2(sx-80.0,top+30.0)]),Color("c09a63"),2.0,true)
		draw_polyline(PackedVector2Array([Vector2(sx+2.0,top+58.0),Vector2(sx+44.0,top+62.0+sag),Vector2(sx+82.0,top+58.0)]),Color("c09a63"),2.0,true)
		for r in range(3):
			draw_arc(Vector2(sx,top+76.0+float(r)*4.0),9.0-float(r)*1.6,0,TAU,14,Color("8a5f33"),1.6,true)
	draw_rect(Rect2(0,762,1280,38),Color(0.04,0.03,0.02,0.22))
	# 主角脚下的软阴影与接触面。
	draw_set_transform(HERO_FOOT,0,Vector2(1,0.30))
	draw_circle(Vector2.ZERO,88,Color(0.05,0.05,0.04,0.30))
	draw_circle(Vector2.ZERO,52,Color(0.04,0.04,0.03,0.28))
	draw_set_transform(Vector2.ZERO)

func _draw_scene() -> void:
	var night:=Data.is_night(int(g.time_minutes))
	_draw_sky(night)
	# 机位抬高：天空留在原处，远山以下的水岸世界整体上移。
	draw_set_transform(Vector2(0.0,-WORLD_LIFT))
	_draw_dunes(night)
	_draw_bank(night)
	_draw_water(night)
	draw_set_transform(Vector2.ZERO)
	if rain: _draw_rain()
	draw_set_transform(Vector2(0.0,-WORLD_LIFT))
	_draw_dock(night)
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
	# 美术验收截图可用 FISHING_CLEAN_SHOT=1 关掉状态条与木匣面板，只看世界层。
	if OS.get_environment("FISHING_CLEAN_SHOT")!="1":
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
