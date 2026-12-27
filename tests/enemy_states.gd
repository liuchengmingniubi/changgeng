extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	while g.dialogue_panel.visible: g.next_dialog()
	g.scene_id="field"
	g.setup_scene()
	while g.dialogue_panel.visible: g.next_dialog()
	g.obstacles.clear()
	for other in g.combat.enemies: other.hp=0
	var e: Dictionary=g.combat.enemies[0]
	e.hp=e.max_hp
	e.pos=Vector2(800,650)
	e.home=e.pos
	e.state="idle"
	g.player=Vector2(720,650)
	g.combat.tick(.01,g)
	assert(e.state=="chase")
	g.combat.tick(.01,g)
	assert(e.state=="windup")
	var locked: Vector2=e.facing
	g.player=Vector2(720,750)
	g.combat.tick(.86,g)
	assert(e.state=="lunge" and e.facing==locked)
	assert(e.attack_dust.age == 0.0 and e.attack_dust.attack.attack == "rush")
	var hp=g.hp
	for i in range(31): g.combat.tick(.01,g)
	assert(g.hp==hp,"side-step avoids attack")
	assert(e.state=="recover")
	assert(e.has("attack_dust"), "The dust trail should outlast the active strike")
	g.combat.tick(1.1,g)
	assert(e.state=="chase")
	assert(not e.has("attack_dust"), "Dust must expire after recovery begins")
	g.player=Vector2(550,650)
	g.combat.tick(.01,g)
	assert(e.state=="return","entrance safety area")
	g.inventory["甲壳"]=3
	g.time_minutes=1300
	g.rest()
	assert(g.combat.enemies[0].hp==62)
	assert(g.inventory["甲壳"]==3)
	close_dialog(g)
	g.scene_id = "field"
	g.combat.reset_enemies(true)
	g.obstacles.clear()
	g.attack_time = 0
	g.hp = g.max_hp
	for other in g.combat.enemies:
		other.hp = 0
	for kind in ["沙蝎", "蝙蝠", "岩背蜥", "荒漠狼"]:
		var enemy: Dictionary = g.combat.enemies.filter(func(candidate: Dictionary): return candidate.kind == kind)[0]
		g.scene_id = g.combat.habitat(kind)
		var stats: Dictionary = g.combat.profile(enemy)
		var origin := Vector2(1400, 810)
		enemy.pos = origin
		enemy.home = origin
		enemy.hp = enemy.max_hp
		enemy.state = "chase"
		g.player = origin + Vector2(60, 0)
		g.combat.tick(0.01, g)
		assert(enemy.state == "windup" and enemy.facing.is_equal_approx(Vector2.RIGHT))
		g.player = origin + Vector2(50, 110)
		g.combat.tick(float(stats.windup), g)
		assert(enemy.state == "lunge" and enemy.facing.is_equal_approx(Vector2.RIGHT))
		var before: int = g.hp
		g.invulnerability = 0
		g.combat.tick(0.04, g)
		assert(g.hp == before, "Leaving the warning area must avoid damage")
		g.player = enemy.pos + Vector2(20, 0)
		g.combat.tick(0.04, g)
		assert(g.hp < before, "Entering the attack area must damage the player")
		assert(enemy.pos.x > origin.x if stats.attack == "rush" else enemy.pos.is_equal_approx(origin))
		g.combat.tick(float(stats.active), g)
		assert(enemy.state == "recover")
		enemy.hp = 0
	var wolf: Dictionary = g.combat.enemies.filter(func(e: Dictionary): return e.kind == "荒漠狼")[0]
	wolf.hp = wolf.max_hp
	var claw_origin := Vector2(1400, 810)
	wolf.pos = claw_origin
	wolf.home = claw_origin
	wolf.state = "chase"
	g.player = claw_origin + Vector2(56, 0)
	g.hp = g.max_hp
	g.invulnerability = 0
	g.combat.tick(0.01, g)
	assert(wolf.state == "windup" and wolf.attack_style == "claw")
	g.combat.tick(0.43, g)
	assert(wolf.state == "lunge")
	g.combat.tick(0.05, g)
	assert(g.hp < g.max_hp and wolf.pos.is_equal_approx(claw_origin))
	g.combat.tick(0.22, g)
	g.combat.tick(0.65, g)
	g.player = claw_origin + Vector2(75, 0)
	g.combat.tick(0.01, g)
	assert(wolf.state == "windup" and wolf.attack_style == "rush")
	wolf.pos = Vector2(g.frontier.SAFE_EDGE + 16.0, 810)
	wolf.facing = Vector2.LEFT
	wolf.state = "lunge"
	wolf.timer = 0.25
	wolf.attack_hit = false
	g.player = Vector2(g.frontier.SAFE_EDGE - 8.0, 810)
	g.invulnerability = 0.0
	var protected_hp: int = g.hp
	g.combat.tick(0.06, g)
	assert(g.hp == protected_hp, "Enemies must not hit past the gate safety line")
	wolf.hp = 0
	g.scene_id = "field"
	var walker: Dictionary = g.combat.enemies[0]
	walker.hp = 55
	walker.pos = Vector2(1500, 810)
	walker.home = walker.pos
	walker.state = "idle"
	walker.timer = 10.0
	walker.facing = Vector2.RIGHT
	g.player = Vector2(550, 810)
	g.combat.tick(0.2, g)
	assert(walker.walking and walker.walk_direction.is_equal_approx(Vector2.RIGHT))
	var travel: float = walker.walk_distance
	var foot: Vector2 = walker.pos
	g.obstacles.append(Rect2(foot.x + 9.1, foot.y - 30.0, 12, 60))
	g.combat.tick(0.2, g)
	assert(not walker.walking and is_equal_approx(walker.walk_distance, travel), "A wall must stop the gait")
	g.obstacles.clear()
	walker.state = "recover"
	walker.timer = 1.0
	walker.velocity = Vector2(90, 0)
	g.combat.tick(0.03, g)
	assert(walker.pos.x > foot.x and not walker.walking, "Knockback must not trigger steps")
	walker.velocity = Vector2.ZERO
	walker.state = "return"
	walker.home = walker.pos - Vector2(40, 0)
	g.combat.tick(0.1, g)
	assert(walker.walking and walker.walk_direction.is_equal_approx(Vector2.LEFT), "Return gait faces actual travel")
	var art = g.combat.attack_art
	var origin := Vector2(1000, 800)
	var end := origin + Vector2(42, 0)
	var profiles: Dictionary = g.combat.PROFILES
	var rush: PackedVector2Array = art.footprint(origin, Vector2.RIGHT, profiles["甲壳虫"], end)
	assert(Geometry2D.is_point_in_polygon(end + Vector2(27, 0), rush))
	assert(not Geometry2D.is_point_in_polygon(end + Vector2(34, 0), rush))
	var sting: PackedVector2Array = art.footprint(origin, Vector2.DOWN, profiles["沙蝎"], origin)
	assert(Geometry2D.is_point_in_polygon(origin + Vector2(20, 110), sting))
	assert(not Geometry2D.is_point_in_polygon(origin + Vector2(23, 110), sting))
	var slam: PackedVector2Array = art.footprint(origin, Vector2.RIGHT, profiles["岩背蜥"], origin)
	assert(Geometry2D.is_point_in_polygon(origin + Vector2(95, 0), slam))
	assert(not Geometry2D.is_point_in_polygon(origin + Vector2(97, 0), slam))
	# A diagonal charge clips to the rock face instead of sliding along it.
	walker.pos = origin
	walker.home = origin
	walker.state = "chase"
	walker.velocity = Vector2.ZERO
	g.player = origin + Vector2(23, 23)
	g.obstacles.assign([Rect2(origin + Vector2(48,-55), Vector2(36,180))])
	g.combat.tick(0.01,g)
	assert(walker.state == "windup")
	var stopped: Vector2 = walker.warning_end
	assert(stopped.x < origin.x + 39.0 and is_equal_approx(stopped.x - origin.x, stopped.y - origin.y))
	g.player = origin + Vector2(-160, 0)
	g.combat.tick(float(profiles["甲壳虫"].windup), g)
	for frame in range(18):
		g.combat.tick(1.0 / 60.0, g)
	assert(walker.pos.distance_to(stopped) < 0.1, "Charge must end at the point shown during windup")
	g.obstacles.clear()
	var saved_combat = preload("res://combat.gd").new()
	saved_combat.restore({"enemies": [
		{"id": 0, "hp": 45, "max_hp": 55, "pos": [1130, 945]},
		{"id": 8, "hp": 125, "max_hp": 148, "pos": [1360, 1010]},
		{"id": 9, "hp": 0, "max_hp": 148, "pos": [1650, 1340]},
	]})
	assert(saved_combat.enemies[0].max_hp == 62 and saved_combat.enemies[0].hp == 52)
	assert(saved_combat.enemies[-2].max_hp == 200 and saved_combat.enemies[-2].hp == 177)
	assert(saved_combat.enemies[-1].hp == 0 and saved_combat.enemies[-1].state == "dead")
	g.flags.erase("monster_refresh_day")
	g.time_minutes = 360
	g.life.refresh_morning(g)
	assert(g.combat.enemies[0].hp==62,"Morning refresh must spawn the rebalanced monsters")
	print("PASS: beetle AI, distinct attacks and walking synced to actual voluntary movement")
	g.queue_free()
	await process_frame
	quit()

func close_dialog(g: Node) -> void:
	while g.dialogue_panel.visible:
		g.next_dialog()
