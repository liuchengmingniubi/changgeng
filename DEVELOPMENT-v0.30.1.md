# v0.30.1 东沙村全图沙地与投影

本轮覆盖东沙村室外九区，保留陆家庭院原画、地图范围、碰撞、人物作息、交互坐标与存档格式。钓鱼和各区建筑重绘另行开发。

## 画面

- 沙纹固定在地图坐标上。黄沙中混合浅色风纹、砾砂和较深的踩踏痕迹，通往农田与广场的小路增加断续车辙。
- 主路和广场的铺石边缘增加零散积沙。村界岩带取消褐色矩形衬底，调整岩石疏密，保留出入口。
- 陆家沿用原画光照。其他房屋、磨坊、摊位与小物件共用向右下方的日照方向，地面投影不参与碰撞。
- 重新截取 1240 × 900 实景小地图。

## 同机位对照

[改前全景](previews/dongsha-v0301/before.png) · [改后全景](previews/dongsha-v0301/after.png)

| 机位 | 原画面 | v0.30.1 |
| --- | --- | --- |
| 陆家与村长家交界 | [改前](previews/dongsha-v0301/before-join.png) | [改后](previews/dongsha-v0301/after-join.png) |
| 北市 | [改前](previews/dongsha-v0301/before-market.png) | [改后](previews/dongsha-v0301/after-market.png) |
| 主路与广场 | [改前](previews/dongsha-v0301/before-plaza.png) | [改后](previews/dongsha-v0301/after-plaza.png) |
| 东南工坊 | [改前](previews/dongsha-v0301/before-homes.png) | [改后](previews/dongsha-v0301/after-homes.png) |
| 农田与制革坊 | [改前](previews/dongsha-v0301/before-farm.png) | [改后](previews/dongsha-v0301/after-farm.png) |
| 东北民居 | [改前](previews/dongsha-v0301/before-east.png) | [改后](previews/dongsha-v0301/after-east.png) |

全景来自游戏内 25 个机位，拼接时隐藏了人物与界面，并设置了示例作物。用 1280 × 800 窗口运行 `tests/previews/capture_village_map.gd`，追加 `-- --after` 可重拍改后图。追加 `-- --after --publish` 会同时写入本地小地图文件。

## 验证

Godot 4.7.2 下，村庄地面、建筑比例、建筑占地、镜头、农业、校场与北市、村庄交互、行记和室内进出共九组测试通过功能断言。镜头测试退出时报告资源仍在使用，部分测试退出时也有对象释放警告。
