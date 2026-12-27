# 右下角改为地板

使用内置 imagegen 编辑。参考源为 room.png，原件保留；当前产物为 room-floor-v2.png（1536×1024），通过 layout.json 的 texture 字段接入 Godot 及单文件浏览器预览。不是 3D 模型。

实际提示词：

Edit this exact game background image. Output the complete image at exactly 1536 x 1024 pixels with identical camera, scale, framing, pixel art detail, warm lighting and object positions outside the edit. ONLY replace the lower-right alcove with unobstructed continuous warm irregular stone floor matching the existing central floor. Edit region approximately x=985..1415, y=395..833. Remove the inner vertical partition post at x1000, its horizontal beam above the alcove at y420, the hanging curtain and its door jamb, the lower-right writing table, chair, vase, branches, toy horse, paper envelopes, the inner backing wall and lower-right window, their shadows and their patches of sunlight. Extend the existing central stone floor naturally through this entire area as a single open empty usable floor; no remaining interior wall or partition, no new objects. Preserve the outer right perimeter wall/frame at x>=1415, the bottom perimeter wall at y>=833 and entrance stairs. Preserve the entire upper-right kitchen above y395 including stove/counter/jars unchanged. Preserve the left bedroom, chest, upper central bookshelf and desk, central tea table and stools, rug, exterior shell and all other pixels outside the lower-right edit as closely as possible. This is an object-removal edit to an existing game background, not a redesigned room. No characters, no text, no guides.

联动：删除 side_desk / chair / partition_post / partition_beam / door_frame 五个对象及旧物桌交互。当前五个交互点全部可达，右下角网格采样无阻挡，浏览器可实际走过旧隔断。Godot 启动崩溃的既有限制仍未解决。
