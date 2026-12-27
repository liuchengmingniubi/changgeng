"""Draw every action cel against one immutable, fully dressed standing body."""
from io import BytesIO
import json
from math import cos, radians, sin
from zipfile import ZIP_STORED, ZipFile

from PIL import Image, ImageChops, ImageDraw, ImageFont

from . import draw_attack_frames as r

QA = r.ROOT / "_userdata" / "locked-attack-qa"
OUT = QA / "runtime-v2"
OUTFITS = ["布衣", "旧铁甲", "甲壳套装", "蝎壳套装", "厚甲套装", "岩鳞套装"]
DIRECTIONS = ["朝下", "朝左", "朝右", "朝上"]
CLIP_NAMES = {
    "sword": "下劈", "sword_thrust": "前刺", "sword_rise": "上劈",
    "spear": "枪刺", "hammer": "锤击", "tools": "工具动作", "fist": "徒手",
}
BODY_FOOT = (48, 104)
WAIST_CORE = (-6, -29, 6, -12)
REST_GRIP = ((-15, -22), (10, -20), (-10, -21), (-15, -22))
REST_ANGLES = {
    "sword": (143, 168, 53, -145), "spear": (58, -139, -42, -111),
    "hammer": (-124, 158, 58, -145),
}


def motion(icons, cloth, spec, direction, time, frame):
    """Draw rear arms, forward sleeves and foreground grips in pose order."""
    behind, sleeve, grip = (r.Drawing(cloth) for _ in range(3))
    family = spec[1]
    rest = time == 0
    if rest:
        default_angles = r.IDLE_ANGLES.get(spec[0], (0, 0, 0, 0))
        angle = REST_ANGLES.get(family, default_angles)[direction]
        r.weapon(grip if direction == 2 and family == "sword" else behind, icons, spec, REST_GRIP[direction], angle)
    else:
        angle = r.weapon_angle(spec, direction, False, frame)
        second = frame.spare
        overhead = family == "hammer" and .23 <= time <= .55
        two_hands = (family == "hammer" and .23 <= time <= .77) or (family == "spear" and .30 <= time <= .55)
        if two_hands:
            a = radians(angle)
            second = r.move(frame.grip, (-cos(a) * 14, -sin(a) * 14))
        support = r.FAR[direction]
        elbow = r.move(r.fraction(support, second, .5), ((-1 if direction == 1 else 1) * 2.5, 1.7))
        far_forward = direction == 0 or (direction != 3 and (overhead or two_hands))
        near_behind = direction == 3 and frame.elbow[1] < r.NEAR[direction][1] and frame.grip[1] < -33
        if family != "sword" and not far_forward:
            r.sleeve(behind, support, elbow, second, False)
        if near_behind:
            r.sleeve(behind, r.NEAR[direction], frame.elbow, frame.grip, True)
        r.weapon(behind if direction == 3 else grip, icons, spec, frame.grip, angle)
        if family != "sword":
            if far_forward:
                r.sleeve(sleeve, support, elbow, second, False)
            r.fist(grip if far_forward else behind, second, elbow, False)
        if not near_behind:
            r.sleeve(sleeve, r.NEAR[direction], frame.elbow, frame.grip, True)
        r.fist(behind if near_behind else grip, frame.grip, frame.elbow)
    return tuple(layer.image.resize((r.W, r.H), Image.Resampling.LANCZOS) for layer in (behind, sleeve, grip))


def composite(back, sleeve, grip, body, cover, anchor):
    image = back.copy()
    origin = anchor[0]-BODY_FOOT[0],anchor[1]-BODY_FOOT[1]
    image.alpha_composite(body, origin)
    sleeve = sleeve.copy()
    visible = Image.new("L", sleeve.size, 255)
    visible.paste(ImageChops.invert(cover.getchannel("A")), origin)
    sleeve.putalpha(ImageChops.multiply(sleeve.getchannel("A"), visible))
    image.alpha_composite(sleeve)
    image.alpha_composite(grip)
    return image


def png(image):
    output = BytesIO()
    image.save(output, format="PNG", compress_level=4)
    return output.getvalue()


def make_preview(samples):
    width, height = 358, 280
    sheet = Image.new("RGB", (width * 4, height * len(OUTFITS)), "#202f2a")
    draw = ImageDraw.Draw(sheet)
    font = ImageFont.truetype(str(r.ROOT / "assets" / "font.otf"), 17)
    for set_id, name in enumerate(OUTFITS):
        for column, clip in enumerate(("idle", *r.SWORD_CLIPS)):
            x, y = column * width, set_id * height
            draw.rectangle((x+3,y+3,x+width-4,y+height-4), fill="#d9c8a3")
            image = samples[set_id, clip]
            image = image.resize((image.width*2,image.height*2),Image.Resampling.NEAREST)
            sheet.paste(image, (x+(width-image.width)//2,y+height-image.height-8),image)
            draw.text((x+9,y+8),f"{name} · {CLIP_NAMES.get(clip,'起手')}",font=font,fill="#283c32")
    sheet.save(QA / "六种穿搭剑招总览.png")


def main():
    OUT.mkdir(exist_ok=True)
    (OUT / "layers").mkdir(exist_ok=True)
    hero = Image.open(r.ART / "hero_home_v4.png").convert("RGBA")
    icons = Image.open(r.ART / "items_v26.png").convert("RGBA")
    cloth = r.approved_cloth(hero)
    bodies = {
        (index, pose, direction): Image.open(QA / "bodies" / str(index) / f"{pose}-{direction}.png").convert("RGBA")
        for index in range(len(OUTFITS)) for pose in ("body", "sword", "idle") for direction in range(4)
    }
    covers = {
        (index, pose, direction): Image.open(QA / "bodies" / str(index) / f"{pose}-cover-{direction}.png").convert("RGBA")
        for index in range(len(OUTFITS)) for pose in ("body", "sword") for direction in range(4)
    }
    for index in range(len(OUTFITS)):
        (OUT / str(index)).mkdir(exist_ok=True)
    layout, samples = {}, {}
    count = 0
    archive = QA / "长庚-六种穿搭攻击逐帧图.zip"
    with ZipFile(archive, "w", compression=ZIP_STORED) as delivery:
        for item, spec in r.ITEMS.items():
            stem, family = spec[:2]
            clips = r.clips_for(family)
            columns = len(r.CLIPS[family][0])
            records = []
            bounds = [(r.FOOT[0]-48,r.FOOT[1]-104,r.FOOT[0]+48,r.FOOT[1]+12)]
            for block, clip in enumerate(clips):
                times, rows = r.CLIPS[clip]
                for direction, poses in enumerate(rows):
                    for index, (time, frame) in enumerate(zip(times, poses)):
                        layers = motion(icons, cloth, spec, direction, time, frame)
                        records.append((block, clip, direction, index, layers))
                        bounds.extend(im.getbbox() for im in layers if im.getbbox())
            crop = (
                min(b[0] for b in bounds)-1, min(b[1] for b in bounds)-1,
                max(b[2] for b in bounds)+1, max(b[3] for b in bounds)+1,
            )
            width, height = crop[2]-crop[0], crop[3]-crop[1]
            anchor = r.FOOT[0]-crop[0], r.FOOT[1]-crop[1]
            waist = tuple(offset+anchor[axis % 2] for axis, offset in enumerate(WAIST_CORE))
            sheet_size = width * columns, height * 4 * len(clips)
            layout[stem] = {"cell": [width,height], "anchor": list(anchor), "frames": columns}
            full = [Image.new("RGBA",sheet_size) for _ in OUTFITS]
            motion_sheets = {layer: Image.new("RGBA",sheet_size) for layer in ("back","sleeve","grip")}
            for block, clip, direction, index, layers in records:
                pose = "idle" if index == 0 else ("sword" if family == "sword" else "body")
                offset = (index*width,(block*4+direction)*height)
                layers = tuple(im.crop(crop) for im in layers)
                for key, pixels in zip(motion_sheets,layers):
                    motion_sheets[key].paste(pixels,offset)
                for set_id, name in enumerate(OUTFITS):
                    dressed = bodies[set_id,pose,direction]
                    cover = covers[set_id,"sword" if family == "sword" else "body",direction]
                    image = composite(*layers,dressed,cover,anchor)
                    assert image.getchannel("A").crop(waist).getextrema()[0] >= 245, (stem,set_id,direction,index)
                    full[set_id].paste(image,offset)
                    delivery.writestr(
                        f"{set_id+1:02d}-{name}/{item or '空手'}/{CLIP_NAMES[clip]}/{DIRECTIONS[direction]}/{index+1:02d}.png",
                        png(image),
                    )
                    if stem == "iron_sword" and direction == 2:
                        key = "idle" if clip == "sword" and index == 0 else clip
                        if (key == "idle" or index == {"sword":9,"sword_thrust":8,"sword_rise":10}.get(clip)):
                            sample_rect = (anchor[0]-72,anchor[1]-106,anchor[0]+100,anchor[1]+21)
                            samples[set_id,key] = image.crop(sample_rect)
                    count += 1
            for set_id, sheet in enumerate(full):
                sheet.save(OUT / str(set_id) / (stem+".png"),optimize=True)
            for key, sheet in motion_sheets.items():
                sheet.save(OUT / "layers" / (key+"-"+stem+".png"),optimize=True)
            print(f"{item or '空手'}: {len(records)} cels × {len(OUTFITS)}",flush=True)
        delivery.writestr("帧序与脚底锚点.json",json.dumps(layout,ensure_ascii=False,indent=2))
        delivery.writestr("说明.txt",f"共 {count} 张单帧 PNG。文件夹按套装、武器、动作、方向排列。每组 14 帧按文件名顺序播放。动作特效在游戏内单独显示。\n")
    (OUT / "layout.json").write_text(json.dumps(layout,separators=(",",":")),encoding="utf-8")
    make_preview(samples)
    with ZipFile(archive) as result:
        assert len([name for name in result.namelist() if name.endswith(".png")]) == count
    print(f"PASS {count} individual PNG frames in {archive.name}",flush=True)


if __name__ == "__main__":
    main()
