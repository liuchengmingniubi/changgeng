extends Control
const Art=preload("res://fish_art.gd")
const Wood=preload("res://jade_theme.gd")
const PIERS=preload("res://village_quarters.gd").PIERS
enum {READY,CHARGE,CAST,WAIT,BITE,FIGHT,RESULT}
const NOTES:=["各处浅水","陆家河岸","桥南浅滩","黄昏或雨天","磨坊水湾","远投 · 雨天更佳"]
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
var rain:=false
var grain:=false
var rng:=RandomNumberGenerator.new()

static func open(game: Node,index: int) -> void:
	if game.scene_id!="village" or index<0 or index>=PIERS.size(): return
	if game.player.distance_to(PIERS[index][1]*game.world_layout.SCALE)>=68: return
	game.clear_modal("垂钓")
	var page:=Wood.board(game,Vector2(1040,656),"沙 河 垂 钓")
	var panel:=new()
	panel.name="Fishing"
	panel.g=game
	panel.rain=game.ground_layer.village_rain_now()
	panel.pier=index
	Wood.place(page,panel,Rect2(12,40,980,561))

func phase(next: int) -> void:
	state=next
	t=0

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if event is InputEventKey and not event.echo:
		if event.keycode in [KEY_SPACE,KEY_F]:
			press(event.pressed)
			get_viewport().set_input_as_handled()
		elif event.keycode==KEY_B and event.pressed and state in [READY,RESULT]:
			grain=not grain and int(g.inventory.get("沙麦",0))>0
			get_viewport().set_input_as_handled()
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if Rect2(Vector2.ZERO,size).has_point(get_local_mouse_position()) or (held and not event.pressed):
			press(event.pressed)
			get_viewport().set_input_as_handled()

func press(down: bool) -> void:
	if down==held: return
	held=down
	if down:
		match state:
			READY,RESULT:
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
		var bait: bool=grain and g.inventory.get("沙麦",0)>0
		if bait:
			g.inventory["沙麦"]-=1
			if g.inventory["沙麦"]==0: g.inventory.erase("沙麦")
			g.bag_stacks.sync(g)
			grain=false
		fish=pick(bait)
		wait_time=rng.randf_range(1.8,4.1)
		phase(CAST)

func pick(bait: bool) -> int:
	var pool: Array=[0,0,0,1,1,[1,2,4][pier],[1,2,4][pier]]
	if rain or g.time_minutes>=1080 or g.time_minutes<420: pool.append_array([3,3,3])
	if power>=0.72: pool.append_array([5,5] if rain else [5])
	if bait: pool.append_array([4,5,5] if power>=0.72 else [1,2,4])
	return pool[rng.randi_range(0,pool.size()-1)]

func finish(message: String) -> void:
	result=message
	phase(RESULT)

func land_fish() -> void:
	if state!=FIGHT: return
	var id: String=Art.COLORS.keys()[fish]
	if g.equipment.count_items(g)>=42 and int(g.inventory.get(id,0))==0:
		finish("行囊已满，鱼已放生")
		return
	var cm:=rng.randi_range(11,26)+fish*5+roundi(power*10)
	var book: Dictionary=g.flags.get("river_book",{})
	var entry: Array=book.get(id,[0,0])
	book[id]=[int(entry[0])+1,maxi(int(entry[1]),cm)]
	g.flags.river_book=book
	g.inventory[id]=int(g.inventory.get(id,0))+1
	g.bag_stacks.sync(g)
	g.play_sound("pickup")
	finish("钓到%s  ·  %d 厘米"%[id,cm])
	if pier==1 and g.story_events.Shoes.stage(g)==2:
		g.story_events.Shoes.advance(g,2,"钓线钩起一包油布，内有五色蜡线。带给冯厚。")
		finish("鱼线带起油布包，交给冯厚")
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
			tension+=dt*((0.32+fish*0.021 if held else -0.42)+strain*0.15)
			if tension>=1 or tension<=0:
				finish("线绷断了，适时松开" if tension>=1 else "线太松，鱼跑了")
				return
			if held and tension>0.18 and tension<0.85:
				stamina-=dt*(0.61-0.044*fish)/(1.0+strain)
			if stamina<=0: land_fish()
			elif t>26: finish("鱼钻进了石缝")

func words(p: Vector2,msg: String,sz:=17,col: Color=Color("fbe9ba")) -> void:
	draw_string(g.font,p,msg,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)

func bar(p: Vector2,amount: float,col: Color) -> void:
	draw_rect(Rect2(p,Vector2(314,10)),Color("10262a"))
	draw_rect(Rect2(p,Vector2(314*clampf(amount,0,1),10)),col)
	draw_rect(Rect2(p,Vector2(314,10)),Color("dbb273"),false,1)

func _draw() -> void:
	var book: Dictionary=g.flags.get("river_book",{})
	var water: Texture2D=g.world_layout.left_art.river_water
	draw_rect(Rect2(0,0,980,554),Color("163336"))
	if water: draw_texture_rect(water,Rect2(0,0,641,446),false,Color("abcede") if rain else Color.WHITE)
	for i in range(7):
		Art.paint(self,Art.COLORS.keys()[i%6],Vector2(61+fposmod(i*239-clock*21,507),92+i*48+sin(clock*1.8+i)*14),0.93+0.23*sin(i),true)
	for i in range(32 if rain else 5):
		var a:=fposmod(clock*0.83+i*0.31,1.0)
		var q:=Vector2(38+posmod(i*113,550),80+posmod(i*59,325))
		draw_set_transform(q,0,Vector2(1,0.42))
		draw_arc(Vector2.ZERO,2+22*a,0,TAU,28,Color(0.85,1,1,0.58*(1-a)),1.6)
		draw_set_transform(Vector2.ZERO)
		if rain: draw_line(q-Vector2(-6,26),q,Color("bbf3ff80"),1)
	draw_rect(Rect2(0,0,641,55),Color("102a31c9"))
	words(Vector2(20,35),str(PIERS[pier][0])+"   /   "+("细雨" if rain else "晴")+"   ·   "+g.clock_label.text,19)
	var end:=Vector2(500+steer*65,191+30*sin(clock*2))
	var pos:=Vector2(437-power*281,332-power*190)
	if state in [CHARGE,READY,RESULT]: pos=Vector2(461,348)
	if state==CAST:
		pos=Vector2(461,348).lerp(pos,t/0.52)-Vector2(0,107*sin(PI*t/0.52))
	if state==FIGHT:
		pos.x+=pull*82
		Art.paint(self,Art.COLORS.keys()[fish],pos+Vector2(0,17),1.65)
	if state==WAIT: pos.y+=sin(t*5)*4+maxf(0,sin(t*9))*6
	if state==BITE: pos.y+=17
	draw_line(Vector2(615,446),end,Color("492819"),9,true)
	draw_line(Vector2(613,446),end,Color("efba6d"),4,true)
	draw_polyline(PackedVector2Array([end,(pos+end)*0.5+Vector2(0,32*(1-tension)),pos]),Color("fff8dabf"),1.5,true)
	for i in range(2):
		var a:=fposmod(clock*1.3+i*0.5,1.0)
		draw_set_transform(pos,0,Vector2(1,0.4))
		draw_arc(Vector2.ZERO,8+35*a,0,TAU,32,Color(0.9,1,1,1-a),3)
		draw_set_transform(Vector2.ZERO)
	draw_line(pos-Vector2(0,29),pos,Color.WHITE,4)
	draw_circle(pos-Vector2(0,10),8,Color("f5502b"))
	if state==BITE: words(pos-Vector2(51,44),"咬钩了！",26)
	var hints:=["长按蓄力，松开抛竿","看准距离，松开抛竿","落线…","轻啄试饵，先别提竿","现在按下提竿！","按住收线，松开放线",result]
	words(Vector2(20,488),hints[state],20)
	if state==FIGHT:
		words(Vector2(276,474),"线",15)
		bar(Vector2(301,464),tension,Color("df6045") if tension>0.84 or tension<0.18 else Color("80deb1"))
		words(Vector2(276,500),"鱼",15)
		bar(Vector2(301,490),stamina,Color("ffc160"))
		words(Vector2(20,532),"线力留在绿区     "+("鱼向右冲，按 A 左压" if pull>0 else "鱼向左冲，按 D 右压"),16)
	else:
		if state==CHARGE: bar(Vector2(300,478),power,Color("ffc160"))
		words(Vector2(20,530),"空格 / 左键   抛竿与提竿        B   换饵 · "+("沙麦" if grain else "蚯蚓")+"    沙麦 ×%d"%g.inventory.get("沙麦",0),16)
	draw_line(Vector2(641,0),Vector2(641,554),Color("d3a866"),3)
	words(Vector2(667,39),"沙 河 鱼 谱     %d / 6"%book.size(),22)
	for i in range(6):
		var id: String=Art.COLORS.keys()[i]
		var y:=85+i*67
		var stats: Array=book.get(id,[0,0])
		draw_line(Vector2(664,y-26),Vector2(956,y-26),Color("d1aa6b55"))
		Art.paint(self,id,Vector2(694,y+7),1.07)
		words(Vector2(734,y),id+"    %d 文"%g.commerce.SELL[id],17)
		words(Vector2(734,y+23),NOTES[i] if not book.has(id) else "共 %d 尾   最长 %d 厘米"%stats,15,Color("a5c9b9"))
	words(Vector2(666,496),"木台可借竿，沙麦能引来稀有鱼。",16)
	words(Vector2(666,526),"康裕收鱼，银沙鲫还能做河鲜饼。",16)
	draw_rect(Rect2(0,0,980,554),Color("d3a866"),false,2)
