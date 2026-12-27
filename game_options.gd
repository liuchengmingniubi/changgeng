extends RefCounted
const PATH="user://settings.cfg"
var music_volume:=45.0
var sfx_volume:=75.0
var fullscreen:=false
var window_size:=Vector2i(1280,800)
var music: AudioStreamPlayer
var status_label: Label
func setup(g: Node) -> void:
	g.audio_players=[g.sound_player]
	for i in range(5):
		var player:=AudioStreamPlayer.new(); g.add_child(player); g.audio_players.append(player)
	music=AudioStreamPlayer.new(); g.add_child(music)
	var path: String="res://assets/audio/east_sand_theme.wav"
	if FileAccess.file_exists(path):
		var stream:=AudioStreamWAV.new(); stream.format=AudioStreamWAV.FORMAT_16_BITS; stream.mix_rate=22050
		stream.data=FileAccess.get_file_as_bytes(path).slice(44); stream.loop_mode=AudioStreamWAV.LOOP_FORWARD; stream.loop_end=stream.data.size()/2
		music.stream=stream; music.play()
	restore(g)
func restore(g: Node) -> void:
	var config:=ConfigFile.new()
	if config.load(PATH)==OK:
		music_volume=clampf(float(config.get_value("audio","music",45)),0,100)
		sfx_volume=clampf(float(config.get_value("audio","sfx",75)),0,100)
		fullscreen=bool(config.get_value("video","fullscreen",false))
		var size_value: Variant=config.get_value("video","size",Vector2i(1280,800))
		window_size=size_value if size_value is Vector2i and size_value in [Vector2i(1280,800),Vector2i(1600,1000),Vector2i(1920,1080)] else Vector2i(1280,800)
	else: sfx_volume=75.0 if g.sound_enabled else 0.0
	apply(g)
func apply(g: Node,video: bool=true) -> void:
	g.sound_enabled=sfx_volume>0
	for player in g.audio_players: player.volume_db=-9.0+linear_to_db(maxf(0.0001,sfx_volume/100.0))
	if is_instance_valid(music):
		music.volume_db=-14.0+linear_to_db(maxf(0.0001,music_volume/100.0)); music.stream_paused=music_volume<=0
	if video and DisplayServer.get_name()!="headless":
		g.get_window().mode=Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED
		if not fullscreen:
			var screen: Rect2i=DisplayServer.screen_get_usable_rect()
			g.get_window().size=Vector2i(mini(window_size.x,screen.size.x),mini(window_size.y,screen.size.y))
func save() -> bool:
	var config:=ConfigFile.new()
	config.set_value("audio","music",music_volume); config.set_value("audio","sfx",sfx_volume)
	config.set_value("video","fullscreen",fullscreen); config.set_value("video","size",window_size)
	var ok: bool=config.save(PATH)==OK
	if is_instance_valid(status_label): status_label.text="设置已保存" if ok else "设置保存失败，请检查可写空间"
	return ok
func set_volume(g: Node,kind: String,value: float) -> void:
	if kind=="music": music_volume=clampf(value,0,100)
	elif kind=="sfx": sfx_volume=clampf(value,0,100)
	else: return
	apply(g,false)
	if not save(): g.toast("设置保存失败")
func small(g: Node,text: String,callback: Callable) -> Button:
	var b: Button=g.inventory_ui.jb(text,callback); b.add_theme_font_size_override("font_size",14); return b

func prepare_panel(g: Node, title: String, panel_size: Vector2) -> void:
	g.inventory_ui.prepare(g, title)
	g.modal.position = (Vector2(1280,800) - panel_size) * 0.5
	g.modal.size = panel_size

func show(g: Node) -> void:
	prepare_panel(g,"设置",Vector2(620,440))
	var body:=VBoxContainer.new()
	body.add_theme_constant_override("separation",10)
	g.modal_body.add_child(body)
	body.add_child(g.label("声音",18,"72572f"))
	for kind in ["music","sfx"]:
		var id: String=kind
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",12)
		body.add_child(row)
		var label_: Label = g.label("音乐" if id=="music" else "音效",16)
		label_.custom_minimum_size.x = 56
		row.add_child(label_)
		var slider := HSlider.new()
		slider.step=1
		slider.value=music_volume if id=="music" else sfx_volume
		slider.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		slider.custom_minimum_size.y=30
		row.add_child(slider)
		var value_label: Label = g.label("%d%%" % int(slider.value),16)
		value_label.custom_minimum_size.x = 56
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(value_label)
		slider.value_changed.connect(func(value: float):
			value_label.text = "%d%%" % int(value)
			set_volume(g,id,value))
	body.add_child(g.label("显示",18,"72572f"))
	var display := HBoxContainer.new()
	body.add_child(display)
	var mode := OptionButton.new()
	mode.add_item("窗口化")
	mode.add_item("全屏")
	mode.selected=1 if fullscreen else 0
	var sizes:=OptionButton.new()
	var choices := [Vector2i(1280,800),Vector2i(1600,1000),Vector2i(1920,1080)]
	for size in choices: sizes.add_item("%d × %d" % [size.x,size.y])
	sizes.selected=maxi(0,choices.find(window_size))
	sizes.disabled=fullscreen
	for select in [mode,sizes]:
		select.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		select.custom_minimum_size.y=42
		select.add_theme_font_override("font",g.font)
		select.add_theme_font_size_override("font_size",16)
		for state in ["normal","hover","pressed","disabled"]:
			select.add_theme_stylebox_override(state,g.inventory_ui.style("ffe4a1" if state=="hover" else "f6bd66"))
		for state in ["font_color","font_hover_color","font_pressed_color"]:
			select.add_theme_color_override(state,Color("512713"))
		select.add_theme_color_override("font_disabled_color",Color("865125"))
		select.get_popup().add_theme_font_override("font",g.font)
		select.get_popup().add_theme_stylebox_override("panel",g.inventory_ui.style("ffe2a6"))
		select.get_popup().add_theme_stylebox_override("hover",g.inventory_ui.style("f3b764"))
		for key in ["font_color","font_hover_color"]: select.get_popup().add_theme_color_override(key,Color("512713"))
		display.add_child(select)
	mode.item_selected.connect(func(index: int):
		fullscreen=index==1
		sizes.disabled=fullscreen
		apply(g)
		save())
	sizes.item_selected.connect(func(index: int):
		window_size=choices[index]
		apply(g)
		save())
	status_label=g.label("设置调整后自动保存",14)
	body.add_child(status_label)
	var footer := HBoxContainer.new()
	footer.add_child(small(g,"按键说明",func(): show_controls(g)))
	footer.add_child(small(g,"返回暂停菜单",func(): g.show_menu()))
	body.add_child(footer)

func show_controls(g: Node) -> void:
	prepare_panel(g,"按键与操作",Vector2(660,448))
	var bindings := GridContainer.new()
	bindings.columns = 2
	bindings.add_theme_constant_override("h_separation",22)
	bindings.add_theme_constant_override("v_separation",6)
	g.modal_body.add_child(bindings)
	for binding in [
		["移动与交互","WASD 移动  ·  F 交互  ·  Tab 切换目标"],
		["战斗","左键攻击，长按连续攻击"],
		["快捷物品","滚轮切换  ·  右键使用  ·  1 喝药  ·  2 / 3 食用"],
		["菜单","I 行囊  ·  J 人物寻访  ·  K 任务簿  ·  M 舆图"],
		["村图","滚轮缩放  ·  拖动移图  ·  点选地点后插旗"],
		["交谈","F / 回车 / 空格 / 左键翻页  ·  Esc 取消休息"],
		["行囊","右键使用／穿戴  ·  Shift＋点击拆分或存取"],
		["存档与暂停","F5 读取  ·  F6 保存  ·  Esc 返回／暂停"],
	]:
		bindings.add_child(g.label(binding[0],16,"72572f"))
		bindings.add_child(g.label(binding[1],16))
	g.modal_body.add_child(small(g,"返回设置",func(): show(g)))
