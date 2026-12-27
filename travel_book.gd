extends Control
const Wood=preload("res://jade_theme.gd")
const Places=preload("res://guide_places.gd")
const Portrait=preload("res://portrait_ui.gd")
const Village=preload("res://village_map.gd")
const PAPER:=Color("ffe8af")
const LIGHT:=Color("fff1ce")
const RIM:=Color("a9612d")
const SECOND:=Color("86421d")
enum {VILLAGE,ROUTES,PEOPLE,TASKS,NOTES}
const TABS:=["东沙村","西域舆图","人物寻访","任务簿","见闻录"]
var g: Node
var section:=0
var current: Control
var map: Village
var sidebar: Control
var roster: ScrollContainer
var selection:=""
var scale_text: Label
var tabs: Array[Button]=[]
var people_scroll:=0
var sites: Dictionary
var region_images:={}

static func open(game: Node,tab: int) -> void:
	game.clear_modal("东沙行记")
	var board:=Wood.board(game,Vector2(1192,690),"东 沙 行 记")
	var book=new()
	book.name="TravelBook"
	book.mouse_filter=Control.MOUSE_FILTER_IGNORE
	book.g=game
	Wood.place(board,book,Rect2(0,0,1156,654))
	book.build(tab)

func put(parent: Control,node: Control,x: float,y: float,w: float,h: float) -> void:
	Wood.place(parent,node,Rect2(x,y,w,h))

func card(parent: Control,rect: Rect2,fill:=PAPER) -> Panel:
	var p:=Panel.new()
	p.add_theme_stylebox_override("panel",Wood.box(fill,RIM,2,8))
	Wood.place(parent,p,rect)
	return p

func label_at(parent: Control,title: String,x: float,y: float,w: float,h: float,px:=18,color:=Wood.INK,wrap:=false) -> Label:
	var l: Label=g.label(title,px)
	l.add_theme_color_override("font_color",color)
	if wrap:
		l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_constant_override("line_spacing",4)
		l.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	else:
		l.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	put(parent,l,x,y,w,h)
	return l

func action(parent: Control,title: String,rect: Rect2,handler: Callable,style:="normal",px:=17) -> Button:
	var b: Button=g.button(title,handler)
	b.add_theme_font_size_override("font_size",px)
	b.custom_minimum_size.y=rect.size.y
	Wood.button(b,style)
	Wood.place(parent,b,rect)
	return b

func build(tab: int) -> void:
	sites=Places.places(g)
	for i in range(TABS.size()):
		var b:=action(self,TABS[i],Rect2(276+143*i,1,132,43),switch.bind(i),"tab",18)
		b.name="Tab"+str(i)
		tabs.append(b)
	switch(tab)

func _draw() -> void:
	draw_line(Vector2(10,56),Vector2(1144,56),RIM,2)
	draw_line(Vector2(10,59),Vector2(1144,59),Color("ffedae"),1)
	for x in [13,1140]: Wood.rivet(self,Vector2(x,56),4)

func dispose(child: Control) -> void:
	if is_instance_valid(child) and child.is_inside_tree():
		child.get_parent().remove_child(child)
		child.queue_free()

func switch(tab: int,key: String="") -> void:
	if section==PEOPLE and is_instance_valid(roster): people_scroll=roster.scroll_vertical
	dispose(current)
	sidebar=null
	map=null
	roster=null
	current=Control.new()
	put(self,current,0,0,1156,654)
	current.mouse_filter=Control.MOUSE_FILTER_IGNORE
	for b in tabs:
		Wood.button(b,"active" if b==tabs[tab] else "tab")
	section=tab
	selection=key
	match section:
		VILLAGE: village()
		ROUTES: routes()
		PEOPLE: people()
		TASKS: tasks()
		NOTES: notes()

func footer(message: String) -> void:
	label_at(current,message,16,619,830,35,15,SECOND)
	var time: String="%s  ·  第 %d 天     %02d:%02d" % [g.Market.SEASONS[g.Market.season(g.farming.day)],g.farming.day,int(g.time_minutes)/60,int(g.time_minutes)%60]
	label_at(current,time,835,619,301,35,16,SECOND).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT

func village() -> void:
	map=Village.new()
	map.name="VillageMap"
	map.sites=sites
	var door:=Places.doorway(g,g.scene_id)
	map.show_player=g.scene_id=="village" or sites.has(door)
	if g.scene_id=="village": map.marker=g.player
	elif sites.has(door): map.marker=sites[door].at*Places.Layout.SCALE
	if not g.guide_pin.is_empty(): map.flag=g.guide_pin.at
	put(current,map,14,72,748,543)
	if selection.is_empty():
		selection=door if sites.has(door) else "market"
		if not g.guide_pin.is_empty():
			selection=g.guide_pin.key if sites.has(g.guide_pin.key) and sites[g.guide_pin.key].at==map.flag else ""
			map.picked=map.flag
	map.selected=selection
	map.picked_site.connect(show_location)
	scale_text=label_at(current,"100%",478,620,74,34,16)
	scale_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	map.scale_changed.connect(func(z: float): scale_text.text="%d%%" % roundi(z*100))
	action(current,"−",Rect2(435,621,42,31),func(): map.magnify(0.8,map.size/2))
	action(current,"＋",Rect2(553,621,42,31),func(): map.magnify(1.25,map.size/2))
	action(current,"复位",Rect2(606,621,69,31),func(): map.magnify(0.25,map.size/2),"tab",15)
	action(current,"地名",Rect2(685,621,72,31),func():
		map.labels=not map.labels
		map.queue_redraw(),"tab",15)
	var hint:="红标为当前位置" if g.scene_id=="village" else ("红标为所在房屋入口" if map.show_player else "当前在村外")
	label_at(current,hint+"   ·   滚轮缩放，拖动移图",15,619,416,35,15,SECOND)
	show_location(selection)

func show_location(key: String) -> void:
	selection=key
	dispose(sidebar)
	sidebar=card(current,Rect2(778,72,362,543))
	var data: Dictionary=sites.get(key,{})
	var at: Vector2=data.get("at",map.picked)
	if key=="" and map.flag==at and g.guide_pin.get("key","").begins_with("person_"):
		data={"title":g.guide_pin.title,"kind":"曾在此处","note":"这是插旗时的位置。可在人物寻访中重新查看行踪。"}
	label_at(sidebar,data.get("kind","手绘标记"),22,12,318,28,16,Wood.TEAL)
	label_at(sidebar,data.get("title","自选地点"),21,43,324,40,25)
	var note: String=data.get("note","在村内插旗，合上地图后可在右上角看到目标方向。")
	label_at(sidebar,note,22,96,321,110,17,Wood.INK,true)
	var same: bool=map.flag==at
	var pin:=action(sidebar,"撤下旗标" if same else "在此插旗",Rect2(21,203,196,43),toggle_pin.bind(key,at),"primary")
	pin.name="Pin"
	if data.has("person"):
		action(sidebar,"看人物",Rect2(226,203,115,43),switch.bind(PEOPLE,data.person))
	elif map.flag.is_finite() and not same:
		action(sidebar,"清除旗标",Rect2(226,203,115,43),clear_pin)
	elif key=="gate":
		action(sidebar,"看路线",Rect2(226,203,115,43),switch.bind(ROUTES,"wall"))
	label_at(sidebar,"常去之处",22,263,330,30,19,SECOND)
	var keys:=["house_0","house_6","house_10","house_14","market","mill","board","gate"]
	for i in range(keys.size()):
		var id: String=keys[i]
		var b:=action(sidebar,sites[id].title,Rect2(21+i%2*165,302+i/2*47,155,40),locate.bind(id),"active" if key==id else "normal",16)
		b.name="Place"+str(i)
	label_at(sidebar,"点击建筑或空地选点  ·  旗标仅本次旅程有效",19,494,330,37,14,SECOND)

func locate(key: String) -> void:
	map.focus_site(key)
	show_location(key)

func toggle_pin(key: String,at: Vector2) -> void:
	if map.flag==at:
		clear_pin()
		return
	map.flag=at
	g.guide_pin={"at":at,"title":sites[key].title if sites.has(key) else "自选地点","key":key}
	g.update_bearing()
	map.queue_redraw()
	show_location(key)

func clear_pin() -> void:
	g.guide_pin.clear()
	map.flag=Vector2.INF
	g.update_bearing()
	map.queue_redraw()
	show_location(selection)

# These are connections between scenes, not navigation through obstacles.
const STOPS:={
	"village":Vector2(87,301),"wall":Vector2(234,273),"barracks":Vector2(234,107),
	"desert_road":Vector2(382,302),"road_station":Vector2(382,469),
	"field":Vector2(527,238),"desert_deep":Vector2(671,164)
}
const PATHS:=[["village","wall"],["wall","barracks"],["wall","desert_road"],["desert_road","road_station"],["desert_road","field"],["field","desert_deep"]]

func scenery(id: String) -> Texture2D:
	if not region_images.has(id):
		var path:="res://assets/art/guide_views/"+id+".png"
		if ResourceLoader.exists(path,"Texture2D"):
			region_images[id]=load(path)
		else:
			region_images[id]=ImageTexture.create_from_image(Image.load_from_file(path))
	return region_images[id]

func draw_routes(c: Control) -> void:
	Wood.grain(c)
	for y in [50,76,382,423,472]:
		var points:=PackedVector2Array()
		for x in range(24,724,4):
			points.append(Vector2(x,y+sin(x*0.019+y)*10+cos(x*0.011)*15))
		c.draw_polyline(points,Color("ba702333"),2,true)
	for edge in PATHS:
		var a: Vector2=STOPS[edge[0]]
		var b: Vector2=STOPS[edge[1]]
		c.draw_line(a,b,Color("e5b779"),10,true)
		c.draw_dashed_line(a,b,SECOND,2.5,6,true,true)
	for key in STOPS:
		var p: Vector2=STOPS[key]
		var outer:=Rect2(p-Vector2(63,60),Vector2(126,109))
		c.draw_style_box(Wood.card("8d471e","5c2b16",6),outer)
		c.draw_texture_rect(scenery(key),Rect2(outer.position+Vector2(4,4),Vector2(118,74)),false)
		if key==Places.region(g.scene_id):
			c.draw_style_box(Wood.box(Color("a83920"),Color("ffcc74")),Rect2(p-Vector2(35,84),Vector2(70,27)))
			c.draw_string(g.font,p-Vector2(35,65),"在此",HORIZONTAL_ALIGNMENT_CENTER,70,15,Wood.CREAM)

func routes() -> void:
	var here:=Places.region(g.scene_id)
	if not STOPS.has(selection): selection=here
	var chart:=card(current,Rect2(14,72,748,543))
	chart.draw.connect(draw_routes.bind(chart))
	label_at(chart,"西 域 关 道",22,15,150,40,22)
	label_at(chart,"西  ·  东沙村",34,358,145,38,15,SECOND)
	label_at(chart,"东  ·  大漠",610,32,136,38,15,SECOND)
	for id in STOPS:
		var p: Vector2=STOPS[id]
		var b:=action(chart,Places.REGIONS[id][0],Rect2(p.x-60,p.y+17,120,32),switch.bind(ROUTES,id),"primary" if id==selection else "normal",16)
		b.name="Route_"+id
		# Make the entire illustration selectable.
		var image_button:=Button.new()
		image_button.flat=true
		image_button.focus_mode=Control.FOCUS_NONE
		image_button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		image_button.pressed.connect(switch.bind(ROUTES,id))
		put(chart,image_button,p.x-60,p.y-57,120,74)
	var details:=card(current,Rect2(778,72,362,543))
	var view:=TextureRect.new()
	view.texture=scenery(selection)
	view.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	view.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	put(details,view,15,15,332,208)
	label_at(details,Places.REGIONS[selection][0],20,236,325,41,25)
	label_at(details,Places.REGIONS[selection][1],21,294,319,121,18,Wood.INK,true)
	label_at(details,Places.route_note(g,selection),21,404,319,64,16,Color("963e1b"),true)
	action(details,"查看东沙村地图",Rect2(21,479,320,44),switch.bind(VILLAGE),"primary")
	footer("当前所在    "+Places.location(g,g.scene_id)+"      ·      点选沿途景物查看路线，图上距离为示意。")

func people() -> void:
	var ids: Array=g.npc_life.PEOPLE.keys()
	if selection not in ids: selection=ids[0]
	var person: Dictionary=g.npc_life.PEOPLE[selection]
	var state: Dictionary=g.npc_life.live.get(selection,{})
	var scene: String=state.get("scene","")
	var bond:=float(g.hearts.get(selection,0.0))
	var list:=card(current,Rect2(14,72,305,543))
	label_at(list,"往 来 人 物",18,12,170,34,19)
	label_at(list,str(ids.size())+" 人",221,12,68,33,15,SECOND)
	roster=ScrollContainer.new()
	roster.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	roster.follow_focus=true
	put(list,roster,14,54,277,472)
	var rows:=VBoxContainer.new()
	rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation",5)
	roster.add_child(rows)
	for id in ids:
		var data: Dictionary=g.npc_life.PEOPLE[id]
		var b: Button=g.button("   "+data.name+"   ·   "+data.job,switch.bind(PEOPLE,id))
		b.name="Person_"+id
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y=47
		b.add_theme_font_size_override("font_size",17)
		Wood.button(b,"primary" if id==selection else "tab")
		rows.add_child(b)
	var i:=ids.find(selection)*52
	roster.set_deferred("scroll_vertical",clampi(people_scroll,maxi(0,i-420),i))
	var page:=card(current,Rect2(334,72,806,543))
	var portrait:=Control.new()
	put(page,portrait,28,30,272,321)
	portrait.draw.connect(Portrait.portrait.bind(portrait,g,selection))
	label_at(page,person.name,328,29,220,53,33)
	label_at(page,person.job,551,40,220,37,18,Wood.TEAL).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	label_at(page,person.nature,330,92,438,70,18,SECOND,true)
	var info:=card(page,Rect2(325,154,452,196),LIGHT)
	var wait: int=g.relationships.gift_wait(selection,g)
	var location:=Places.location(g,scene) if scene!="" else "行踪未明"
	var fields:=[["此刻",location+" · "+str(state.get("status",""))],["作息",person.hours],["喜好","、".join(g.relationships.DATA[selection].likes)],["赠礼","今日可赠礼" if wait<=0 else "还需 %d 天" % wait]]
	for j in range(fields.size()):
		label_at(info,fields[j][0],16,9+j*45,60,40,16,SECOND)
		var field:=label_at(info,fields[j][1],82,9+j*45,356,40,16)
		field.tooltip_text=fields[j][1]
	label_at(page,"亲密度    %.1f / 100" % bond,25,371,271,38,19)
	Portrait.add_meter(g,page,selection,Rect2(26,418,274,12))
	var days:=int(g.flags.get("chat_days_"+selection,0))
	label_at(page,"已交谈 %d 天" % days,25,446,272,38,16,SECOND)
	var talked:=int(g.flags.get("daily_"+selection,-1))==int(g.farming.day)
	label_at(page,"今日已聊过近况" if talked else "今日尚未闲聊",330,372,437,39,17,Wood.TEAL)
	var door:=Places.doorway(g,scene)
	if not door.is_empty() or scene=="village":
		var key:=door if not door.is_empty() else "person"
		if key=="person":
			key="person_"+selection
			var p: Vector2=state.pos/Places.Layout.SCALE
			sites[key]=Places.site(person.name,p,Rect2(),person.job,"打开行记时的位置。对方会随作息移动。")
			sites[key].person=selection
		action(page,"在村图上查看",Rect2(328,448,448,55),switch.bind(VILLAGE,key),"primary").name="ShowPersonPlace"
	elif Places.REGIONS.has(scene):
		action(page,"在舆图上查看",Rect2(328,448,448,55),switch.bind(ROUTES,scene),"primary").name="ShowPersonPlace"
	footer("人物位置以当前行踪为准，进屋拜访请留意开门时间。")

func scroll_page(parent: Control,rect: Rect2) -> VBoxContainer:
	var pane:=ScrollContainer.new()
	pane.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	Wood.place(parent,pane,rect)
	var body:=VBoxContainer.new()
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",9)
	pane.add_child(body)
	return body

func add_note(body: VBoxContainer,title: String,detail: String,highlight:=false) -> void:
	var panel:=PanelContainer.new()
	var box:=Wood.box(LIGHT,Wood.TEAL if highlight else Color("d19a53"),2)
	box.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel",box)
	body.add_child(panel)
	var stack:=VBoxContainer.new()
	stack.add_theme_constant_override("separation",7)
	panel.add_child(stack)
	if title!="": stack.add_child(g.label(title,17,"216250" if highlight else "86421d"))
	var text: Label=g.label(detail,18)
	text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_constant_override("line_spacing",4)
	stack.add_child(text)

func main_destination() -> Array:
	var result: Array=[[VILLAGE,"house_0"],[PEOPLE,"elder"],[PEOPLE,"smith"],[PEOPLE,"doctor"],[PEOPLE,"doctor"],[-1,""],[PEOPLE,"elder"],[PEOPLE,"captain"],[PEOPLE,"scout"],[ROUTES,"barracks"],[PEOPLE,"captain"]]
	if g.step==8 and g.flags.get("training_active",false): return [ROUTES,"field"]
	if g.step==9:
		if g.flags.get("recruit_flow",0)>=1 and not g.flags.get("training_returned",false): return [ROUTES,"wall"]
		if g.flags.get("soldier_talk",false) and g.flags.get("medic_talk",false): return [ROUTES,"wall"]
	if g.step<11: return result[g.step]
	var stage:=clampi(int(g.flags.get("search_stage",0)),0,7)
	if stage==1 and g.flags.get("search_flask",false): return [ROUTES,"desert_deep"]
	return [[PEOPLE,"captain"],[ROUTES,"field"],[PEOPLE,"captain"],[PEOPLE,"leather"],[PEOPLE,"captain"],[ROUTES,"desert_deep"],[PEOPLE,"captain"],[NOTES,""]][stage]

func tasks() -> void:
	var page:=card(current,Rect2(14,72,665,543))
	var chapter: String="参军" if g.step<11 else "搜寻"
	label_at(page,"第一章    /    魔怪危机",22,14,430,44,24)
	var finished:=mini(g.step,11)
	var progress:=finished if g.step<11 else clampi(int(g.flags.get("search_stage",0)),0,7)
	var count:=11 if g.step<11 else 7
	label_at(page,"%s    %d / %d" % [chapter,progress,count],412,20,227,34,18,Wood.TEAL).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	Portrait.add_meter_value(page,Rect2(24,67,615,9),float(progress)/count*100)
	var body:=scroll_page(page,Rect2(20,97,625,351))
	add_note(body,"主线   ·   "+chapter,g.task_tracker.main_text(g),true)
	var side: String=g.task_tracker.side_text(g)
	add_note(body,"支线",side if side!="" else "暂无进行中的支线。闲时可以找相熟的村民聊聊。")
	var chapter_step:=preload("res://last_shoes.gd").stage(g)
	if chapter_step>=0:
		add_note(body,"最后一双鞋    %d / 9"%chapter_step,preload("res://last_shoes.gd").GOALS[chapter_step],chapter_step<9)
	var jobs: String=g.commissions.summary(g).strip_edges()
	add_note(body,"委托与悬赏",jobs.trim_prefix("委托／悬赏\n") if jobs!="" else "暂无在办委托。到中心广场的公告栏看看吧。")
	if g.flags.get("station_ledger_read",false) and not g.flags.get("station_mine_checked",false):
		add_note(body,"驿站线索","到沙漠深处北侧的旧矿洞，找木架下的三道短痕。")
	var dest:=main_destination()
	var target_name: String={VILLAGE:"查看陆家位置",ROUTES:"查看主线路线",PEOPLE:"寻访任务人物",NOTES:"翻阅见闻", -1:"打开合成大全"}[dest[0]]
	var jump:=func():
		if dest[0]==-1: g.inventory_ui.show_crafting(g)
		else: switch(dest[0],dest[1])
	action(page,target_name,Rect2(20,468,334,52),jump,"primary").name="TaskDestination"
	action(page,"查看公告栏位置",Rect2(367,468,278,52),switch.bind(VILLAGE,"board"))
	var history:=card(current,Rect2(695,72,445,543))
	label_at(history,"已走过的路",21,15,380,42,23)
	var past:=scroll_page(history,Rect2(18,71,410,450))
	if g.step>=11:
		for i in range(progress-1,-1,-1): add_note(past,"搜寻   ·   "+str(i+1),g.story_events.SEARCH_GOALS[i])
	for i in range(finished-1,-1,-1): add_note(past,"参军   ·   "+str(i+1),g.OBJECTIVES[i])
	if past.get_child_count()==0:
		var view:=TextureRect.new()
		view.texture=scenery("village")
		view.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		view.custom_minimum_size.y=250
		past.add_child(view)
		add_note(past,"东沙村   ·   启程","从陆家旧宅开始，完成的主线会依次记在这里。")
	footer("按 K 查阅任务    ·    已完成的目标按最近完成的顺序排列")

func notes() -> void:
	var logbook:=card(current,Rect2(14,72,660,543))
	var entries: Array=g.flags.get("journal",[])
	label_at(logbook,"旅途手记",21,14,309,43,24)
	label_at(logbook,"%d 条记录" % entries.size(),362,19,274,34,16,SECOND).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var body:=scroll_page(logbook,Rect2(20,68,620,455))
	for i in range(entries.size()-1,-1,-1):
		var note:=str(entries[i]).split(" · ",true,1)
		add_note(body,note[0] if note.size()>1 else "见闻",note[-1],i==entries.size()-1)
	if entries.is_empty():
		add_note(body,"手记尚空","找到线索、听到往事或完成支线后，见闻会自动记在这里。",true)
	var names:=card(current,Rect2(690,72,450,543))
	label_at(names,"失踪名单",23,14,300,43,24)
	var missing:=scroll_page(names,Rect2(19,67,412,454))
	for person in g.npc_life.LOST:
		var status: String=g.flags.get("roster_"+person,"仍在搜寻")
		var row:=HBoxContainer.new()
		row.custom_minimum_size.y=40
		missing.add_child(row)
		var name_label: Label=g.label("  "+person,18)
		name_label.custom_minimum_size.x=114
		row.add_child(name_label)
		var note: Label=g.label(status,16,"86421d" if status=="仍在搜寻" else "97321e")
		note.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		row.add_child(note)
	footer("按时间倒序查阅见闻    ·    失踪者的情况随搜寻进展更新")
