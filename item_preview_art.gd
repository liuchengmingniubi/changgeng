extends RefCounted

const EXTRA_ATLAS := "res://assets/art/item_previews/supplemental.png"
const OUTFIT_ATLAS := "res://assets/art/item_previews/outfits.png"
const EXTRA_ITEMS := [
	"清水", "沙金麦", "衬带", "麻绳", "旧军扣",
	"《材料大全》", "《草药大全》", "旧线轴", "粗陶碗", "药粉",
	"回息药水", "解毒药", "止血绷带", "旧布腰带", "浅泉石坠",
	"赤铜戒", "皮绳手环", "普通皮革手套", "普通皮革腰带", "普通皮革鞋靴",
]
const EXTRA_REGIONS := [
	Rect2(34,12,261,277), Rect2(300,10,258,279), Rect2(559,28,269,253), Rect2(847,39,285,240), Rect2(1152,50,223,211),
	Rect2(10,301,271,260), Rect2(295,308,261,255), Rect2(579,300,224,268), Rect2(830,324,290,222), Rect2(1118,324,278,229),
	Rect2(31,567,244,288), Rect2(320,568,228,278), Rect2(557,584,271,263), Rect2(841,590,275,263), Rect2(1129,565,262,283),
	Rect2(26,888,231,200), Rect2(271,884,287,202), Rect2(554,855,283,253), Rect2(836,880,280,209), Rect2(1126,850,253,260),
]
const OUTFIT_REGIONS := [
	Rect2(128,0,320,512), Rect2(608,0,320,512), Rect2(1088,0,320,512),
	Rect2(128,512,320,512), Rect2(608,512,320,512),
]
const OUTFIT_GRIP := Vector2(0.25, 0.695)
static var atlases: Dictionary = {}

static func atlas(path: String) -> Texture2D:
	if not atlases.has(path):
		var texture: Texture2D
		if ResourceLoader.exists(path, "Texture2D"):
			texture = load(path)
		elif FileAccess.file_exists(path):
			var source := Image.load_from_file(path)
			if source != null and not source.is_empty():
				texture = ImageTexture.create_from_image(source)
		atlases[path] = texture
	return atlases[path]

static func draw_extra(canvas: Node, item: String, area: Rect2) -> bool:
	var lookup := item
	if item == "刻名水壶":
		lookup = "清水"
	if lookup.begins_with("破旧皮革"):
		lookup = lookup.replace("破旧皮革", "普通皮革")
	var index := EXTRA_ITEMS.find(lookup)
	if index < 0:
		return false
	var texture := atlas(EXTRA_ATLAS)
	if texture == null:
		return false
	var source: Rect2 = EXTRA_REGIONS[index]
	var scale_ := minf(area.size.x / source.size.x, area.size.y / source.size.y)
	var size_ := source.size * scale_
	var color := Color("c4aa8b") if lookup != item else Color.WHITE
	canvas.draw_texture_rect_region(texture, Rect2(area.get_center() - size_ * 0.5, size_), source, color)
	return true
