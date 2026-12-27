extends Node2D
const Wood=preload("res://jade_theme.gd")
const Motion=preload("res://weapon_motion.gd")
const GOLD=Color("ffda8c")
const IVORY=Color("fff0cd")
const LANE=Rect2(82,222,936,295)
enum {STALK,AIM,LEAP,RECOVER,HOWL,WIN,LOSE}
var game: Node
var portrait:=false
var story:=false
var sheet: Texture2D
var cave: Texture2D
var hero:=Vector2(282,376)
var wolf:=Vector2(808,342)
var start: Vector2
var target: Vector2
var hp:=100
var boss:=160
var state:=STALK
var timer:=0.0
var elapsed:=0.0
var fast:=false
var right:=false
var hit:=false
var flash:=0.0
var roll:=0.0
var delay:=0.0
var evade:=Vector2.ZERO
var pause_hit:=0.0
var swing:=0.0
var landed:=false
# The preview lends a sword without replacing the equipped weapon or advancing the world clock.
var swing_item:="军用旧铁剑"
var quickbar:=[swing_item]
var quickbar_index:=0
var life:={"waking":false}
var inventory:={"军用旧铁剑":1}
var eating_time:=0.0
var facing:=Vector2.RIGHT
var movement_time:=0.0
var moving:=false
var combo:=0
var hurt_flash:=0.0

static func art(file: String) -> Texture2D:
	var path:="res://assets/art/"+file+"_v32.png"
	if ResourceLoader.exists(path,"Texture2D"): return load(path)
	var image:=Image.load_from_file(path)
	return ImageTexture.create_from_image(image) if image else null

static func open(g: Node,book:=false,mission:=false) -> void:
	g.clear_modal("关外异闻")
	if not mission: g.boss_back=g.show_boss_hall
	var page:=Wood.board(g,Vector2(1160,696),"蚀 日 侯" if book else "断 链 狼 将",g.boss_back)
	if not mission:
		var back: Button=g.button("返回专区   Esc",g.show_boss_hall)
		back.add_theme_font_size_override("font_size",16)
		Wood.place(page,back,Rect2(871,-8,172,42))
	var duel:=new()
	duel.name="WolfDuel"
	duel.game=g
	duel.portrait=book
	duel.story=mission
	duel.cave=art("undercroft")
	duel.sheet=art("eclipse" if book else "fang")
	page.add_child(duel)
	duel.position=Vector2(12,38)
	duel.z_index=1
	duel.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func _input(e: InputEvent) -> void:
	if portrait or not is_visible_in_tree(): return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_R and state in [WIN,LOSE] and not (story and state==WIN): open(game,false,story and state==LOSE)
		elif e.keycode==KEY_SPACE: dodge()
		elif e.keycode==KEY_F: attack()
		else: return
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT and Rect2(0,0,1100,596).has_point(get_local_mouse_position()):
		attack()
		get_viewport().set_input_as_handled()

func attack() -> void:
	if swing>0 or roll>0 or state in [WIN,LOSE]: return
	combo=combo%3+1
	swing=0.43
	landed=false
	facing=hero.direction_to(wolf)
	if facing.is_zero_approx(): facing=Vector2.RIGHT
	game.play_sound("sword")

func dodge() -> void:
	if delay>0 or state in [WIN,LOSE]: return
	evade=move_axis()
	if evade.is_zero_approx(): evade=wolf.direction_to(hero)
	roll=0.21
	delay=0.92
	swing=0

func move_axis() -> Vector2:
	return Vector2(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W))).normalized()

func enter(next: int) -> void:
	state=next
	timer=0
	if state==AIM:
		start=wolf
		target=(hero+wolf.direction_to(hero)*87).clamp(LANE.position,LANE.end)
		right=wolf.x<target.x
		hit=false
	if state==WIN and story:
		game.story_events.wolf_victory(game)
	if state==WIN and not story and elapsed>0:
		game.flags.wolf_best=minf(elapsed,float(game.flags.get("wolf_best",elapsed)))
	if state==WIN and not story and not game.flags.get("wolf_trial",false):
		game.flags.wolf_trial=true
		game.story_events.record(game,"演武 · 第一次击退断链狼将。它低伏时向侧面闪避，落地后再近身。")
		game.mark_dirty()

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	if state not in [WIN,LOSE]: elapsed+=delta
	if not portrait and state not in [WIN,LOSE]:
		step(minf(delta,0.05),move_axis())
	queue_redraw()

func step(dt: float,axis: Vector2) -> void:
	if state in [WIN,LOSE]: return
	if pause_hit>0:
		pause_hit-=dt
		return
	timer+=dt
	hurt_flash=maxf(0,hurt_flash-dt)
	flash=maxf(0,flash-dt)
	delay=maxf(0,delay-dt)
	roll=maxf(0,roll-dt)
	moving=axis.length_squared()>0
	if moving: movement_time+=dt
	hero=(hero+dt*(evade*700 if roll>0 else axis*(114 if swing>0 else 242))).clamp(LANE.position,LANE.end)
	if state not in [LEAP,WIN,LOSE] and roll<=0 and hero.distance_to(wolf)<79:
		var normal:=wolf.direction_to(hero)
		if normal.is_zero_approx(): normal=Vector2.RIGHT
		hero=(wolf+normal*79).clamp(LANE.position,LANE.end)
		if state!=AIM: wolf=(hero-normal*79).clamp(LANE.position,LANE.end)
	if swing<=0:
		facing=axis if moving else hero.direction_to(wolf)
	else:
		swing=maxf(0,swing-dt)
		var progress:=1.0-swing/0.43
		var window:=Motion.hit_window("剑",combo)
		if not landed and progress>=window.x and progress<=window.y and hero.distance_to(wolf)<119 and facing.dot(hero.direction_to(wolf))>=-0.05:
			landed=true
			boss=maxi(0,boss-(24 if state==RECOVER else 14))
			flash=0.14
			pause_hit=0.045
			game.play_sound("hit")
			if boss==0:
				enter(WIN)
				return
			if boss<=80 and not fast:
				fast=true
				enter(HOWL)
	match state:
		STALK:
			right=hero.x>wolf.x
			wolf=wolf.move_toward(hero,(130 if fast else 85)*dt)
			if timer>1.15 or wolf.distance_to(hero)<145: enter(AIM)
		AIM:
			if timer>aim_time(): enter(LEAP)
		LEAP:
			var before:=wolf
			wolf=start.lerp(target,minf(1,timer/0.32))
			if not hit and Geometry2D.get_closest_point_to_segment(hero,before,wolf).distance_to(hero)<49 and roll<=0:
				hit=true
				damage(31 if fast else 22)
				if state==LOSE: return
			if timer>=0.32: enter(RECOVER)
		RECOVER:
			if timer>(0.99 if fast else 1.38): enter(STALK)
		HOWL:
			if timer>=1.18:
				if hero.distance_to(wolf)<=175 and roll<=0: damage(22)
				if state!=LOSE: enter(STALK)

func aim_time() -> float: return 0.66 if fast else 1.02

func damage(amount: int) -> void:
	hp=maxi(0,hp-amount)
	hurt_flash=0.22
	game.play_sound("hurt")
	if hp==0: enter(LOSE)

func words(x: float,y: float,msg: String,sz:=18,col:=IVORY) -> void:
	draw_string(game.font,Vector2(x+1,y+2),msg,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,Color("1a1112"))
	draw_string(game.font,Vector2(x,y),msg,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)

func _draw() -> void:
	draw_rect(Rect2(0,0,1100,596),Color("171726"))
	if cave: draw_texture_rect(cave,Rect2(0,0,1100,550),false)
	if portrait:
		draw_king()
	else:
		battle()
	draw_rect(Rect2(0,0,1100,596),Color("cf9b5a"),false,2)

func draw_king() -> void:
	draw_rect(Rect2(0,0,1100,596),Color("100e20dc"))
	for i in range(76):
		var pos:=Vector2(34+posmod(i*163,1030)+sin(elapsed+i)*11,555-fposmod(elapsed*18+i*57,520))
		draw_circle(pos,1+i%3*0.4,Color(1,0.7,0.24,0.38+sin(elapsed+i)*0.25))
	if sheet: draw_texture_rect(sheet,Rect2(50,16+6*sin(elapsed*1.4),450,562),false)
	words(554,80,"终 章 异 闻    /    首 领 初 稿",17,GOLD)
	words(550,158,"蚀 日 侯",53)
	words(552,209,"「关上最后一道门，城里就再没有人会死。」",20,GOLD)
	words(552,255,"守将把全城姓名铸进铜面。每敲一次更鼓，",18)
	words(552,286,"城便退回陷落前一刻，名册上却少一个人。",18)
	draw_line(Vector2(552,320),Vector2(1030,320),Color("ab814e"),1)
	var rows:=[["一    裂日","长戟划开沙地，循刃光间的缺口穿行。"],["二    索名","听三枚铜铃的先后，逆序击破封印。"],["三    长夜","铜面裂开，护住残灯，直到城头破晓。"]]
	for i in range(3):
		words(552,370+59*i,rows[i][0],19,GOLD)
		words(666,370+59*i,rows[i][1],17)
	words(552,554,"设定预览    ·    战斗待开放",16,Color("d6af85"))

func battle() -> void:
	if state==AIM:
		draw_line(start,target,Color("ff44173c"),98,true)
		draw_line(start,start.lerp(target,timer/aim_time()),Color("ffa05683"),9,true)
		draw_circle(target,49,Color("ff57293e"))
		draw_arc(target,49,0,TAU,48,Color("ffce86"),2,true)
	if state==HOWL:
		draw_circle(wolf,175,Color("ff502739"))
		for r in [175,175*timer/1.18]: draw_arc(wolf,r,0,TAU,64,GOLD,2,true)
	var behind:=hero.y<wolf.y-19
	if behind: draw_hero()
	draw_beast()
	if not behind: draw_hero()
	draw_rect(Rect2(0,0,1100,59),Color("140f1cd9"))
	words(24,37,"陆承安   %d"%hp,19)
	words(671,37,("狂怒" if fast else "狼将")+"   %d"%boss,19,GOLD)
	for meter in [[144,hp*0.01,Color("61c5ac")],[794,boss/160.0,Color("d75838")]]:
		draw_rect(Rect2(meter[0],24,275,11),Color("553c39"))
		draw_rect(Rect2(meter[0],24,275*meter[1],11),meter[2])
		draw_rect(Rect2(meter[0],24,275,11),Color("d6ad72"),false,1)
	var labels:=["追 猎","侧 身 避 扑","扑 击","破 绽 · 近 身 反 击","狼 嗥 · 离 开 红 圈","试 战 得 胜","败 下 阵 来"]
	var label: String=labels[state]
	words(550-game.font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x/2,38,label,20,GOLD)
	words(24,580,"WASD 走位       左键 / F 三段剑招       空格 闪避       Esc 离开",17)
	words(875,580,"闪避就绪" if delay<=0 else "闪避  %.1f"%delay,17,GOLD)
	if state in [WIN,LOSE]:
		draw_rect(Rect2(320,226,460,104),Color("191322ed"))
		words(464,271,labels[state],27,GOLD)
		words(435,307,"取到纸条 · 回客栈找杜芸娘" if story and state==WIN else "R  再战一次      Esc  返回",18)

func draw_hero() -> void:
	if roll>0:
		for i in range(6): draw_circle(hero-evade*(16+i*9),7-i*0.7,Color("9feaff51"))
	game.actor_visual.draw_map_hero(self,hero,game.actor_visual.direction(facing),moving,swing>0,1-swing/0.43)

func draw_beast() -> void:
	if not sheet: return
	var frame: int=[int(timer*6)%2,2,3,5,4,5,4][state]
	var lift:=sin(PI*timer/0.32)*53 if state==LEAP else 0.0
	draw_set_transform(wolf,0,Vector2(1,0.27))
	draw_circle(Vector2.ZERO,72-lift*0.4,Color("170e1aaa"))
	var bottom: float=[477,480,457,418,487,466][frame]
	draw_set_transform(wolf-Vector2(0,lift),0,Vector2(-1 if right else 1,1))
	var tint:=Color(1.8,1.65,1.5) if flash>0 else (Color("ffb094") if fast else Color.WHITE)
	if hero.y<wolf.y-19 and absf(hero.x-wolf.x)<82 and wolf.y-hero.y<174: tint.a=0.51
	draw_texture_rect_region(sheet,Rect2(-100,-bottom*200/512,200,200),Rect2((frame%3)*512,(frame/3)*512,512,512),tint)
	draw_set_transform(Vector2.ZERO)
	if flash>0:
		for i in range(11):
			var ray:=Vector2.from_angle(i*TAU/11)
			var origin:=wolf+Vector2(0,-76)+ray*(0.14-flash)*400
			draw_line(origin,origin+ray*(i%3+1)*7,GOLD,2)
