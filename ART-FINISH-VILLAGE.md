# 村庄道路与立面细化

本轮修改正式 world_layout.gd 的绘制：village_art_finish.gd 提供分职业配色、立柱、石脚、平面道路纹理，以及客栈布篷、铁匠砖面、制革挂皮、医馆草木标识等。建筑门窗和职业图标最后绘制，避免装饰盖住入口提示。

所有新增立面实体细节位于原建筑碰撞占地内；道路纹理为平面色块，不增加阻挡。没有改动本轮开始时的建筑、道路、围栏、池塘、交互点或传送坐标。之前生成的房屋图集和 NPC 室内图尚未替换正式场景，本轮是现有正式地图绘制的细化。

## 验证（2026-11-07）

Godot 本次成功启动。以下原生脚本均退出 0 并输出 PASS：

- tests/village_art_footprints.gd：记录实际新增绘制命令，验证全部 19 栋立面装饰不越出建筑实体占地。
- tests/village_farm_v27.gd：农田、房门、地图迁移等。
- tests/gate_alignment_v251.gd：关门通道、两端落点和 NPC 路线等。
- tests/visual_geometry_v26.gd：碰撞、分段移动、19 个入口等。
- tests/map_route_collision.gd：村庄、关口、食宿院、关外四图路线。

离线 tools/audit_map_routes.py 的 87 个目标可达检查也通过。上述结果更新了 DEVELOPMENT-map-roads.md 中此前“引擎启动失败、尚未执行”的历史状态；这次没有执行全部回归套件，尚未合并或上传。

tests/previews/capture_village_art.gd 使用隐藏窗口和兼容渲染器生成真实视口截图，先保存到 user://village_art_finish，再由宿主复制到 previews/village_art_finish。已查看 home.png 和 shops.png。现有 UI 属于独立协作任务，本轮未改其布局。

运行中仍输出证书存储读取错误、现有 Image.load 图片的导出警告，部分脚本退出有实例泄漏警告；不影响本次检查退出，但没有验证导出包。
