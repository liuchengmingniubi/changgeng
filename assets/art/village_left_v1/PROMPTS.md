# imagegen 素材提示词记录

使用内置 imagegen，不使用 API/CLI；主角院子 assets/art/home_yard_v2/yard.png 为建筑、环境与农田的风格参考。生成过程保留 houses.png，正式选用 houses-clean.png。以下为各次提示词的核心规格，全部生成资源均已复制进工程。

## 建筑 houses.png

Production game sprite atlas for the LEFT HALF of a Chinese rural village. Transparent alpha background, 1536x1024, three columns two rows, six separate house sprites, 512x512 cells, clear gutters. Orthographic elevated FRONT view, no isometric side angles. Warm ochre cracked plaster, honey wooden beams, slate blue grey curved roof tiles, stone foundations, soft golden daytime light from upper left, finely hand painted cozy chibi fantasy game art. No text, people, ground scenery or detached props. Row1: protagonist cottage with centered double door and patched roof; farmer cottage centered door and straw trim; common villager cottage centered door and faded blue cloth. Row2: single story village inn with burgundy left awning and red lanterns, far RIGHT door; leather workshop with left hanging hides and far RIGHT door; grain mill with wheel relief on LEFT wall and far RIGHT door, no water or stream. Last row door center requested at 89 percent body width. Horizontal foundations, no projecting wings.

## 去底色 houses-clean.png

Edit this exact six-building atlas: remove all pale ivory grey white background and translucent veil and broad shadows outside silhouettes. Fully transparent alpha zero around all houses. Preserve buildings' geometry, position, scale, six-cell layout, roof details, warm materials and doors. No new objects, text, border or backdrop. Clean alpha boundaries with only immediate silhouette antialiasing. Same 1536x1024 atlas.

## 地表 earth.png

Single 1024x1024 seamless repeatable warm ochre packed-earth game ground texture. Top down flat ground only, no horizon or perspective gradient. Fine compacted soil, subdued tan pebbles, delicate dry hairline cracks, worn mottling, honey tan and muted clay yellow with a little umber. Detailed painterly pixels, low contrast, even diffused light, seamless four edges. No buildings, vegetation, rocks, roads, paths, footprints, objects, text, grids, borders or margins.

## 环境 props.png

Transparent-alpha-zero environment sprite atlas matching the warm painted Chinese yard. 1536x1024, four columns two rows, equal cells, clear gutters, elevated frontal orthographic view, golden upper-left daylight. Top row: deciduous tree with layered olive/golden canopy and visible trunk; low grass with white daisies; stone well with slate roof, wood winch and circular rim; iron-banded honey wooden tool chest. Bottom row: open water barrel; horizontal wood fence module with two posts, rails and stone feet; merchant table with woven baskets and burgundy cloth; wooden handcart with grain sacks. Separate clean silhouettes, no ground plates, text, labels or borders.

## 农田 crops.png

Transparent 1024x1024 two-column two-row sprite atlas, four separate equal cells and generous gutters, elevated orthographic front view. Top left: three short fresh green wheat seedlings, no ground. Top right: three mature golden wheat stems with detailed curved ears, no ground. Bottom left: small scattering of dry leaves and grass wisps. Bottom right: empty tilled brown soil bed, softly irregular rounded rectangle, shallow ochre rim and delicate furrows, no stone border, crops, water or icons. Warm detailed hand painted cozy Chinese village RPG style, golden upper-left light, no blocky stalks, text or grid lines.

图片实际尺寸由引擎读取，不能假定提示词请求的尺寸即生成尺寸；透明边缘与单元格亦需验收。草丛切片缩至单元格下半部，排除邻树越界枝尖；所有图集边界以 alpha>=0.5 的可见范围测定，不改原图像像素。
