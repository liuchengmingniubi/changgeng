extends RefCounted
const Wood=preload("res://jade_theme.gd")
const GOALS:=[
	"去制革坊找冯厚，问问柜上那双没上底的鞋。",
	"找客栈的杜芸娘，打听那碗没放葱的面。",
	"到桥南浅滩的木台钓上一尾鱼，顺着鱼线找失物。",
	"带着油布包回到冯厚身边，重排五根蜡线。",
	"到沙漠深处东侧洞口，解开铁栅上的五枚铜扣。",
	"在洞口按 F，击退守在铁栅后的断链狼将。",
	"带着鞋底的字条回客栈，问杜芸娘认不认识这笔迹。",
	"回制革坊，把鞋底里藏着的话带给冯厚。",
	"让冯厚好好睡一晚。次日再去看看那双鞋。",
	"冯厚在鞋底各留了一寸，给走远路的人。"
]
const STEPS:=["leather","innkeeper","fish_1","leather","cave_entry","cave_entry","innkeeper","leather","leather",""]
const COLORS:=["朱","玄","青","白","黄"]
const INK:=["b5482e","30333d","407e72","fcf4cf","e3aa35"]

static func stage(g: Node) -> int:
	if g.step<11 or int(g.flags.get("search_stage",0))<7: return -1
	return clampi(int(g.flags.get("shoe_step",0)),0,9)

static func advance(g: Node,previous: int,note: String) -> void:
	if stage(g)!=previous: return
	g.flags.shoe_step=previous+1
	g.story_events.record(g,"最后一双鞋 · "+note)
	g.update_hud()
	g.mark_dirty()

static func talk(g: Node,id: String) -> bool:
	var n:=stage(g)
	if n<0 or n==9 or STEPS[n]!=id or n==2: return false
	if id=="cave_entry" and (g.scene_id!="desert_deep" or g.player.distance_to(g.frontier.CAVE_APPROACH)>=68): return false
	match n:
		0:
			choice(g,"最 后 一 双 鞋","冯厚把一双新鞋塞进围裙里。两只都是左脚。","问问这双鞋",func():
				g.show_dialog([["冯厚","笑话吧？我做了四十年鞋，连左右都分不清了。"],["陆承安","两只后跟都垫了牛皮，厚薄还差了一层。"],["冯厚","小川小时候从井台上摔下来，左腿就短了这么点。给他做鞋，我得先做左脚。"],["冯厚","去年做了一只。今年想着，他都十九了，脚总该再长长。"],["陆承安","那右脚呢？"],["冯厚","得量。得等他回来，踩在这张纸上，我才好量。"],["冯厚","他走那晚咱俩吵了几句。我听说，他在客栈吃了碗面。你替我问问，吃完没有？"]],func(): advance(g,0,"两只左鞋。去问杜芸娘那碗面。")), "先办正事",func(): service(g))
		1:
			g.show_dialog([["杜芸娘","我记得。他头一回说不要葱。小川吃面，向来要半把葱。"],["杜芸娘","我端过去，他就拿盘子把碗扣上了。我问给谁留的，他指了指制革坊。"],["陆承安","冯叔不吃葱？"],["杜芸娘","嗯。那孩子饿着肚子走了。我把面热了三回，后来汤都叫面吸干了。"],["杜芸娘","还有件事。桥南边的老渔翁捎过话，小川把油布包系在钓台底下，河水一涨，线就够不着了。"],["杜芸娘","他教过我，等鱼把底下的乱线拖出水面再捞。你去试试。"]],func(): advance(g,1,"桥南的油布包，等鱼带起沉线。"))
		3:
			choice(g,"五 色 蜡 线","冯厚掀开油布。五根鞋线织成了旧驿卒传信的扣。","照针脚理线",func(): puzzle(g,false), "先办正事",func(): service(g))
		4:
			g.show_dialog([["陆承安","鞋样上的五个针眼，正好合上这五个铜扣。"],["石刻","动一扣，左右俱应。两端不相接。五灯齐明，栅门始开。"]],func(): puzzle(g,true))
		5:
			choice(g,"地 下 铁 栅","铁链一下绷紧。一只穿着旧边军肩甲的狼将挡在鞋印前。","拔剑迎战",func(): preload("res://wolf_duel.gd").open(g,false,true),"先退到洞外",func(): g.toast("机关已开，随时可以回来。"))
		6:
			g.show_dialog([["陆承安","狼将退到暗处了。这只右鞋压在铁链下，夹层里缝着纸。墨洇了，只剩一句——"],["杜芸娘","“……吃过了，别往外跑。”"],["陆承安","你怎么知道？"],["杜芸娘","他拿我这儿的账纸写的。第一张写了个爹，划掉。第二张写了个对不住，也划掉。"],["杜芸娘","最后他说，我爹见了这三个字，只怕要连夜出关。我说那你写什么？"],["杜芸娘","他说，我就写我吃过了。"],["陆承安","可他没吃。"],["杜芸娘","是啊。你想好，怎么跟他爹说。"]],func(): advance(g,6,"纸条写在出关之前，不能拿来断定小川生死。"))
		7:
			choice(g,"纸 上 家 书","冯厚把凳子让给你。他一直站着，手里攥着那只左鞋。","先讲那碗面",func(): answer(g,true),"先把纸条念给他",func(): answer(g,false))
		8:
			if g.farming.day<=int(g.flags.get("shoe_night",-1)): return false
			var meal: bool=g.flags.get("shoe_meal",false)
			g.show_dialog([["冯厚","把脚抬一下。"],["陆承安","冯叔，这是……合我的脚？"],["冯厚","你从洞口回来，一路左脚深右脚浅。鞋底磨穿了，自己都不知道。"],["冯厚","小川的那双，我不拆了。剩下的皮子，我给巡夜的孩子们一人补一双。"],["陆承安","你还等他吗？"],["冯厚","等啊。总不能叫旁人的孩子，光着脚去替我找他。"],["冯厚","去吧。"+("今晚客栈有两碗面。一碗有葱，一碗没有。" if meal else "这封回信托你留在关上。就一句，爹也吃过了。")]],func():
				if stage(g)!=8: return
				g.relationships.reward_once("last_shoes",{"leather":8.0,"innkeeper":4.0},g)
				advance(g,8,"客栈的两碗面" if meal else "寄在关上的回信"))
	return true

static func service(g: Node) -> void:
	if g.npc_life.service_open("leather",g): g.craft_ui.show_menu(g,"leather")
	else: g.story_events.routine_menu("leather",g)

static func answer(g: Node,meal: bool) -> void:
	var lines: Array=[["陆承安","他把没放葱的面留给你。自己饿着肚子上了路。"],["冯厚","我知道。"],["陆承安","你知道？"],["冯厚","那晚我就在窗外。想他再喊我一声爹，我就进去。想了半宿。"]] if meal else [["陆承安","“爹，我吃过了，别往外跑。”"],["冯厚","他一说吃过了，就知道是没吃。小时候家里只剩一张饼，他也是这么说。"],["冯厚","你替我拿张纸来。往年都是我等他的信，该他等一回我的了。"]]
	lines.append_array([["陆承安","这话是他出关前写的。眼下他在哪儿，我还没查到。"],["冯厚","我知道。今天我想把铺子关早些。你明儿再来，好不好？"]])
	g.show_dialog(lines,func():
		if stage(g)!=7: return
		g.flags.shoe_meal=meal
		g.flags.shoe_night=g.farming.day
		advance(g,7,"说起那碗面" if meal else "读了那封信"))

static func choice(g: Node,title: String,body: String,left: String,yes: Callable,right: String,no: Callable) -> void:
	g.clear_modal(title)
	var page:=Wood.board(g,Vector2(776,284),title)
	var line: Label=g.label(body,19)
	line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	Wood.place(page,line,Rect2(37,48,656,93))
	Wood.place(page,g.button(left,func(): g.modal.hide(); yes.call()),Rect2(37,157,316,58))
	Wood.place(page,g.button(right,func(): g.modal.hide(); no.call()),Rect2(377,157,316,58))

static func puzzle(g: Node,cave: bool) -> void:
	var title:="铁 栅 · 回 响" if cave else "线 轴 · 家 书"
	g.clear_modal(title)
	var page:=Wood.board(g,Vector2(858,506),title)
	var clues:=["青后紧跟白，朱后紧跟黄。玄线左右各有两针。","白线早于黄线。每色只穿一次，依次选取。"]
	if cave: clues=["拨动铜扣时，自己和相邻的灯一同明灭。","让五灯全亮。最左与最右的灯互不相连。"]
	for i in range(2): Wood.place(page,g.label(clues[i],20),Rect2(48,48+i*39,724,38))
	var info: Label=g.label("",19)
	Wood.place(page,info,Rect2(48,284,720,51))
	var values: Array=[false,true,false,true,false] if cave else []
	var buttons: Array=[]
	for i in range(5):
		var index:=i
		var b: Button=g.button("",func(): touch(g,cave,values,buttons,info,index))
		buttons.append(b)
		Wood.place(page,b,Rect2(48+i*147,154,130,111))
	refresh(cave,values,buttons,info)
	Wood.place(page,g.button("重来",func(): puzzle(g,cave)),Rect2(48,362,215,56))
	Wood.place(page,g.button("一点提示",func():
		info.text="前两盏要同亮，先试第二扣。再从左往右看漏了哪盏。" if cave else "先摆中间的玄线。左右各能放下一对。"),Rect2(284,362,228,56))
	Wood.place(page,g.button("暂时离开",g.modal.hide),Rect2(533,362,234,56))

static func refresh(cave: bool,v: Array,buttons: Array,info: Label) -> void:
	var names:=PackedStringArray()
	for i in range(5):
		var b: Button=buttons[i]
		b.text=(("◆  明" if v[i] else "◇  暗") if cave else COLORS[i])
		b.add_theme_font_size_override("font_size",23)
		Wood.button(b,"primary" if (v[i] if cave else v.has(i)) else "normal")
		if not cave:
			b.disabled=v.has(i)
			if not b.disabled: b.add_theme_color_override("font_color",Color(INK[i]) if i!=3 else Color("725535"))
	if not cave:
		for index in v: names.append(COLORS[index])
	info.text="已点亮   %d / 5"%v.count(true) if cave else "针脚      "+"   ·   ".join(names)

static func touch(g: Node,cave: bool,v: Array,buttons: Array,info: Label,i: int) -> void:
	if stage(g)!=(4 if cave else 3): return
	if cave:
		for j in range(maxi(0,i-1),mini(5,i+2)): v[j]=not v[j]
	elif not v.has(i): v.append(i)
	g.play_sound("open")
	refresh(cave,v,buttons,info)
	if cave and v.count(true)!=5: return
	if not cave:
		if v.size()!=5: return
		if v!=[2,3,1,0,4]:
			info.text+="     线头打结了，重来试试。"
			return
	g.modal.hide()
	if cave:
		advance(g,4,"五灯齐明。铁栅后的守卫醒了。")
		g.show_dialog([["陆承安","门开了。等等，铁链那头有东西在喘气……"]],func(): talk(g,"cave_entry"))
	else:
		g.show_dialog([["冯厚","打开了。是半张鞋样，边上还有五个洞。"],["陆承安","这五个洞的间距，跟关外铁栅上的铜扣一样。"],["冯厚","这孩子，以前我教他在鞋底藏钱。他倒好，藏了一条路。"],["冯厚","承安，你听我说。要是里面难走，就往回走。你娘要是在，也得这么叮嘱你。"]],func(): advance(g,3,"鞋样上的五孔指向沙漠深处的洞口。"))
