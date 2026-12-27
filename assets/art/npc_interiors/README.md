# 东沙村：七位村民室内美术

## 当前：已补独立碰撞与走动预览

七间房各自的布局在 layouts/人物ID.json，共92个家具／杂物碰撞对象、38个可达检查锚点。脚底半径10原图像素，逐轴移动，每段最多3px。地毯、挂件和光斑不阻挡；家具、箱子、篮筐、陶罐和边界阻挡。出生点与出口留通路，F2显示范围，R回入口。F仅检查锚点，不执行交易或其他正式业务。

打开 Preview-NPC-Interiors.bat，选择人物，点击“进入可走动预览”；WASD移动，左键挥剑，F2显示碰撞箱。每个走动页均内嵌图片与角色，独立打开可显示，返回列表需保留同目录gallery.html。

检查：七间房几何／长步防穿越检查通过；38个锚点和出口均可由入口到达；10px采样无孤立可走区域。浏览器67项检查通过，覆盖实际按键移动、全部锚点、分段路线及边界。主角家37项回归检查通过。碰撞截图为 previews/npc_interiors/人物ID-collision.png，已逐间查看；报告为 collision-audit.json 和 collision-browser-audit.json。

重建顺序：python tools/build_npc_collision_layouts.py → python tools/check_npc_collisions.py → python tools/build_npc_collision_previews.py → python tools/build_npc_interior_gallery.py。浏览器复查 node tools/audit_npc_collisions.mjs。

Godot独立样板已支持 --layout=res://assets/art/npc_interiors/layouts/人物ID.json，加载同一份布局。正式村庄切图与业务尚未接入；Godot运行验收仍受之前启动崩溃限制。下文美术交付说明为此前阶段记录。

范围：npc_life.gd 中有固定村庄房屋的七位 NPC。驻军六人没有个人村宅，本批不为其凭空增加房屋。村里尚未开放、没有对应常驻 NPC 的其他房屋亦不在本批。

本批用内置 imagegen 制作独立1536×1024室内背景，统一暖色古风像素、轻俯视镜头、下方中央入口和完整外墙。每间根据人物职业安排家具与生活细节；主角家与人物动画不改。

七张最终图均已逐张查看。构建时检查PNG尺寸；实际浏览器逐个点击七个切换按钮，图像均成功解码为1536×1024且全部内嵌，9项检查通过，无运行异常。验证记录在 previews/npc_interiors/browser-audit.json，执行 node tools/audit_npc_gallery.mjs 可复查。实际生成提示词见 PROMPTS.md。

| NPC ID | 场景图 | 主要区别 |
|---|---|---|
| elder | elder.png | 左侧议事长桌、后方村图旧兵器、右侧卧床 |
| smith | smith.png | 右侧炉火与铁砧，工具架、冷却槽，左侧生活区 |
| doctor | doctor.png | 药柜、草药与诊桌，左侧病床，浅墙草木绿 |
| merchant | merchant.png | 左侧账桌钱箱，右侧货物和布匹，较讲究的寝具 |
| farmer | farmer.png | 农具、粮袋、种篮与朴素饭桌；住家与独立磨坊区分 |
| innkeeper | innkeeper.png | 柜台、酒坛、待客餐桌与客床，宽中央过道 |
| leather | leather.png | 裁皮台、晾皮架、针线与水桶，安静朴素的生活角 |

预览：工程根目录 Preview-NPC-Interiors.bat。浏览器图集将七张图片全部内嵌，独立复制 HTML 仍可显示。重新构建使用 python tools/build_npc_interior_gallery.py。

交付层级：这是七间室内的美术背景及分类目录，不是已经可走动的正式地图。背景已保留中央开放地面，但家具分层、精确碰撞、NPC业务锚点、出入口和旧存档保护必须根据最终图像单独制作并验收，不能把整幅图片当碰撞，也不能复用主角家坐标。

DS当前负责UI；后续正式接入请由用户安排，先通过WB集成。home_人物ID与clinic等现有场景的对应需保留原流程，特别是医生治疗、铁匠业务、磨坊及NPC上下班。不要因为替换背景而新增奖励或改任务判定。
