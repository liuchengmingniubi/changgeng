"""Build the village cast's fixed-foot pixel atlas and walk preview."""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

from .pixel.canvas import Canvas
from .pixel.palette import PALETTE

ROOT = Path(__file__).resolve().parents[1]
W, H, FOOT = 60, 76, 73
# name, coat, trim, hair, headwear, face, garment, carried detail, build
CAST = {
    "elder": ("田敬修", "77776a", "c9bb96", "aaab9f", "pin", "beard", "robe", "scroll", 0),
    "smith": ("郭成", "655048", "b5936c", "392b25", "knot", "stubble", "apron", "hammer", 3),
    "doctor": ("许素问", "a9a78c", "617d69", "302c2a", "flower", "calm", "robe", "herbs", -1),
    "merchant": ("康裕", "72535e", "c69954", "43312a", "cap", "moustache", "robe", "purse", 1),
    "farmer": ("周满仓", "81744d", "c8a36d", "564534", "straw", "stubble", "vest", "wheat", 0),
    "innkeeper": ("杜芸娘", "a25749", "d1b890", "48352c", "wrap", "smile", "apron", "towel", 1),
    "leather": ("冯厚", "80634c", "ad8a5e", "6e685b", "band", "beard", "vest", "awl", 1),
    "captain": ("裴肃", "536579", "c7a46a", "292b31", "crest", "stern", "armor", "sword", 2),
    "scout": ("韩守义", "72744e", "a08459", "77756a", "hood", "beard", "vest", "satchel", 0),
    "soldier": ("石大川", "667651", "bb9568", "3c3029", "knot", "young", "armor", "purse", 0),
    "medic": ("孙怀济", "b1ae97", "64828a", "52483c", "band", "moustache", "robe", "herbs", -1),
    "guard_day": ("卫迟", "755952", "bc9e68", "3e3027", "helmet", "stern", "armor", "spear", 2),
    "guard_night": ("段宁", "495d6b", "8f9da5", "303037", "hood", "calm", "armor", "lamp", 1),
}
PALETTE.update(outline="30241d", face="dbae83", face_lit="f4cf9f", face_shadow="ab7655",
               ivory="f1e4bb", brass="c79655", dark_brown="4c3529", steel_glint="b9c6bf")


def shade(hex_color, factor):
    rgb = [int(hex_color[i:i+2], 16) for i in (0, 2, 4)]
    return "".join(f"{max(0, min(255, round(value * factor))):02x}" for value in rgb)


def head(cv, x, y, direction, hat, face):
    side = direction == 2
    back = direction == 3
    cv.ellipse(x - side * 2, y, 13, 13, "hair")
    cv.poly([(x-11,y-6),(x-8,y-12),(x+3,y-12),(x+9,y-7),(x+3,y-8),(x-2,y-6)], "hair_light")
    cv.rect(x-10, y+4, 21, 7, "hair_dark")
    cv.rect(x-4, y+10, 8, 5, "face_shadow")
    if not back:
        if side:
            cv.poly([(x-5,y-7),(x+8,y-6),(x+10,y-2),(x+13,y+3),(x+10,y+5),
                     (x+10,y+9),(x+6,y+12),(x-1,y+12),(x-5,y+8)], "face_shadow")
            cv.poly([(x-3,y-6),(x+7,y-5),(x+9,y),(x+12,y+3),(x+8,y+4),
                     (x+9,y+8),(x+5,y+11),(x,y+10),(x-4,y+6)], "face")
            eyes = [x+5]
            cv.rect(x-6, y+2, 4, 6, "face_shadow")
            cv.rect(x-5, y+2, 2, 4, "face")
        else:
            cv.ellipse(x, y+3, 11, 10, "face_shadow")
            cv.ellipse(x-1, y+2, 10, 9, "face")
            cv.rect(x-13, y+1, 3, 5, "face_shadow")
            cv.rect(x+11, y+1, 3, 5, "face")
            eyes = [x-6, x+4]
        cv.rect(x-4 if not side else x+1, y-5, 6, 2, "face_lit")
        for eye in eyes:
            cv.rect(eye-1, y-1 if face == "stern" else y-2, 4, 1, "hair_dark")
            cv.rect(eye, y+1, 3, 3 if face == "young" else 2, "outline")
            if face in ("young", "calm", "smile"):
                cv.px(eye, y+1, "ivory")
        if face == "beard":
            cv.poly([(x-6+side*4,y+7),(x+5+side*3,y+7),(x+5+side*3,y+11),
                     (x+side*4,y+17),(x-3+side*4,y+12)], "hair")
            cv.line(x-2+side*4,y+10,x+side*4,y+14,"hair_light",2)
        elif face in ("stubble", "moustache"):
            cv.line(x-4+side*7,y+7,x+4+side*5,y+7,"hair_dark",2)
            if face == "stubble":
                cv.poly([(x-5+side*4,y+10),(x+5+side*3,y+10),(x+side*4,y+14)], "hair")
        else:
            cv.line(x-2+side*8,y+8,x+2+side*6,y+8,"face_shadow")
            if face == "smile":
                cv.px(x-3+side*8,y+7,"face_shadow")
    else:
        cv.line(x-8,y+1,x-6,y+6,"hair_light",2)
        cv.line(x+3,y+1,x+7,y+6,"hair_dark",3)
    if hat in ("pin", "knot", "flower"):
        knot_x = x-4 if side else x
        cv.ellipse(knot_x,y-13,5,4,"hair_dark")
        cv.ellipse(knot_x-1,y-14,4,3,"hair")
        cv.line(knot_x-4,y-11,knot_x+4,y-11,"trim")
        if hat == "pin":
            cv.line(knot_x-8,y-11,knot_x+8,y-11,"brass")
        if hat == "flower":
            cv.ellipse(x-9,y-7,2,2,"ivory")
            cv.px(x-9,y-7,"brass")
            cv.line(x-10,y-6,x-11,y+5,"trim")
    elif hat == "straw":
        cv.poly([(x-18,y-5),(x-7,y-14),(x+6,y-14),(x+18,y-5),(x+14,y-3),(x-14,y-3)],"trim")
        cv.line(x-14,y-5,x+14,y-5,"trim_dark",2)
        for dx in (-10,-5,0,5,10):
            cv.line(x+dx*.55,y-12,x+dx,y-7,"trim_light")
    elif hat in ("crest", "helmet", "cap", "hood"):
        cv.poly([(x-13,y-3),(x-12,y-11),(x-6,y-15),(x+6,y-15),
                 (x+12,y-10),(x+13,y-4)],"coat_dark")
        cv.rect(x-11,y-7,23,4,"coat")
        cv.line(x-8,y-12,x+6,y-12,"coat_light",2)
        cv.line(x-11,y-4,x+12,y-4,"trim",2)
        if hat in ("helmet", "crest"):
            cv.rect(x-2,y-18,5,4,"trim")
            cv.rect(x-1,y-21,3,5,"coat_light")
            cv.rect(x-1+side*8,y-9,3,5,"steel_glint")
        elif hat == "cap":
            cv.ellipse(x+side*7,y-6,2,2,"brass")
        else:
            cv.poly([(x-12,y-5),(x-10,y+8),(x-7,y+11),(x-8,y-6)],"coat")
    else:
        cv.poly([(x-12,y-6),(x-10,y-11),(x+9,y-10),(x+12,y-5),(x+9,y-3),(x-11,y-3)],"trim")
        cv.line(x-9,y-6,x+9,y-7,"trim_light",2)
        if hat == "wrap":
            cv.poly([(x-12,y-5),(x-14,y+6),(x-11,y+9),(x-9,y-4)],"trim_dark")


def limb(cv, shoulder, hand, hidden=False):
    shade_key = "coat_dark" if hidden else "coat"
    cv.line(*shoulder, *hand, shade_key, 7)
    cv.line(shoulder[0]-1, shoulder[1], hand[0]-1, hand[1]-2, "coat_light" if not hidden else "coat", 2)
    cv.rect(hand[0]-3, hand[1]-3, 6, 2, "trim_dark")
    cv.ellipse(hand[0], hand[1], 2, 2, "face_shadow")
    cv.px(hand[0]-1, hand[1]-1, "face_lit")


def prop(cv, x, y, detail, back):
    if detail in ("purse", "herbs", "satchel"):
        cv.ellipse(x,y+3,4,5,"dark_brown")
        cv.ellipse(x-1,y+2,3,4,"trim_dark")
        cv.line(x-2,y-2,x+2,y-2,"brass")
        if detail == "herbs":
            cv.line(x,y-3,x-3,y-9,"trim",2)
            cv.line(x,y-3,x+2,y-10,"trim_light",2)
    elif detail in ("spear", "sword", "awl", "hammer"):
        length = 15 if detail == "spear" else 9
        cv.line(x,y+4,x+1,y-length,"dark_brown",3)
        if detail == "hammer":
            cv.box(x-3,y-length,9,4,"steel_dark","steel_glint","outline")
        else:
            cv.poly([(x+1,y-length-4),(x-1,y-length+2),(x+3,y-length+2)],"steel_glint")
    elif detail == "lamp":
        cv.line(x,y-5,x,y-1,"brass")
        cv.box(x-3,y-1,7,9,"dark_brown","trim_dark")
        cv.rect(x-2,y,5,5,"brass")
        cv.rect(x-1,y+1,3,3,"ivory")
    elif detail == "wheat":
        for dx in (-2,0,2):
            cv.line(x,y+5,x+dx,y-6,"brass")
            cv.ellipse(x+dx,y-7,1,2,"trim_light")
    else:
        cv.box(x-3,y-3,7,8,"ivory","trim_light","trim_dark")
        if detail == "scroll" and not back:
            cv.line(x-3,y+2,x+3,y+2,"brass")


def render(profile, direction, frame):
    _, coat, trim, hair, hat, face, garment, detail, build = profile
    for key, color in (("coat",coat),("trim",trim),("hair",hair)):
        PALETTE[key] = color
        PALETTE[key+"_light"] = shade(color,1.25)
        PALETTE[key+"_dark"] = shade(color,.65)
    cv = Canvas(W,H)
    side = direction in (1,2)
    heading = 2 if side else direction
    step = [(0,0),(1,0),(0,1),(-1,0),(0,-1)][frame]
    stride, passing = step
    bob = -abs(passing)
    x, y = 30, 25+bob
    width = (7 if side else 11) + build
    hips = [x-4,x+4]
    for i, sign in enumerate((-1,1)):
        foot_x = x+sign*(4+stride*6) if side else hips[i]+passing
        lift = (1 + abs(passing)*2) if frame and (stride or passing)*sign > 0 else 0
        floor = FOOT-1-lift
        cv.line(hips[i],y+28,foot_x,floor-4,"pants_dark" if i==0 else "pants",7)
        cv.box(foot_x-4,floor-5,9,6,"boot","boot_lit","boot_dark")
        if garment == "armor":
            cv.rect(foot_x-2,floor-9,4,3,"trim_dark")
    swing = stride*3
    limb(cv,(x-width,y+15),(x-width-2+swing,y+26+stride),True)
    hem = y+(39 if garment == "robe" else 33)
    cv.poly([(x-width+2,y+12),(x+width-1,y+12),(x+width+2,y+20),
             (x+width+2,hem-1),(x-width-2,hem),(x-width-1,y+21)],"coat_dark")
    cv.poly([(x-width+2,y+13),(x+width-2,y+13),(x+width,y+21),
             (x+width-1,hem-3),(x-width+1,hem-2),(x-width+1,y+20)],"coat")
    cv.line(x-width+2,y+16,x-width+1,hem-4,"coat_light",2)
    if garment == "armor":
        for row in range(3):
            for col in range(3):
                xx = x-width+3+col*max(3,(2*width-4)//3)
                yy = y+15+row*4
                cv.box(xx,yy,3,3,"trim_dark","trim",None)
        cv.rect(x-width+1,hem-6,2*width-1,2,"trim")
    elif garment == "apron":
        cv.poly([(x-5,y+18),(x+5,y+18),(x+8,hem-2),(x-7,hem-2)],"trim_dark")
        cv.line(x-4,y+15,x-4,y+23,"trim")
        cv.line(x+4,y+15,x+4,y+23,"trim")
        cv.rect(x-4,y+26,8,4,"trim")
    if direction == 3:
        cv.line(x-width+4,y+16,x+width-4,y+16,"trim_dark",2)
    else:
        cv.line(x-width+2,y+14,x+2,y+23,"trim",3)
        cv.line(x+width-2,y+14,x-3,y+22,"trim_light",2)
    cv.rect(x-width+1,y+25,width*2-1,3,"dark_brown")
    cv.rect(x+int(side)*3-1,y+25,4,2,"brass")
    hand = (x+width+1-swing,y+26-stride)
    limb(cv,(x+width-1,y+16),hand)
    prop(cv, hand[0]+3, hand[1]+1,detail,direction==3)
    head(cv,x,y,heading,hat,face)
    cv.out("outline")
    return cv.flipped().img if direction == 1 else cv.img


def build():
    atlas = Image.new("RGBA",(W*5,H*4*len(CAST)))
    for row, profile in enumerate(CAST.values()):
        for direction in range(4):
            for frame in range(5):
                atlas.paste(render(profile,direction,frame),(frame*W,(row*4+direction)*H))
    atlas.save(ROOT/"assets/art/npc_walk_v2.png")
    font = ImageFont.truetype(str(ROOT/"assets/font.otf"),16)
    frames = []
    for direction in range(4):
        for frame in range(1,5):
            sheet = Image.new("RGB",(720,640),"#c5a477")
            draw = ImageDraw.Draw(sheet)
            draw.text((12,5),("面向下","面向左","面向右","面向上")[direction],font=font,fill="#392b22")
            for row, profile in enumerate(CAST.values()):
                x,y = row%4*180,row//4*151+19
                sprite = atlas.crop((frame*W,(row*4+direction)*H,(frame+1)*W,(row*4+direction+1)*H))
                sprite = sprite.resize((90,114),Image.Resampling.NEAREST)
                sheet.paste(sprite,(x+45,y),sprite)
                draw.text((x+90,y+120),profile[0],font=font,anchor="mt",fill="#392b22")
            frames.append(sheet)
    frames[0].save(ROOT/"previews/npc-walk-v2.gif",save_all=True,append_images=frames[1:],duration=145,loop=0)
    print(f"Built {len(CAST)} NPCs, four directions with one idle and four walking frames each.")


if __name__ == "__main__":
    build()
