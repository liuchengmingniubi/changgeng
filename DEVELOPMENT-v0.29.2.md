# v0.29.2 东沙村 · 上方中部

## 区域版本

东沙村按九个区域逐区完工，每个区域完成实机检查后递增一个版本号。
此前已完成的左上区归入 v0.29.1 的区域进度记录。本次项目版本号设为 v0.29.2。

| 版本 | 区域 | 进度 |
| --- | --- | --- |
| v0.29.1 | 左上区：陆家、河岸、15 块农田 | 已完成前轮验收 |
| v0.29.2 | 上方中部：北侧民居、田敬修家、客栈、棋席和北集市 | 本版 |

## 本版调整

- 陆家外围的暖金沙地沿地形渐变至北区沙色。小路共用地面渐变，边缘的仙人掌和石块保留清晰轮廓。
- 五座房屋统一保持原画比例，按实际墙体基座设置阻挡范围，重新对齐屋门、角色交互位置和遮挡深度。西边两座建筑的外观避开陆家参考贴图的矩形边缘。
- 房屋从原始高清图集按游戏画面尺寸重采样，减少缩放引起的阶梯与模糊。
- 三座集市摊棚接入高清透明图集，分别表现果蔬、杂粮和陶瓷香料；对应碰撞覆盖柱脚和柜台，摊位之间保留通道。
- 棋席加大，按桌腿与座位的占地设置碰撞。增加少量仙人掌、岩石、货车、旗幡和布告牌，补充北边岩石轮廓与通向门口和集市的小石路。

## 房屋与交互复查

- 以主角站立高度为参照，等比放大田敬修家与冯厚作坊，重设墙体碰撞范围和村长家门前小路。门牌在前景遮挡物之后绘制。
- 小地图的房屋轮廓和悬停区域使用实际墙体位置。赵成器家标出正面门廊，旧侧面交互点仍可用。
- 北市公告栏与广场公告栏共用委托进度。农具储物箱从正面两侧均可开启。门口提示区分进入、已打烊和查看门前。
- 使用 `tests/village_interactions.gd` 检查全部 19 个门口的默认目标及 F 键响应，覆盖 10 处进出、9 处门前对话、打烊状态、两处公告栏、门前井、农具箱及 15 块农田。

## 实机验收图

- [村长家门前](previews/dongsha-art-audit/interaction-elder.png) · [北市公告栏](previews/dongsha-art-audit/interaction-notice.png) · [小地图](previews/dongsha-art-audit/interaction-map.png)
- 同比例对照图 [陆家和北区](previews/dongsha-art-audit/door-scale-1.jpg) · [商铺及作坊](previews/dongsha-art-audit/door-scale-2.jpg) · [南区民居及医馆](previews/dongsha-art-audit/door-scale-3.jpg) · [白景和家](previews/dongsha-art-audit/door-scale-4.jpg)

- [水井东侧交界](previews/dongsha-north-central/sand-east.png) · [农田南侧](previews/dongsha-north-central/sand-south.png) · [陆家北侧](previews/dongsha-north-central/sand-north.png)
- [上方中部](previews/dongsha-north-central/north-central-clear.png)
- [上方中部碰撞](previews/dongsha-north-central/north-central-collision.png)（红色为固体碰撞，绿色为房屋门口、公告栏和棋席交互点）
- [当前全村地图](previews/dongsha-north-central/village-overview-v0292.png)

地图与玩法验证使用 Godot 原生环境，涵盖地图寻路、村庄美术、农田、村庄迁移、城门与视觉碰撞六组用例。

## 新美术资源

`assets/art/village_layout_v2/north-market-stalls-v0292.png` 是内置图像生成工具生成的 2172×724 透明图集。

生成提示词如下。

> Create a production-ready transparent sprite sheet for the original 2D Chinese Tang dynasty Silk Road desert village game 长庚. Exactly THREE separate fully stocked merchant stalls side by side in three equal columns, every stall fully inside its column with generous transparent space between them and at the sheet exterior. High resolution painterly pixel-RPG style: crisp richly painted edges, individual small material detail, muted golden adobe/wood palette and warm sunset highlights matching a detailed ancient Chinese desert village game. Elevated frontal orthographic top-down RPG camera, visible canopy top and wood counter front, no perspective vanishing points. Left: deep red and gold woven brocade canopy, carved wood poles and counter with red fruit, woven baskets and dried goods. Middle: rust red and pale cream striped cloth canopy, timber counter with jars, grain and tied burlap sacks. Right: red and gold woven brocade canopy, wood counter with ceramics, blue and white pot and spice bowls. Canopies and merchandise in each stall must be unified and beautifully detailed, similar sizes and silhouettes, all four supporting feet resting on one horizontal base; no separate floor or terrain patches, no people, no letters, no signage, no detached objects, no borders. True transparent background/alpha, not a sheet with a colored backdrop. Canvas wide landscape so each of the three stalls has at least ~450 pixels of width. Aim for sharp readable silhouettes, warm ochre lantern-like accents and warm hand-painted wood, fine shading with dark outline, fine fabric weave, distinct ceramics and produce. This will be used directly as 3 interactive props in the existing village map.
