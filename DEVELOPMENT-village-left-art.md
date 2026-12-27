# 西半区手绘地图接入（2026-11-07）

本轮按用户要求替换西半区地图美术，统一为与主角家一致的暖色古风手绘质感。主绘制模块 village_left_art.gd，素材与提示词记录位于 assets/art/village_left_v1/。已接入正式 village 场景的地面、房屋、农田、道具和前后遮挡排序，非仅排版预览。西区预览入口 Preview-Village-Left.bat 使用独立用户目录，可 F2 核对碰撞。

## 验证结果

- 完整 tests/*.gd 37 项通过，退出 0，无 SCRIPT ERROR / Assertion failed。使用 PowerShell 顺序执行与 tests/run_headless.sh 相同的用例选择、引擎参数及 PASS 判定，用户目录重定向至主工程 _userdata/changgeng-chatgpt。未合并分支或上传。
- 随后的道路柔化网格修正新增 SurfaceProbe 检查，验证全部小路多边形可三角化，避免急转弯自交；最终重跑 village_left_art、village_farm_v27、gate_alignment_v251、visual_geometry_v26、map_route_collision，全部通过。
- 最终兼容渲染器截图脚本退出 0，home、inn、leather、south 四张截图已输出；最终日志无无效道路多边形、SCRIPT ERROR、断言或解析错误。已查看实际画面，修正了屋顶向北延伸过多、草丛串图碎片、围栏纹理空隙和道路硬转角。
- 西区可走动预览脚本 headless 启动冒烟退出 0。
- 更新离线几何提取以包含 WEST_TREES：四图 87 目标可达，六段主路中心畅通。西区增加的树干均是实体；不增加井或围栏的重复碰撞。小路中心线使用实际阻挡检查，菜地支路沿中间空隙进入，不穿土床。
- git diff --check 通过，仅有已有 CRLF/LF 提示。

已有引擎环境证书读取、图片导出加载、图形缓存及部分脚本退出泄漏警告仍存在，本轮没有验证导出包。预览截图隐藏 UI 以查看美术；正式 UI 布局和 NPC 人物造型未修改。东半区尚待同风格替换。
