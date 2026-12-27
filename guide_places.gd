extends RefCounted

const Layout = preload("res://world_layout.gd")
const Leisure = preload("res://village_leisure.gd")
const Market = preload("res://village_market.gd")
const Interiors = preload("res://npc_interiors.gd")
const REGIONS := {
	"village":["东沙村","从村东的石板大道前往东沙关。北市在大街北侧，公共农田在西南。"],
	"wall":["东沙关","西门通东沙村，东门出关。营内可找裴肃、韩守义，或查看失踪名单。"],
	"barracks":["食宿院","从关门营地进入。院内有军医、饭桌和床铺，北门返回营地。"],
	"desert_road":["沙漠古道","沿古道向东可到浅层沙地，向西回关。废弃驿站在路北。"],
	"road_station":["废弃驿站","从古道北侧的驿站门口进入，原路返回古道。"],
	"field":["浅层沙地","西面是返程的古道，东面通往沙漠深处。出发前记得备好食物和药水。"],
	"desert_deep":["沙漠深处","从浅层沙地东侧进入。向西返回，先认清退路，再继续探查。"]
}

# Points and footprints use the village artwork's base coordinates.
static func site(title: String,at: Vector2,bounds: Rect2,kind: String,note: String,short_name: String="") -> Dictionary:
	return {"title":title,"at":at,"bounds":bounds,"kind":kind,"note":note,"label":short_name}

static func house_id(index: int) -> String:
	return "house_"+str(index)

static func places(g: Node=null) -> Dictionary:
	var houses: Array=load("res://main.gd").HOUSE_DATA
	var result:={}
	var labels:={0:"陆家",6:"村长家",8:"客栈",9:"商铺",10:"铁匠铺",11:"制革坊",14:"医馆"}
	for i in range(houses.size()):
		var rect:=Layout.house_footprint(i,houses[i][1])
		var at:=Layout.Architecture.zhao_porch(rect) if i==4 else Layout.base_door(i)
		var data:=site(houses[i][0],at,rect,"民居","走到门前按 F 查看。",labels.get(i,""))
		if i==0:
			data.title="陆家旧宅"
			data.note="屋里可以休息、整理储物箱和合成物品。田地与水井都在门外。"
		elif Interiors.WORKSHOPS.has(i):
			data.title=Interiors.WORKSHOPS[i].name
			data.kind="作坊"
			data.note="从门前进入，查看作坊陈设。"
		elif g:
			for id in g.npc_life.PEOPLE:
				var person: Dictionary=g.npc_life.PEOPLE[id]
				if person.get("house",-1)!=i: continue
				data.person=id
				data.kind=person.job
				var open: bool=g.house_access(i).has("room")
				data.note="%s   ·   %s\n%s" % [person.name,"可进门" if open else "已打烊",person.hours]
				if id=="farmer": data.note="清早到公共农田找周满仓，十点后到磨坊找他。"
		data.door_name=houses[i][0]
		result[house_id(i)]=data
	var vendors:=PackedStringArray()
	for i in range(3 if g else 0):
		var vendor:=Market.vendor(g,"stall_"+str(i))
		vendors.append("%s的%s摊" % [vendor.name,vendor.shop])
	result.market=site("村北市集",Leisure.MARKET.get_center(),Leisure.MARKET,"开市中" if g and Market.open(g) else "已收摊","每日 07:00 – 18:00\n本季有"+"、".join(vendors)+"。","北市")
	result.mill=site("周家磨坊",preload("res://cooking.gd").MILL_POS/Layout.SCALE,Layout.MILL_RECT,"磨面","每日 10:00 – 16:30\n找周满仓把沙麦磨成面粉。","磨坊")
	result.mill.person="farmer"
	result.fields=site("公共农田",Vector2(486,1426),Layout.PUBLIC_FIELD,"田地","东侧留有入口。周满仓清早通常在这里劳作，磨坊就在田地南边。","农田")
	result.board=site("中心广场",preload("res://commissions.gd").BOARD_POS/Layout.SCALE,Layout.PLAZA,"委托与悬赏","去广场的公告栏查看委托、交付物资和领取报酬。","公告栏")
	result.chess=site("棋席",Leisure.BOARD_COURT.get_center(),Leisure.BOARD_COURT,"围棋和象棋","棋桌在北市摊位的后面。")
	result.pitch=site("蹴鞠场",Vector2(1888,751),Leisure.PITCH,"蹴鞠","走到中圈按 F 练习，也可以从南门开始。")
	result.range=site("射箭场",Leisure.LINE,Leisure.RANGE_AREA,"射箭","站上白线按 F 开始三箭试射。","靶场")
	result.well=site("门前石井",Layout.WELL_POINT,Layout.WELL_BASE,"取水","靠近井台按 F 补满灌溉用水。")
	result.gate=site("东沙关方向",Vector2(2720,940),Rect2(2640,828,202,228),"村东出口","沿大路向东。"+("先向田敬修告别，再动身去长城。" if g and g.step<7 else "从这里前往长城驻军营地。"),"东门")
	for i in range(preload("res://village_quarters.gd").PIERS.size()):
		var pier: Array=preload("res://village_quarters.gd").PIERS[i]
		result["fish_"+str(i)]=site(pier[0],pier[1],Rect2(pier[1]-Vector2(56,30),Vector2(88,60)),"垂钓","在木台按 F 借竿，长按空格抛线。","钓台")
	return result

static func doorway(g: Node,scene: String) -> String:
	if scene=="home": return house_id(0)
	if scene=="mill": return "mill"
	var resident:=Interiors.room_id(scene)
	for index in Interiors.WORKSHOPS:
		if Interiors.WORKSHOPS[index].id==resident: return house_id(index)
	var person: Dictionary=g.npc_life.PEOPLE.get(resident,{})
	return house_id(person.house) if person.has("house") else ""

static func region(scene: String) -> String:
	return scene if REGIONS.has(scene) else "village"

static func location(g: Node,scene: String) -> String:
	if REGIONS.has(scene): return REGIONS[scene][0]
	if scene=="mill": return "周家磨坊"
	var room:=Interiors.room_id(scene)
	if room=="home": return "陆家旧宅"
	for index in Interiors.WORKSHOPS:
		if Interiors.WORKSHOPS[index].id==room: return Interiors.WORKSHOPS[index].name
	var person: Dictionary=g.npc_life.PEOPLE.get(room,{})
	return g.HOUSE_DATA[person.house][0] if person.has("house") else "村中"

static func route_note(g: Node,scene: String) -> String:
	match scene:
		"wall","barracks":
			if g.step<7: return "先办妥村中的事，再向田敬修告别。"
		"desert_road","road_station","field","desert_deep":
			if g.step<11 and not g.flags.get("training_active",false): return "先在关口报到，等韩守义安排出关。"
			if scene=="desert_deep" and (g.step<11 or g.flags.get("training_active",false)): return "完成训练和报到后再进深处。"
	return ""
