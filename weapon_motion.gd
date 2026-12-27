extends RefCounted

const HAMMER_LIFT := 0.36
const HAMMER_RELEASE := 0.53
const HAMMER_IMPACT := 0.69
const HAMMER_RECOVER := 0.77
const HAMMER_RADIUS := 34.0
const HAMMER_REACH := 52.0 + HAMMER_RADIUS
const SPEAR_AIM := 0.27
const SPEAR_EXTENDED := 0.42
const SPEAR_RETRACT := 0.55
const SWORD_CLIPS := ["sword", "sword_thrust", "sword_rise"]
const THRUST_HALF_WIDTH := 16.0

static func sword_clip(combo: int) -> String:
	return SWORD_CLIPS[clampi(combo,1,3)-1]

static func hit_window(kind: String, combo: int = 1) -> Vector2:
	match kind:
		"剑":
			match sword_clip(combo):
				"sword_thrust": return Vector2(0.36,0.54)
				"sword_rise": return Vector2(0.36,0.51)
				_: return Vector2(0.28,0.54)
		"长枪": return Vector2(SPEAR_EXTENDED, SPEAR_RETRACT)
		"战锤": return Vector2(HAMMER_IMPACT, HAMMER_IMPACT)
		_: return Vector2(0.22, 0.68)

static func impact_center(origin: Vector2, facing: Vector2, weapon: Dictionary) -> Vector2:
	return origin + facing * (float(weapon.get("reach", HAMMER_REACH)) - HAMMER_RADIUS)

static func contains(origin: Vector2, facing: Vector2, weapon: Dictionary, target: Vector2, combo: int = 1) -> bool:
	if weapon.get("kind") == "战锤":
		return target.distance_squared_to(impact_center(origin, facing, weapon)) <= HAMMER_RADIUS * HAMMER_RADIUS
	var offset := target - origin
	var reach: float = weapon.get("reach", 45.0)
	var kind: String = weapon.get("kind","")
	if kind == "长枪" or (kind == "剑" and combo == 2):
		var forward := offset.dot(facing)
		var half_width := float(weapon.half_width) if kind == "长枪" else THRUST_HALF_WIDTH
		return forward >= 0.0 and forward <= reach and absf(offset.cross(facing)) <= half_width
	return offset.length_squared() <= reach * reach and (offset.is_zero_approx() or offset.normalized().dot(facing) >= float(weapon.get("cone", 0.5)))
