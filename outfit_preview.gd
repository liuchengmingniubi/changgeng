extends Control

const ItemArt = preload("res://item_art.gd")
const Catalog = preload("res://craft_catalog.gd")
const Model = preload("res://wardrobe_model.gd")
const SETS := {
	"布衣": [],
	"旧铁甲": ["破旧铁甲"],
	"甲壳套装": ["甲壳盔","甲壳护甲","甲壳护腿"],
	"蝎壳套装": ["蝎壳盔","蝎壳护甲","蝎壳护腿"],
	"厚甲套装": ["厚甲盔","厚甲护甲","厚甲护腿"],
	"岩鳞套装": ["岩鳞盔","岩鳞护甲","岩鳞护腿"],
}
var base_texture: Texture2D
var base_region: Rect2
var base_grip := Vector2(0.18, 0.76)
var base_sole := 0.0
var base_scale := 0.0
var outfit := "布衣"
var weapon := ""
var model := Model.new()

func _draw() -> void:
	var center := Vector2(size.x * 0.53, size.y * 0.5)
	draw_rect(Rect2(Vector2.ZERO, size), Color("edb975"))
	draw_rect(Rect2(Vector2(7, 7), size - Vector2(14, 14)), Color("9d5a2b"), false, 1.0)
	draw_circle(center + Vector2(8, -5), minf(size.x, size.y) * 0.36, Color("ffe2a8"))
	if base_texture == null or not base_region.has_area():
		return
	var h := minf(size.y-26.0,360.0)
	var zoom := h/100.0
	var pixel_scale := base_scale if base_scale > 0.0 else 100.0/base_region.size.y
	var sole := base_sole if base_sole > 0.0 else base_region.size.y
	var dimensions := base_region.size*pixel_scale
	var figure := Rect2(Vector2(-dimensions.x*0.5,-sole*pixel_scale),dimensions)
	var foot := center+Vector2(0,44.0*zoom)
	var worn: Dictionary = {}
	for item in SETS.get(outfit,[]):
		worn[Catalog.ARMOR[item].slot] = item
	model.set_equipment(worn)
	draw_set_transform(foot,0,Vector2.ONE*zoom)
	if model.has_model():
		model.draw_walk(self,base_texture,figure,base_region,Vector2.ZERO,0,1,false)
	else:
		draw_texture_rect_region(base_texture,figure,base_region)
	var local_grip := figure.position+figure.size*base_grip
	draw_set_transform(Vector2.ZERO)
	if Catalog.WEAPONS.has(weapon):
		var kind: String = Catalog.WEAPONS[weapon].kind
		var angle := -2.37 if kind == "战锤" else -2.08
		ItemArt.draw_swing(self,weapon,kind,foot+local_grip*zoom,angle,zoom*0.70)
