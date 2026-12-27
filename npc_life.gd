extends RefCounted
const Cooking = preload("res://cooking.gd")
const Interiors = preload("res://npc_interiors.gd")
const Frontier = preload("res://frontier.gd")
const PEOPLE := {
 "elder":{"name":"田敬修","job":"村长","hours":"06:30—17:00","start":390,"end":1020,"house":6,"color":"788675","nature":"牵挂晚辈，习惯把担忧藏进家常话"},
 "smith":{"name":"郭成","job":"铁匠","hours":"07:00—18:30","start":420,"end":1110,"house":10,"color":"8a6650","nature":"嘴硬，宁肯少收钱也不肯交出坏甲"},
 "doctor":{"name":"许素问","job":"医生","hours":"06:00—18:00","start":360,"end":1080,"house":14,"color":"b4b999","nature":"温和有主见，不纵容病人逞强"},
 "merchant":{"name":"康裕","job":"商人","hours":"09:00—19:00","start":540,"end":1140,"house":9,"color":"8a7356","nature":"贪小利、爱面子，也记得别人给过的饭"},
 "farmer":{"name":"周满仓","job":"种田与磨面","hours":"05:30—16:30（10点起磨面）","start":330,"end":990,"scene":"mill","work":Vector2(700,410),"door":Vector2(780,278),"house":1,"color":"8b7a50","nature":"朴实惜粮，收的是工钱而不是人情"},
 "innkeeper":{"name":"杜芸娘","job":"客栈掌柜","hours":"06:00—23:00","start":360,"end":1380,"house":8,"color":"a66e62","nature":"爽快善良，留着弟弟杜仲平的位置"},
 "leather":{"name":"冯厚","job":"制革匠","hours":"07:30—17:30","start":450,"end":1050,"house":11,"color":"907453","nature":"沉默固执，不愿草率认定儿子冯小川遇难"},
 "captain":{"name":"裴肃","job":"队正","hours":"06:00—18:00","start":360,"end":1080,"scene":"wall","work":Frontier.Yard.CAPTAIN,"color":"637d7b","nature":"克制负责，记录必须经得起核实"},
 "scout":{"name":"韩守义","job":"斥候","hours":"04:30—12:30；14:00—16:00","start":270,"end":960,"scene":"wall","work":Frontier.Yard.SCOUT,"color":"8a8063","nature":"嘴硬心细，看重认路和清点人数"},
 "soldier":{"name":"石大川","job":"值守士卒","hours":"10:00—22:00","start":600,"end":1320,"scene":"wall","work":Vector2(1180,820),"color":"87917a","nature":"胆小却重情，惦记姐姐石阿菱"},
 "medic":{"name":"孙怀济","job":"军医兼军需","hours":"12:00—24:00","start":720,"end":1440,"scene":"barracks","work":Vector2(1500,1170),"color":"a3ada1","nature":"谨慎操劳，常把自己的饭放凉"},
 "guard_day":{"name":"卫迟","job":"日间巡守","hours":"05:45—17:45","start":345,"end":1065,"scene":"wall","work":Vector2(1490,825),"color":"637d7b","nature":"守规矩，巡防时总先看路口"},
 "guard_night":{"name":"段宁","job":"夜间巡守","hours":"17:45—05:45","start":1065,"end":345,"scene":"wall","work":Vector2(1440,850),"color":"6e7989","nature":"寡言警觉，夜里仍会给晚归者留灯"}}
# Source-image floor anchors beside each room's work surface.
const INDOOR_POSTS := {
	"elder": ["home_elder", Vector2(609, 620)],
	"smith": ["home_smith", Vector2(1029, 569)],
	"doctor": ["clinic", Vector2(864, 494)],
	"merchant": ["home_merchant", Vector2(711, 442)],
	"innkeeper": ["home_innkeeper", Vector2(744, 411)],
	"leather": ["home_leather", Vector2(760, 508)],
}
const LOST := ["柳知微","石阿菱","赵成器","曹顺","周禾","冯小川","杜仲平","何春娘","孟有田","陶冬生","秦二郎","郑绣娘","罗长生","白景和"]
const PORTALS := {
 "village":{"wall":[Vector2(4080,1410),Vector2(200,825)],"mill":[Cooking.MILL_POS,Vector2(640,580)]},
 "wall":{"village":[Vector2(90,825),Vector2(4020,1410)],"barracks":[Frontier.Yard.BARRACKS_ENTRY,Vector2(990,350)],"desert_road":[Vector2(1830,825),Vector2(235,800)]},
 "barracks":{"wall":[Vector2(990,140),Frontier.Yard.BARRACKS_RETURN]},
 "mill":{"village":[Vector2(640,615),Cooking.MILL_RETURN]},
 "desert_road":{"wall":[Vector2(110,800),Vector2(1830,825)],"field":[Frontier.ROAD_EAST,Vector2(240,960)]},
 "field":{"desert_road":[Vector2(115,960),Frontier.ROAD_EAST - Vector2(125,0)],"desert_deep":[Vector2(3240,960),Vector2(240,1080)]},
 "desert_deep":{"field":[Vector2(115,1080),Vector2(3115,960)]}}
var live: Dictionary={}
var grid: AStarGrid2D
var grid_scene: String=""
var sync_timer:=0.0
func working(id: String,t: float) -> bool:
	var d: Dictionary=PEOPLE[id]
	return (t>=d.start and t<d.end) if int(d.start)<int(d.end) else (t>=d.start or t<d.end)
func waiting_for_task(id: String, step: int) -> bool:
	return (id == "elder" and step in [1, 6]) or (id == "smith" and step == 2) or (id == "doctor" and step in [3, 4])

func work_scene(id: String) -> String:
	return str(INDOOR_POSTS[id][0]) if INDOOR_POSTS.has(id) else str(PEOPLE.get(id, {}).get("scene", "village"))

func work_post(id: String) -> Vector2:
	if INDOOR_POSTS.has(id):
		return Interiors.OFFSET + INDOOR_POSTS[id][1] * Interiors.SCALE
	return PEOPLE[id].work

func residence(scene: String) -> String:
	return "doctor" if scene == "clinic" else (scene.trim_prefix("home_") if scene.begins_with("home_") else "")

func desired(id: String,g: Node) -> Dictionary:
	var result:=desired_base(id,g)
	if result.scene=="village": result.pos*=preload("res://world_layout.gd").SCALE
	return result
func desired_base(id: String,g: Node) -> Dictionary:
	var d: Dictionary=PEOPLE[id]
	var t: float=g.time_minutes
	# Essential recruitment actors report to their posts until the pending task is done.
	var pinned: bool=(id=="captain" and g.step in [7,10]) or (id=="scout" and (g.step==8 or g.flags.get("patrol_active", false)))
	if id in ["soldier","medic"] and g.step==9: return {"scene":"barracks","pos":Vector2(730,730) if id=="soldier" else Vector2(1500,1170),"status":"等候新兵"}
	if pinned or waiting_for_task(id, g.step):
		return {"scene": work_scene(id), "pos": work_post(id), "status": "等候任务"}
	if working(id,t):
		if id=="farmer" and t<600: return {"scene":"village","pos":Vector2(750,2149.5),"status":"田间劳作"}
		var p := work_post(id)
		if id.begins_with("guard_"): p=Vector2(1470+int(t/12)%3*120,825)
		if id=="soldier": p=Vector2(980+int(t/18)%3*110,860)
		var scene := work_scene(id)
		return {"scene":scene,"pos":p,"status":"值勤" if id != "medic" and scene in ["wall","barracks"] else "工作"}
	if id in ["farmer","leather"] and t>=1110 and t<1200:
		var weather: Dictionary=g.flags.get("village_weather",{})
		var rains: bool=int(weather.get("day",-1))==g.farming.day and t>=weather.get("start",-1) and t<weather.get("finish",-1)
		if not rains:
			var x:=1055 if g.farming.day%2==1 else 1850
			return {"scene":"village","pos":Vector2(x+(68 if id=="leather" else 0),1424),"status":"广场纳凉"}
	if d.has("house"):
		var room := "clinic" if id == "doctor" else "home_" + id
		return {"scene": room, "pos": Interiors.rest_at(room), "status": "休息"}
	return {"scene":"barracks","pos":Vector2([300,620,760][["captain","scout","soldier","medic","guard_day","guard_night"].find(id)%3],1010+int(["captain","scout","soldier","medic","guard_day","guard_night"].find(id)/3)*320),"status":"休息"}
func build_grid(g: Node) -> void:
	grid=AStarGrid2D.new()
	var bounds: Rect2=g.movement_bounds()
	var start := Vector2i(floori(bounds.position.x/20), floori(bounds.position.y/20))
	var end := Vector2i(ceili(bounds.end.x/20)+1, ceili(bounds.end.y/20)+1)
	grid.region=Rect2i(start, end-start)
	grid.cell_size=Vector2(20,20)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	for y in range(grid.region.position.y, grid.region.end.y):
		for x in range(grid.region.position.x, grid.region.end.x):
			var p:=Vector2(x*20,y*20)
			if not bounds.has_point(p) or g.blocked(p): grid.set_point_solid(Vector2i(x,y))
	grid_scene=g.scene_id
func free_cell(p: Vector2) -> Vector2i:
	var center:=Vector2i(roundi(p.x/20),roundi(p.y/20))
	for radius in range(0,12):
		for y in range(-radius,radius+1):
			for x in range(-radius,radius+1):
				var c:=center+Vector2i(x,y)
				if grid.is_in_boundsv(c) and not grid.is_point_solid(c): return c
	return center
func path(g: Node,start: Vector2,end: Vector2) -> Array:
	if grid==null or grid_scene!=g.scene_id: build_grid(g)
	return Array(grid.get_point_path(free_cell(start),free_cell(end)))
func next_scene(from: String,to: String) -> String:
	if not residence(from).is_empty(): return "village"
	if from == "village" and not residence(to).is_empty(): return to
	if PORTALS.get(from,{}).has(to): return to
	if from in ["mill"]: return "village"
	if from == "desert_deep": return "field"
	if from == "field": return "desert_road"
	if from in ["desert_road", "barracks"]: return "wall"
	return "wall" if from=="village" else "village"
func portal(from: String,to: String) -> Array:
	var leaving := residence(from)
	var entering := residence(to)
	if PEOPLE.has(leaving):
		return [Interiors.exit_at(from), preload("res://world_layout.gd").door(int(PEOPLE[leaving].house)) + Vector2(30, 30)]
	if PEOPLE.has(entering):
		return [preload("res://world_layout.gd").door(int(PEOPLE[entering].house)), Interiors.entry(to)]
	return PORTALS.get(from,{}).get(to,[Vector2(640,400),Vector2(640,400)])
func at_post(want: Dictionary) -> Dictionary:
	return {"scene": want.scene, "pos": want.pos, "status": want.status, "goal": want.pos, "path": [], "moving": false, "facing": Vector2.DOWN}

func setup(g: Node) -> void:
	var entering: bool = grid_scene != g.scene_id
	build_grid(g)
	for id in PEOPLE:
		if not live.has(id):
			live[id] = at_post(desired(id, g))
		elif id == "scout" and live[id].scene not in ["wall", "barracks"]:
			live[id] = at_post(desired(id, g))
		elif entering and INDOOR_POSTS.has(id) and work_scene(id) == g.scene_id:
			var want := desired(id, g)
			if want.status in ["工作", "等候任务"]:
				live[id] = at_post(want)
	sync(g)

func restore_indoor_posts(g: Node) -> void:
	for id in INDOOR_POSTS:
		if live.has(id):
			var want := desired(id, g)
			if want.status in ["工作", "等候任务"] and (live[id].scene != want.scene or want.pos.distance_to(live[id].pos) > 26.0):
				live[id] = at_post(want)
func sync(g: Node) -> void:
	g.actors=g.actors.filter(func(a): return not PEOPLE.has(a.id) and not str(a.id).begins_with("npc_home_"))
	for id in PEOPLE:
		var state: Dictionary=live[id]
		if state.scene==g.scene_id and g.blocked(state.pos):
			state.pos=Vector2(free_cell(state.pos))*20
			state.path=[]
		if state.scene==g.scene_id:
			var actor := {"id":id,"name":PEOPLE[id].name+" · "+str(state.status),"pos":state.pos}
			if id == "innkeeper" and service_open(id, g):
				actor["talk_at"] = counter_position()
			g.actors.append(actor)
func tick(delta: float,g: Node) -> void:
	for id in PEOPLE:
		var state: Dictionary=live[id]
		var before: Vector2=state.pos
		var before_scene: String = state.scene
		var want:=desired(id,g)
		state.status=want.status
		var dest: String=str(want.scene)
		var goal: Vector2=want.pos
		var route: Array=[]
		var next: String=""
		if state.scene!=dest:
			next=next_scene(state.scene,dest)
			route=portal(state.scene,next)
			goal=route[0]
		var at_inn_work: bool = id == "innkeeper" and next.is_empty() and want.status == "工作"
		var arrival_radius := 38.0 if at_inn_work else 24.0
		if state.scene==g.scene_id:
			if state.goal.distance_to(goal)>15 or (state.path.is_empty() and state.pos.distance_to(goal)>arrival_radius):
				state.goal=goal
				state.path=path(g,state.pos,goal)
			if not state.path.is_empty() and state.pos.distance_to(state.path[0])<8: state.path.pop_front()
			state.moving=not state.path.is_empty()
			if state.moving:
				state.pos = state.pos.move_toward(state.path[0], delta * 80.0)
			elif at_inn_work and state.pos.distance_to(goal) <= arrival_radius:
				# The work post sits between grid rows. Walk the final short segment to it.
				var at: Vector2 = state.pos.move_toward(goal, delta * 80.0)
				state.pos = g.sweep_move(state.pos, at - state.pos, g.movement_bounds())
		else:
			state.pos=state.pos.move_toward(goal,delta*100)
			state.moving=true
		if next!="" and state.pos.distance_to(goal)<28:
			state.scene=next
			state.pos=route[1]
			state.path=[]
			state.goal=Vector2(-999,-999)
		var displacement: Vector2 = state.pos - before
		state.moving = state.scene == before_scene and displacement.length_squared() > 0.01
		if state.moving:
			state["facing"] = displacement.normalized()
			state["walk_distance"] = fposmod(float(state.get("walk_distance", 0.0)) + displacement.length(), 40.0)
		elif id == "innkeeper" and state.scene == dest and want.status == "工作" and state.pos.distance_to(goal) < 0.5:
			state.facing = Vector2.DOWN
	sync(g)
func counter_position() -> Vector2:
	return Interiors.layout_for("home_innkeeper").anchors["柜台"]

func conversation_distance(id: String, player: Vector2, state: Dictionary, g: Node) -> float:
	var distance := player.distance_to(state.get("pos", Vector2.INF))
	if id == "innkeeper" and service_open(id, g):
		return minf(distance, player.distance_to(counter_position()))
	return distance

func service_open(id: String,g: Node) -> bool:
	if not PEOPLE.has(id): return true
	if not working(id,g.time_minutes): return false
	var state: Dictionary = live.get(id, {})
	if INDOOR_POSTS.has(id):
		var at: Vector2 = state.get("pos", Vector2.INF)
		if state.get("scene", "") != work_scene(id) or at.distance_to(work_post(id)) > 35.0:
			return false
	return str(state.get("status", "")) in ["工作", "等候任务", "值勤"]
func talk(id: String,g: Node) -> bool:
	if id in ["innkeeper","leather","guard_day","guard_night"]:
		g.bond(id)
		var text: String={"innkeeper":"客人少，锅也得热着。仲平回来时，别让他以为这儿没人等他。","leather":"这线轴小川拿得顺手。旧的我没扔，谁说新的就一定比旧的好？","guard_day":"门内外的人都要记。少一个，不能拿一句大概回去了搪塞。","guard_night":"夜里看不远，灯得留着。有人回来，先让他进门，再问迟归的缘由。"}[id]
		g.show_dialog([[PEOPLE[id].name,text]])
		return true
	return false
func draw_person(g: Node2D,a: Dictionary) -> void:
	g.actor_visual.npc(g,a.pos,a.id)
func show_people(g: Node) -> void:
	const Book=preload("res://travel_book.gd")
	Book.open(g,Book.PEOPLE)

func snapshot() -> Dictionary:
	var data: Dictionary={}
	for id in live: data[id]={"scene":live[id].scene,"pos":[live[id].pos.x,live[id].pos.y],"status":live[id].status}
	return data
func restore(data: Dictionary) -> void:
	live.clear()
	for id in PEOPLE:
		if not data.has(id): continue
		var saved: Dictionary=data[id]
		live[id]={"scene":str(saved.scene),"pos":Vector2(saved.pos[0],saved.pos[1]),"status":str(saved.status),"goal":Vector2(-999,-999),"path":[],"moving":false}

func draw_native(g: Node2D,p: Vector2,id: String) -> void:
	var coat:=Color(PEOPLE[id].color)
	var phase:=sin(g.elapsed*10)*4 if live[id].moving else 0.0
	g.draw_ellipse_shadow(p)
	for side in [-1,1]:
		g.box(Rect2(p+Vector2(side*7-4,-21+phase*side),Vector2(9,23)),Color("565345"))
		g.box(Rect2(p+Vector2(side*7-5,-3+phase*side),Vector2(12,7)),Color("343c36"))
	g.box(Rect2(p+Vector2(-14,-49),Vector2(28,33)),coat)
	g.draw_line(p+Vector2(-7,-46),p+Vector2(8,-26),coat.lightened(.35),3)
	for side in [-1,1]:
		g.box(Rect2(p+Vector2(side*17-4,-46-phase*side),Vector2(8,24)),coat)
		g.draw_rect(Rect2(p+Vector2(side*17-3,-25-phase*side),Vector2(6,7)),Color("c6a17b"))
	g.box(Rect2(p+Vector2(-12,-73),Vector2(24,25)),Color("d0ad86"))
	g.draw_rect(Rect2(p+Vector2(-12,-76),Vector2(24,10)),Color("4f4a40"))
	g.draw_rect(Rect2(p+Vector2(-5,-82),Vector2(10,7)),Color("4f4a40"))
	for side in [-1,1]: g.draw_rect(Rect2(p+Vector2(side*5-1,-61),Vector2(3,3)),Color("3f3b33"))
	if id=="innkeeper":
		g.draw_rect(Rect2(p+Vector2(-10,-39),Vector2(20,25)),Color("d1b48c"))
		g.draw_line(p+Vector2(-11,-73),p+Vector2(10,-78),Color("cbb27b"),3)
	elif id=="farmer":
		g.draw_rect(Rect2(p+Vector2(-18,-74),Vector2(36,5)),Color("b9a16c"))
		g.draw_rect(Rect2(p+Vector2(-13,-82),Vector2(26,10)),Color("a38a55"))
	elif id=="leather":
		g.draw_rect(Rect2(p+Vector2(-10,-42),Vector2(20,30)),Color("69533e"))
	else:
		g.box(Rect2(p+Vector2(-14,-78),Vector2(28,13)),Color("768b86"))
		g.draw_line(p+Vector2(24,3),p+Vector2(24,-92),Color("7a6447"),4)
		g.draw_line(p+Vector2(24,-92),p+Vector2(24,-103),Color("b4c0b0"),3)
