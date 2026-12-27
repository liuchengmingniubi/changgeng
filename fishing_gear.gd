extends RefCounted
## V0.33 自制钓具：鱼竿与鱼饵的数据、制作和选择逻辑。
## 物品本体仍存放在 g.inventory 中；当前选用的竿/饵记录在 g.flags。

const ROD_ORDER := ["短竹手竿", "皮缠韧竿", "蝎尾远投竿", "岩鳞硬竿", "金背名匠竿"]
const BAIT_ORDER := ["麦糠团", "草虫团", "酒香谷饵"]

## 每款鱼竿的五项属性，单位均为百分比。界面可直接显示为整数。
## reel 收线（收线速度） / calm 控线（压住张力上涨） / reach 远投（抛投距离加成）
## lure 引鱼（提高稀有鱼权重） / save 省饵（抛竿后有机会不消耗鱼饵）
const STATS := {
	"短竹手竿": {"reel": 8, "calm": 10, "reach": 12, "lure": 0, "save": 0},
	"皮缠韧竿": {"reel": 15, "calm": 26, "reach": 15, "lure": 4, "save": 5},
	"蝎尾远投竿": {"reel": 12, "calm": 15, "reach": 42, "lure": 8, "save": 6},
	"岩鳞硬竿": {"reel": 32, "calm": 26, "reach": 22, "lure": 6, "save": 10},
	"金背名匠竿": {"reel": 45, "calm": 40, "reach": 50, "lure": 20, "save": 18},
}

## materials 中的材料都可以从现有种植、制作、怪物掉落和委托奖励获得。
const RECIPES := {
	"短竹手竿": {"materials": {"铜锭": 1, "粗布": 1}, "fee": 3, "count": 1},
	"皮缠韧竿": {"materials": {"皮革": 1, "粗布": 2, "铜锭": 1}, "fee": 6, "count": 1},
	"蝎尾远投竿": {"materials": {"蝎尾": 1, "蝎壳": 2, "粗布": 1}, "fee": 12, "count": 1},
	"岩鳞硬竿": {"materials": {"岩鳞": 2, "厚甲片": 1, "皮革": 1}, "fee": 18, "count": 1},
	"金背名匠竿": {"materials": {"黄金": 1, "白银": 1, "蝠翼": 2, "皮革": 1}, "fee": 36, "count": 1},
	"麦糠团": {"materials": {"沙麦": 1}, "fee": 0, "count": 2},
	"草虫团": {"materials": {"沙麦": 1, "基础草药": 1}, "fee": 0, "count": 2},
	"酒香谷饵": {"materials": {"沙麦": 2, "甘草": 1}, "fee": 0, "count": 2},
}

const BAITS := {
	"麦糠团": {"price": 2, "sell": 1, "desc": "炒麦麸揉成，雾化快、招小鱼，最省钱的入门饵。", "hint": "银沙鲫更爱咬钩"},
	"草虫团": {"price": 6, "sell": 3, "desc": "青草与麦粉揉成的虫团，清苦气息引得鲤鳅靠近。", "hint": "青鳞鲤、石斑鳅、月牙鲶"},
	"酒香谷饵": {"price": 14, "sell": 7, "desc": "甘草酒香浸透谷粒，稀有的鱼儿也会闻香而来。", "hint": "月牙鲶、赤尾鳟、金背鲤"},
}

## 商铺对玩家出售的标价；制作通常更省。
const BUY := {
	"短竹手竿": 48, "皮缠韧竿": 96, "蝎尾远投竿": 168, "岩鳞硬竿": 248, "金背名匠竿": 680,
	"麦糠团": 2, "草虫团": 6, "酒香谷饵": 14,
}

## 康裕回收钓具的价格（都低于制作成本，避免低买高卖）。
const SELL := {
	"短竹手竿": 24, "皮缠韧竿": 45, "蝎尾远投竿": 80, "岩鳞硬竿": 120, "金背名匠竿": 300,
	"麦糠团": 1, "草虫团": 3, "酒香谷饵": 7,
}

const BAG_CAP := 42

static func has_item(item: String) -> bool:
	return STATS.has(item) or BAITS.has(item)

static func is_rod(item: String) -> bool:
	return STATS.has(item)

static func is_bait(item: String) -> bool:
	return BAITS.has(item)

static func stats(item: String) -> Dictionary:
	var s: Dictionary = STATS.get(item, {})
	return {"reel": int(s.get("reel", 0)), "calm": int(s.get("calm", 0)), "reach": int(s.get("reach", 0)), "lure": int(s.get("lure", 0)), "save": int(s.get("save", 0))}

static func stats_text(item: String) -> String:
	if not STATS.has(item):
		return ""
	var s: Dictionary = STATS[item]
	return "收线 +%d%%  控线 +%d%%  远投 +%d%%  引鱼 +%d%%  省饵 +%d%%" % [int(s.reel), int(s.calm), int(s.reach), int(s.lure), int(s.save)]

static func buy_price(item: String) -> int:
	return int(BUY.get(item, 0))

static func sell_price(item: String) -> int:
	return int(SELL.get(item, 0))

static func recipe(item: String) -> Dictionary:
	return RECIPES.get(item, {})

static func bag_used(g: Node) -> int:
	var used := 0
	for item in g.inventory:
		# 与 equipment.count_items / bag_stacks 一致：图鉴、典籍等《藏书》不占行囊格。
		if int(g.inventory[item]) > 0 and not str(item).begins_with("《"):
			used += 1
	return used

static func active_rod(g: Node) -> String:
	var chosen := str(g.flags.get("fishing_rod", ""))
	if STATS.has(chosen) and int(g.inventory.get(chosen, 0)) > 0:
		return chosen
	for item in ROD_ORDER:
		if int(g.inventory.get(item, 0)) > 0:
			return item
	return ""

static func active_bait(g: Node) -> String:
	var chosen := str(g.flags.get("fishing_bait", ""))
	if BAITS.has(chosen) and int(g.inventory.get(chosen, 0)) > 0:
		return chosen
	for item in BAIT_ORDER:
		if int(g.inventory.get(item, 0)) > 0:
			return item
	return ""

## 打开钓鱼界面或读档后调用：把旧存档/外部授予的钓具同步到当前选择。
static func ensure_save(g: Node) -> void:
	var rod := active_rod(g)
	if str(g.flags.get("fishing_rod", "")) != rod:
		g.flags["fishing_rod"] = rod
	var bait := active_bait(g)
	if str(g.flags.get("fishing_bait", "")) != bait:
		g.flags["fishing_bait"] = bait

static func cycle_rod(g: Node, direction: int = 1) -> String:
	var owned: Array[String] = []
	for item in ROD_ORDER:
		if int(g.inventory.get(item, 0)) > 0:
			owned.append(item)
	if owned.is_empty():
		g.flags["fishing_rod"] = ""
		return ""
	var current := active_rod(g)
	var at := owned.find(current)
	var next := owned[0] if at < 0 else owned[posmod(at + direction, owned.size())]
	g.flags["fishing_rod"] = next
	return next

static func cycle_bait(g: Node, direction: int = 1) -> String:
	var owned: Array[String] = []
	for item in BAIT_ORDER:
		if int(g.inventory.get(item, 0)) > 0:
			owned.append(item)
	if owned.is_empty():
		g.flags["fishing_bait"] = ""
		return ""
	var current := active_bait(g)
	var at := owned.find(current)
	var next := owned[0] if at < 0 else owned[posmod(at + direction, owned.size())]
	g.flags["fishing_bait"] = next
	return next

## 抛竿后消耗一枚当前鱼饵；返回是否确实扣除。
static func consume_bait(g: Node, item: String) -> bool:
	var count := int(g.inventory.get(item, 0))
	if count <= 0:
		return false
	if count == 1:
		g.inventory.erase(item)
	else:
		g.inventory[item] = count - 1
	if active_bait(g) != item:
		g.flags["fishing_bait"] = active_bait(g)
	return true

static func can_craft(g: Node, item: String) -> Dictionary:
	if not RECIPES.has(item):
		return {"ok": false, "msg": "没有这张渔具图样"}
	var r: Dictionary = RECIPES[item]
	var mats: Dictionary = r.materials
	var missing: Array[String] = []
	for mat in mats:
		if int(g.inventory.get(mat, 0)) < int(mats[mat]):
			missing.append(mat)
	if not missing.is_empty():
		return {"ok": false, "msg": "材料不足：" + "、".join(missing)}
	var fee := int(r.fee)
	if int(g.coins) < fee:
		return {"ok": false, "msg": "工钱不足，还差%d文" % (fee - int(g.coins))}
	if int(g.inventory.get(item, 0)) <= 0 and bag_used(g) >= BAG_CAP:
		return {"ok": false, "msg": "背包已满，请先整理物品"}
	return {"ok": true, "msg": ""}

static func craft(g: Node, item: String) -> Dictionary:
	var check := can_craft(g, item)
	if not bool(check.ok):
		return check
	var r: Dictionary = RECIPES[item]
	var mats: Dictionary = r.materials
	var fee := int(r.fee)
	if fee > 0:
		g.change_coins(-fee, "渔具工钱·" + item)
	for mat in mats:
		var left := int(g.inventory.get(mat, 0)) - int(mats[mat])
		if left > 0:
			g.inventory[mat] = left
		else:
			g.inventory.erase(mat)
	var count := int(r.count)
	g.inventory[item] = int(g.inventory.get(item, 0)) + count
	if STATS.has(item):
		g.flags["fishing_rod"] = item
	elif BAITS.has(item):
		g.flags["fishing_bait"] = item
	return {"ok": true, "msg": "制作获得 %s ×%d" % [item, count], "item": item, "count": count}

## 给界面和测试用的一份完整说明。
static func description(item: String) -> String:
	if STATS.has(item):
		var extra := ""
		if item == "短竹手竿":
			extra = "铜箍竹节，轻巧顺手，是新手的第一根竿。"
		elif item == "皮缠韧竿":
			extra = "皮革缠柄，遇鱼挣扎时更稳，久钓省力。"
		elif item == "蝎尾远投竿":
			extra = "以沙蝎尾节作梢，弹力足，可将钩饵送到更远的深水。"
		elif item == "岩鳞硬竿":
			extra = "岩鳞拼护竿身，专克喜欢打转的大家伙。"
		else:
			extra = "东沙名匠封山之作，金背为饰，诸般顺手。"
		return "%s\n%s\n%s" % [stats_text(item), extra, _recipe_hint(item)]
	if BAITS.has(item):
		var b: Dictionary = BAITS[item]
		return "%s\n%s\n%s" % [str(b.desc), "偏好：" + str(b.hint), _recipe_hint(item)]
	return ""

static func _recipe_hint(item: String) -> String:
	var r: Dictionary = RECIPES.get(item, {})
	if r.is_empty():
		return ""
	var parts: Array[String] = []
	for mat in r.materials:
		parts.append("%s×%d" % [mat, int(r.materials[mat])])
	var fee := int(r.fee)
	var cost := "工钱%d文" % fee if fee > 0 else "不需工钱"
	return "自制：%s，%s，得%d件。康裕售价%d文，回收%d文。" % ["、".join(parts), cost, int(r.count), buy_price(item), sell_price(item)]
