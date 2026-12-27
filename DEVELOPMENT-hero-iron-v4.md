# 二头身行走与铁剑攻击接入

## 剑气表现

新增代码绘制的银白青色月牙剑气，三层透明弧光；攻击进度0.22至0.78之间出现，以正弦曲线增强后淡出，沿锁定四向展开。上向剑气先于人物绘制，其余方向在人物后绘制；整个角色绘制仍参与世界遮挡排序。角色图集、行走动作、头身比例和原战斗判定保留。这里只增加短时挥斩表现。

正式渲染器 actor_visual.gd 与浏览器模板均已接入。单文件浏览器37项检查通过，新增剑气时机检查；实际效果截图 previews/home_reference/sword-qi-preview.png 已查看。Godot运行仍受之前的启动崩溃限制，未宣称正式引擎验收通过。

## 2026-11-07 自检修正（当前版本）

用户确认行走动作定稿，本次不修改行走图集或行走渲染。修复正式 main.gd 和浏览器预览中按鼠标重新定向的逻辑：出剑沿人物当前四向朝向，攻击期间锁定；正式伤害锥与动画共用 facing。修正攻击独立缩放，改用同朝向待机帧的显示比例，避免带剑包围盒导致头部缩小。

当前攻击图集为 assets/art/hero_iron_attack_v5.png，使用内置 imagegen 参照已确认的 hero-home-v4.png 修正头身比例；旧攻击图集保留。实际修正提示词：Fix sword attack atlas image1 using approved walking atlas image2 as exact head size reference. Output same1024x1536 transparent4x4 grid. Head/body1:1 in all16 sprites. Heads must have identical dimensions to corresponding direction idle heads in image2; DO NOT shrink head during attack. Keep sword poses, clothes, topknot, faces and pixel style. Align neck y215, foot y352 within every256x384cell. Row1 down/front attack, row2 left-facing slash, row3 right-facing slash, row4 back/up slash. Fourcolumns windup, slash, extension, recovery. Keep blades inside cells, true alpha, no background.

单文件浏览器36项检查通过，包含四向点击锁定、出剑中反向输入不转头、攻击结束回待机及既有移动和交互回归。四向截图保存在 previews/home_reference/iron-slash-direction-0.png 至 iron-slash-direction-3.png，已查看左向截图及新图集。测试不代表逐像素头部等同；素材仍是逐帧绘制。Godot启动崩溃问题仍限制正式引擎验收。

以下为前版接入记录，素材名以本节 v5 为准。

2026-11-07，当前 chatgpt/core 工作目录中的正式 main.tscn 使用 actor_visual.gd 共享角色渲染器。之前已接入 hero_home_v4.png 行走；本次新增 assets/art/hero_iron_attack_v4.png，4行（下／左／右／上）×4列（蓄力／挥斩／伸展／收势），1024×1536透明图集。

剑类攻击使用整个人物与剑的同帧图像，避免旧剑轨重复叠加。使用原有 attack_time / attack_duration 的归一化进度，在0.22、0.48、0.78处切换姿势；原有战斗判定、伤害与连击系统不改。非剑武器保留原表现。攻击帧使用固定格子及脚底锚点，避免按整幅含剑包围盒居中造成漂移。

正式游戏入口：本工作目录 Play-Windows.bat。改动未合入主目录 main，未上传。Godot检查 tests/hero_iron_animation.gd 已补充，但运行时引擎 signal11，无法完成正式编译与窗口验收。不得将浏览器通过视为引擎已验证。

浏览器入口 Preview-Home-Browser.bat 已同步，左键按鼠标方向攻击；挥剑时暂停移动，结束后恢复。单文件浏览器28/28检查通过，含实际左键触发、脚底固定及结束回待机。截图 previews/home_reference/iron-slash-preview.png 已检查。

素材使用内置 imagegen，保留用户认可的二头身角色；具体提示内容：以 hero-home-v4.png 为身份和风格参考，生成4方向×4阶段的透明铁剑挥砍图集，1024×1536，保持头身1:1、青绿交领衣与发髻；阶段为蓄力、斜斩、伸展、收势，肩肘腕与身体共同动作，铁剑固定在右手，普通灰色双刃剑、短护手和棕色握柄，脚底对齐，剑刃不得越格；禁止背景、文字、格线和遮挡人物的大型特效。
