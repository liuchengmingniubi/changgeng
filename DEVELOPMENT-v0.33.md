# 长庚 · 东沙旧事 v0.33：沙河垂钓实机、自制钓具与鱼价

## 工作区与基线

- 工作区：`D:\AAA.gpt gamemade\changgeng-fishing-v0.33`，独立分支 `deepseek/fishing-v0.33`。
- 基线：`e1188c4 chore: snapshot GPT fishing v0.32 workspace before DeepSeek fishing revamp`，即从 ChatGPT 本地最新工程复制出的快照。
- 原 ChatGPT 工程目录与素材始终未写入；本次没有修改任何 PNG、SVG、角色外观、UI 主题或既有剧情台词。钓景、竿身和钓具图标是新的 GDScript 矢量绘制，不改素材文件。
- 引擎：工作区内 `engine\Godot_v4.3-stable_win64_console.exe`。下文命令均在上述工作区执行。

## 完成内容

### 1. 钓台实机画面：主角身后第三人称，手上出现真实鱼竿

- 靠近沙河任一钓台按 F（`interact("fish_0")` / `fish_1` / `fish_2`）后，`village_fishing.gd` 把原有模态窗口铺满 1280×800，改由 `_draw_scene`、`_draw_hero`、`_draw_rod`、`_draw_line_and_bobber`、`_draw_hud` 实时绘制一整套钓景。
- 画面为从主角背后看出去的水岸视角：前方是沙河和对岸，两侧是芦苇、木桩与远处山影；手边有装饵木盒、鱼篓；主角背对镜头位于 (640, 744)，右侧手持钓竿，竿梢与握点之间由 `_quad` 生成弯曲竿身；穿装备时沿用 `actor_visual` 的装备显示。
- 鱼竿随状态真实入画：`READY/CHARGE` 准备与后摆蓄力、`CAST` 前抛、`WAIT/BITE` 轻颤、`FIGHT` 随张力弯竿；竿梢、钓线、浮标、涟漪、水下鱼影均逐帧绘制。五种钓竿的竿身配色、缠柄、节纹、鳞饰、金饰不同，不是只换名字。
- 操作保持原垂钓键位：长按或松开空格/F/鼠标左键抛竿收线，A/D 控线，Esc 退出，鼠标点底栏按钮同样有效。新增 C 打开钓具制作/收起，R 换竿，B 换饵；仅 `READY/RESULT` 允许换竿换饵。退出仍走原来的 `g.modal.hide()`；其它菜单的 `clear_modal` 会把模态框恢复成原木匣样式。
- 新界面仅由现有 `jade_theme.gd` 的主题接口、字体和颜色绘制，没有改 `jade_theme.gd`、`actor_visual.gd`、素材或 UI 主题参数。正式美术可后续只替换本模块的 `_draw_*`。

### 2. 钓台不再送竿送饵：自制 / 康裕购买

- 新文件 `fishing_gear.gd` 管理 5 根鱼竿、3 种鱼饵；`village_fishing.gd` 的 `_missing_reason()` 与 `press()` 抛竿前都会检查，无竿无饵不能抛。`Gear.active_rod/active_bait` 从库存与 `g.flags["fishing_rod"/"fishing_bait"]` 回退选择；无库存时返回空。
- 右侧“渔具制作 [C]”内点击制作，材料与铜钱一次性扣除，成品进入原 `inventory` 并 `bag_stacks.sync(g)`，新竿/新饵自动选用。配方替代原来免费借竿、免费蚯蚓的入口；`commerce.stock` 把 8 件钓具加入康裕商品，玩家可在店里买，也可视需要把鱼竿/鱼饵回售康裕。旧鱼价、河鲜饼配方未改结构。

**鱼竿（属性均为百分比）**

| 名称 | 收线 reel | 控线 calm | 远投 reach | 引鱼 lure | 省饵 save | 自制材料（工钱） | 康裕售价 / 回收 |
|---|---:|---:|---:|---:|---:|---|---:|
| 短竹手竿 | +8 | +10 | +12 | +0 | +0 | 铜锭×1、粗布×1（3 文） | 48 / 24 |
| 皮缠韧竿 | +15 | +26 | +15 | +4 | +5 | 皮革×1、粗布×2、铜锭×1（6 文） | 96 / 45 |
| 蝎尾远投竿 | +12 | +15 | +42 | +8 | +6 | 蝎尾×1、蝎壳×2、粗布×1（12 文） | 168 / 80 |
| 岩鳞硬竿 | +32 | +26 | +22 | +6 | +10 | 岩鳞×2、厚甲片×1、皮革×1（18 文） | 248 / 120 |
| 金背名匠竿 | +45 | +40 | +50 | +20 | +18 | 黄金×1、白银×1、蝠翼×2、皮革×1（36 文） | 680 / 300 |

- 收线：收线时体力消耗速度乘 `1 + reel/100`（受张力与鱼冲力影响）。
- 控线：张力上涨段额外减少 `calm`% 的涨幅。
- 远投：有效蓄力为 `clamp(power × (1 + reach/100), 0, 1)`，影响深水判定和浮标距离。
- 引鱼：稀有权重（月牙鲶、赤尾鳟、金背鲤）额外乘 `1 + lure/100`。
- 省饵：抛竿扣饵时按 `save%` 概率不扣这一份；即使最后一份也没扣，显示仍用本次 `bait_used`，不会出现“还在钓却显示无饵”的旧问题。
- 所有材料来自既有渠道：铜锭/铁锭康裕，粗布裁缝或多摊，皮革冯厚/马九，蝎壳/蝎尾/蝠翼/蝠牙/岩鳞关外训练后掉落，厚甲片厚甲甲壳虫，甘草第一章后康裕，沙麦/基础草药种植，白银/黄金中高阶委托奖励；未新增采集点或改掉落表。

**鱼饵**

| 名称 | 效果（权重偏好） | 自制材料（成品数，工钱） | 康裕售价 / 回收 |
|---|---|---|---:|
| 麦糠团 | 偏向银沙鲫 | 沙麦×1 → 2 个，0 文 | 2 / 1 |
| 草虫团 | 偏向青鳞鲤、石斑鳅、月牙鲶 | 沙麦×1、基础草药×1 → 2 个，0 文 | 6 / 3 |
| 酒香谷饵 | 偏向月牙鲶、赤尾鳟、金背鲤 | 沙麦×2、甘草×1 → 2 个，0 文 | 14 / 7 |

- 新玩家起步路线：买/种沙麦直接制麦糠团；短竹手竿可用 1 铜锭 + 1 粗布 + 3 文工钱自造，或 48 文在康裕购买。旧存档没有鱼竿/鱼饵时，可自造或购买后再钓。
- 材料来源、数据与接口均在 `fishing_gear.gd`；`craft_ui.gd`/`craft_catalog.gd` 的既有制作系统未改。

### 3. 每种鱼的概率与售价

| 鱼 | 旧售价 | 新售价 | 基本特点 |
|---|---:|---:|---|
| 银沙鲫 | 8 | 10 | 浅滩常客、麦糠团 |
| 青鳞鲤 | 13 | 18 | 草虫团、雨夜 |
| 石斑鳅 | 15 | 26 | 桥墩、草虫团 |
| 月牙鲶 | 21 | 40 | 夜雨、酒香谷饵 |
| 赤尾鳟 | 26 | 58 | 雨夜深投、酒香谷饵 |
| 金背鲤 | 38 | 96 | 深投好饵的稀有鱼 |

- 新文件 `fishing_data.gd` 保存基础权重、雨天 `RAIN`、夜间 `NIGHT`、深水 `DEEP`（有效蓄力≥72%）、鱼饵 `BAIT_MODS` 和引鱼倍率；六种鱼权重均大于 0，最终按总权重归一化，由 `pick(rng,w)` 抽样，UI 与测试共用同一份数据。
- 基础概率（三个钓台、晴、白昼、近投、无饵）：钓台 1 为 52/26/12/5/3/2%，钓台 2 为 40/29/16/8/5/2%，钓台 3 为 30/28/21/11/7/3%。以三处基础期望鱼价计约 18.66/21.40/24.84 文/条（旧价按旧权重约 11.93 文/条）；更好的竿、饵、深夜、细雨、深投会提高稀有鱼占比（钓台 3 夜雨深投酒香谷饵+引鱼 20% 时示例约 1.9/7.4/11.4/33.5/28.2/17.6%，期望约 51.2 文/条，需好竿好饵与准确操作）。售价都低于自制/购买价倒挂风险由 `Gear.SELL` 控制；鱼价同时同步到 `commerce.SELL` 与 `village_fishing` 结算，`fishing_v31.gd` 断言已改为 10 文。
- 概率、价格与倍率集中可调；数值是当前版本建议值，正式美术/策划若定新表，只改 `fishing_data.gd` 的 `PRICES/BASE_WEIGHTS/RAIN/NIGHT/DEEP/BAIT_MODS` 与 `fishing_gear.gd` 的 `STATS/RECIPES/BUY/SELL`。

### 4. 鱼竿图标、物品说明与图鉴

- 新文件 `fishing_art.gd`：用矢量路径代码画 5 根竿和 3 种饵，`item_art.gd` 的 `draw()` 优先调用它，因此背包、快捷栏、商店、物品图鉴、制作面板都会出现对应物品图标；不改 `assets` 图片。
- `main.gd` 的 `item_description` 在旧鱼/物品分支前接 `Gear.description`：鱼竿显示五项属性+配方提示；鱼饵显示说明+偏好+配方；商店、背包和图鉴均复用。
- `item_catalog_ui.all_items()` 会自动从 `commerce.stock("merchant")` 收集 8 件新钓具并出现在图鉴中（本机 4.3 下 item_catalog 用例在第 23 行的旧模态框高度断言失败，基线 e1188c4 同样失败，见“已知问题”）。

## 数据结构

```gdscript
# inventory（原有 Dictionary[String, int]，不需要新表）
{"短竹手竿": 1, "麦糠团": 23, "银沙鲫": 1}
# flags（可缺省；打开垂钓时 Gear.ensure_save() 写入/回退）
{"fishing_rod": "短竹手竿", "fishing_bait": "麦糠团"}

# fishing_gear.gd 示例
ROD_ORDER = ["短竹手竿", "皮缠韧竿", "蝎尾远投竿", "岩鳞硬竿", "金背名匠竿"]
BAIT_ORDER = ["麦糠团", "草虫团", "酒香谷饵"]
STATS["蝎尾远投竿"] = {"reel": 12, "calm": 15, "reach": 42, "lure": 8, "save": 6}
RECIPES["短竹手竿"] = {"materials": {"铜锭": 1, "粗布": 1}, "fee": 3, "count": 1}
BAITS["酒香谷饵"] = {"price": 14, "sell": 7, "desc": "…", "hint": "月牙鲶、赤尾鳟、金背鲤"}

# fishing_data.gd 示例
NAMES  = ["银沙鲫", "青鳞鲤", "石斑鳅", "月牙鲶", "赤尾鳟", "金背鲤"]
PRICES = [10, 18, 26, 40, 58, 96]
weights(pier, deep, rainy, night, bait_id, lure_percent) -> Array[float]  # 未归一化
```

- `fishing_gear.gd` API：`has_item(item)`、`is_rod/is_bait`、`stats(item)`、`stats_text(item)`、`buy_price/sell_price`、`recipe(item)`、`bag_used(g)`、`active_rod/active_bait(g)`、`ensure_save(g)`、`cycle_rod/cycle_bait(g,direction=1)`、`consume_bait(g,item)->bool`、`can_craft(g,item)->{ok,msg}`、`craft(g,item)->{ok,msg,item?,count?}`、`description(item)`。
- `fishing_data.gd` API：`name_of/price`、`is_night(minutes)`、`is_deep(effective_power)`、`weights(pier,deep,rainy,night,bait_id,lure_percent)->Array[float]`、`total_weight/percentages/pick(rng,w)`、`condition_note(...)`。
- `village_fishing.gd` 可调用入口：`open(game,index)`（原交互入口保持）、`press(down)`、`step(dt,axis)`、`phase(next)`、`pick(bait="")`、`land_fish()`、`effective_power()`、`_weights_now(source_bait="")`（私有但测试可读）、`toggle_craft()`、`craft(item)->Dictionary`、`cycle_rod()/cycle_bait()`。状态枚举 `READY/CHARGE/CAST/WAIT/BITE/FIGHT/RESULT` 保持原语义，原测试的 `Fishing.open/press/step/phase` 仍适用。
- 存档：没有改 `save_game/load_game` 的版本号；新物品只是 inventory 字符串键，新选择是 flags 可缺省字段；读旧档后首次打开垂钓 `Gear.ensure_save()` 会自动写入当前持有竿/饵（没有就空字符串）。原 `river_book` 鱼谱和 `last_shoes` 桥北支线触发不变。
- 给 ChatGPT 的正式美术/剧情接入：所有实时画面都在 `village_fishing.gd` 的 `_draw_scene`、`_draw_hero`、`_draw_rod`、`_draw_line_and_bobber`、`_draw_hud` 与 `fishing_art.gd`；正式鱼竿/钓景素材到位时可替换这些函数的绘制实现，保留上述状态/API 与 `Gear`/`Data` 数据即可；新增鱼种只需改 `NAMES/PRICES/BASE_WEIGHTS` 及现有 `fish_art.gd` 颜色表/鱼图。

## 测试与实机预览

命令示例（工作区根）：

```powershell
$env:APPDATA = Join-Path $PWD '_userdata'
.\engine\Godot_v4.3-stable_win64_console.exe --headless --path . -s tests/fishing_gear_v33.gd
.\engine\Godot_v4.3-stable_win64_console.exe --headless --path . -s tests/fishing_v31.gd
```

- `tests/fishing_gear_v33.gd`（新增）：六鱼新价、基础/天气/夜/深投/三种饵/引鱼的权重归一化与稀有占比、空手缺竿缺饵门控、制作面板真实按钮与材料/工钱扣除、8 配方、附加工钱不足/材料不足/42 格满背包拒做/可叠已有、远投控线收线省饵五属性统计、最后一份饵 HUD、康裕买/卖及出售按钮、存档读回、选择回退。运行结果 `PASS`（退出码 0）。
- `tests/fishing_v31.gd`（改）：旧 3 钓台抛竿/蓄力/收线/脱钩/放生/逃鱼/鱼谱/制作/吃鱼/商店/满包回归，加默认短竹竿与 50 麦糠团夹具、银沙鲫新售价 10；运行 PASS。
- `tests/smoke.gd`：开场、探索、制作、关系、存读档 smoke PASS。
- 非 headless 实机截图脚本 `tests/capture_fishing_v33.gd`：在 1280×800 实机界面依次强制 `READY`、制作面板、`FIGHT` 状态并保存 `previews/v033/fishing_ready.png`、`fishing_craft.png`、`fishing_fight.png`。当前执行环境无法向模型显示截图（`read_image` 返回不支持），已用 Pillow 对截图做区域统计/粗粒度缩略检查，能确认画面非空、左钓具/右鱼谱/底栏/中间人形与竖线均在；最终观感请用户实机验收。
- 回归矩阵（2026-12-27，Godot 4.3 headless）结果：`inventory_pages`、`hotbar_flow`、`storage_audio`、`equipment_flow`、`cooking_flow`、`social_v22`、`gifting_v21`、`recruitment_flow_v18`、`last_shoes_v32`、`commissions_v24`、`wood_ui`、`ui_operations_v19` 共 12 项全部输出 `PASS`，stderr 无 `SCRIPT ERROR`；`fishing_gear_v33`、`fishing_v31`、`smoke` 三项直接运行退出码均为 0 且 PASS。另有基线遗留的 `item_catalog.gd` 失败，见已知问题 2；建议在 Godot 4.7.2 正式环境再跑一遍模态尺寸相关用例。

## 已知问题与边界

1. **视觉验收**：自动化执行环境不能回显图片；只能确认截图文件生成与像素非空，无法代替人工看构图。请在 Windows 直接运行 `Play-Windows.bat` 打开游戏，按 M 找沙河钓台，F 进钓景，重点看主角/鱼竿位置、遮挡、浮标与提示文字；本版未改素材和主题，所有新画面可用 `village_fishing.gd` 自绘逻辑回退。
2. **基线 `item_catalog.gd` 失败**：本机 4.3 无头字体度量下 `item_catalog.gd:23` 断言模态尺寸 ≤1280×736 失败（实际 1152×999，右详情最小高 815）；在独立基线 worktree `e1188c4` 用同一引擎复现同样失败，排除本次改动引入。本次新增 8 个图鉴条目来自 `commerce.stock`；若要直接修需改正式图鉴 UI 的最小高度/滚动，这属于 ChatGPT 负责的 UI 排版，未擅自修改。其它矩阵结果见下。
3. 首次打开旧存档不会自动赠送鱼竿/鱼饵；可自造/康裕购买，符合“要自己制作/购买”的要求。若希望开局就送最便宜新手竿，需要在存档初始化/新手流程另行确认（会改变经济引导）。
4. 本版本新增文字来自代码内置描述/物品名，未改既定人物台词和剧情设定；若需要正式文案风味，可由剧情/美术方在 `fishing_gear.gd` 的 `description`、`BAITS.desc/hint` 替换。
5. 概率与价格是建议初版可调值；正式平衡请实机玩 `ready→wait→bite→fight` 全程。自动化覆盖逻辑与数值，不代替手感测试。
6. 之前的 import 噪声（273 个 `assets/**/*.import`）已用 `git restore -- '*.import'` 还原；临时日志、诊断脚本、基线 worktree 已清理，仅保留 `previews/v033/` 交付截图。

## 修改/新增文件清单

- 新增：`fishing_gear.gd`、`fishing_data.gd`、`fishing_art.gd`、`tests/fishing_gear_v33.gd`、`tests/capture_fishing_v33.gd`、`DEVELOPMENT-v0.33.md`，以及预览图 `previews/v033/fishing_{ready,craft,fight}.png`。
- 修改：`village_fishing.gd`（第三人称实机画布、手持竿/线/浮标/鱼影、钓具切换制作、动态权重调用、鱼价/HUD、保留原玩法接口）、`commerce.gd`（新鱼价、康裕进 8 件钓具、买卖价格）、`item_art.gd`（新钓具图标优先）、`main.gd`（物品说明新钓具分支）、`tests/fishing_v31.gd`（新前置与售价断言）。
- 未改：`craft_ui.gd`、`craft_catalog.gd`、`actor_visual.gd`、`jade_theme.gd`、`fishing_test` 旧文件之外的任何素材/剧情数据/UI 主题；`tests/fishing_v31.gd` 原测试内容仅追加钓具夹具与更新银沙鲫价。

## Git 版本记录

- 分支：`deepseek/fishing-v0.33`；基线 `e1188c4`（仅快照，不覆盖 main，不合并 main）。
- 功能提交：`546493a feat(fishing): v0.33 third-person fishing, craftable rods/bait, dynamic fish prices`。随后的文档提交只补齐回归结果和本版本记录，不改代码；可用 `git log --oneline -3` 查看完整链。开发期间未改写 GPT 原目录。

## 实机观感修订（2026-12-27，用户反馈“拿在手上 / 视角再高一点”）

本轮不改 `fishing_data.gd`、`fishing_gear.gd`、`commerce.gd` 的钓鱼数值、配方或商品，只修 `village_fishing.gd` 的实机绘制和对应预览：

- **抬高机位**：主角脚底从 `(640,744)` 改为 `(640,732)`，入场缩放从 `2.25..2.92` 改为 `2.0..2.5`，背身人物在 1280×800 画面中略收小；`WORLD_LIFT=82`，远山、对岸、芦苇、河面、波纹、雨打水面的涟漪整体上提 82px，`dock_top` 由 603 变 521，人物软阴影跟到新脚底。天空、月/日、云和所有 HUD/制作面板坐标不动；雨丝仍在全屏，只有水面雨纹随水面上移。抬高后旧水面 y=340 上方、现 y=260 已能看到河水。
- **改成真正右手持竿**：不再使用 `MAP_GRIPS[3][1]` 的旧左手锚点，改以背身帧 atlas region 内右手掌心 `FISH_GRIP_LOCAL=(182,240)` 为握点（旧左手握点在腰部附近，金色竿从手心斜跨整个背部才会像浮在腰上）。`_draw_rod` 从握点沿竿反方向补出 44px 的握柄尾段（深色描边、缠绳、浅色高光、尾帽），握柄尾端出现在手的下方；竿仍由粗到细弯曲、五种竿的专属饰件和所有状态（蓄力/抛投/看漂/咬钩/控线）保留。
- **掌心覆盖**：竿画完后新增 `_draw_grip_hand()`，把 right-hand 原图小块 `FISH_HAND_PATCH=Rect2(173,230,20,21)` 按同一 destination/scale 重画在竿上，让原画的肤色手指真正压在竿身顶端，竿看起来从虎口/掌中抽出。只用原有 `hero_home_v4.png` 像素重绘，未改任何素材文件。
- **浮标落点**：随水面抬高重新映射 `_bobber_target`：近投 y=483（原 565 上移 82），深投在 `340-82+26=284` 之前平滑过渡，保证深浅投都落在可见水面内。
- **测试新增**：`tests/capture_fishing_v33.gd` 的 `snap()` 返回截图，并在 READY 白昼实机截图后断言 ① 掌心 `(677,659)` 是肤色而非金色竿身、② `(400,260)` 是蓝绿色河水而非天空、③ `(400,518)` 是上移后的木台描边；断言通过输出 `PASS raised camera and right-hand grip pixels`。

修订后验证（Godot 4.3，2026-12-27）：

- 非 headless `tests/capture_fishing_v33.gd`：退出码 0；`CAPTURE ... (1280, 800)`×3、`PASS raised camera and right-hand grip pixels`、`CAPTURE DONE`；三张预览已更新。环境日志中的 DirectInput / root certificate 提示是桌面环境噪声，未影响截图。
- `tests/fishing_gear_v33.gd`：退出码 0，8 条 PASS 全部通过。
- `tests/fishing_v31.gd`：退出码 0，`PASS 3 piers, casts, fights, escape, journal, save, sale, recipe, use, full inventory, missed bite`。
- `tests/smoke.gd`：退出码 0，`PASS: complete opening, out-of-order exploration, crafting, relationships, save/load`。

修订文件：`village_fishing.gd`、`tests/capture_fishing_v33.gd`、`previews/v033/fishing_{ready,craft,fight}.png`、本开发日志。仍未改 ChatGPT 原工作目录、美术素材、数值数据或主线/旧系统接口。运行环境无法把截图回传为模型可视图，像素回归已确认手/竿/水面/木台的位置关系，最终手感仍需在实机窗口复核。

## 实机美术修订第二轮（2026-12-27，“钓竿放人物前面、加强钓获反馈、找 bug”）

本轮仍只改垂钓表现、交互缺陷和测试；没有改 `fishing_data.gd` 的鱼价/权重、`fishing_gear.gd` 的配方/属性数值，也没有改任何素材或 ChatGPT 原目录。

### 1. 钓竿在人物前景，遮挡由手改回竿

- 上一轮的“把原画手掌小片重新画在竿上”已撤销：删除 `_draw_grip_hand()`、`FISH_HAND_PATCH` 和 `_draw()` 中在竿之后的掌片覆盖。现在绘制顺序是 `_draw_scene → _draw_hero → _draw_rod → _draw_line_and_bobber → HUD → 钓获反馈`，浅金竿身、握柄缠绳、尾帽和高光完整地压在人物右手前面，不再出现“手盖住竿”的断层。
- 握点仍为背身右手的 `FISH_GRIP_LOCAL=(182,240)`，竿身从手心斜向右上伸出；`READY/CHARGE/CAST/WAIT/BITE/FIGHT` 的倾角、弯竿与竿梢高光保持。新增竿身右下软阴影、握柄尾帽、咬钩时竿梢金色星光（参考像素农事/沙盒游戏里醒目的手持工具和即时符号反馈）。

### 2. 钓到鱼的三段演出

- 原右下角小字结果卡替换为 `_draw_catch_feedback()`：① `land_fish()` 将鱼种、体长、市价、首次/新纪录、省饵与水面起点写入 `catch_reward`；② 鱼从落水点带飞溅水珠跃到屏幕中心，卡片随后弹出；③ `Wood.card("123437","edc372",18)` 木匣展示 `上 钩 了！`、大号鱼图、鱼名、`体长 … 厘米 · 市价 … 文`、`首次收录`/`新纪录` 徽记、`已录入《沙河鱼谱》` 与省饵说明/下一竿提示。
- 演出带背景压暗、金橙放射光、水圈白沫、18 枚金屑与四角星、轻弹跳，约 2 秒后收束为稳定的结算卡；普通收线成功、放生/逃鱼/线断、油布包支线结果都走同一个状态机，失败不会残留上一尾鱼的奖励。旧 `_hint()` 及旧输入键位不变，按空格/左键即可继续下一竿。
- 新增 `catch_reward` 由 `finish(message, reward={})` 写入，`phase(next!=RESULT)` 自动清空；没有新增存档字段（体长和鱼谱仍按原 `river_book` 保存）。

### 3. 本轮定位并修掉的 4 个实际 bug

1. **最后一枚饵的权重丢失**：`press(false)` 先扣饵，`_weights_now()` 再查库存时看到 0，会改用空饵权重，导致最后一枚酒香谷饵/草虫团失去偏好。现在 `_weights_now(source_bait)` 与 `pick(bait_used)` 固定按“这一竿真正抛出的饵”算权重，即使库存已归零也不回退；显示仍保留 `display_bait()`。
2. **藏书被错误算作背包格**：`Gear.bag_used()` 原先把 `《…》` 也算一格，而 `equipment.count_items()` / `bag_stacks.sync()` 排除藏书，制作面板因此可能虚报“背包已满”。已统一排除规则，并加 39 占位 + 铜锭/粗布 + 藏书（行囊实际 41 格）可继续制作的回归断言。
3. **扣饵后 HUD/分页背包/自动存档未同步**：扣饵成功时立刻 `g.bag_stacks.sync(g)`、`g.update_hud()`、`g.mark_dirty()`，避免底部库存与背包页显示旧数量或读档丢失；测试比对扣饵后 `bag_stacks.sync` 快照一致。
4. **空中浮标就有水圈**：`_draw_line_and_bobber` 原先不分状态给飞行中的浮标画涟漪，且落点没有清晰预告。现在 `CAST` 只画飞行虚线、拖尾和提前荡开的落点涟漪，落水后才在浮标下画水圈；`WAIT/BITE/FIGHT` 的水圈强度随状态变化，`FIGHT` 鱼线颜色随张力变暖并出现水珠/扇形水线。

### 4. 本轮验证与截图

- `tests/capture_fishing_v33.gd` 更新：`READY` 截图新增“竿的浅金高光 `(676,658)` 在右手前、旧肤色谓词在 `(677,659)` 不成立”断言，并由 `snap()` 返回 `Image`；新增 `fishing_cast.png`、`fishing_bite.png`、`fishing_catch_leap.png`、`fishing_catch.png` 四张 1280×800 实机截图。钓获段断言 `state==RESULT`、鱼名赤尾鳟、市价 58、`is_new`/`saved` 与卡片中心青色 `(470,175)`，输出 `PASS foreground rod, catch card and reward state`。
- `tests/fishing_gear_v33.gd` 追加最后一枚饵权重等于 `Data.weights(...,"麦糠团", lure)`、空饵权重不同、扣饵后分页背包快照同步、藏书不计入 `bag_used` 的断言；`tests/fishing_v31.gd` 追加 `catch_reward` 的鱼种/价格/起点断言与阶段切换清空、失败清空断言。
- 最终可复现命令与结果（工作区根、Godot 4.3、APPDATA 指向 `_userdata`）：
  - `--headless --path . --script res://tests/fishing_gear_v33.gd` → 8 条 `PASS`，退出码 0；
  - `--headless --path . --script res://tests/fishing_v31.gd` → `PASS 3 piers, casts, fights, escape, journal, save, sale, recipe, use, full inventory, missed bite`，退出码 0；
  - `--headless --path . --script res://tests/smoke.gd` → PASS，退出码 0；
  - `--headless --path . --script res://tests/last_shoes_v32.gd` → PASS，退出码 0；
  - 非无头 `--path . --resolution 1280x800 --script res://tests/capture_fishing_v33.gd --quit-after 600` → 7 张 `CAPTURE ... (1280, 800)`、两条 PASS 与 `CAPTURE DONE`，退出码 0。截图不能在本执行环境直接回显，已用 Pillow 逐张检查中心卡片底色、区域均值/极差与 ASCII 灰度构图；最终实机观感请打开 `previews/v033/fishing_catch.png`、`fishing_ready.png` 或运行游戏验收。

本轮文件：`village_fishing.gd`、`fishing_gear.gd`、`tests/fishing_gear_v33.gd`、`tests/fishing_v31.gd`、`tests/capture_fishing_v33.gd`、`previews/v033/fishing_{ready,fight,cast,bite,catch_leap,catch}.png`（`fishing_craft.png` 未变）。

## 实机美术修订第三轮：鱼塘、背景与木板路（2026-12-27，用户反馈“鱼塘和背景和木板路改优化”）

前两轮只动了钓竿与钓获演出，水面、远岸背景和木钓台仍是旧版平涂。本轮重画这三层，不改任何素材文件、不改数值、不改接口。

### 1. 绘制层拆分

- 旧 `_draw_scene()` 是一整段 90 行的直绘；现在拆成 `_draw_sky(night)`、`_draw_dunes(night)`、`_draw_bank(night)`、`_draw_water(night)`、`_draw_rain()`、`_draw_dock(night)`，`_draw_scene()` 只负责顺序与两段 `draw_set_transform`（天空不动 → 抬升 82px 画水岸 → 还原画全屏雨丝 → 再抬升画木台）。新增工具函数 `_ramp(stops, t)`、`_sky_stops()`、`_cloud(at, s, col)`、`_dock_tint(i)`、`_ridge_bands(crest, offsets, top_col, base_col)`。
- 世界层保持原有像素关系：水面仍从场景 `y=340`（屏幕 258）起，`dock_top=603.0-WORLD_LIFT=521`（屏幕 439），台口 `Color("3b2416")` 7px 描边仍盖住 517.5–524.5，`HERO_FOOT=(640,732)` 不变。已有像素断言（`(400,260)` 是水、`(400,518)` 是木台描边、`(676,658)` 竿高光、`(470,175)` 卡片）全部继续成立。

### 2. 天空与远岸背景

- 天空由 26 段 `_ramp` 插值渐变（白昼 `5c9cb9→8fbcc8→d5d8b9`、雨天灰调、夜里 `0b1424→1d2a44→44506b`），加地平线薄雾、日/月多层辉光与浅色核心、月面环形山、夜间 44 颗带正弦闪烁的星、分速度漂移的三层云（`_cloud` 由三段圆弧 + 一块矩形拼成，带顶部提亮）以及晴日三只飞鸟。
- 远山改成“山体分带”：`_ridge_bands()` 把山脊线按 9/26/62/340px 的深度平移出多条闭合多边形，逐带在 `far` 与 `haze` 之间插值填色，因此不再是一整块平涂；顶缘另画受光描边，脊上补 11 道褶皱暗纹。
- 对岸条从 42px 素色改为：土壤层 + 168 根按索引定位的草叶（含轻微摆动）+ 9 丛灌木 + 11 块碎石 + 34 根三叶芦苇（主茎、两侧叶、穗）+ 7 棵远岸白杨（树干 + 四层树冠）。

### 3. 河水

- 14 段远景到近景渐变（`4b93a6 → 2f7386 → 1d5262`，雨天/夜间各一套），岸边加暗带与一条亮水线，芦苇与白杨在水面留 20 条错位倒影。
- **日/月倒影光柱**：54 行、每行两层（一层柔光 + 一层实芯），宽度随深度变宽、随 `sin(clock)` 摆动碎裂，另加 7 片顶部碎光。实测这一列水面亮度 0.449，旁边普通水面 0.335。
- 42 条远近不同速度、长度、粗细的波纹，9 条缓行焦散弧，16 个高光星，5 处随机自然水花，雨纹仍只跟着水面走。

### 4. 木板路（木钓台）

- 12 块独立船板：`_dock_tint(i)` 给每块板独立色差（±0.05 明度 + 通道微扰），板缝一暗一亮，板口上沿补 1px 倒角高光；每块板再画 5 条顺板缝方向的弯曲木纹（其中一条是浅色高光纹），夜里整体压暗。
- 3 道横撑（越近越粗、两端 7 颗铆钉）、46 道风化痕、9 个木结、14 个钉眼、两侧木桩（阴影 + 圆柱明暗 + 缆绳下垂 + 三道缠绳）、底部整体渐暗、双脚接触阴影（外 88px + 内 52px 双层）。

### 5. 美术验收：新增截图与断言

- `village_fishing.gd` 的 `_draw()` 支持 `FISHING_CLEAN_SHOT=1`（`OS.get_environment`）跳过状态条与木匣面板，只画世界层 + 钓获卡，便于美术验收；默认不设置，实机行为不变。
- 新增 `tests/capture_fishing_art.gd`（**不要加 `--headless`**）：输出 `previews/v033/art_day.png / art_dusk.png / art_night.png / art_rain.png` 四张世界层截图，并断言三件事：① 无云列的天空渐变最大单步亮度差 < 0.045 且至少 4 个色阶（实测 0.012）；② 木台同排相邻像素的明度跳变 ≥ 10 次，即每块板单独着色（实测 49）；③ 光柱列水面亮度比普通水面高 0.035 以上（实测 0.449 vs 0.335），夜晚水面均值 < 0.30。
- 另用 Pillow 做“平涂瓦片”体检（32×32 分块、亮度标准差 < 2 记为无纹理）：第一版 1000 块里有 54 块，加水体分带与板内木纹后降到 8 块，剩下的都是板面内部的小块。

### 6. 验证结果（Godot 4.3，工作区根，`APPDATA` 指向 `_userdata`）

- 黄昏补完：`_sky_stops()` 增加 `940–1080` 的落日色带（`2f4a6b → 8a6a78 → e0a066`），太阳随 `dusk_k` 下沉到 `y=172` 并由浅金转橘红，远山/对岸/水面按 `dusk_k` 各混入暖紫与金褐；`1080–1150` 的入夜头一小时保留余温，不再一刀切成深蓝。雨天不再画太阳圆盘，改为三圈漫射灰光。
- `tests/capture_fishing_art.gd` 的黄昏帧改到 17:00（`time_minutes=1020`），并断言地平线附近 `r > b-0.02`（实拍 `(154,146,160)` 的暖紫、`(82,86,112)` 的蓝紫）。

- `--headless --path . --script res://tests/fishing_gear_v33.gd` → 8 条 `PASS`；
- `--headless --path . --script res://tests/fishing_v31.gd` → `PASS 3 piers, casts, fights, …`；
- `--headless --path . --script res://tests/smoke.gd` → `PASS: complete opening, out-of-order exploration, crafting, relationships, save/load`；
- `--headless --path . --script res://tests/last_shoes_v32.gd` → `PASS two puzzles, both endings, …`；
- 非无头 `--path . --resolution 1280x800 --script res://tests/capture_fishing_art.gd --quit-after 900` → `PASS day art: sky 0.012 step, 49 plank seams, beam 0.449 vs 0.335 at x=919` + `PASS dusk / night / rain variants`；
- 非无头 `--path . --resolution 1280x800 --script res://tests/capture_fishing_v33.gd --quit-after 900` → 7 张 `CAPTURE` + 两条 PASS（重跑后 `fishing_ready.png` 等已换成新场景）。

### 7. 性能与已知问题

- 世界层仍是同一个 `CanvasItem` 的 `_draw()`，每帧约 600–700 个绘图原语，没有新增节点、没有每帧遍历、没有分配大数组，`queue_redraw()` 的触发时机与旧版一致；水纹、云、芦苇的动效都只依赖 `clock` 的三角函数。
- 已知问题：本执行环境无法把截图当图像回看，构图与配色只能用像素统计 + ASCII 灰度判断，最终观感请打开 `previews/v033/art_day.png`、`art_night.png`、`art_rain.png` 与 `fishing_ready.png` 实机确认。
- 本轮文件：`village_fishing.gd`、新增 `tests/capture_fishing_art.gd`、`previews/v033/art_{day,dusk,night,rain}.png`、`previews/v033/fishing_{ready,craft,fight,cast,bite,catch_leap,catch}.png` 重出、本开发日志。未改动 ChatGPT 的工作目录、素材与数值表。

## 实机美术修订第四轮：沙漠水岸、短手竿与机位贴近水面（2026-12-27，用户反馈“背景以沙漠为主、两边补沙漠、钓竿太长、人物更靠近河流”）

### 1. 改回原版平涂画风，沙漠做主角

- 天空由 26 段渐变改回 **三档平涂**（`5c9cb9 → 8fbcc8 → d5d8b9`），雨/夜/黄昏各三档；只保留 16 颗夜星、3 团贴地云、3 只飞鸟。
- 对岸改成 **两道平涂沙埂 + 沙原**：远脊 `b9855c`、近脊 `c89a68`、沙原 `d6ae7d`，脊线受光 `f2d9aa`；沙埂上再叠 4 座 `village_desert_decor.gd` 的 `sand-rise` 沙丘（与地图同一张素材）、右侧一座半塌烽燧、7 丛枯草与 10 块碎石。
- 新增 `_draw_shore_sides()`：从水线（世界 y=340）到台口（y=603）在左右各铺一条沙嘴，岸线 9 点折线描湿沙暗边，嘴内散枯草与卵石。人在台口正中，河面被两道沙岸夹住，符合“站在岸边木台上钓鱼”的原版视角。
- 水面去掉整条光柱与 26 段渐变，改 9 段平涂 + 水线 + 倒影 + 碎金 + 波纹（`_water_palette`）。

### 2. 钓竿缩短、机位贴到水边

- `_tip_and_points()` 竿长 `308 → 158`（蓄力 `318 → 168`），竿尾 `44 → 26`；竿仍画在人物之后（前景层），只探出一截手竿，不再横跨半个屏幕。
- `HERO_FOOT` 由 `(640,732)` 提到 **`(640,604)`**：脚底正好落在台口（屏幕 y=521）下方，人物站到水边，鱼线与浮标都在近景。
- 木台每板只留一道木纹 + 一道倒角高光、两道横撑、台口前沿 `3b2416` 主梁 + `e0b06c` 亮边，木色统一到 `#8a5c33`。

### 3. 本轮定位并修掉的两个真实 bug

1. **木台被抬了两次**：`_draw_dock()` 在 `draw_set_transform(0,-WORLD_LIFT)` 里绘制，却又把 `dock_top` 写成 `603.0-WORLD_LIFT`，台面整体高了 82px、压住河面。改为 `dock_top:=603.0`（变换内用未抬升世界坐标），屏幕台口回到 y=521 并压回原有的深色主梁。
2. **地平线漏出一条脏色带**：`_ramp(stops,1.0)` 在 `f == last` 时 `floor(f)` 等于 `last`，分数变 0，返回的是**倒数第二档**颜色；天空最下一档因此没铺到沙埂顶，150–164px 之间透出地图地面（深褐）。`_ramp()` 加 `minf(..., float(last)-0.0001)` 修正，并改为“先整片铺最暖一档、再叠分带”，天空下缘缝隙彻底消失。

### 4. 验收断言同步更新

`tests/capture_fishing_art.gd` 改为按“沙漠平涂”验收：最干净一列天空色变 ≤ 8 次、顶档偏蓝且地平线档偏暖；左右两角 `(60/1220, 400)` 必为沙色（`r > b+0.10`、`r > 0.45`）；对岸 `(200,236)` 沙色且不偏绿；水线 `(400,260)` 偏蓝；木台接缝行改 `y=600`（实拍 26 次跳变）；`_tip_and_points()` 竿长 < 210px（实测 158）；`HERO_FOOT.y ≤ 620`（604）。`tests/capture_fishing_v33.gd` 把原来写死手掌像素的断言换成“竿身鎏金像素扫描 + 竿长几何断言”，并保留抬水线 `y=260`、台口 `y=518` 两条回归。

### 5. 验证结果

- `--headless --script res://tests/fishing_gear_v33.gd` → 8 条 `PASS`（exit 0）；
- `--headless --script res://tests/fishing_v31.gd` → `PASS 3 piers, casts, fights, …`（exit 0）；
- 非无头 `tests/capture_fishing_art.gd` → `PASS day art: 2 band steps / 3 tones at x=250, 26 plank seams, rod 158px, hero foot y=604` + `PASS dusk / night / rain variants`；
- 非无头 `tests/capture_fishing_v33.gd` → `rod length 158 px` + `PASS raised camera and right-hand grip pixels` + `PASS foreground rod, catch card and reward state`。

### 6. 已知问题

- 本轮仍无法在本机回看图像，构图只能用像素取样 + ASCII 灰度判断；沙漠水岸的具体配色与疏密请打开 `previews/v033/art_day.png`、`art_night.png`、`art_rain.png`、`fishing_ready.png` 验收。
- 沙嘴岸线是直线段 + 抖动散点，若要更“手绘”的弯折，可在 `_draw_shore_sides()` 的 `shore` 采样点里加扰动量。
