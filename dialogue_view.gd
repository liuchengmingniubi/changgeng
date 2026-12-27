extends Control

const Portrait=preload("res://portrait_ui.gd")
const Wood=preload("res://jade_theme.gd")
const PAGE_LINES:=4
const WIDTH:=792
const FONT_SIZE:=20
var game: Node
var speaker_id:=""
var badge: Label
var progress: Label
var prompt: Label
var page:=0
var pages:=PackedStringArray()

func attach(g: Node) -> void:
	game=g
	g.dialogue_panel.add_child(self)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	g.name_label=g.label("",23,"6d3017")
	Wood.place(self,g.name_label,Rect2(192,0,530,39))
	badge=g.label("",16,"267963")
	Wood.place(self,badge,Rect2(336,4,340,34))
	progress=g.label("",15,"89522b")
	progress.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	Wood.place(self,progress,Rect2(734,3,258,32))
	g.dialogue_text=g.label("",FONT_SIZE)
	g.dialogue_text.add_theme_constant_override("line_spacing",1)
	Wood.place(self,g.dialogue_text,Rect2(193,47,WIDTH,124))
	prompt=g.label("",15,"226451")
	prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	Wood.place(self,prompt,Rect2(192,174,800,26))

func present(speaker: String,line: String) -> void:
	game.name_label.text=speaker
	speaker_id=Portrait.identify(game,speaker)
	badge.text=game.npc_life.PEOPLE.get(speaker_id,{}).get("job","")
	badge.position.x=211+game.font.get_string_size(speaker,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x
	page=0
	pages.clear()
	var lines:=PackedStringArray()
	for paragraph in line.split("\n"):
		var row:=""
		for ch in paragraph:
			if game.font.get_string_size(row+ch,HORIZONTAL_ALIGNMENT_LEFT,-1,FONT_SIZE).x>WIDTH-22 and ch not in "，。！？」、…）”":
				lines.append(row)
				row=""
			row+=ch
		lines.append(row)
	for i in range(0,lines.size(),PAGE_LINES):
		pages.append("\n".join(lines.slice(i,i+PAGE_LINES)))
	display_page()
	queue_redraw()

func display_page() -> void:
	game.dialogue_text.text=pages[page]
	progress.text="%d  /  %d" % [game.dialog_index+1,game.dialog_lines.size()]
	if pages.size()>1: progress.text="第 %d / %d 页    ·    " % [page+1,pages.size()]+progress.text
	var action:="翻页" if page+1<pages.size() else "继续"
	if game.name_label.text in ["休息至次日","夜间休息","营房休息"]: action="确认休息     Esc  取消"
	prompt.text="F  /  回车  /  点击    "+action+"   ▶"

func turn_page() -> bool:
	if page+1>=pages.size(): return false
	page+=1
	display_page()
	return true

func _draw() -> void:
	Wood.grain(self)
	var r:=Rect2(7,8,160,186)
	if speaker_id!="":
		Wood.vignette(self,r)
		Portrait.draw_figure(self,game,speaker_id,r)
	else:
		draw_style_box(Wood.box(Color("ffebba"),Color("9b5a28")),r)
		draw_style_box(Wood.box(Color.TRANSPARENT,Color("c8904d"),1),r.grow(-6))
		var rest: bool=game.name_label.text.contains("休息")
		if rest:
			draw_circle(r.get_center(),49,Color("c57827"),true,-1,true)
			draw_circle(r.get_center()-Vector2(17,12),43,Color("ffebba"),true,-1,true)
		else:
			Portrait.Art.draw(self,"父母遗书",r.grow(-23))
	draw_line(Vector2(192,41),Vector2(991,41),Color("ba7439"),1)
	draw_line(Vector2(192,171),Vector2(991,171),Color("ce8e46"),1)
	Wood.rivet(self,Vector2(194,41),4)
