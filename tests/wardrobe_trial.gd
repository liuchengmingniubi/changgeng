extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var trial = load("res://previews/wardrobe_trial.tscn").instantiate()
	root.add_child(trial)
	await process_frame
	trial.set_process(false)
	assert(trial.scene_id == "field" and trial.movement_bounds().has_point(trial.player) and not trial.blocked(trial.player))
	assert(not trial.dialogue_panel.visible)
	trial.equip_preset("蝎壳套装")
	trial.equip_piece("头盔","岩鳞盔")
	trial.equip_piece("护腿","厚甲护腿")
	trial.equip_piece("戒指","赤铜戒")
	trial.equip_weapon("军用铁锤")
	assert(trial.equipment.worn == {"头盔":"岩鳞盔","护甲":"蝎壳护甲","护腿":"厚甲护腿","戒指":"赤铜戒"})
	assert(trial.defense == 24 and trial.attack_power == 49 and trial.max_hp == 135)
	assert(trial.finish.equipped.keys().size() == 3 and not trial.finish.worn.has("戒指"))
	assert(trial.set_picker.selected == 0 and trial.current_weapon_name() == "军用铁锤")
	trial.equip_weapon("")
	assert(trial.current_weapon_name() == "" and trial.attack_power == int(trial.UNARMED_SWING.attack) + 7)
	trial.equip_weapon("军用铁锤")
	assert(trial.save_game())
	assert(FileAccess.file_exists(trial.TRIAL_SAVE))
	trial.equip_preset("布衣")
	assert(trial.equipment.worn.get("戒指") == "赤铜戒" and not trial.finish.has_model())
	trial.load_game()
	assert(trial.current_weapon_name() == "军用铁锤" and trial.equipment.worn.get("戒指") == "赤铜戒")
	trial.target_name = "厚甲甲壳虫"
	trial.reset_arena()
	var target: Dictionary = trial.combat.enemies[0]
	assert(trial.movement_bounds().has_point(target.pos) and not trial.blocked(target.pos))
	target.pos = trial.player + Vector2(56,0)
	var before: int = target.hp
	trial.attack_release_required = false
	trial.start_attack()
	assert(trial.swing_item == "军用铁锤" and trial.attack_time > 0)
	trial.combat.resolve_swing(trial,0.73,0.68)
	assert(int(target.hp) < before, "The trial must use the live weapon hit test")
	print("PASS wardrobe trial: preset, mixed stats, unarmed, dedicated loadout save and live attack")
	trial.queue_free()
	await process_frame
	quit()
