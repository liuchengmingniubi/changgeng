# 长庚 · 东沙旧事 v0.34（支线）：持剑手臂比例修正

- 基线：`e1188c4`（GPT v0.32 快照），支路 `deepseek/hero-attack-v0.34`。
- 用户反馈：攻击时拿剑的手会弯曲或伸长，人物比例发生变化。只改剑类攻击的近侧持剑手臂；不改主角四向行走帧、数值、剧情、存档、格挡/受击、其它武器及徒手动作。
- 不动原版 worktree 与主工程 `main`；本支线只改由生成器写出的剑类攻击资源和对应数据。

## 根因

`locked_attack_renderer` 的 78 张外套锁定图集把躯干固定在走路待机帧，并固定从 `NEAR[direction]` 肩点画面向前臂、手掌和剑。原 `tools/pixel/attack_frames.py` 的每帧 `elbow` / `grip` 来自逐格手绘坐标，没有约束臂长。以固定肩点统计原数据：

- 上臂 `shoulder → elbow`：2.24–22.47 px
- 前臂 `elbow → grip`：1.00–21.10 px
- 握点到肩 `reach`：1.41–38.08 px

静止/收招帧大约为前臂 7–8 px、上臂 7–8 px，所以挥剑时袖子会被拉成“橡皮手”。旧 `hero_attack_cels` 的 shift/dip 会让 draw_cel 的肩点每帧移动，而 locked 图集不移动肩点，两条渲染链叠加后问题更明显。

## 处理

- `tools/pixel/attack_frames.py` 成为肩点唯一数据源（新增 `NEAR`），并新增 `SWORD_ARM_UPPER = 10.5`、`SWORD_ARM_FORE = 8.5`、`SWORD_ARM_MIN_REACH = 6.0`、`SWORD_ARM_MAX_REACH = 19.0`。
- 在 `CLIPS` 生成完成后统一正则化剑类三种动作（`sword` / `sword_thrust` / `sword_rise`）所有方向、所有帧：握点超出可达半径时沿“肩→手”方向压到圆边界，并在相邻格点选取最接近理想点且仍在 [6, 19] 内的整点；肘点按固定 10.5 / 8.5 的刚性两臂求两圆交点，取最接近原手绘肘的一解。保留 `angle` / `shift` / `dip` / `spare`。
- 因像素取整，三个前刺帧原本仅靠超出 19 px 的手距区分；压紧后会完全同姿。`_stabilize_sword_arms()` 在相邻规范化姿势 `(elbow, grip, angle)` 完全相同时把剑角收 1°（仍在原剑招命中判定窗口允许范围内），避免定格。
- `tools/draw_attack_frames.py` 改为共用 `NEAR`；`write_metadata()` 额外导出 `ELBOWS`、`SWORD_SHOULDER`、`SWORD_ARM_UPPER`、`SWORD_ARM_FORE`，供测试读取。原有 `SETS` / `STARTS` / `ANGLES` / `GRIPS` 保持同名同结构，调用方无需改代码。
- 重新运行 `python -m tools.draw_attack_frames` 与 `python -m tools.build_locked_attacks`，同步生成 `hero_attack_frame_data.gd`、三张剑类 `hero_attack_cels`、6 套穿搭 × 3 张剑类锁定图集以及 `layers/{back,sleeve,grip}-*_sword.png`。未改任何手绘源图、其它武器资源或其它的原版 PNG。
- `assets/art/locked_attacks/layout.json` 仅三张剑类图集的 `cell` / `anchor` 因外包范围缩小而改变：`iron_sword` 157×153→133×135，`shell_sword` / `scale_sword` 161×156→137×138；原 `locked_attack_renderer.gd` 按布局数据动态读取，没有写死尺寸。`STARTS` 的 14 帧节奏、伤害窗口、连击编号均未改。

## 结果（四向、三招、全 168 帧）

- 规范化后（取整前）：上臂固定 10.5 px、前臂固定 8.5 px、reach ≤ 19 px。
- 取整后：上臂 9.90–10.82 px、前臂 7.81–9.00 px，最大相对设定误差 < 0.75 px；reach 6.0–19.0 px。
- 剑类锁定稿 Cell 高从 153/156 降到 135/138；仍以同一脚下锚点绘制，所以世界位置、脚底落点不变，只是收敛了外伸的手臂包围盒。
- 现有 78 张 locked 图集仍覆盖裸装 + 5 套整装 + 混搭；`hero_iron_animation` 的 1064 张绘制检查（含前刺窗口角度）通过。新增的 1° 收剑只落在规范前的同姿前刺帧。

## 测试

在 `changgeng-hero-v0.34` 使用 Godot 4.3（`APPDATA` 指向本 worktree `_userdata`）：

- `tests/sword_arm_v34.gd`（新增）：`PASS 168 sword-arm frames: fixed bone lengths, capped reach, distinct adjacent poses`
- `tests/hero_iron_animation.gd`：`PASS 1064 drawn cels, fixed foot pivot, four directions, hit frames and damage flash`
- `tests/locked_attack_frames.gd`：`PASS 78 atlases, armor occlusion, locked sword body and free arm, mixed model and invisible accessories`
- `tests/animation_inventory.gd`：`PASS: 18 slots, paging, stack count, selection, attack recovery, walk start/stop`
- `tests/hero_map_v4.gd`：`PASS: v4 atlas, sixteen frames, four directions and shared map renderer`
- `tests/visual_geometry_v26.gd`：`PASS v26: ... no limb stretching ...`
- `tests/smoke.gd`：`PASS: complete opening, out-of-order exploration, crafting, relationships, save/load`

（`ERROR: Failed to read the root certificate store.` 是本机 Godot 启动时的证书存储噪声，不影响上述 PASS；测试后已把 Godot 4.3 改写出的无关 `*.import` 变更全部还原。）

## 已知边界

- 本次只处理剑类 `sword` / `sword_thrust` / `sword_rise` 的持剑近臂；长枪、锤、工具、空手沿用原坐标（原版这些动作另有固定肩约束，未在本次用户反馈范围）。
- 手臂固定在像素格上，因此仍有取整带来的一像素级关节抖动；这是像素稿的正常量化，不是抽长。
- 没有修改 main.gd、存档结构、角色行走贴图或任何正式台词/UI。本修复只在支路，未合入 main，也尚未推送远端。
