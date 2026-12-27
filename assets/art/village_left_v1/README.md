# 东沙村西半区：手绘美术接入

已接入正式 village 场景，而非只提供排版草图。使用内置 imagegen 生成图片，运行时按真实图像尺寸切分图集。原图保留，houses-clean.png 为去除底色后的选用版本。

风格以主角家与院子为准：暖赭土墙、灰青瓦、蜂蜜色旧木、石脚、柔和金色日光、橄榄绿植被。earth.png 为地表材质，houses-clean.png 为六类建筑，props.png 为八类环境物件，crops.png 为四类农田素材。全部项目依赖均存于此目录。

范围：西半区 10 栋房屋（索引 0、1、2、5、8、9、11、12、15、16）、磨坊、田地、木箱、水桶、井、手推车、围栏、树木、草花、石墙和原有道路。未改 NPC 人物造型，东半区仍使用原绘制。

房屋用门洞三段切片与既有入口 x 坐标对齐；门口保留 46px 宽，屋顶最多比原占地向北延伸 45px。宽建筑压低屋顶，避免向上盖住邻居的院子。建筑、树木、井和围栏沿用正式游戏前后排序。井和围栏加入绘制列表，不重复增加碰撞。草花为可穿行低矮地表细节。

新增树木由 world_layout.WEST_TREES 定义，经 safe_tree 与道路留白检查筛选，树干增加对应实体碰撞。其他建筑、入口、道路和业务点坐标未改。paths.json 为通过实体留白检查生成的 10 户小路及菜地中间窄路；保留 12 块农田索引、状态和存档，初始种子的苗与成熟麦穗按真实状态绘制。西侧大麦田为原有环境装饰，不代表可收获农田。

查看：项目根目录 Preview-Village-Left.bat 直接进入可走动西区，独立用户目录不覆盖正式存档。WASD 移动，F 交互，F2 切换碰撞边界（橙色实体、绿色房门）。previews/village_left_v1 下的四张 PNG 来自实际 Godot 渲染；截图隐藏了 UI 便于观察美术，正式 UI 没有因此修改。

复查：先 python tools/audit_map_routes.py，再 python tools/build_left_art_paths.py；原生运行 tests/village_left_art.gd 与完整 tests/*.gd。测试日志在忽略的 tests/_logs 目录。

截图复现：运行 tests/previews/capture_village_art.gd（兼容渲染器），图片先写入工程内 user://village_left_v1，再复制回预览目录。素材提示词见 PROMPTS.md。
