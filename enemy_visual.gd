extends RefCounted

const ATLAS := "res://assets/art/frontier_v1/enemies.png"
const WOLF := "res://assets/art/frontier_v1/wolf.png"
const Walk = preload("res://enemy_walk.gd")
# World width and source pivot keep every sprite planted on its combat position.
const CELLS := {
	"甲壳虫": [Rect2(80,167,334,228), Vector2(0.49,0.91), 65.0],
	"厚甲甲壳虫": [Rect2(557,127,429,284), Vector2(0.53,0.90), 86.0],
	"沙蝎": [Rect2(1080,80,407,349), Vector2(0.48,0.90), 88.0],
	"蝙蝠": [Rect2(36,617,429,267), Vector2(0.54,0.73), 83.0],
	"蝙蝠合翼": [Rect2(1130,664,294,260), Vector2(0.56,0.42), 57.0],
	"岩背蜥": [Rect2(532,657,467,239), Vector2(0.54,0.86), 115.0],
	"荒漠狼": [Rect2(292,185,1125,494), Vector2(0.57,0.96), 146.0],
}
const ELITE_TINT := {
	"铁背甲壳虫": Color("d4dfe4"), "噬粮甲壳虫": Color("ffca91"),
	"断尾沙蝎": Color("dcbcb0"), "尖啸蝠": Color("ecc3db"),
	"黑翼蝠": Color("9a9bc0"), "裂鳞岩背蜥": Color("ffcbb8"),
}
var atlas: Texture2D
var wolf: Texture2D
var loaded := false
var walk := Walk.new()


func setup() -> void:
	if loaded:
		return
	loaded = true
	atlas = texture(ATLAS)
	wolf = texture(WOLF)

func texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path, "Texture2D"):
		return load(path)
	var source := Image.load_from_file(path)
	return ImageTexture.create_from_image(source) if source != null and not source.is_empty() else null

func draw(canvas: Node2D, enemy: Dictionary, species: String, elapsed: float) -> bool:
	setup()
	var material := wolf if species == "荒漠狼" else atlas
	if material == null:
		return false
	var state: String = enemy.state
	var airborne := species == "蝙蝠"
	var walking := not airborne and bool(enemy.get("walking", false)) and state in ["idle", "chase", "return"]
	var phase := elapsed * (11.0 if airborne else 8.0) + int(enemy.id) * 0.71
	var wing_folded := airborne and (state == "lunge" or sin(phase) < -0.1)
	var cell: Array = CELLS.get("蝙蝠合翼" if wing_folded else species, CELLS["甲壳虫"])
	var region: Rect2 = cell[0]
	var pivot: Vector2 = cell[1]
	var elite := enemy.has("warrant_uid")
	var width := float(cell[2]) * (1.16 if elite else 1.0)
	var size := Vector2(width, width / region.size.aspect())
	var forward: Vector2 = enemy.facing
	if walking:
		forward = enemy.get("walk_direction", forward)
	if forward.length_squared() < 0.01:
		forward = Vector2.RIGHT
	var facing_left := bool(enemy.get("art_left", true))
	if absf(forward.x) > 0.18:
		facing_left = forward.x < 0
	var sign_x := -1.0 if facing_left else 1.0
	var at: Vector2 = enemy.pos
	var lift := 31.0 + sin(phase * 0.48) * 4.0 if airborne else 0.0
	var stretch := Vector2.ONE
	var tilt := 0.10 * forward.y * sign_x
	var claw: bool = species == "荒漠狼" and enemy.get("attack_style", "rush") == "claw"
	if airborne and (state == "chase" or state == "return"):
		lift += 2.0 + sin(phase * 1.7) * 2.0
		tilt += sin(phase * 1.7) * 0.04
	if state == "windup":
		stretch = Vector2(1.05, 0.86) if species != "沙蝎" else Vector2(0.92, 1.10)
		if claw:
			stretch = Vector2(0.96, 1.09)
			tilt -= 0.11 * sign_x
	elif state == "lunge":
		stretch = Vector2(1.11, 0.90)
		at += forward * (12.0 if species == "沙蝎" else 3.0)
		if claw:
			stretch = Vector2(1.13, 1.02)
			tilt += 0.17 * sign_x
		if airborne: lift *= 0.62
	var tint: Color = ELITE_TINT.get(enemy.kind, Color.WHITE)
	if enemy.hurt > 0:
		tint = tint.lightened(0.40)
	if state == "windup":
		tint *= Color("ffdfb7")
	canvas.draw_set_transform(at - Vector2(0, lift), tilt, Vector2(sign_x * stretch.x, stretch.y))
	var pose: ArrayMesh = null
	if walking:
		pose = walk.frame(species, region, pivot, material.get_size(), float(enemy.get("walk_distance", 0.0)))
	if pose == null:
		canvas.draw_texture_rect_region(material, Rect2(-size * pivot, size), region, tint)
	else:
		var scale_to_world := Transform2D(Vector2(width, 0), Vector2(0, width), Vector2.ZERO)
		canvas.draw_mesh(pose, material, scale_to_world, tint)
	canvas.draw_set_transform(Vector2.ZERO)
	return true
