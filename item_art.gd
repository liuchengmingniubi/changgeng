extends RefCounted
const CraftCatalog = preload("res://craft_catalog.gd")
const PreviewArt = preload("res://item_preview_art.gd")
static var texture: Texture2D
static var dimensions:=Vector2.ZERO
static var spear_textures: Dictionary = {}
const SPEAR_GRIP := Vector2(37, 12)
const SPEAR_TIP := 121.0
const SPEAR_WORLD_SCALE := 0.83
const SPEAR_CARRY := [1.02, -2.42, -0.73, -1.94]
const SPEAR_TINTS := {"军用铁枪": "#a84c36", "蝎尾长枪": "#bd843c", "蝠翼长枪": "#697f8c"}
const SPEAR_ART := """<svg xmlns="http://www.w3.org/2000/svg" width="160" height="24" viewBox="0 0 160 24">
<path fill="#322820" d="M2 9h125v6H2z"/>
<path fill="#845333" d="M7 10h115v4H7z"/>
<path fill="#c2925e" d="M8 10h112v1H8z"/>
<path fill="#46352b" d="M2 8h7v8H2zM26 8h23v8H26z"/>
<path fill="#a98761" d="M3 9h4v2H3zM27 9h21v1H27z"/>
<path fill="#bfa080" d="M28 10h2v4h-2zm5 0h2v4h-2zm5 0h2v4h-2zm5 0h2v4h-2z"/>
<path fill="#322d27" d="M107 7h21v10h-21z"/>
<path fill="%s" d="M109 8h10v8h-10z"/>
<path fill="#c7a97e" d="M119 8h5v2h-5z"/>
%s
</svg>"""
const SPEAR_HEADS := {
	"军用铁枪": """
<path fill="#2b3336" d="M123 5l11-2 24 9-24 9-11-2 3-7z"/>
<path fill="#839699" d="M126 7l8-2 21 7-22 7-7-2 2-5z"/>
<path fill="#d7e3dc" d="M126 7l8-2 21 7-26-1z"/>
<path fill="#f0ead4" d="M134 6l17 5-19-3z"/>
<path fill="#566971" d="M128 12h24l-19 7-7-2z"/>
""",
	"蝎尾长枪": """
<path fill="#463321" d="M121 6l10 2 8-6 12 1 7 7-9 1-6 5-7 4-13-3 4-6z"/>
<path fill="#b47b3a" d="M124 8l8 2 8-6 10 1 5 4-7 1-6 5-7 3-9-2 3-5z"/>
<path fill="#e4bb70" d="M132 10l8-6 10 1 5 4-9-2-7 5z"/>
<path fill="#71502f" d="M127 14l9 1 8-4-3 5-6 2-9-2z"/>
""",
	"蝠翼长枪": """
<path fill="#272e37" d="M122 5l11 3 6-7 19 11-19 11-6-7-11 3 5-7z"/>
<path fill="#758b9a" d="M125 7l9 3 6-7 15 9-15 9-6-7-9 3 4-5z"/>
<path fill="#c4d5dc" d="M134 11l6-8 15 9-15-5z"/>
<path fill="#465764" d="M134 13l6 8 15-9-15 5z"/>
""",
}
const NAMES=["军用旧铁剑","甲锋剑","岩鳞剑","军用铁枪","蝎尾长枪","蝠翼长枪","军用铁锤","厚甲锤","岩背重锤","破旧铁甲","甲壳盔","甲壳护甲","甲壳护腿","蝎壳盔","蝎壳护甲","蝎壳护腿","厚甲盔","厚甲护甲","厚甲护腿","岩鳞盔","岩鳞护甲","岩鳞护腿","手套","鞋靴","腰带","项链","戒指","手环","铁锭","铜锭","白银","黄金","兽皮","皮革","粗布","甲壳","厚甲片","蝎壳","蝎尾","岩鳞","蝠牙","蝠翼","基础草药","甘草","清心草","回血药水","面粉","馒头","面条","草药饼","沙麦","初始种子","药草种子","稀有种子","肥料","制作书","锄头","斧子","镐子","父母遗书","军籍腰牌","项链模具","戒指模具","手环模具"]
# Handle positions measured within the individual atlas cells.
const HANDLE_GRIPS := {
	"军用旧铁剑": Vector2(0.28, 0.80),
	"甲锋剑": Vector2(0.23, 0.82),
	"岩鳞剑": Vector2(0.23, 0.82),
	"军用铁锤": Vector2(0.25, 0.76),
	"厚甲锤": Vector2(0.24, 0.78),
	"岩背重锤": Vector2(0.24, 0.76),
	"锄头": Vector2(0.61, 0.36),
	"斧子": Vector2(0.265, 0.61),
	"镐子": Vector2(0.34, 0.61),
}
const HAMMER_HEADS := {
	"军用铁锤": Vector2(0.53, 0.37),
	"厚甲锤": Vector2(0.54, 0.39),
	"岩背重锤": Vector2(0.56, 0.38),
}
const SWING_SHAPES := {
	"剑": [48.0, -46.0],
	"战锤": [65.0, -57.0],
	"镐子": [46.0, -61.0],
	"斧子": [46.0, -48.0],
	"锄头": [44.0, 131.0],
}
static func setup() -> void:
	if texture!=null: return
	var source:=Image.new()
	if source.load("res://assets/art/items_v26.png")==OK: texture=ImageTexture.create_from_image(source); dimensions=Vector2(source.get_size())
static func index_for(item: String) -> int:
	if NAMES.has(item): return NAMES.find(item)
	if item.contains("模具"): return 61+(1 if item.contains("戒指") else (2 if item.contains("手环") else 0))
	if item.contains("制作书") or item.contains("大全"): return 55
	for pair in [["手套",22],["鞋靴",23],["靴",23],["腰带",24],["项链",25],["石坠",25],["戒",26],["手环",27],["种子",51],["草",42],["面",46],["绳",33],["衬带",33],["信",59],["遗物",59],["旧军扣",60],["药",45],["皮",33],["布",34],["麦",50],["铁",28],["壳",35],["鳞",39],["瓶",45],["水",45]]:
		if item.contains(pair[0]): return pair[1]
	return 55
static func draw(canvas: Node,item: String,area: Rect2,show_seal: bool = true) -> void:
	if preload("res://fishing_art.gd").draw_item(canvas,item,area):
		return
	if preload("res://fish_art.gd").COLORS.has(item):
		preload("res://fish_art.gd").paint(canvas,item,area.get_center(),minf(area.size.x,area.size.y)/55.0)
		return
	if item=="河鲜饼":
		draw(canvas,"草药饼",area,show_seal)
		preload("res://fish_art.gd").paint(canvas,"银沙鲫",area.get_center(),area.size.x/94.0)
		return
	if PreviewArt.draw_extra(canvas, item, area):
		return
	if item == "清水":
		draw_water(canvas, area)
		return
	if SPEAR_TINTS.has(item):
		var size := minf(area.size.x, area.size.y) / 131.0
		var tilt := -PI * 0.25
		var shift := (Vector2(80, 12) - SPEAR_GRIP).rotated(tilt) * size
		draw_spear(canvas, item, area.get_center() - shift, tilt, size)
		return
	setup()
	if texture==null: return
	var index:=index_for(item); var col:=index%8; var row:=index/8
	var from:=Vector2(round(col*dimensions.x/8),round(row*dimensions.y/8))
	var end:=Vector2(round((col+1)*dimensions.x/8),round((row+1)*dimensions.y/8))
	canvas.draw_texture_rect_region(texture,area,Rect2(from,end-from),Color("bca78c") if item.begins_with("破旧皮革") else Color.WHITE)
	# A material-family base remains recognizable while books/equipment variants get their own seal.
	if show_seal and not NAMES.has(item):
		var key:=posmod(hash(item),5); var colors=["ba9458","719b85","b88763","9c9b69","d2bf83"]
		canvas.draw_rect(Rect2(area.end-Vector2(10,10),Vector2(8,8)),Color(colors[key]))
		canvas.draw_rect(Rect2(area.end-Vector2(8,8),Vector2(4,4)),Color("eff0cc"),false,1)

static func draw_water(canvas: Node, area: Rect2) -> void:
	var size := minf(area.size.x, area.size.y)
	var at := area.get_center() - Vector2.ONE * size * 0.5
	var pixel := size / 32.0
	var transform := Transform2D(Vector2(pixel,0), Vector2(0,pixel), at)
	var shape := PackedVector2Array([Vector2(12,5),Vector2(20,5),Vector2(20,12),Vector2(24,15),Vector2(26,20),Vector2(25,25),Vector2(21,28),Vector2(11,28),Vector2(7,25),Vector2(6,20),Vector2(8,15),Vector2(12,12)])
	canvas.draw_colored_polygon(transform * shape, Color("293c3e"))
	var glass := PackedVector2Array([Vector2(14,7),Vector2(18,7),Vector2(18,13),Vector2(22,16),Vector2(24,20),Vector2(23,24),Vector2(20,26),Vector2(12,26),Vector2(9,24),Vector2(8,20),Vector2(10,16),Vector2(14,13)])
	canvas.draw_colored_polygon(transform * glass, Color("c6ded7"))
	var water := PackedVector2Array([Vector2(9,19),Vector2(14,18),Vector2(20,20),Vector2(23,19),Vector2(24,21),Vector2(22,25),Vector2(20,26),Vector2(12,26),Vector2(9,24),Vector2(8,21)])
	canvas.draw_colored_polygon(transform * water, Color("538e9e"))
	canvas.draw_rect(Rect2(at + Vector2(11,5) * pixel, Vector2(10,3) * pixel), Color("967550"))
	canvas.draw_rect(Rect2(at + Vector2(10,18) * pixel, Vector2(2,5) * pixel), Color("e4eee0"))

static func carry_heading(kind: String, direction: int) -> float:
	match kind:
		"长枪": return SPEAR_CARRY[direction]
		"剑": return deg_to_rad([143.0, 168.0, 53.0, -145.0][direction])
		"战锤": return deg_to_rad([-124.0, 158.0, 58.0, -145.0][direction])
	if not SWING_SHAPES.has(kind):
		return 0.0
	var carry: float = [-60.0, -50.0, 78.0, 8.0][direction]
	var heading := deg_to_rad(carry + float(SWING_SHAPES[kind][1]))
	if kind == "锄头":
		heading += PI
	return heading if direction == 2 else PI - heading

static func draw_in_hand(canvas: Node, item: String, hand: Vector2, direction: int, sway: float) -> void:
	if item in ["斧子","镐子"]:
		# Both tools point outwards. Mirror the atlas so the bit never swings under the boots.
		var sign_x := 1.0 if direction == 2 else -1.0
		var rotation := deg_to_rad(31.0 if direction in [1,2] else 24.0)
		if item == "镐子":
			rotation = deg_to_rad(64.0)
			sway *= 0.45
		canvas.draw_set_transform(hand,(rotation+sway)*sign_x,Vector2(sign_x,1))
		var extent := Vector2.ONE * (45.0 if item=="镐子" else 49.0)
		draw(canvas,item,Rect2(-HANDLE_GRIPS[item]*extent,extent),false)
		canvas.draw_set_transform(Vector2.ZERO)
		return
	var kind: String = CraftCatalog.WEAPONS.get(item, {}).get("kind", item)
	if SPEAR_TINTS.has(item) or SWING_SHAPES.has(kind):
		draw_swing(canvas, item, kind, hand, carry_heading(kind, direction) + sway)
		return
	var size := Vector2.ONE * 24.0
	canvas.draw_set_transform(hand, sway)
	draw(canvas, item, Rect2(-Vector2(0.5, 0.56) * size, size), false)
	canvas.draw_set_transform(Vector2.ZERO)

static func draw_swing(canvas: Node, item: String, kind: String, hand: Vector2, heading: float, scale_factor: float = 1.0) -> void:
	if kind == "长枪":
		draw_spear(canvas, item, hand, heading, SPEAR_WORLD_SCALE * scale_factor)
		return
	if not HANDLE_GRIPS.has(item) or not SWING_SHAPES.has(kind):
		return
	var shape: Array = SWING_SHAPES[kind]
	var size := Vector2.ONE * float(shape[0]) * scale_factor
	var grip: Vector2 = HANDLE_GRIPS[item]
	canvas.draw_set_transform(hand, heading - deg_to_rad(shape[1]))
	draw(canvas, item, Rect2(-grip * size, size), false)
	canvas.draw_set_transform(Vector2.ZERO)


static func hammer_head_offset(item: String, heading: float) -> Vector2:
	var head: Vector2 = HAMMER_HEADS[item]
	var grip: Vector2 = HANDLE_GRIPS[item]
	var shape: Array = SWING_SHAPES["战锤"]
	return (head - grip).rotated(heading - deg_to_rad(shape[1])) * float(shape[0])

# A drawn spear can be split at the palm so the tail passes behind the body.
# The two rectangles share the same transform and source edge.
static func draw_spear(canvas: Node, item: String, hand: Vector2, heading: float, scale_: float, half: int = 0) -> void:
	if not SPEAR_TINTS.has(item):
		return
	if not spear_textures.has(item):
		var source := Image.new()
		if source.load_svg_from_string(SPEAR_ART % [SPEAR_TINTS[item], SPEAR_HEADS[item]]) != OK:
			return
		spear_textures[item] = ImageTexture.create_from_image(source)
	var spear: Texture2D = spear_textures[item]
	var region := Rect2(Vector2.ZERO, spear.get_size())
	if half < 0:
		region.size.x = SPEAR_GRIP.x
	elif half > 0:
		region.position.x = SPEAR_GRIP.x
		region.size.x -= SPEAR_GRIP.x
	canvas.draw_set_transform(hand, heading)
	canvas.draw_texture_rect_region(spear, Rect2((region.position - SPEAR_GRIP) * scale_, region.size * scale_), region)
	canvas.draw_set_transform(Vector2.ZERO)
