# 茶桌右移与主角重做

2026-11-06，使用内置 imagegen。旧素材保留，新素材独立保存：

- room-table-v3.png：1536×1024，茶桌和两凳整体右移，旧位置补为地板。实际图像相对原位置约右移 365px，碰撞、遮挡与交互锚点按最终画面调整。
- hero-home-v3.png：1024×1536 透明图集，4列×4行。行顺序下／左／右／上，列为四个行走姿势。待机使用第2列的收脚姿势。新主角保留青灰交领衣、发髻、腰带和布靴，增加面部与衣褶细节。

接入：layout.json 的 texture 和 hero 字段同时控制浏览器与 Godot 样板。每帧按透明边界裁定显示区域，以统一比例绘制并将脚底锚定在玩家位置；显示高度148原图像素。正式 actor_visual.gd 和旧版角色图集未被覆盖，正式系统接入由 DS 完成。

验证：五个交互点可达，3573 个采样可走点均连接入口；旧茶桌位置清空。浏览器单文件检查25/25，包括四向实际按键、16帧非空图集、桌前碰撞、交互和桌后遮挡截图。Godot 运行仍未验收，通过浏览器不能替代引擎验证。

## 场景实际提示词

Edit this exact 1536x1024 pixel-art room background, keep canvas size, framing, all architecture and other furnishings in identical positions. Move ONLY the low tea table with kettle, cups and blue cloth and its two small stools as ONE GROUP exactly 300 pixels to the RIGHT, zero vertical displacement. Old tea table bounding box approximately x=575..810 y=560..762; old stools x505..570 and x817..881 at y648..744. New table x875..1110, stools x805..870 and x1117..1181. Preserve exact original table size, stool sizes, shapes, all table objects and pixel-art style. Erase original group and its cast shadows from old location and restore matching continuous warm irregular stone floor there. Draw matching soft contact shadows at new position. Keep upper study desk, bed, rug, chest, stove/kitchen, outer walls and front doorway completely unchanged. The right side is continuous open floor with no alcove, no inner divider. No people, text, UI, markers, or added furniture. Output full 1536x1024 background, not a crop.

## 主角实际提示词

Production game sprite atlas ONLY on truly transparent background, no floor/shadow/background/grid/labels/text. Exactly 1024 pixels wide x1536 pixels high. A precise 4-column by 4-row sprite sheet, each cell256x384 pixels. 16 full-body sprites of the SAME young adult Chinese male village hero, Lu Cheng'an, warm detailed hand-painted pixel art matching an amber-lit rustic Chinese RPG interior. Stylish human proportions, expressive but restrained face, black hair in a small topknot tied with brown cloth, muted teal cross-collar tunic with visible warm beige undershirt, dark brown cloth sash, dark fitted trousers, worn brown cloth boots, modest belt pouch. No armor, no hat, no sword, no weapons, no beard. Handmade pixel clusters, warm top-left light, clear dark contour, highlights/shadows and carefully drawn cloth folds, readable fingers and boots; avoid blocky stick figure or overly cute chibi. Whole body visible within each cell, identical clothing and head shape across all views, sprite height about280px and width100px, centered on cell x128 with both feet grounded at y352 within every cell, ample transparent margins. Strict rows: first row faces FRONT/down toward viewer; second row faces LEFT in left-facing profile; third row faces RIGHT in right-facing profile; fourth row faces BACK/up away from viewer, show back of head and tunic, no face. Strict columns: four different WALK CYCLE poses for that direction: left foot forward, neutral passing pose, right foot forward, opposite passing pose. Arms counter-swing naturally, feet remain on aligned baseline. All 16 sprites evenly spaced in their exact cells, no overlap or scattered sprites. This atlas will be cut into equal256x384 frames by game code. Generate the actual full 4x4 atlas, no presentation board.
