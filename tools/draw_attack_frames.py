"""Render the authored attack drawings to complete transparent cels.

Run from the project root with python -m tools.draw_attack_frames.
"""
from math import cos, hypot, radians, sin
from pathlib import Path
import re
from statistics import median

from PIL import Image, ImageDraw

from .pixel.attack_frames import (
    CLIPS, NEAR, SWORD_ARM_UPPER, SWORD_ARM_FORE,
)


ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "assets/art"
OUT = ART / "hero_attack_cels"
W, H = 272, 264
FOOT = (136, 165)
AA = 3
SWORD_CLIPS = ("sword", "sword_thrust", "sword_rise")


def clips_for(family):
    return SWORD_CLIPS if family == "sword" else (family,)


def reference_scale():
    source = (ROOT / "actor_visual.gd").read_text(encoding="utf-8")
    height = float(re.search(r"const MAP_HEIGHT := ([\d.]+)", source).group(1))
    crop = float(re.search(r"const MAP_REFERENCE_CROP := ([\d.]+)", source).group(1))
    return height / crop

ITEMS = {
    "军用旧铁剑": ("iron_sword", "sword", 0, 48, -46, (.28, .80)),
    "甲锋剑": ("shell_sword", "sword", 1, 48, -46, (.23, .82)),
    "岩鳞剑": ("scale_sword", "sword", 2, 48, -46, (.23, .82)),
    "军用铁枪": ("iron_spear", "spear", "#a84c36"),
    "蝎尾长枪": ("scorpion_spear", "spear", "#bd843c"),
    "蝠翼长枪": ("bat_spear", "spear", "#697f8c"),
    "军用铁锤": ("iron_hammer", "hammer", 6, 65, -57, (.25, .76)),
    "厚甲锤": ("shell_hammer", "hammer", 7, 65, -57, (.24, .78)),
    "岩背重锤": ("stone_hammer", "hammer", 8, 65, -57, (.24, .76)),
    "锄头": ("hoe", "tools", 56, 44, 131, (.61, .36)),
    "斧子": ("axe", "tools", 57, 46, -48, (.24, .65)),
    "镐子": ("pick", "tools", 58, 46, -61, (.34, .65)),
    "": ("fist", "fist"),
}

FAR = ((10, -35), (-9, -33), (8, -33), (11, -35))
IDLE_ANGLES = {
    "hoe": (289, 279, 29, 221),
    "axe": (288, 278, 78, 220),
    "pick": (301, 291, 78, 233),
}
OUTLINE = "#2d241d"
# Opaque fabric patches in the approved front-facing idle cel.
CLOTH_SAMPLES = {
    "fabric": (149, 244, 10, 12),
    "fold": (132, 246, 10, 8),
    "light": (146, 237, 12, 14),
    "shadow": (170, 240, 8, 11),
    "sleeve": (77, 230, 15, 13),
    "cuff": (79, 251, 10, 9),
    "lining": (116, 239, 6, 5),
    "sash": (111, 265, 13, 6),
    "pouch": (152, 278, 11, 7),
}


def approved_cloth(sheet):
    palette = {}
    for name, (x, y, w, h) in CLOTH_SAMPLES.items():
        swatch = sheet.crop((256+x, y, 256+x+w, y+h))
        pixels = [swatch.getpixel((u, v)) for v in range(h) for u in range(w)]
        pixels = [pixel for pixel in pixels if pixel[3] >= 250]
        palette[name] = tuple(round(median(pixel[k] for pixel in pixels)) for k in range(3))
    return palette


def move(point, offset):
    return point[0] + offset[0], point[1] + offset[1]


def fraction(a, b, t):
    return a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t


def crossbar(a, b, center, radius):
    dx, dy = b[0] - a[0], b[1] - a[1]
    length = max(hypot(dx, dy), .01)
    side = (-dy / length * radius, dx / length * radius)
    return move(center, side), move(center, (-side[0], -side[1]))


class Drawing:
    def __init__(self, cloth, tag_parts=False):
        self.cloth = cloth
        self.image = Image.new("RGBA", (W * AA, H * AA))
        self.pen = ImageDraw.Draw(self.image)
        self.tag_parts = tag_parts
        self.tag = (255, 255, 255)

    def color(self, color):
        return self.tag if self.tag_parts else color

    def composite(self, img, at=(0, 0)):
        if self.tag_parts:
            layer = Image.new("RGBA", img.size, self.tag)
            layer.putalpha(img.getchannel("A"))
            img = layer
        self.image.alpha_composite(img, at)

    def at(self, point):
        return tuple(round((p + f) * AA) for p, f in zip(point, FOOT))

    def polygon(self, points, color):
        self.pen.polygon([self.at(p) for p in points], fill=self.color(color))

    def line(self, points, color, width):
        self.pen.line([self.at(p) for p in points], fill=self.color(color), width=max(1, round(width * AA)), joint="curve")

    def oval(self, at, radii, color):
        x, y = at
        rx, ry = radii
        self.pen.ellipse((self.at((x - rx, y - ry)), self.at((x + rx, y + ry))), fill=self.color(color))

    def place(self, img, at):
        self.composite(img, self.at(at))


def approved_parts(sheet, direction):
    cell = sheet.crop((256, 384 * direction, 512, 384 * (direction + 1)))
    alpha = cell.getchannel("A")
    bounds = alpha.getbbox()
    sole = next(y + 1 for y in range(bounds[3] - 1, bounds[1], -1)
                if sum(alpha.getpixel((x, y)) >= 166 for x in range(256)) >= 5)
    scale = reference_scale()
    center = (bounds[0] + bounds[2]) / 2
    parts = []
    # Keep the idle stance and enough upper leg to overlap the fixed coat hem.
    for box in ((39, 12, 219, (218, 213, 210, 218)[direction]),
                (68, (287, 284, 283, 286)[direction], 191, sole)):
        crop = cell.crop(box)
        crop.putalpha(crop.getchannel("A").point(lambda opacity: opacity if opacity > 16 else 0))
        size = (round(crop.width * scale * AA), round(crop.height * scale * AA))
        parts.append((crop.resize(size, Image.Resampling.LANCZOS),
                      ((box[0] - center) * scale, (box[1] - sole) * scale)))
    return parts


def torso_point(point, frame):
    # The shoulders follow the strike, tapering to zero at the planted hips.
    weight = min(1.0, max(0.0, (-point[1] - 18.0) / 17.0))
    return move(point, (frame.shift * weight, frame.dip * weight))


def coat(art, direction, frame):
    cloth = art.cloth
    side = -1 if direction == 1 else 1 if direction == 2 else 0
    tuck = 2 if side else 0

    def points(coords):
        return [torso_point(p, frame) for p in coords]

    hem = -16 if side else -15
    jacket = [(-11 + tuck, -37), (7 + side * 2, -37), (13 - tuck, -31),
              (13 - tuck, -22), (13 - tuck, hem), (5, hem + 2),
              (-4, hem), (-12 + tuck, hem + 1), (-13 + tuck, -21),
              (-13 + tuck, -29)]
    art.polygon(points(jacket), OUTLINE)
    art.polygon(points([(-10+tuck, -36), (7+side*2, -36), (11-tuck, -30),
                        (11-tuck, -23), (12-tuck, hem-1), (5, hem+.5),
                        (-3, hem-1), (-11+tuck, hem), (-11+tuck, -28)]), cloth["fabric"])
    art.polygon(points([(-9+tuck, -33), (-4, -34), (4, -26), (9-tuck, -26),
                        (10-tuck, hem-2), (5, hem-.5), (-4, hem-2),
                        (-9+tuck, hem-1), (-10+tuck, -27)]), cloth["fold"])
    art.polygon(points([(-9+tuck, -22), (-5, -22), (-1, -18),
                        (-6, hem-1), (-10+tuck, hem-2)]), cloth["light"])
    art.line(points([(-10+tuck, hem), (-5, hem-1), (5, hem+.5), (11-tuck, hem-1)]), cloth["light"], .8)
    art.line(points([(-10+tuck, -30), (-8+tuck, -35), (-5, -35)]), cloth["sleeve"], 1)

    if direction == 0:
        collar = [(-9, -37), (-4, -31), (-1, -31), (7, -38), (10, -36), (2, -29), (-7, -25), (-8, -28), (-2, -32), (-5, -32)]
    elif direction == 3:
        collar = [(-9, -38), (10, -38), (8, -35), (-7, -35)]
    else:
        collar = [(side*x, y) for x, y in [(6,-38),(10,-36),(9,-31),(5,-28),(0,-27),(0,-30),(5,-33)]]
    art.polygon(points(collar), OUTLINE)
    art.line(points(collar[:3]), cloth["cuff"], 2.0)
    art.line(points(collar[:2]), cloth["lining"], .85)
    if direction == 0:
        art.line(points([(8, -36), (1, -30), (-6, -27)]), cloth["cuff"], 2.4)
        art.line(points([(7, -36), (0, -30), (-6, -28)]), cloth["lining"], .75)

    belt(art, direction, frame)


def belt(art, direction, frame, visible_edge=False):
    cloth = art.cloth
    shift, y = torso_point((0, -27), frame)
    left = shift + (-12 if direction in (0, 3) else -10)
    right = shift + (12 if direction in (0, 3) else 10)
    tilt = .6 if direction in (1, 2) else 0
    if visible_edge:
        # The rear edge of the wrap stays readable in a right profile.
        art.line([(left, y+2), (left+4, y+2+tilt)], "#5b3424", 3.9)
        art.line([(left, y+.4), (left+4, y+.4+tilt)], cloth["sash"], .9)
        return
    art.polygon([(left, y-1), (right, y-1+tilt), (right+.5, y+4+tilt), (left-.4, y+4)], OUTLINE)
    art.polygon([(left, y), (right, y+tilt), (right, y+3+tilt), (left, y+3)], cloth["sash"])
    art.line([(left, y+.1), (right, y+.1+tilt)], cloth["pouch"], .9)
    knot = shift + (6, -7, 7, 5)[direction]
    edge = (-1 if direction == 1 else 1) * (5 if direction in (1, 2) else 1)
    if direction != 3:
        tail = [(knot-2, y+2), (knot+2, y+2), (knot+2+edge, y+11), (knot-2+edge, y+12)]
        art.polygon(tail, OUTLINE)
        art.line([(knot, y+3), (knot+edge, y+10)], cloth["sash"], 2.6)
    art.oval((knot, y+1.8), (2.5, 2.8), "#583522")
    art.oval((knot-.3, y+1.2), (1.7, 1.8), cloth["pouch"])
    if direction in (0, 3):
        pouch = (shift+9, y+7.2)
        art.oval(pouch, (4.5, 4.5), OUTLINE)
        art.oval(move(pouch, (.1, -.4)), (3.8, 3.6), "#8b5630")
        art.oval(move(pouch, (.2, -1.7)), (2.6, 1.6), cloth["pouch"])
        art.oval(move(pouch, (.4, -1.4)), (.55, .58), "#d6a569")


def sleeve(art, shoulder, elbow, hand, near):
    cloth = art.cloth
    wrist = fraction(elbow, hand, .70)
    top_l, top_r = crossbar(shoulder, elbow, shoulder, 5.1 if near else 4.3)
    bend_l, bend_r = crossbar(shoulder, wrist, elbow, 4.45 if near else 3.65)
    cuff_l, cuff_r = crossbar(elbow, hand, wrist, 3.65 if near else 3.05)
    shell = [top_l, bend_l, cuff_l, cuff_r, bend_r, top_r]
    art.polygon(shell, OUTLINE)
    art.oval(shoulder, (4.85 if near else 4.05, 4.35), OUTLINE)
    art.oval(move(shoulder, (0, -.25)), (3.9 if near else 3.2, 3.55), cloth["fabric"])
    lit = cloth["sleeve"] if near else cloth["fold"]
    art.line([shoulder, elbow, wrist], cloth["fabric"] if near else cloth["shadow"], 6.4 if near else 5.0)
    art.line([move(shoulder, (-.7, -1.25)), move(elbow, (-.8, -1.0)), move(wrist, (-.55, -.65))], lit, 2.0)
    art.line([move(elbow, (.2, .5)), move(wrist, (.3, .7))], cloth["shadow"], 1.25)
    art.line([cuff_l, cuff_r], OUTLINE, 4.0 if near else 3.5)
    art.line([fraction(cuff_l, cuff_r, .13), fraction(cuff_l, cuff_r, .87)], cloth["cuff"], 2.65)
    art.line([fraction(cuff_l, cuff_r, .22), fraction(cuff_l, cuff_r, .58)], cloth["lining"], 1.15)


def fist(art, at, elbow, near=True, glove=False):
    dx, dy = at[0]-elbow[0], at[1]-elbow[1]
    n = max(hypot(dx, dy), .1)
    p = move(at, (dx/n*.7, dy/n*.7))
    r = 4.4 if near else 3.85
    art.oval(p, (r, r-.25), OUTLINE)
    shadow, base, light, seam = (
        ("#65442c", "#94663e", "#bb8e58", "#61462f") if glove
        else ("#bd7947", "#e2a570", "#efba83", "#ac653b")
    )
    art.oval(move(p, (0, -.15)), (r-.65, r-.90), shadow)
    art.oval(move(p, (-.35, -.65)), (r-1.0, r-1.45), base)
    art.oval(move(p, (-.85, -1.05)), (r-1.75, r-2.05), light)
    art.line([move(p, (1.9, -.75)), move(p, (2.0, .65))], seam, .7)


def weapon(art, icons, spec, grip, angle):
    family = spec[1]
    if family == "fist":
        return
    a = radians(angle)
    if family == "spear":
        def shaft(points, color):
            art.polygon([(grip[0] + x*cos(a) - y*sin(a), grip[1] + x*sin(a) + y*cos(a)) for x, y in points], color)
        shaft([(-29,-2.5),(72,-2.5),(72,2.5),(-29,2.5)], "#312720")
        shaft([(-27,-1.55),(70,-1.55),(70,1.55),(-27,1.55)], "#92613b")
        shaft([(-25,-1.6),(69,-1.6),(69,-.85),(-25,-.85)], "#c89760")
        shaft([(-10,-3),(10,-3),(10,3),(-10,3)], "#4f3828")
        for x in (-8, -4, 2, 7):
            shaft([(x,-2.1),(x+1.6,-2.1),(x+1.6,2.1),(x,2.1)], "#ba956b")
        shaft([(59,-3.7),(75,-3.7),(75,3.7),(59,3.7)], "#342d25")
        shaft([(61,-3),(69,-3),(69,3),(61,3)], spec[2])
        if spec[0] == "scorpion_spear":
            shaft([(70,-4),(78,-2),(85,-8),(95,-7),(100,-1),(94,0),(88,5),(82,8),(71,5),(74,0)], "#463321")
            shaft([(73,-3),(79,0),(86,-6),(94,-5),(97,-2),(93,-1),(87,4),(82,6),(73,4),(76,0)], "#b47b3a")
            shaft([(79,0),(86,-6),(94,-5),(97,-2),(91,-4),(85,1)], "#e4bb70")
            shaft([(74,4),(82,5),(89,0),(86,4),(82,6)], "#71502f")
        elif spec[0] == "bat_spear":
            shaft([(70,-5),(80,-2),(85,-8),(100,0),(85,8),(80,2),(70,5),(74,0)], "#272e37")
            shaft([(73,-3),(80,0),(86,-6),(97,0),(86,6),(80,0),(73,3),(76,0)], "#758b9a")
            shaft([(80,0),(86,-6),(97,0),(86,-3)], "#c4d5dc")
            shaft([(80,0),(86,6),(97,0),(86,3)], "#465764")
        else:
            shaft([(70,-5.7),(81,-8),(100,0),(81,8),(70,5.7),(72,0)], "#293337")
            shaft([(74,-4.4),(81,-6.6),(97,0),(74,.3)], "#d7e3dd")
            shaft([(74,.3),(97,0),(81,6.3),(74,4.4)], "#80969a")
            shaft([(80,-5.5),(94,-.5),(81,-2.9)], "#f1ead7")
        return
    _, _, index, size, axis, anchor = spec
    column, row = index % 8, index // 8
    box = (round(column * icons.width/8), round(row * icons.height/8),
           round((column+1) * icons.width/8), round((row+1) * icons.height/8))
    icon = icons.crop(box)
    c, s = cos(radians(angle-axis)), sin(radians(angle-axis))
    px, py = art.at(grip)
    sx, sy = icon.width / (size * AA), icon.height / (size * AA)
    mapping = (c*sx, s*sx, anchor[0]*icon.width - (c*px + s*py)*sx,
               -s*sy, c*sy, anchor[1]*icon.height - (-s*px + c*py)*sy)
    art.composite(icon.transform(art.image.size, Image.Transform.AFFINE, mapping, Image.Resampling.BICUBIC))


def weapon_angle(spec, direction, resting, frame):
    if spec[0] in IDLE_ANGLES and resting:
        return IDLE_ANGLES[spec[0]][direction]
    if spec[0] == "hoe":
        return frame.angle + 9
    if spec[0] == "pick":
        return frame.angle - 7
    return frame.angle


def draw_cel(icons, parts, cloth, spec, direction, time, resting, frame, tag_parts=False):
    art = Drawing(cloth, tag_parts)
    head, legs = parts
    head_tag, coat_tag, legs_tag = (255, 0, 0), (0, 255, 0), (0, 0, 255)
    foreground = (255, 255, 255)
    art.tag = legs_tag
    art.place(*legs)
    art.tag = foreground
    angle = weapon_angle(spec, direction, resting, frame)
    shoulder = move(NEAR[direction], (frame.shift, frame.dip))
    support = move(FAR[direction], (frame.shift, frame.dip))
    second = frame.spare
    if (spec[1] == "hammer" and .23 <= time <= .77) or (spec[1] == "spear" and .30 <= time <= .55):
        a = radians(angle)
        second = move(frame.grip, (-cos(a) * 14, -sin(a) * 14))
    side = -1 if direction == 1 else 1
    support_elbow = move(fraction(support, second, .5), (side * 2.5, 1.7))
    overhead = spec[1] == "hammer" and .23 <= time <= .55 and direction != 3
    head_at = move(head[1], (frame.shift, frame.dip))
    if direction != 0 and not overhead:
        sleeve(art, support, support_elbow, second, False)
    if direction == 3:
        weapon(art, icons, spec, frame.grip, angle)
    art.tag = coat_tag
    coat(art, direction, frame)
    if overhead:
        art.tag = head_tag
        art.place(head[0], head_at)
    art.tag = foreground
    if direction != 3:
        weapon(art, icons, spec, frame.grip, angle)
    if direction == 0 or overhead:
        sleeve(art, support, support_elbow, second, False)
    sleeve(art, shoulder, frame.elbow, frame.grip, True)
    if direction == 2:
        art.tag = coat_tag
        belt(art, direction, frame, True)
    if not overhead and direction != 3:
        art.tag = head_tag
        art.place(head[0], head_at)
    art.tag = foreground
    fist(art, frame.grip, frame.elbow)
    fist(art, second, support_elbow, False)
    if direction == 3:
        art.tag = head_tag
        art.place(head[0], head_at)
    return art.image.resize((W, H), Image.Resampling.NEAREST if tag_parts else Image.Resampling.LANCZOS)


def write_metadata(layouts):
    text = "extends RefCounted\n# Generated by tools/draw_attack_frames.py.\n"
    text += "const SETS := {\n"
    for item, spec in ITEMS.items():
        size, foot = layouts[spec[0]]
        text += f'\t"{item}": ["{spec[0]}", "{spec[1]}", Vector2{size}, Vector2{foot}],\n'
    text += "}\nconst STARTS := {\n"
    for clip, (times, _) in CLIPS.items():
        text += f'\t"{clip}": [{", ".join(str(float(t)) for t in times)}],\n'
    text += "}\nconst ANGLES := {\n"
    for clip in (*SWORD_CLIPS, "spear", "hammer"):
        text += f'\t"{clip}": [\n'
        for row in CLIPS[clip][1]:
            text += "\t\t[" + ", ".join(str(f.angle) for f in row) + "],\n"
        text += "\t],\n"
    text += "}\nconst GRIPS := {\n"
    for clip in (*SWORD_CLIPS, "spear", "hammer"):
        text += f'\t"{clip}": [\n'
        for row in CLIPS[clip][1]:
            text += "\t\t[" + ", ".join(f"Vector2{f.grip}" for f in row) + "],\n"
        text += "\t],\n"
    text += "}\n"
    text += "const ELBOWS := {\n"
    for clip in SWORD_CLIPS:
        text += f'\t"{clip}": [\n'
        for row in CLIPS[clip][1]:
            text += "\t\t[" + ", ".join(f"Vector2{f.elbow}" for f in row) + "],\n"
        text += "\t],\n"
    text += "}\n"
    text += "const SWORD_SHOULDER := [" + ", ".join(f"Vector2{p}" for p in NEAR) + "]\n"
    text += f"const SWORD_ARM_UPPER := {SWORD_ARM_UPPER}\n"
    text += f"const SWORD_ARM_FORE := {SWORD_ARM_FORE}\n"
    (ROOT / "hero_attack_frame_data.gd").write_text(text, encoding="utf-8")


def main():
    OUT.mkdir(exist_ok=True)
    hero = Image.open(ART / "hero_home_v4.png").convert("RGBA")
    icons = Image.open(ART / "items_v26.png").convert("RGBA")
    original = [approved_parts(hero, direction) for direction in range(4)]
    cloth = approved_cloth(hero)
    layouts = {}
    for spec in ITEMS.values():
        stem, family = spec[:2]
        clips = clips_for(family)
        columns = len(CLIPS[family][0])
        cels, bounds_by_cel = [], []
        for clip in clips:
            times, rows = CLIPS[clip]
            assert len(times) == columns
            for direction, frames in enumerate(rows):
                for index, (time, frame) in enumerate(zip(times, frames)):
                    resting = index in (0, columns - 1)
                    drawing = draw_cel(icons, original[direction], cloth, spec, direction, time, resting, frame)
                    bounds = drawing.getbbox()
                    assert bounds and bounds[0] > 1 and bounds[1] > 1 and bounds[2] < W - 1 and bounds[3] < H - 1, (stem, direction, index, bounds)
                    cels.append(drawing)
                    bounds_by_cel.append(bounds)
        left = min(box[0] for box in bounds_by_cel) - 1
        top = min(box[1] for box in bounds_by_cel) - 1
        right = max(box[2] for box in bounds_by_cel) + 1
        bottom = max(box[3] for box in bounds_by_cel) + 1
        width, height = right - left, bottom - top
        layouts[stem] = ((width, height), (FOOT[0]-left, FOOT[1]-top))
        atlas = Image.new("RGBA", (width * columns, height * 4 * len(clips)))
        for index, cel in enumerate(cels):
            atlas.paste(cel.crop((left, top, right, bottom)), (index % columns * width, index // columns * height))
        atlas.save(OUT / (stem + ".png"), optimize=True)
        print(stem, atlas.size)
    write_metadata(layouts)


if __name__ == "__main__":
    main()
