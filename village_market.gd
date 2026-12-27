extends RefCounted

const DAYS := 28
const START := 7*60
const END := 18*60
const SEASONS := ["春","夏","秋","冬"]
const ROSTER := [
	{"name":"柳芽","shop":"苗圃","skin":"farmer","items":{"初始种子":8,"药草种子":12,"肥料":10}},
	{"name":"麦娘","shop":"面食","skin":"innkeeper","items":{"面粉":12,"馒头":16,"面条":22}},
	{"name":"胡七","shop":"杂货","skin":"merchant","items":{"粗布":4,"旧布腰带":22,"皮绳手环":36}},
	{"name":"阿蕊","shop":"草药","skin":"doctor","items":{"基础草药":12,"药草种子":12,"草药饼":32}},
	{"name":"石泉","shop":"凉面","skin":"farmer","items":{"沙麦":9,"面条":20,"面粉":13}},
	{"name":"沙伯","shop":"铜器","skin":"smith","items":{"铜锭":48,"赤铜戒":42,"粗布":4}},
	{"name":"谷丰","shop":"种粮","skin":"elder","items":{"沙麦":8,"初始种子":8,"肥料":9}},
	{"name":"枣娘","shop":"干粮","skin":"innkeeper","items":{"面粉":11,"草药饼":30,"馒头":15}},
	{"name":"马九","shop":"皮货","skin":"leather","items":{"兽皮":22,"皮革":36,"皮绳手环":35}},
	{"name":"白芷","shop":"药材","skin":"doctor","items":{"基础草药":14,"回血药水":40,"草药饼":35}},
	{"name":"高顺","shop":"热食","skin":"merchant","items":{"馒头":16,"面条":22,"沙麦":10}},
	{"name":"裘叔","shop":"冬装","skin":"leather","items":{"粗布":4,"兽皮":24,"旧布腰带":20}},
]

static func season(day: int) -> int:
	return posmod(floori(float(day-1)/DAYS),4)

static func open(g: Node) -> bool:
	return g.time_minutes >= START and g.time_minutes < END

static func vendor(g: Node, id: String) -> Dictionary:
	return ROSTER[season(g.farming.day)*3+int(id.trim_prefix("stall_"))]

static func title(g: Node, id: String) -> String:
	var data := vendor(g,id)
	return "%s市 · %s的%s摊" % [SEASONS[season(g.farming.day)],data.name,data.shop]

static func place(g: Node, layout: RefCounted) -> void:
	var index := 0
	for prop in layout.props:
		if prop.kind != "desert_decor" or prop.sprite not in ["awning","canopy"]: continue
		# Stand at the counter. The customer approaches between the two baskets.
		var id := "stall_"+str(index)
		var counter: Vector2 = prop.at*layout.SCALE
		g.actors.append({"id":id,"name":"北市摊位","pos":counter+Vector2(0,99),"counter":counter})
		index += 1

static func service_error(g: Node, id: String) -> String:
	if g.scene_id != "village" or not open(g): return "北市每日 07:00–18:00 开市"
	for a in g.actors:
		if a.id == id and g.player.distance_to(a.pos) < 68: return ""
	return "请走到摊位前交易"

static func stock(g: Node, id: String) -> Dictionary:
	var result := {}
	if not open(g) or id not in ["stall_0","stall_1","stall_2"]: return result
	var goods: Dictionary = vendor(g,id).items
	for key in goods:
		result[key] = {"price":goods[key],"level":1}
		if key in ["铜锭","兽皮"]:
			result[key].limit = 5 if key == "铜锭" else 16
	return result

static func draw(g: Node, a: Dictionary) -> void:
	var data := vendor(g,a.id)
	g.actor_visual.npc_art.draw_actor(g,data.skin,a.counter,0,false,0.0)
	var behind: Vector2 = g.player-a.counter
	if absf(behind.x)>100 or behind.y >= 0 or behind.y < -178:
		g.world_layout.tag(g,a.counter+Vector2(0,-108),data.name+" · "+data.shop,true)

static func show_roster(g: Node, id: String) -> void:
	g.clear_modal("北市 · 四季租摊簿")
	g.modal_body.add_child(g.label("每日 07:00–18:00 开市，每季 28 天。下列单价以文计。",16))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation",20)
	grid.add_theme_constant_override("v_separation",9)
	g.modal_body.add_child(grid)
	for heading in ["季节","摊位","摊主","商品与单价"]:
		grid.add_child(g.label(heading,16,"8e4b21"))
	for i in range(ROSTER.size()):
		var tenant: Dictionary = ROSTER[i]
		var products := PackedStringArray()
		for product in tenant.items:
			var display: String = "沙麦种子" if product=="初始种子" else product
			products.append("%s %d" % [display,tenant.items[product]])
		var current := season(g.farming.day) == i/3
		for field in [SEASONS[i/3],["西","中","东"][i%3],tenant.name,"　".join(products)]:
			grid.add_child(g.label(field,16,"aa421f" if current else "244b3d"))
	if open(g):
		g.modal_body.add_child(g.button("返回摊位",func(): g.commerce.show(g,id)))
	else:
		g.modal_body.add_child(g.button("合上摊簿",func(): g.modal.hide()))
