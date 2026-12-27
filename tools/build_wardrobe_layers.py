"""Build equipment masks that match the authored attack cels."""
import json
import re

from PIL import Image

from . import draw_attack_frames as renderer

OUTPUT = renderer.ART / "wardrobe_models"


def main():
    OUTPUT.mkdir(exist_ok=True)
    metadata = (renderer.ROOT / "hero_attack_frame_data.gd").read_text(encoding="utf-8")
    layout = {
        stem: tuple(map(int, (width, height, anchor_x, anchor_y)))
        for stem, width, height, anchor_x, anchor_y in re.findall(
            r'\["([^"]+)", "[^"]+", Vector2\((\d+), (\d+)\), Vector2\((\d+), (\d+)\)\]',
            metadata,
        )
    }
    hero = Image.open(renderer.ART / "hero_home_v4.png").convert("RGBA")
    icons = Image.open(renderer.ART / "items_v26.png").convert("RGBA")
    body = [renderer.approved_parts(hero, direction) for direction in range(4)]
    cloth = renderer.approved_cloth(hero)
    poses = {
        name: [[[frame.shift, frame.dip] for frame in row] for row in rows]
        for name, (_, rows) in renderer.CLIPS.items()
    }
    for spec in renderer.ITEMS.values():
        stem, family = spec[:2]
        width, height, anchor_x, anchor_y = layout[stem]
        clips = renderer.clips_for(family)
        columns = len(renderer.CLIPS[family][0])
        atlas = Image.new("RGBA", (width * columns, height * 4 * len(clips)))
        left, top = renderer.FOOT[0] - anchor_x, renderer.FOOT[1] - anchor_y
        for block, clip in enumerate(clips):
            times, rows = renderer.CLIPS[clip]
            for direction, row in enumerate(rows):
                for index, (time, frame) in enumerate(zip(times, row)):
                    cel = renderer.draw_cel(
                        icons, body[direction], cloth, spec, direction, time,
                        index in (0, columns - 1), frame, tag_parts=True,
                    )
                    atlas.paste(
                        cel.crop((left, top, left + width, top + height)),
                        (width * index, height * (block * 4 + direction)),
                    )
        with Image.open(renderer.OUT / (stem + ".png")) as original:
            assert original.size == atlas.size, stem
        atlas.save(OUTPUT / ("mask-" + stem + ".png"), optimize=True)
        print(stem, atlas.size)
    (OUTPUT / "attack-poses.json").write_text(json.dumps(poses, separators=(",", ":")), encoding="utf-8")


if __name__ == "__main__":
    main()
