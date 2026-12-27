extends RefCounted
const Motion = preload("res://weapon_motion.gd")
const WEAPONS := {
	"军用旧铁剑": {"kind": "剑", "attack": 18, "duration": 0.5, "crit": 0.08, "pierce": 0, "reach": 92, "cone": 0.5, "combo": 3},
	"甲锋剑": {"kind": "剑", "attack": 24, "duration": 0.5, "crit": 0.1, "pierce": 0, "reach": 92, "cone": 0.5, "combo": 3},
	"岩鳞剑": {"kind": "剑", "attack": 33, "duration": 0.55, "crit": 0.14, "pierce": 0, "reach": 92, "cone": 0.5, "combo": 3},
	"军用铁枪": {"kind": "长枪", "attack": 20, "duration": 0.66, "crit": 0.06, "pierce": 0, "reach": 128, "half_width": 16, "combo": 2},
	"蝎尾长枪": {"kind": "长枪", "attack": 27, "duration": 0.72, "crit": 0.08, "pierce": 0, "reach": 128, "half_width": 16, "combo": 2},
	"蝠翼长枪": {"kind": "长枪", "attack": 31, "duration": 0.62, "crit": 0.12, "pierce": 0, "reach": 128, "half_width": 16, "combo": 2},
	"军用铁锤": {"kind": "战锤", "attack": 42, "duration": 1.1, "crit": 0.04, "pierce": 0.2, "reach": Motion.HAMMER_REACH, "cone": 0.5, "combo": 1},
	"厚甲锤": {"kind": "战锤", "attack": 54, "duration": 1.2, "crit": 0.06, "pierce": 0.3, "reach": Motion.HAMMER_REACH, "cone": 0.5, "combo": 1},
	"岩背重锤": {"kind": "战锤", "attack": 68, "duration": 1.35, "crit": 0.08, "pierce": 0.4, "reach": Motion.HAMMER_REACH, "cone": 0.5, "combo": 1},
}
const LEGACY_SPEARS := {"铁钩镰": "军用铁枪", "蝎尾镰": "蝎尾长枪", "蝠翼镰": "蝠翼长枪"}
const ARMOR := {"破旧铁甲": {"slot": "护甲", "attack": 0, "defense": 5, "hp": 0}, "甲壳盔": {"slot": "头盔", "attack": 0, "defense": 5, "hp": 5}, "甲壳护甲": {"slot": "护甲", "attack": 0, "defense": 9, "hp": 10}, "甲壳护腿": {"slot": "护腿", "attack": 0, "defense": 5, "hp": 5}, "蝎壳盔": {"slot": "头盔", "attack": 0, "defense": 4, "hp": 5}, "蝎壳护甲": {"slot": "护甲", "attack": 4, "defense": 8, "hp": 10}, "蝎壳护腿": {"slot": "护腿", "attack": 0, "defense": 5, "hp": 5}, "厚甲盔": {"slot": "头盔", "attack": 0, "defense": 7, "hp": 10}, "厚甲护甲": {"slot": "护甲", "attack": 0, "defense": 13, "hp": 20}, "厚甲护腿": {"slot": "护腿", "attack": 0, "defense": 7, "hp": 10}, "岩鳞盔": {"slot": "头盔", "attack": 0, "defense": 9, "hp": 15}, "岩鳞护甲": {"slot": "护甲", "attack": 0, "defense": 16, "hp": 30}, "岩鳞护腿": {"slot": "护腿", "attack": 0, "defense": 9, "hp": 15}, "旧布腰带": {"slot": "腰带", "attack": 0, "defense": 0, "hp": 5}, "浅泉石坠": {"slot": "项链", "attack": 0, "defense": 0, "hp": 15}, "赤铜戒": {"slot": "戒指", "attack": 3, "defense": 0, "hp": 0}, "皮绳手环": {"slot": "手环", "attack": 2, "defense": 0, "hp": 0}, "破旧皮革手套": {"slot": "手套", "attack": 1, "defense": 0, "hp": 0}, "破旧皮革腰带": {"slot": "腰带", "attack": 0, "defense": 0, "hp": 5}, "破旧皮革鞋靴": {"slot": "鞋靴", "attack": 0, "defense": 1, "hp": 0}, "普通皮革手套": {"slot": "手套", "attack": 2, "defense": 0, "hp": 0}, "普通皮革腰带": {"slot": "腰带", "attack": 0, "defense": 0, "hp": 10}, "普通皮革鞋靴": {"slot": "鞋靴", "attack": 0, "defense": 2, "hp": 0}}
const RECIPES := {"甲壳盔": {"owner": "smith", "materials": {"甲壳": 1, "铁锭": 1}, "book": "制作书·甲壳盔", "level": 3, "fee": 7, "price": 14}, "甲壳护甲": {"owner": "smith", "materials": {"甲壳": 2, "铁锭": 2, "皮革": 2}, "book": "制作书·甲壳护甲", "level": 3, "fee": 7, "price": 14}, "甲壳护腿": {"owner": "smith", "materials": {"甲壳": 1, "铁锭": 1, "皮革": 2}, "book": "制作书·甲壳护腿", "level": 3, "fee": 7, "price": 14}, "蝎壳盔": {"owner": "smith", "materials": {"蝎壳": 1, "铁锭": 1}, "book": "制作书·蝎壳盔", "level": 6, "fee": 10, "price": 20}, "蝎壳护甲": {"owner": "smith", "materials": {"蝎壳": 2, "铁锭": 2, "皮革": 2}, "book": "制作书·蝎壳护甲", "level": 6, "fee": 10, "price": 20}, "蝎壳护腿": {"owner": "smith", "materials": {"蝎壳": 1, "铁锭": 1, "皮革": 2}, "book": "制作书·蝎壳护腿", "level": 6, "fee": 10, "price": 20}, "厚甲盔": {"owner": "smith", "materials": {"甲壳盔": 1, "厚甲片": 1}, "book": "", "level": 0, "fee": 5, "price": 0}, "厚甲护甲": {"owner": "smith", "materials": {"甲壳护甲": 1, "厚甲片": 1}, "book": "", "level": 0, "fee": 5, "price": 0}, "厚甲护腿": {"owner": "smith", "materials": {"甲壳护腿": 1, "厚甲片": 1}, "book": "", "level": 0, "fee": 5, "price": 0}, "岩鳞盔": {"owner": "smith", "materials": {"岩鳞": 1, "蝠牙": 1}, "book": "制作书·岩鳞盔", "level": 15, "fee": 19, "price": 38}, "岩鳞护甲": {"owner": "smith", "materials": {"岩鳞": 2, "皮革": 2, "蝠翼": 1}, "book": "制作书·岩鳞护甲", "level": 15, "fee": 19, "price": 38}, "岩鳞护腿": {"owner": "smith", "materials": {"岩鳞": 2, "皮革": 1}, "book": "制作书·岩鳞护腿", "level": 15, "fee": 19, "price": 38}, "甲锋剑": {"owner": "smith", "materials": {"铁锭": 2, "甲壳": 3, "皮革": 1}, "book": "制作书·甲锋剑", "level": 3, "fee": 7, "price": 14}, "岩鳞剑": {"owner": "smith", "materials": {"铁锭": 4, "岩鳞": 4, "皮革": 1}, "book": "制作书·岩鳞剑", "level": 15, "fee": 19, "price": 38}, "军用铁枪": {"owner": "smith", "materials": {"铁锭": 2, "皮革": 1}, "book": "制作书·军用铁枪", "level": 3, "fee": 7, "price": 14}, "蝎尾长枪": {"owner": "smith", "materials": {"铁锭": 3, "蝎尾": 1, "蝎壳": 2, "皮革": 1}, "book": "制作书·蝎尾长枪", "level": 6, "fee": 10, "price": 20}, "蝠翼长枪": {"owner": "smith", "materials": {"铁锭": 3, "蝠翼": 3, "蝠牙": 1, "皮革": 1}, "book": "制作书·蝠翼长枪", "level": 12, "fee": 16, "price": 32}, "军用铁锤": {"owner": "smith", "materials": {"铁锭": 3, "皮革": 1}, "book": "制作书·军用铁锤", "level": 3, "fee": 7, "price": 14}, "厚甲锤": {"owner": "smith", "materials": {"铁锭": 4, "甲壳": 3, "厚甲片": 2, "皮革": 1}, "book": "制作书·厚甲锤", "level": 9, "fee": 13, "price": 26}, "岩背重锤": {"owner": "smith", "materials": {"铁锭": 5, "岩鳞": 6, "皮革": 2}, "book": "制作书·岩背重锤", "level": 18, "fee": 22, "price": 44}, "衬带": {"owner": "leather", "materials": {"皮革": 1, "粗布": 1}, "book": "", "level": 0, "fee": 2, "price": 0}, "皮革": {"owner": "leather", "materials": {"兽皮": 2}, "book": "", "level": 0, "fee": 10, "price": 0}}
const DROPS := {
	"普通甲壳虫": {"coins": [3, 5], "materials": {"甲壳": [0.8, 1, 1]}},
	"厚甲甲壳虫": {"coins": [7, 10], "materials": {"甲壳": [0.9, 1, 2], "厚甲片": [0.4, 1, 1]}},
	"沙蝎": {"coins": [8, 12], "materials": {"蝎壳": [1.0, 1, 2], "蝎尾": [0.45, 1, 1]}},
	"蝙蝠": {"coins": [6, 10], "materials": {"蝠翼": [1.0, 1, 2], "蝠牙": [0.4, 1, 1]}},
	"岩背蜥": {"coins": [14, 20], "materials": {"岩鳞": [1.0, 1, 2]}},
	"荒漠狼": {"coins": [8, 13], "materials": {"兽皮": [0.55, 1, 1]}},
}

static func describe(item: String) -> String:
	if WEAPONS.has(item):
		var w: Dictionary=WEAPONS[item]
		return "%s · 攻击%d · 暴击%d%% · 间隔%.2f秒\n攻击距离%d · 破甲%d%%" % [w.kind,w.attack,int(w.crit*100),w.duration,w.reach,int(float(w.pierce)*100)]
	if ARMOR.has(item):
		var a: Dictionary=ARMOR[item]
		return "%s · 攻击%+d 防御%+d 生命上限%+d" % [a.slot,a.attack,a.defense,a.hp]
	return "工艺材料"
