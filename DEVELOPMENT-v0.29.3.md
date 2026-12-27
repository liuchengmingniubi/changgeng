# v0.29.3 东沙村北市与校场

## 玩法

- 在游戏时间 07:00 至 18:00 前到北市，站在摊前按 F 选购。每日开市的三个摊位按季换人换货。第 1 天起每季 28 天，春、夏、秋、冬循环，右上角显示季节。摊主在营业时间出现在柜台，沿用现有村民立绘。
- 营业时从摊位菜单查看[四季租摊簿](MARKET-v0.29.3.md)，非营业时间按 F 直接查表。每季的当值摊主会高亮。
- 在北市东侧的白色射线按 F 进入射箭练习。跟随金圈从左向右依次瞄准三靶，准星接近靶心时按 F、空格或点击练习画面。每箭最高 10 分。
- 蹴鞠场有南北两个球门。到中圈或南门按 F 练习穿门，瞄准门网中心圆孔，命中得 10 分。每轮三次，结算后可重试。按 Esc 离开。两种练习分别保存最高分。
- M 打开实景小地图。底图为村庄全景的静态缩图，红标标出村内玩家位置，金点标出房门。悬停查看地名。在村外打开时红标指向陆家门口。

## 画面与碰撞

- 农田南侧等处的仙人球补齐碰撞和前景遮挡，调整村长家屋脊边的植株。柳知微家使用原有左檐补齐右檐。
- 走到摊后时，遮挡主角的摊棚淡化。斧子和镐子使用四个朝向的逐帧手部位置，背身时先画工具，正面与侧面保留手指对木柄的遮挡。

## 实机截图

[开市](previews/dongsha-v0293/market.png) · [摊位](previews/dongsha-v0293/shop.png) · [四季租摊簿](previews/dongsha-v0293/roster.png) · [收摊](previews/dongsha-v0293/closed.png) · [棚后](previews/dongsha-v0293/behind.png)

[校场](previews/dongsha-v0293/sports.png) · [射箭](previews/dongsha-v0293/archery.png) · [蹴鞠](previews/dongsha-v0293/cuju.png) · [实景地图](previews/dongsha-v0293/map.png)

[仙人球](previews/dongsha-v0293/cactus.png) · [柳知微家](previews/dongsha-v0293/house.png) · [工具握持对照](previews/dongsha-v0293/tools.png)

## 检查与更新

用 `tests/village_v293.gd` 检查营业边界、四季换摊、购买、练习得分及场景碰撞。村庄布局变化后，用 Godot 图形模式以 1280×800 执行 `tests/previews/capture_village_map.gd`，重新采集不带人物和界面的村庄全景，生成 `assets/art/village_layout_v2/village-mini.png`。
