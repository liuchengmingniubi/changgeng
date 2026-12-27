extends SceneTree

const Visual = preload("res://actor_visual.gd")
const Wardrobe = preload("res://wardrobe_model.gd")
const Catalog = preload("res://craft_catalog.gd")
const OUT := "res://_userdata/locked-attack-qa/bodies/"

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var visual := Visual.new()
	visual.setup()
	var presets := [[]] + Wardrobe.OUTFITS
	for set_index in range(presets.size()):
		var model := Wardrobe.new()
		var worn: Dictionary = {}
		for item in presets[set_index]:
			worn[Catalog.ARMOR[item].slot] = item
		model.set_equipment(worn)
		for direction in range(4):
			var pose := direction*4+1
			var region: Rect2 = visual.map_regions[pose]
			var sole: float = visual.map_sole_rows[pose]-region.position.y
			var body := model.locked_body(visual.map_texture,region,sole,visual.MAP_PIXEL_SCALE,direction,true)
			var sword := model.locked_body(visual.map_texture,region,sole,visual.MAP_PIXEL_SCALE,direction,true,true)
			var idle := model.locked_body(visual.map_texture,region,sole,visual.MAP_PIXEL_SCALE,direction,false)
			var folder := OUT+str(set_index)
			assert(DirAccess.make_dir_recursive_absolute(folder) == OK)
			assert(body.save_png(folder+"/body-%d.png"%direction) == OK)
			assert(sword.save_png(folder+"/sword-%d.png"%direction) == OK)
			assert(idle.save_png(folder+"/idle-%d.png"%direction) == OK)
			assert(model.attack_cover(body,direction).save_png(folder+"/body-cover-%d.png"%direction) == OK)
			assert(model.attack_cover(sword,direction).save_png(folder+"/sword-cover-%d.png"%direction) == OK)
	print("PASS locked bodies and matching shoulder and head masks")
	quit()
