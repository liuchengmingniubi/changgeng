# 主角重绘 v4：头身1:1

用户明确要求头部与身体高度约1:1，即二头身。替换上一版偏写实、头小腿长的人物，保留发髻、青绿色交领衣、米色领口、腰带与布靴；暖色块面和厚轮廓匹配室内。

工具：内置 imagegen。风格参考为 room-table-v3.png；新资产为 hero-home-v4.png。上一版 hero-home-v3.png 保留。

技术接入沿用4列×4行透明图集，朝向下／左／右／上；四列行走姿势，待机使用第2列。layout.json.hero 指向新纹理并记录 head_body_ratio。按透明边界和脚底锚点绘制；浏览器单文件内嵌新图，Godot样板同步读取同一字段。正式游戏角色仍由 DS 后续集成。

接入后单文件浏览器检查25/25通过，包含四向真实按键、16个非空帧、移动和交互回归；几何检查五个交互点均可达。场景截图已查看，Godot运行尚未验收。

实际提示词：

Create a NEW transparent production sprite atlas, NOT a room edit. Attached room is STYLE REFERENCE ONLY: match its warm chunky richly shaded pixel-art clusters, thick readable outlines and slightly top-down RPG perspective. Critical user requirement: HEAD HEIGHT : BODY HEIGHT = 1 : 1. Exactly TWO HEADS TALL including head and neck-to-boots body; use an oversized round head occupying half the full character height, a compact squat torso and very short legs occupying the other half. NOT four-head proportions, NOT realistic, NOT long thin limbs. A young Chinese male hero, black hair in a small topknot, readable expressive eyes, warm skin, muted teal cross-collar tunic, cream collar, brown sash and small belt pouch, dark trousers and chunky brown cloth boots. Same outfit and face across views. Charming bold two-head-tall pixel sprite, not a realistic illustration or baby, no weapons. True transparent alpha background; no floor, no cast shadow, no text, labels or grid. Exactly1024x1536 pixels, STRICT 4 columns x4 rows, equal cells256x384. One full character in each cell, centered x128, feet at y352 within cell, character total height280px: oversized HEAD approximately140px tall and BODY from chin to soles approximately140px. Character width about150px, with transparent margins so poses never cross a cell. Rows strictly: row1 front/down, row2 left-facing profile, row3 right-facing profile, row4 back/up with back of head visible and no face. Columns strictly four distinct WALK cycle poses: left foot forward, feet passing under body, right foot forward, opposite passing pose, arms counter-swing and robe subtly shifts; keep ground baseline and character proportions consistent across all16 frames. Side views must show top of head slightly as in the overhead room camera, not eye-level portrait. Deliberate hard-edged pixel clusters and warm amber highlights on muted jade-teal cloth; avoid painterly gradients, realistic anatomy, tiny heads, thin legs or detailed fabric noise. Output ONLY the complete aligned16-frame transparent atlas.
