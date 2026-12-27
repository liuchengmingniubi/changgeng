# 陆家院子：美术与碰撞 v2

使用内置imagegen，参考外观图集，生成 assets/art/home_yard_v2/yard.png，1536×1024。正式数据在 layout.json；旧的 DeepSeek 六块田样板保持原样。

本次：一栋主角家、石板路、围栏与敞开院门、水井、工具箱、柴堆、树木，十二块田按4列3行放置。18个实体碰撞对象与12块可穿行农田；农田 plot_index 按行序0..11，与原 farming.gd 的4×3编号保持一致，不直接覆盖正式田块世界坐标。屋檐、树冠与井棚遮挡轮廓大于实体占地，脚底碰撞与绘制遮挡分开。

预览：工程根目录 Preview-Home-Yard.bat；WASD移动，F2显示碰撞，R回房门，左键挥剑。院门可实际走出到门前村道。F仅为交互点演示，未执行正式种植、取水或箱子业务。画面中的作物是美术示例，并非存档状态。

检查：23项浏览器检查通过，含实际走向房墙、水井、前围栏和敞开的院门；全部12块田、房门、水井、农具箱共15个锚点可达。几何采样6952个可走点、无孤立区域，长步不能穿越实体。正常与碰撞截图已查看。报告位于 previews/home_yard_v2/。

正式村庄场景未替换，Godot仍受之前启动崩溃限制，不能宣称引擎验收通过。独立Godot样板可通过 --layout=res://assets/art/home_yard_v2/layout.json 加载同一份数据。后续应按plot_index迁移/连接正式作物状态，连接房门与村道出口，并保留原游戏唯一存档和农事规则。

## 实际提示词

Create a playable RPG HERO HOME COURTYARD background, exactly1536x1024. Attached atlas is EXTERIOR STYLE REFERENCE ONLY; use the humble top-left house design, not all8buildings. Warm chunky Chinese pixel art, overhead3/4 orthographic game camera, heavy tile roofs, ochre plaster and stone foundation, afternoon light from upper left. One modest hero house at upper LEFT, full roof and facade contained within approximately x150..785 y60..445, central south-facing door at x480 y435 with stone step below, house footprint lower wall x175..760 y270..440. Twelve separate small vegetable/farm soil plots on RIGHT: strict4columns x3rows, centers approximately(870,455),(995,455),(1120,455),(1245,455), same columns at y565 and675. Each plot about82x64, large clear soil footpaths between rows and columns, sparse crops varying growth stages; no big joined fields. A stone water well at LEFT lower-middle, center x270 y600; wooden farm-tool chest center x610 y525, small shovel/rake rack close to house left, compact woodpile at x165 y505. A single leafy tree far upper-right x1375 with trunk touching ground near y330. Low wooden yard fence enclosing sides x105 and1430 and front y855; broad OPEN front gate from x670 to865 at y855 leading onto a village dirt lane along bottom y900..1024. Fence behind house may be hidden by house; avoid dividing the yard internally. Broad unobstructed central path x420..760 from house door y460 to front gate y850. Floor mainly packed golden earth with scattered grass at edge, stepping stones from front gate to house, subtle contact shadows, clean readable object silhouettes. Do not add furniture/trees/rocks in central walking route or between12plots. No characters, no labels, no UI, no text, no diagram marks. Full yard image, no collage or inset, no black cutaway interior shell. Keep all objects fully visible. This is an outdoor game courtyard, not a village overview or room.
