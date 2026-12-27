extends RefCounted
const Yard = preload("res://camp_yard.gd")
# The three maps share east/right = outside, west/left = village.
const ROAD_LENGTH := 2640.0
const OLD_ROAD_LENGTH := 3500.0
const SIZES := {
	"wall": Vector2(2172, 1629), "barracks": Vector2(2172, 1629),
	"desert_road": Vector2(ROAD_LENGTH, 1600), "field": Vector2(3360, 1920), "desert_deep": Vector2(3840, 2160),
	"road_station": Vector2(1280, 800),
}
const COMBAT_MAPS := ["field", "desert_deep"]
const DESERT_MAPS := ["desert_road", "field", "desert_deep"]
const ROAD_WEST := Vector2(110, 800)
const ROAD_EAST := Vector2(ROAD_LENGTH - 110.0, 800)
const STATION_DOOR := Vector2(1320, 721)
const STATION_BASE := Rect2(1177, 595, 286, 104)
const STATION_ROOM := Rect2(238, 170, 804, 475)
const STATION_SPAWN := Vector2(640, 582)
const STATION_EXIT := Vector2(640, 622)
const STATION_DESK := Rect2(742, 299, 192, 72)
const STATION_SHELF := Rect2(309, 270, 189, 64)
const FIELD_GATE := Vector2(115, 960)
const FIELD_ARRIVAL := Vector2(240, 960)
const FIELD_EAST := Vector2(3240, 960)
const DEEP_WEST := Vector2(115, 1080)
const SAFE_EDGE := 650.0
const CAVE_APPROACH := Vector2(3480, 1060)
const MINE_APPROACH := Vector2(2595, 490)
const SOUTH_EXIT := Vector2(2880, 2030)
const SEARCH_FLASK := Vector2(1430, 970)
const SEARCH_REMAINS := Vector2(1970, 1260)
const ROAD_SIDES := [Rect2(0, 0, ROAD_LENGTH, 595), Rect2(0, 1005, ROAD_LENGTH, 595)]
const OUTCROPS := {
	"field": [Rect2(885, 751, 110, 55), Rect2(1580, 1130, 154, 64), Rect2(2420, 770, 145, 62)],
	"desert_deep": [Rect2(1160, 920, 175, 68), Rect2(1730, 1400, 155, 70), Rect2(2320, 910, 180, 78)],
}
var layouts: Dictionary = {}
var valley_rocks: Array = []

func load_valley(scene: String) -> Array:
	if not layouts.has(scene):
		var path := "res://assets/art/frontier_v1/" + scene + "-layout.json"
		var layout: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		var solids: Array[Rect2] = []
		if layout is Dictionary:
			var pixels := Vector2(layout.plate_size[0], layout.plate_size[1])
			var ratio: Vector2 = SIZES[scene] / pixels
			for entry in layout.obstacles:
				solids.append(Rect2(Vector2(entry[0], entry[1]) * ratio, Vector2(entry[2], entry[3]) * ratio))
		else:
			push_error("Missing desert layout: " + path)
		solids.append_array(OUTCROPS[scene])
		if scene == "desert_deep":
			solids.append_array([
				Rect2(2430, 432, 103, 30), Rect2(2654, 432, 78, 30),
				Rect2(3290, 1007, 111, 33), Rect2(3564, 1007, 96, 33),
			])
		layouts[scene] = solids
	return layouts[scene]

func nearest_field_ground(g: Node, at: Vector2) -> Vector2:
	var bounds: Rect2 = g.movement_bounds()
	if bounds.has_point(at) and not g.blocked(at):
		return at
	for radius in range(12, 385, 12):
		for index in range(16):
			var point := at + Vector2.from_angle(TAU * float(index) / 16.0) * radius
			if bounds.has_point(point) and not g.blocked(point):
				return point
	return Vector2(240, 1080) if g.scene_id == "desert_deep" else FIELD_ARRIVAL

func setup(g: Node) -> void:
	match g.scene_id:
		"wall":
			g.obstacles.assign(Yard.WALLS)
			for prop in Yard.PROPS:
				g.obstacles.append(Yard.footprint(prop))
			g.actors=[{"id":"village","name":"返回东沙村","pos":Vector2(90,825)}, {"id":"captain","name":"裴肃 · 队正","pos":Yard.CAPTAIN}, {"id":"scout","name":"韩守义 · 老斥候","pos":Yard.SCOUT}, {"id":"roster","name":"失踪村民名单","pos":Yard.ROSTER_ACCESS}, {"id":"gate","name":"出关 · 关外沙地","pos":Vector2(1830,825)}, {"id":"barracks_entry","name":"前往食宿院","pos":Yard.BARRACKS_ENTRY}]
		"barracks":
			# Roofless rooms: all doors connect to courtyard; wall segments leave door gaps.
			g.obstacles.assign([Rect2(0,0,870,250),Rect2(1100,0,1072,250),Rect2(0,250,240,1379),Rect2(1805,250,367,1379),Rect2(240,1375,1565,254),Rect2(240,280,610,35),Rect2(240,315,30,500),Rect2(820,315,30,425),Rect2(240,780,475,35),Rect2(300,625,425,65),Rect2(300,350,430,140),Rect2(240,945,600,30),Rect2(240,975,30,380),Rect2(805,975,35,120),Rect2(805,1230,35,125),Rect2(300,1090,135,200),Rect2(465,1090,135,200),Rect2(625,1090,135,200),Rect2(1095,950,625,30),Rect2(1095,980,35,115),Rect2(1095,1230,35,145),Rect2(1665,980,55,395),Rect2(1320,1120,150,160)])
			g.actors=[{"id":"barracks_exit","name":"返回关门营地","pos":Vector2(990,140)}, {"id":"soldier","name":"石大川","pos":Vector2(730,730)}, {"id":"medic","name":"孙怀济 · 军医","pos":Vector2(1500,1170)}, {"id":"army_bed","name":"营房床铺 · 休息","pos":Vector2(470,1040)}, {"id":"army_meal","name":"公用饭桌","pos":Vector2(540,730)}]
		"desert_road":
			valley_rocks = []
			g.obstacles.assign(ROAD_SIDES)
			g.obstacles.append(STATION_BASE)
			g.actors = [
				{"id": "return_gate", "name": "返回东沙关", "pos": ROAD_WEST},
				{"id": "road_to_field", "name": "前往塞外浅层", "pos": ROAD_EAST},
				{"id": "station_entry", "name": "废弃驿站", "pos": STATION_DOOR},
			]
		"road_station":
			g.obstacles.assign([STATION_DESK, STATION_SHELF])
			g.actors = [
				{"id": "station_exit", "name": "返回沙漠古道", "pos": STATION_EXIT},
				{"id": "station_ledger", "name": "未送出的驿报", "pos": Vector2(835, 396)},
				{"id": "station_mark", "name": "柜脚下的刻痕", "pos": Vector2(404, 360)},
			]
		"field", "desert_deep":
			var scene: String = g.scene_id
			g.obstacles.assign(load_valley(scene))
			valley_rocks = OUTCROPS[scene]
			if scene == "field":
				g.actors = [
					{"id": "field_to_road", "name": "返回沙漠古道", "pos": FIELD_GATE},
					{"id": "field_to_deep", "name": "前往沙漠深处", "pos": FIELD_EAST},
				]
			else:
				g.actors = [
					{"id": "deep_to_field", "name": "返回塞外浅层", "pos": DEEP_WEST},
					{"id": "field_mine", "name": "矿洞入口", "pos": MINE_APPROACH},
					{"id": "field_south", "name": "南侧岔口", "pos": SOUTH_EXIT},
				]
				if not g.flags.has("field_plants"):
					g.flags["field_plants"] = [{"pos": [3040, 1500], "taken": false}]
				for i in range(g.flags.field_plants.size()):
					var herb: Dictionary = g.flags.field_plants[i]
					if not herb.taken:
						var position := Vector2(herb.pos[0], herb.pos[1])
						g.actors.append({"id":"field_herb_"+str(i),"name":"少量野生草药","pos":nearest_field_ground(g, position)})

func camera_target(g: Node) -> Vector2:
	var size: Vector2=SIZES[g.scene_id]
	var focus: Vector2=g.player
	if g.scene_id=="barracks":
		# Fixed camera once indoors; courtyard continues to follow the player.
		for room in [Rect2(240,280,610,535),Rect2(240,945,600,430),Rect2(1095,950,625,425)]:
			if room.has_point(g.player): focus=room.get_center()
	return Vector2(clampf(focus.x-640,0,size.x-1280),clampf(focus.y-400,0,size.y-800))
func begin_training(g: Node) -> void:
	if not g.recruitment.ready(g): g.recruitment.show_gear_guide(g); return
	if g.flags.get("training_active",false) or g.flags.get("training_done",false): return
	g.flags["training_active"]=true
	g.flags["training_kills"]=0
	g.recruitment.configure_training(g,true)
	g.story_events.record(g,"韩守义留守关内。出关实战：先练攻击，再练避让与反击")
	g.change_scene("desert_road", ROAD_WEST + Vector2(125, 0))
	g.update_hud(); g.mark_dirty()
func on_kill(g: Node) -> void:
	if not g.flags.get("training_active",false) or g.step!=8: return
	var count: int=mini(3,int(g.flags.get("training_kills",0))+1)
	g.flags["training_kills"]=count
	var lines: Array=[
		[["陆承安","第一只倒了。先看清冲撞方向，再找机会回手。"]],
		[["陆承安","第二只。还有一只，等它冲过去停稳了再打。"]],
		[["陆承安","三只都清了。拾好东西，沿西边的路回关向韩叔报数。"]]]
	if count==3:
		g.flags["training_active"]=false
		g.flags["training_done"]=true
		g.relationships.reward_once("main_training",{"scout":3.0},g)
		g.flags["escort_return"]=true
		g.show_dialog(lines[2],func(): g.advance(8))
	else: g.show_dialog(lines[count-1])
	g.update_hud(); g.mark_dirty()
func draw_herbs(g: Node) -> void:
	for a in g.actors:
		if str(a.id).begins_with("field_herb_"):
			preload("res://item_art.gd").draw(g, "基础草药", Rect2(a.pos - Vector2(15, 23), Vector2(30, 27)), false)
