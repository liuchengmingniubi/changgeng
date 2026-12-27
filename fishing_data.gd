extends RefCounted
## V0.33 钓鱼数值表：鱼价、基础权重与环境/鱼饵/鱼竿倍率。
## 权重不是固定百分比；最终概率由当前地点、天气、时段、抛投距离、鱼饵和引鱼属性共同决定。
## 所有乘数同乘于基础权重后归一化，因此这里的数字保持可读、可调。

const NAMES := ["银沙鲫", "青鳞鲤", "石斑鳅", "月牙鲶", "赤尾鳟", "金背鲤"]
const PRICES := [10, 18, 26, 40, 58, 96]

## 三个钓台的基础权重（合计均为 100）。
const BASE_WEIGHTS := [
	[52.0, 26.0, 12.0, 5.0, 3.0, 2.0],
	[40.0, 29.0, 16.0, 8.0, 5.0, 2.0],
	[30.0, 28.0, 21.0, 11.0, 7.0, 3.0],
]

## 细雨时鱼口更活跃，越稀有的鱼受益越明显。
const RAIN := [0.85, 1.05, 1.15, 1.55, 1.75, 1.35]
## 入夜（18:00 后或 7:00 前），月牙鲶与金背鲤更愿意开口。
const NIGHT := [0.72, 0.95, 1.05, 1.85, 1.15, 1.55]
## 抛投距离达到有效距离 72% 时进入深水区，稀有大鱼权重大增。
const DEEP := [0.45, 0.72, 1.0, 1.35, 1.85, 2.2]
const BAIT_MODS := {
	"": [1.0, 1.0, 1.0, 1.0, 1.0, 1.0],
	"麦糠团": [1.2, 0.95, 0.75, 0.55, 0.3, 0.2],
	"草虫团": [0.85, 1.45, 1.7, 1.2, 0.7, 0.35],
	"酒香谷饵": [0.55, 0.9, 1.1, 1.6, 2.2, 2.6],
}
const DEEP_THRESHOLD := 0.72

const NOTES := [
	"银沙鲫：浅滩常客，麦糠团易得。",
	"青鳞鲤：草虫团易得，雨夜也开口。",
	"石斑鳅：桥墩石缝，偏爱草虫团。",
	"月牙鲶：夜雨活跃，爱酒香谷饵。",
	"赤尾鳟：雨夜深投，酒香谷饵可遇。",
	"金背鲤：传说大鱼，需深投与好饵。",
]

static func name_of(index: int) -> String:
	return NAMES[clampi(index, 0, NAMES.size() - 1)]

static func price(index: int) -> int:
	return int(PRICES[clampi(index, 0, PRICES.size() - 1)])

static func is_night(minutes: int) -> bool:
	return minutes >= 1080 or minutes < 420

static func is_deep(effective_power: float) -> bool:
	return effective_power >= DEEP_THRESHOLD

## 计算当前条件下六种鱼的原始权重（未归一化，方便测试比较倍率）。
## pier：0 河湾浅滩 / 1 桥北钓台 / 2 下游芦苇荡
static func weights(pier: int, deep: bool, rainy: bool, night: bool, bait_id: String, lure_percent: int) -> Array[float]:
	var base: Array = BASE_WEIGHTS[clampi(pier, 0, BASE_WEIGHTS.size() - 1)]
	var bait: Array = BAIT_MODS.get(bait_id, BAIT_MODS[""])
	var out: Array[float] = []
	for i in range(NAMES.size()):
		var v := float(base[i])
		if rainy:
			v *= float(RAIN[i])
		if night:
			v *= float(NIGHT[i])
		if deep:
			v *= float(DEEP[i])
		v *= float(bait[i])
		if i >= 3:
			v *= 1.0 + maxf(0.0, float(lure_percent)) / 100.0
		out.append(maxf(0.0001, v))
	return out

static func total_weight(w: Array) -> float:
	var total := 0.0
	for value in w:
		total += float(value)
	return total

## 返回各鱼的概率百分数（按权重归一化，保留浮点精度）。
static func percentages(w: Array) -> Array[float]:
	var total := total_weight(w)
	var out: Array[float] = []
	for value in w:
		out.append(0.0 if total <= 0.0 else float(value) * 100.0 / total)
	return out

## 用传入的随机数源按权重挑选鱼的索引；界面和测试用同一份数据。
static func pick(rng: RandomNumberGenerator, w: Array) -> int:
	var total := total_weight(w)
	if total <= 0.0:
		return 0
	var roll := rng.randf() * total
	var acc := 0.0
	for i in range(w.size()):
		acc += float(w[i])
		if roll < acc:
			return i
	return w.size() - 1

## 给界面用的一行解释。
static func condition_note(pier: int, deep: bool, rainy: bool, night: bool, bait_id: String) -> String:
	var bits: Array[String] = ["钓台" + str(pier + 1)]
	bits.append("细雨" if rainy else "晴")
	bits.append("入夜" if night else "白昼")
	bits.append("深投" if deep else "近投")
	bits.append("无饵" if bait_id == "" else bait_id)
	return " · ".join(bits)
