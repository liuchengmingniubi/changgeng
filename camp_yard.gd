extends RefCounted

const CAPTAIN := Vector2(390,1025)
const SCOUT := Vector2(635,1025)
const ROSTER := Vector2(513,1172)
const ROSTER_ACCESS := ROSTER + Vector2(0,42)
const BARRACKS_ENTRY := Vector2(1240,1510)
const BARRACKS_RETURN := Vector2(1240,1380)
const TRAINING_AREA := Rect2(184,413,738,327)
const ARMORY_AREA := Rect2(992,414,491,327)
const STAFF_AREA := Rect2(222,944,580,365)
const LOGISTICS_AREA := Rect2(952,938,519,479)
const WALLS := [
	Rect2(0,0,1545,360), Rect2(1545,0,215,760), Rect2(1545,890,215,739),
	Rect2(0,1440,1110,189), Rect2(1370,1440,175,189),
]

# Base position, world width and the collision footprint at ground level.
const PROPS := [
	["standard",Vector2(214,485),92,Vector2(43,30)],
	["standard",Vector2(900,485),92,Vector2(43,30)],
	["dummy",Vector2(300,539),115,Vector2(58,30)], ["dummy",Vector2(470,539),115,Vector2(58,30)],
	["dummy",Vector2(640,539),115,Vector2(58,30)], ["dummy",Vector2(810,539),115,Vector2(58,30)],
	["post",Vector2(300,703),82,Vector2(46,34)], ["post",Vector2(470,703),82,Vector2(46,34)],
	["post",Vector2(640,703),82,Vector2(46,34)], ["post",Vector2(810,703),82,Vector2(46,34)],
	["rack",Vector2(1114,537),208,Vector2(166,42)], ["rack",Vector2(1363,537),208,Vector2(166,42)],
	["supplies",Vector2(1114,681),154,Vector2(113,35)], ["supplies",Vector2(1363,681),154,Vector2(113,35)],
	["standard",Vector2(274,1016),82,Vector2(39,26)], ["standard",Vector2(752,1016),82,Vector2(39,26)],
	["roster",ROSTER,124,Vector2(78,32)],
	["supplies",Vector2(1064,1063),138,Vector2(100,33)], ["supplies",Vector2(1414,1063),138,Vector2(100,33)],
	["standard",Vector2(1131,1396),88,Vector2(43,28)], ["standard",Vector2(1349,1396),88,Vector2(43,28)],
]

static func footprint(prop: Array) -> Rect2:
	return Rect2(prop[1]-prop[3]*0.5,prop[3])
