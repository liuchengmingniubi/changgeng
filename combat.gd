extends RefCounted
const Motion = preload("res://weapon_motion.gd")
const Catalog = preload("res://craft_catalog.gd")
const Visual = preload("res://enemy_visual.gd")
const AttackArt = preload("res://enemy_attack_art.gd")
const Frontier = preload("res://frontier.gd")
const LEGACY_MAX_HP := {"甲壳虫": 55, "厚甲甲壳虫": 100, "沙蝎": 86, "蝙蝠": 64, "岩背蜥": 148, "荒漠狼": 104}
const PROFILES := {
	"甲壳虫": {"hp": 62, "xp": 27, "damage": 13, "armor": 0.30, "chase": 65.0, "detect": 240.0, "trigger": 110.0, "windup": 0.85, "active": 0.30, "recovery": 1.0, "reach": 69.0, "width": 32.0, "attack": "rush"},
	"厚甲甲壳虫": {"hp": 112, "xp": 30, "damage": 18, "armor": 0.50, "chase": 65.0, "detect": 240.0, "trigger": 110.0, "windup": 0.85, "active": 0.30, "recovery": 1.0, "reach": 69.0, "width": 32.0, "attack": "rush"},
	"沙蝎": {"hp": 96, "xp": 39, "damage": 21, "armor": 0.18, "chase": 83.0, "detect": 228.0, "trigger": 102.0, "windup": 0.72, "active": 0.22, "recovery": 0.95, "reach": 118.0, "width": 22.0, "attack": "sting"},
	"蝙蝠": {"hp": 72, "xp": 35, "damage": 17, "armor": 0.0, "chase": 108.0, "detect": 235.0, "trigger": 120.0, "windup": 0.54, "active": 0.32, "recovery": 0.68, "reach": 112.0, "width": 23.0, "attack": "rush"},
	"岩背蜥": {"hp": 200, "xp": 59, "damage": 30, "armor": 0.54, "chase": 54.0, "detect": 218.0, "trigger": 80.0, "windup": 1.10, "active": 0.28, "recovery": 1.40, "reach": 96.0, "width": 96.0, "attack": "slam"},
	"荒漠狼": {"hp": 116, "xp": 42, "damage": 24, "armor": 0.0, "chase": 96.0, "detect": 170.0, "trigger": 102.0, "windup": 0.64, "active": 0.29, "recovery": 0.83, "reach": 99.0, "width": 25.0, "leash": 225.0, "attack": "rush"},
}
const WOLF_CLAW := {"damage": 19, "trigger": 62.0, "windup": 0.42, "active": 0.20, "recovery": 0.62, "reach": 67.0, "width": 39.0, "attack": "claw"}
# Keep the original four save IDs. New habitats start east of the training route.
const SPAWNS := [
	["甲壳虫", Vector2(1130, 945)], ["甲壳虫", Vector2(1860, 1050)],
	["厚甲甲壳虫", Vector2(1990, 860)], ["甲壳虫", Vector2(2500, 1210)],
	["沙蝎", Vector2(1620, 850)], ["沙蝎", Vector2(2690, 865)],
	["蝙蝠", Vector2(3020, 900)], ["蝙蝠", Vector2(3110, 1200)],
	["岩背蜥", Vector2(1360, 1010)], ["岩背蜥", Vector2(1650, 1340)],
	["荒漠狼", Vector2(2540, 1360)], ["荒漠狼", Vector2(2800, 1480)],
]
const ORIGINAL_COUNT := 4
var visuals := Visual.new()
var attack_art := AttackArt.new()
var enemies: Array = []
var loot: Array = []
var numbers: Array = []
var effects: Array=[]
var attack_serial := 0
var serial_hits := {}
var hammer_landed := false
func reset_enemies(expanded: bool = false) -> void:
	enemies.clear(); numbers.clear(); effects.clear()
	for i in range(SPAWNS.size() if expanded else ORIGINAL_COUNT):
		add_spawn(i)

func add_spawn(id: int) -> void:
	var kind: String = SPAWNS[id][0]
	var at: Vector2 = SPAWNS[id][1]
	var health: int = PROFILES[kind].hp
	enemies.append({"kind":kind,"id":id,"pos":at,"home":at,"hp":health,"max_hp":health,"state":"idle","timer":0.8+float(id)*0.3,"facing":Vector2.LEFT,"hurt":0.0,"velocity":Vector2.ZERO})

func unlock_field_enemies() -> void:
	for id in range(SPAWNS.size()):
		if id == 2:
			# The third tutorial beetle temporarily borrows ID 2.
			enemies = enemies.filter(func(enemy: Dictionary): return int(enemy.id) != 2 or enemy.kind == SPAWNS[2][0])
		if not enemies.any(func(enemy: Dictionary): return int(enemy.id) == id):
			add_spawn(id)

func species(enemy: Dictionary) -> String:
	var base: String = enemy.get("base_kind", "")
	return base if not base.is_empty() else str(enemy.get("kind", "甲壳虫"))

func habitat(kind: String) -> String:
	return "field" if kind in ["甲壳虫", "厚甲甲壳虫", "沙蝎"] else "desert_deep"

func present(enemy: Dictionary, scene: String) -> bool:
	return habitat(species(enemy)) == scene

func profile(enemy: Dictionary) -> Dictionary:
	return PROFILES.get(species(enemy), PROFILES["甲壳虫"])

func attack_profile(enemy: Dictionary, base: Dictionary) -> Dictionary:
	if species(enemy) == "荒漠狼":
		var mode: String = enemy.get("attack_style", "rush") if enemy.state in ["windup", "lunge"] else enemy.get("next_wolf_attack", "rush")
		if mode == "claw": return WOLF_CLAW
	return base

func begin_swing() -> void:
	attack_serial += 1
	serial_hits.clear()
	hammer_landed = false

func resolve_swing(game: Node, progress: float, previous: float) -> void:
	if game.swing_weapon.get("tool_only", false) or (game.attack_time <= 0 and previous < 0):
		return
	var kind: String = game.swing_weapon.get("kind", "徒手")
	var window := Motion.hit_window(kind,game.combo)
	if progress < window.x or (previous >= 0 and previous > window.y):
		return
	if game.scene_id == "wall":
		hit_practice_targets(game,kind)
		return
	if kind == "战锤":
		if hammer_landed:
			return
		hammer_landed = true
		var center := Motion.impact_center(game.player, game.facing, game.swing_weapon)
		var nearest_target: Dictionary = {}
		var best_distance := INF
		for e in enemies:
			if int(e.hp) <= 0 or not present(e, game.scene_id) or not Motion.contains(game.player, game.facing, game.swing_weapon, e.pos) or not clear_strike(game.player, e.pos, game):
				continue
			var distance := center.distance_squared_to(e.pos)
			if distance < best_distance:
				best_distance = distance
				nearest_target = e
		if not nearest_target.is_empty():
			serial_hits[nearest_target.id] = true
			hit_enemy(nearest_target, game)
		return
	if previous < 0 and progress > window.y:
		return
	for e in enemies:
		if int(e.hp) <= 0 or not present(e, game.scene_id) or serial_hits.has(e.id):
			continue
		if Motion.contains(game.player, game.facing, game.swing_weapon, e.pos,game.combo) and clear_strike(game.player, e.pos, game):
			serial_hits[e.id] = true
			hit_enemy(e, game)
			if game.dialogue_panel.visible:
				return

func hit_practice_targets(game: Node, kind: String) -> void:
	var candidates: Array[Vector2] = []
	for prop in Frontier.Yard.PROPS:
		if prop[0] not in ["dummy","post"] or serial_hits.has(prop[1]):
			continue
		var at: Vector2 = prop[1]
		var footprint := Frontier.Yard.footprint(prop)
		if not Motion.contains(game.player,game.facing,game.swing_weapon,at,game.combo) or not clear_strike(game.player,at,game,footprint):
			continue
		candidates.append(at)
	if kind == "战锤" and not candidates.is_empty():
		if hammer_landed:
			return
		hammer_landed = true
		var center := Motion.impact_center(game.player,game.facing,game.swing_weapon)
		candidates.sort_custom(func(a: Vector2,b: Vector2): return a.distance_squared_to(center)<b.distance_squared_to(center))
		candidates.resize(1)
	for at in candidates:
		serial_hits[at] = true
		var critical := randf()<float(game.swing_weapon.get("crit",0))
		var damage := swing_damage(game)
		show_hit(game,at,roundi(damage*1.5) if critical else damage,critical)

func tick(delta: float,game: Node) -> void:
	for effect in effects: effect.life-=delta
	effects=effects.filter(func(effect): return effect.life>0)
	for n in numbers:
		n.life-=delta
		n.pos.y-=delta*25
	numbers=numbers.filter(func(n): return n.life>0)
	var progress: float=1.0-game.attack_time/game.attack_duration
	var previous: float=game.attack_previous_progress
	if game.scene_id == "wall":
		resolve_swing(game,progress,previous)
		return
	if game.scene_id not in Frontier.COMBAT_MAPS: return
	game.commissions.ensure_elite(game)
	resolve_swing(game, progress, previous)
	if game.dialogue_panel.visible: return
	for e in enemies:
		if not present(e, game.scene_id): continue
		var dust: Dictionary = e.get("attack_dust", {})
		if not dust.is_empty():
			dust.age += delta
			if dust.age >= float(dust.attack.active) + AttackArt.DUST_TAIL:
				e.erase("attack_dust")
		if int(e.hp)<=0: continue
		var stats := profile(e)
		var attack := attack_profile(e, stats)
		e.hurt=maxf(0,float(e.hurt)-delta)
		e.timer-=delta
		var before_step: Vector2 = e.pos
		var displacement: Vector2=game.player-e.pos
		var distance:=displacement.length()
		match str(e.state):
			"idle":
				if distance<float(stats.detect) and game.player.x>Frontier.SAFE_EDGE: e.state="chase"
				elif e.timer<=0:
					e.facing=Vector2(cos(game.elapsed+float(e.id)),sin(game.elapsed+float(e.id)))
					e.timer=2.0
				if (e.pos-e.home).length()>60: e.facing=(e.home-e.pos).normalized()
				move_enemy(e,e.facing*18*delta,game)
			"chase":
				if distance>350 or game.player.x<=Frontier.SAFE_EDGE or e.pos.distance_to(e.home)>float(stats.get("leash", 415.0)):
					e.state="return"
				elif distance<float(attack.trigger) and clear_strike(e.pos, game.player, game):
					e.state="windup"
					e.timer=attack.windup
					e.attack_hit=false
					if distance > 0.01: e.facing = displacement.normalized()
					if attack.attack == "rush":
						e.warning_end = rush_endpoint(game, e.pos, e.facing, float(attack.reach))
					if species(e) == "荒漠狼":
						e.attack_style = attack.attack
						e.next_wolf_attack = "rush" if attack.attack == "claw" else "claw"
				else:
					e.facing=displacement.normalized()
					move_enemy(e,e.facing*float(stats.chase)*delta,game)
			"windup":
				if e.timer<=0:
					e.state="lunge"
					e.timer=attack.active
					e.velocity = Vector2.ZERO
					e.attack_dust = {"origin": e.pos, "at": e.pos, "forward": e.facing, "attack": attack, "age": 0.0}
			"lunge":
				var phase_delta := clampf(delta + float(e.timer), 0.0, delta)
				var strike_origin: Vector2 = e.pos
				var in_range: bool
				if attack.attack == "rush":
					var travel := float(attack.reach) * phase_delta / float(attack.active)
					var end: Vector2 = e.get("warning_end", e.pos + e.facing * travel)
					e.pos = rush_endpoint(game, e.pos, e.facing, minf(travel, e.pos.distance_to(end)))
					if e.has("attack_dust"): e.attack_dust.at = e.pos
					if not before_step.is_equal_approx(e.pos):
						strike_origin = Geometry2D.get_closest_point_to_segment(game.player, before_step, e.pos)
					in_range = strike_origin.distance_squared_to(game.player) < pow(float(attack.width), 2)
				else:
					in_range = enemy_attack_contains(e, attack, game.player)
				if game.player.x > Frontier.SAFE_EDGE and not e.get("attack_hit", false) and in_range and clear_strike(strike_origin, game.player, game):
					e.attack_hit = true
					game.take_damage(int(attack.damage) + (8 if e.has("warrant_uid") else 0), strike_origin)
				if game.life.waking: return
				if e.timer<=0:
					e.state="recover"
					e.timer=attack.recovery
			"recover":
				if e.timer<=0: e.state="chase"
			"return":
				move_enemy(e,(e.home-e.pos).normalized()*75*delta,game)
				if e.pos.distance_to(e.home)<10:
					e.state="idle"
					e.hp=e.max_hp
		# Measure voluntary travel before applying knockback.
		var step: Vector2 = e.pos - before_step
		e.walking = e.state in ["idle", "chase", "return"] and step.length_squared() > 0.0001
		if e.walking:
			e.walk_distance = float(e.get("walk_distance", 0.0)) + step.length()
			e.walk_direction = step.normalized()
		if e.velocity.length()>1:
			move_enemy(e,e.velocity*delta,game)
			e.velocity=e.velocity.move_toward(Vector2.ZERO,650*delta)
			if e.state == "windup" and attack.attack == "rush" and not e.pos.is_equal_approx(before_step):
				e.warning_end = rush_endpoint(game, e.pos, e.facing, float(attack.reach))
		if absf(e.facing.x) > 0.18:
			e.art_left = e.facing.x < 0.0
	for i in range(loot.size()-1,-1,-1):
		if loot[i].get("scene", "field") == game.scene_id and game.player.distance_to(loot[i].pos)<43:
			var entry: Dictionary=loot[i]
			var gained:=int(entry.coins)
			game.change_coins(gained,"打怪拾取")
			entry.coins=0
			var picked: Array=[]
			var pending: Dictionary=entry.materials
			for key in pending.keys():
				if int(game.inventory.get(key,0))<=0 and game.equipment.count_items(game)>=42: continue
				game.inventory[key]=int(game.inventory.get(key,0))+int(pending[key])
				picked.append("%s ×%d" % [key,pending[key]])
				pending.erase(key)
			if pending.is_empty(): loot.remove_at(i)
			if gained>0 or not picked.is_empty():
				game.play_sound("pickup")
				game.toast("拾取：铜钱 +%d %s" % [gained,"、".join(picked)])
				game.update_hud(); game.mark_dirty()

func enemy_attack_contains(enemy: Dictionary, stats: Dictionary, target: Vector2) -> bool:
	var difference: Vector2 = target - enemy.pos
	if stats.attack == "slam":
		return difference.length_squared() < float(stats.reach) * float(stats.reach)
	if stats.attack in ["sting", "claw"]:
		var along: float = difference.dot(enemy.facing)
		return along >= 0.0 and along <= float(stats.reach) and absf(difference.cross(enemy.facing)) <= float(stats.width)
	return difference.length_squared() < float(stats.width) * float(stats.width)

func roll_drop(kind: String) -> Dictionary:
	var table: Dictionary=Catalog.DROPS.get(kind,Catalog.DROPS["普通甲壳虫"])
	var result: Dictionary={"coins":randi_range(int(table.coins[0]),int(table.coins[1])),"materials":{}}
	for item in table.materials:
		var data: Array=table.materials[item]
		if randf()<float(data[0]): result.materials[item]=randi_range(int(data[1]),int(data[2]))
	return result

func clear_strike(origin: Vector2,target: Vector2,game: Node, own_footprint: Rect2 = Rect2()) -> bool:
	for i in range(1,9):
		var at := origin.lerp(target,float(i)/9.0)
		if not own_footprint.has_area():
			if game.blocked(at): return false
			continue
		for obstacle: Rect2 in game.obstacles:
			if obstacle != own_footprint and obstacle.grow(9).has_point(at): return false
	return true

func rush_endpoint(game: Node, origin: Vector2, forward: Vector2, distance: float) -> Vector2:
	var bounds: Rect2 = game.movement_bounds()
	var steps := maxi(1, ceili(distance / 3.0))
	var end := origin
	for i in range(1, steps + 1):
		var at := origin + forward * (distance * float(i) / steps)
		if not bounds.has_point(at) or game.blocked(at):
			break
		end = at
	return end

func move_enemy(e: Dictionary,offset: Vector2,game: Node) -> void:
	e.pos=game.sweep_move(e.pos,offset,game.movement_bounds())

func swing_damage(game: Node) -> int:
	var damage: int=game.swing_power
	if game.combo==2: damage=int(damage*1.1)
	elif game.combo==3: damage=int(damage*1.35)
	return damage

func show_hit(game: Node, at: Vector2, damage: int, critical: bool) -> void:
	numbers.append({"pos":at+Vector2(0,-88),"text":("暴击 " if critical else "")+str(damage),"life":0.7,"critical":critical,"color":Color("ffc66c") if critical else Color("fff1bc")})
	effects.append({"pos":at-Vector2(0,30),"life":0.18,"critical":critical})
	if effects.size()>48: effects.pop_front()
	game.play_sound("hit")

func hit_enemy(e: Dictionary,game: Node) -> void:
	if int(e.hp)<=0: return
	var damage := swing_damage(game)
	var frontal: bool=(game.player-e.pos).normalized().dot(e.facing)>0.55
	if frontal and e.state not in ["recover","windup"]:
		var reduction := float(profile(e).armor)
		damage=maxi(1,int(damage*(1.0-reduction*(1.0-float(game.swing_weapon.get("pierce",0))))))
	var critical: bool=randf()<float(game.swing_weapon.get("crit",0))
	if critical: damage=int(round(damage*1.5))
	e.hp-=damage
	e.hurt=0.16
	if e.state != "lunge":
		e.velocity=(e.pos-game.player).normalized()*150
	# Telegraph and lunge are committed moves; basic attacks cannot stunlock them.
	numbers.append({"pos":e.pos+Vector2(0,-44),"text":("暴击 " if critical else "")+str(damage),"life":0.7,"critical":critical,"color":Color("ffc66c") if critical else Color("fff1bc")})
	effects.append({"pos":e.pos+Vector2(0,-12),"life":0.18,"critical":critical})
	if effects.size()>48: effects.pop_front()
	game.play_sound("hit")
	if e.hp<=0:
		e.state="dead"
		var kind := species(e)
		var drop:=roll_drop(kind)
		drop["pos"]=e.pos
		drop["scene"] = game.scene_id
		loot.append(drop)
		game.gain_experience(int(profile(e).xp))
		if kind in ["甲壳虫", "厚甲甲壳虫"]:
			game.flags["beetle_kills"]=int(game.flags.get("beetle_kills",0))+1
		game.commissions.event(game,"elite" if e.has("warrant_uid") else "kill",str(e.get("kind","甲壳虫")),1,int(e.get("warrant_uid",-1)))
		if kind == "甲壳虫" and not e.has("warrant_uid"):
			game.frontier.on_kill(game)
		game.mark_dirty()

func snapshot() -> Dictionary:
	var result: Dictionary={"enemies":[],"loot":[]}
	for e in enemies:
		result.enemies.append({"id":e.id,"pos":[e.pos.x,e.pos.y],"hp":e.hp,"kind":e.get("kind","甲壳虫"),"base_kind":e.get("base_kind",""),"warrant_uid":e.get("warrant_uid",-1),"max_hp":e.max_hp})
	for entry in loot: result.loot.append({"pos":[entry.pos.x,entry.pos.y],"scene":entry.get("scene", "field"),"coins":entry.coins,"materials":entry.get("materials",{})})
	return result

func restore(data: Dictionary, training: bool = false) -> void:
	reset_enemies()
	loot.clear()
	var by_id := {}
	for enemy in enemies:
		by_id[int(enemy.id)] = enemy
	for saved in data.get("enemies",[]):
		var id:=int(saved.get("id",-1))
		if int(saved.get("warrant_uid",-1))>=0:
			var at:=Vector2(saved.pos[0],saved.pos[1])
			enemies.append({"kind":saved.kind,"base_kind":saved.base_kind,"warrant_uid":saved.warrant_uid,"id":id,"pos":at,"home":at,"hp":maxi(0,int(saved.hp)),"max_hp":int(saved.max_hp),"state":"dead" if int(saved.hp)<=0 else "idle","timer":1.0,"facing":Vector2.LEFT,"hurt":0.0,"velocity":Vector2.ZERO})
			continue
		if id<0 or id>=SPAWNS.size(): continue
		if not by_id.has(id):
			add_spawn(id)
			by_id[id] = enemies.back()
		var enemy: Dictionary = by_id[id]
		enemy.pos=Vector2(saved.pos[0],saved.pos[1])
		var hp := int(saved.hp)
		if hp > 0 and not training:
			var old_max := int(saved.get("max_hp", LEGACY_MAX_HP[species(enemy)]))
			hp += maxi(0, int(enemy.max_hp) - old_max)
		enemy.hp=clampi(hp,0,int(enemy.max_hp))
		if enemy.hp<=0: enemy.state="dead"
	for saved in data.get("loot",[]):
		loot.append({"pos":Vector2(saved.pos[0],saved.pos[1]),"scene":saved.get("scene", "field"),"coins":int(saved.coins),"materials":saved.get("materials",{"甲壳":int(saved.get("shell",0))} if int(saved.get("shell",0))>0 else {})})

func draw_world(canvas: Node2D, game: Node) -> void:
	for drop in loot:
		if drop.get("scene", "field") != game.scene_id: continue
		canvas.draw_circle(drop.pos + Vector2(0, 4), 11, Color("7c653e"))
		var materials: Dictionary = drop.materials
		if not materials.is_empty():
			preload("res://item_art.gd").draw(canvas, str(materials.keys()[0]), Rect2(drop.pos - Vector2(12, 17), Vector2(24, 24)), false)
		else:
			canvas.draw_circle(drop.pos - Vector2(0, 2), 6, Color("e8bf66"))
		canvas.draw_arc(drop.pos, 16, 0, TAU, 16, Color(1, 0.87, 0.45, 0.45 + sin(game.elapsed * 4) * 0.2), 1)
	var view := Rect2(game.camera_offset - Vector2(170, 170), Vector2(1620, 1140))
	for e in enemies:
		if not present(e, game.scene_id):
			continue
		var dust: Dictionary = e.get("attack_dust", {})
		if int(e.hp) > 0 and e.state in ["windup", "lunge"] and view.has_point(e.pos):
			draw_attack_warning(canvas, e)
		if not dust.is_empty() and (view.has_point(dust.origin) or view.has_point(dust.at)):
			attack_art.draw_release(canvas, dust.origin, dust.at, dust.forward, dust.attack, dust.age)

func draw_attack_warning(canvas: Node2D, enemy: Dictionary) -> void:
	var attack := attack_profile(enemy, profile(enemy))
	var origin: Vector2 = enemy.pos
	var forward: Vector2 = enemy.facing
	if enemy.state == "windup":
		var end: Vector2 = enemy.get("warning_end", origin + forward * float(attack.reach))
		var points := attack_art.footprint(origin, forward, attack, end)
		var charge := clampf(1.0 - float(enemy.timer) / float(attack.windup), 0.0, 1.0)
		attack_art.draw_warning(canvas, points, charge)
	else:
		var progress := clampf(1.0 - float(enemy.timer) / float(attack.active), 0.0, 1.0)
		var fade := (1.0 - smoothstep(0.0, 0.68, progress)) * 0.64
		if fade > 0.0:
			var points := attack_art.footprint(origin, forward, attack, origin)
			attack_art.draw_warning(canvas, points, 0.25, fade)

func draw_enemy(game: Node2D, e: Dictionary) -> void:
	var p: Vector2 = e.pos
	var visible := Rect2(game.camera_offset - Vector2(150, 150), Vector2(1580, 1100))
	if not visible.has_point(p):
		return
	var kind := species(e)
	game.draw_ellipse_shadow(p)
	if not visuals.draw(game, e, kind, game.elapsed):
		game.draw_circle(p - Vector2(0, 15), 23, Color("706547") if kind != "甲壳虫" else Color("798d55"))
		game.draw_circle(p - Vector2(0, 14) + e.facing * 18, 9, Color("493f34"))
	var height := 59.0 if kind in ["甲壳虫", "岩背蜥"] else 80.0
	var bar := Rect2(p - Vector2(24, height), Vector2(48, 5))
	game.draw_rect(bar, Color("3a302b"))
	bar.size.x *= clampf(float(e.hp) / float(e.max_hp), 0.0, 1.0)
	game.draw_rect(bar, Color("b6b97b") if not e.has("warrant_uid") else Color("e2a75f"))
	if kind != "甲壳虫" or e.has("warrant_uid"):
		var name_: String = e.kind
		game.text_at(p + Vector2(-name_.length() * 7, -height - 6), name_, 14, Color("edd5a4"))
	if e.state == "windup":
		var stats := attack_profile(e, profile(e))
		var progress := clampf(1.0 - float(e.timer) / float(stats.windup), 0.0, 1.0)
		var charge := Rect2(p - Vector2(24, height + 27), Vector2(48, 7))
		game.draw_rect(charge.grow(1.0), Color("3a2923"))
		game.draw_rect(charge, Color("654a34"))
		charge.size.x *= progress
		game.draw_rect(charge, Color("f3cd83") if stats.attack == "claw" else Color("eda76a"))


func draw_effects(canvas: Node2D) -> void:
	for effect in effects:
		var fade: float=clampf(float(effect.life)/0.18,0,1)
		for i in range(6):
			var direction:=Vector2.from_angle(float(i)*TAU/6)
			canvas.draw_line(effect.pos+direction*(4+(1-fade)*6),effect.pos+direction*(10+(1-fade)*10),Color(1.0,0.85 if effect.critical else 0.97,0.5 if effect.critical else 0.85,fade),2,true)
	for n in numbers: canvas.text_at(n.pos,n.text,26 if n.get("critical",false) else 19,n.color)
