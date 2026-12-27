extends Control

const Wood=preload("res://jade_theme.gd")
const Duel=preload("res://wolf_duel.gd")
const GOLD=Color("f2bf74")
const LIGHT=Color("fff0d2")
var game: Node
var cave: Texture2D
var fang: Texture2D
var king: Texture2D

static func open(g: Node) -> void:
	g.clear_modal("首领挑战")
	g.boss_back=g.leave_boss_hall
	var page:=Wood.board(g,Vector2(1140,690),"首 领 挑 战",g.boss_back)
	var hall:=new()
	hall.name="BossHall"
	hall.game=g
	hall.cave=Duel.art("undercroft")
	hall.fang=Duel.art("fang")
	hall.king=Duel.art("eclipse")
	hall.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	Wood.place(page,hall,Rect2(14,40,1076,586))
	var fight: Button=g.button("挑战断链狼将",func(): Duel.open(g))
	fight.name="Fight"
	Wood.button(fight,"primary")
	Wood.place(hall,fight,Rect2(36,431,461,59))
	var book: Button=g.button("查看蚀日侯图鉴",func(): Duel.open(g,true))
	book.name="Codex"
	Wood.place(hall,book,Rect2(579,431,461,59))
	var leave: Button=g.button("退出专区" if g.boss_only else "返回暂停菜单",g.leave_boss_hall)
	Wood.place(hall,leave,Rect2(883,530,191,50))

func words(x: float,y: float,msg: String,pt: int,tint:=LIGHT) -> void:
	draw_string(game.font,Vector2(x,y),msg,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,tint)

func _draw() -> void:
	for i in range(2):
		var x:=i*543
		var r:=Rect2(x,0,533,514)
		draw_rect(r,Color("231c24") if i==0 else Color("171e2c"))
		draw_texture_rect_region(cave,Rect2(x,0,533,316),Rect2(i*890,0,884,540),Color("b6a4a0") if i==0 else Color("756684"))
		for j in range(65):
			draw_rect(Rect2(x,251+j,533,1),Color(0.085,0.068,0.1,j/65.0))
		draw_rect(r.grow(-3),GOLD,false,1.4)
		draw_line(Vector2(x+25,316),Vector2(x+508,316),GOLD,1)
		draw_rect(Rect2(x+20,20,135,34),Color("22171aed"))
		words(x+35,44,"壹  ·  旧矿洞" if i==0 else "终  ·  长夜关",17,GOLD)
	draw_texture_rect_region(fang,Rect2(123,12,297,297),Rect2(512,512,512,512))
	draw_texture_rect(king,Rect2(686,8,248,310),false)
	words(35,364,"断链狼将",30)
	var best:=float(game.flags.get("wolf_best",0))
	words(315,361,"最快  %.1f 秒"%best if best>0 else ("已击退" if game.flags.get("wolf_trial",false) else "可挑战"),19,GOLD)
	words(35,403,"低伏时向侧面闪开，等它落地再出剑。",18)
	words(578,364,"蚀日侯",30)
	words(898,361,"仅开放图鉴",19,GOLD)
	words(578,403,"铜面藏名，黑日悬空。翻阅终章三式。",18)
	words(6,561,"试战借用旧铁剑，生命与物资独立，胜负不影响主线。",18,Color("613410"))
