#!/usr/bin/env python3
"""Builds every image for Crown of Embers.

Sources:
  - Kenney Tiny Town and Tiny Dungeon (CC0), remapped to an NES-style palette.
  - Original pixel art drawn here in code (water, mountains, hills, castle, monsters, UI).
Run from the project folder: python3 tools/gen_art.py
"""
import math
import random
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
A = ROOT / "assets"
TOWN = Image.open(A / "vendor/kenney-tiny-town/tilemap_packed.png").convert("RGBA")
DUNG = Image.open(A / "vendor/kenney-tiny-dungeon/tilemap_packed.png").convert("RGBA")

# A limited NES-style palette (subset of the common 2C02 approximation).
NES = [
    (0, 0, 0), (124, 124, 124), (188, 188, 188), (248, 248, 248), (252, 252, 252),
    (0, 0, 252), (0, 0, 188), (68, 40, 188), (0, 120, 248), (60, 188, 252), (164, 228, 252),
    (0, 88, 248), (104, 136, 252), (184, 184, 248),
    (148, 0, 132), (216, 0, 204), (248, 120, 248), (248, 184, 248),
    (168, 0, 32), (228, 0, 88), (248, 88, 152), (248, 164, 192),
    (168, 16, 0), (248, 56, 0), (248, 120, 88), (240, 208, 176),
    (136, 20, 0), (228, 92, 16), (252, 160, 68), (252, 224, 168),
    (80, 48, 0), (172, 124, 0), (248, 184, 0), (248, 216, 120),
    (0, 120, 0), (0, 184, 0), (184, 248, 24), (216, 248, 120),
    (0, 104, 0), (0, 168, 0), (88, 216, 84), (184, 248, 184),
    (0, 88, 0), (0, 168, 68), (88, 248, 152), (184, 248, 216),
    (0, 64, 88), (0, 136, 136), (0, 232, 216), (0, 252, 252),
    (120, 120, 120), (40, 40, 40), (24, 24, 56), (56, 32, 24), (88, 56, 40),
]

def nearest(c):
    r, g, b = c[:3]
    best, bd = None, 1e9
    for p in NES:
        d = 2 * (r - p[0]) ** 2 + 4 * (g - p[1]) ** 2 + 3 * (b - p[2]) ** 2
        if d < bd:
            best, bd = p, d
    return best

_cache = {
    # Hand-picked overrides so greens and outlines stay readable after the remap.
    (63, 38, 49): (0, 0, 0), (61, 33, 45): (0, 0, 0),
    (132, 198, 105): (88, 216, 84), (139, 216, 125): (184, 248, 184),
    (71, 159, 74): (0, 168, 0), (101, 165, 86): (0, 136, 0), (37, 149, 106): (0, 136, 136),
}
NES.append((0, 136, 0))
def nesify(im):
    out = im.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            c = px[x, y]
            if c[3] < 128:
                px[x, y] = (0, 0, 0, 0)
                continue
            k = c[:3]
            if k not in _cache:
                _cache[k] = nearest(k)
            px[x, y] = _cache[k] + (255,)
    return out

def k(sheet, col, row):
    return nesify(sheet.crop((col * 16, row * 16, col * 16 + 16, row * 16 + 16)))

def over(base, top):
    b = base.copy()
    b.alpha_composite(top)
    return b

def blank(color=(0, 0, 0, 0)):
    return Image.new("RGBA", (16, 16), color)

C = {  # handy palette names
    "black": (0, 0, 0, 255), "dk": (24, 24, 56, 255), "grey": (124, 124, 124, 255),
    "lgrey": (188, 188, 188, 255), "white": (252, 252, 252, 255),
    "blue": (0, 88, 248, 255), "dblue": (0, 0, 188, 255), "lblue": (60, 188, 252, 255), "pblue": (164, 228, 252, 255),
    "green": (0, 168, 0, 255), "dgreen": (0, 104, 0, 255), "lgreen": (88, 216, 84, 255), "pgreen": (184, 248, 24, 255),
    "brown": (136, 20, 0, 255), "tan": (252, 160, 68, 255), "dtan": (172, 124, 0, 255), "sand": (252, 224, 168, 255),
    "red": (168, 16, 0, 255), "bred": (248, 56, 0, 255), "gold": (248, 184, 0, 255), "lgold": (248, 216, 120, 255),
    "purple": (148, 0, 132, 255), "violet": (104, 136, 252, 255), "dbrown": (80, 48, 0, 255), "mud": (88, 56, 40, 255),
    "orange": (228, 92, 16, 255), "teal": (0, 136, 136, 255),
}

def draw(fn):
    im = blank()
    d = ImageDraw.Draw(im)
    fn(im, d)
    return im

R = random.Random(7)

# ---------------- base tiles from Kenney ----------------
GRASS = k(TOWN, 0, 0)
GRASS2 = k(TOWN, 1, 0)
FLOWERS = k(TOWN, 2, 0)
DIRT = k(TOWN, 1, 2)
STONEPATH = k(TOWN, 7, 3)
PINE = k(TOWN, 4, 0)
PINE2 = k(TOWN, 4, 1)
BUSH = k(TOWN, 5, 0)
MUSH = k(TOWN, 5, 2)
BRICK = k(DUNG, 4, 3)

def odd_brick():
    """Hidden passage: the same wall with a few stones that don't match."""
    im = BRICK.copy()
    px = im.load()
    for y in range(16):
        for x in range(16):
            c = px[x, y]
            if 4 <= x <= 11 and 5 <= y <= 10 and c[0] > 150:
                px[x, y] = (124, 124, 124, 255)
    return im

BRICK_ODD = odd_brick()
BANNER = k(DUNG, 5, 2)
CHEST = k(DUNG, 6, 7)
CHEST_OPEN = k(DUNG, 7, 7)

def forest():
    return over(GRASS, k(TOWN, 7, 1))

def water(variant=0):
    def f(im, d):
        d.rectangle((0, 0, 15, 15), fill=C["blue"])
        rr = random.Random(11 + variant)
        for i in range(5):
            x = rr.randint(0, 12); y = rr.randint(0, 14)
            d.line((x, y, x + 3, y), fill=C["lblue"])
    return draw(f)

def mountain():
    im = GRASS.copy()
    d = ImageDraw.Draw(im)
    d.polygon([(1, 15), (8, 2), (15, 15)], fill=C["mud"], outline=C["dk"])
    d.polygon([(8, 2), (11, 8), (8, 7), (5, 8)], fill=C["white"])
    d.line((8, 3, 3, 14), fill=(56, 32, 24, 255))
    return im

def hills():
    im = GRASS.copy()
    d = ImageDraw.Draw(im)
    d.pieslice((0, 6, 11, 18), 180, 360, fill=C["lgreen"], outline=C["dgreen"])
    d.pieslice((6, 3, 16, 13), 180, 360, fill=C["pgreen"], outline=C["dgreen"])
    return im

def castle_icon():
    im = GRASS.copy()
    d = ImageDraw.Draw(im)
    d.rectangle((2, 6, 13, 15), fill=C["lgrey"], outline=C["dk"])
    for x in (2, 6, 10):
        d.rectangle((x, 3, x + 3, 6), fill=C["lgrey"], outline=C["dk"])
    d.rectangle((6, 10, 9, 15), fill=C["dk"])
    d.line((7, 0, 7, 3), fill=C["dk"]); d.rectangle((8, 0, 10, 1), fill=C["bred"])
    return im

def barrow_icon():
    im = GRASS.copy()
    d = ImageDraw.Draw(im)
    d.pieslice((0, 3, 15, 27), 180, 360, fill=C["grey"], outline=C["dk"])
    d.rectangle((5, 8, 10, 15), fill=C["black"])
    d.line((4, 8, 11, 8), fill=C["lgrey"])
    return im

def bridge(stone=False):
    im = water()
    d = ImageDraw.Draw(im)
    if stone:
        d.rectangle((0, 2, 15, 13), fill=C["grey"])
        for x in range(0, 16, 4):
            d.line((x, 2, x, 13), fill=C["lgrey"])
        d.line((0, 2, 15, 2), fill=C["dk"]); d.line((0, 13, 15, 13), fill=C["dk"])
        d.point([(3, 6), (9, 9), (12, 5)], fill=C["dk"])
    else:
        d.rectangle((0, 2, 15, 13), fill=C["tan"])
        for x in range(0, 16, 3):
            d.line((x, 2, x, 13), fill=C["dtan"])
        d.line((0, 2, 15, 2), fill=C["brown"]); d.line((0, 13, 15, 13), fill=C["brown"])
    return im

def checker(a, b, border=None):
    def f(im, d):
        d.rectangle((0, 0, 15, 15), fill=a)
        d.rectangle((0, 0, 7, 7), fill=b); d.rectangle((8, 8, 15, 15), fill=b)
        if border:
            d.line((0, 0, 15, 0), fill=border); d.line((0, 0, 0, 15), fill=border)
    return draw(f)

def castle_floor():
    def f(im, d):
        d.rectangle((0, 0, 15, 15), fill=C["lgrey"])
        d.line((0, 0, 15, 0), fill=C["grey"]); d.line((0, 8, 15, 8), fill=C["grey"])
        d.line((0, 0, 0, 7), fill=C["grey"]); d.line((8, 8, 8, 15), fill=C["grey"])
    return draw(f)

def wood_floor():
    def f(im, d):
        d.rectangle((0, 0, 15, 15), fill=C["tan"])
        for y in (3, 7, 11, 15):
            d.line((0, y, 15, y), fill=C["dtan"])
        d.point([(5, 1), (12, 5), (2, 9), (9, 13)], fill=C["dtan"])
    return draw(f)

def carpet():
    def f(im, d):
        d.rectangle((0, 0, 15, 15), fill=C["red"])
        d.line((1, 0, 1, 15), fill=C["gold"]); d.line((14, 0, 14, 15), fill=C["gold"])
        d.point([(7, 3), (8, 11)], fill=C["bred"])
    return draw(f)

def throne():
    im = carpet()
    d = ImageDraw.Draw(im)
    d.rectangle((3, 1, 12, 14), fill=C["gold"], outline=C["dk"])
    d.rectangle((5, 3, 10, 9), fill=C["red"])
    d.point([(3, 0), (7, 0), (12, 0)], fill=C["gold"])
    return im

def counter():
    def f(im, d):
        d.rectangle((0, 0, 15, 15), fill=C["tan"])
        d.rectangle((0, 2, 15, 12), fill=C["brown"])
        d.line((0, 2, 15, 2), fill=C["orange"]); d.line((0, 12, 15, 12), fill=C["dbrown"])
        d.line((0, 7, 15, 7), fill=C["dbrown"])
    return draw(f)

def door():
    def f(im, d):
        d.rectangle((0, 0, 15, 15), fill=C["dk"])
        d.rectangle((2, 1, 13, 15), fill=C["brown"], outline=C["dbrown"])
        d.line((8, 1, 8, 15), fill=C["dbrown"]); d.point([(10, 8), (6, 8)], fill=C["gold"])
    return draw(f)

def locked_door():
    def f(im, d):
        d.rectangle((0, 0, 15, 15), fill=C["dk"])
        d.rectangle((1, 1, 14, 15), fill=C["grey"], outline=C["black"])
        for x in (4, 8, 12):
            d.line((x, 1, x, 15), fill=(40, 40, 40, 255))
        d.rectangle((6, 6, 9, 10), fill=C["gold"]); d.point([(7, 8), (8, 8), (7, 9)], fill=C["black"])
    return draw(f)

def pillar(bg):
    im = bg.copy()
    d = ImageDraw.Draw(im)
    d.rectangle((4, 0, 11, 15), fill=C["white"], outline=C["grey"])
    d.line((6, 1, 6, 14), fill=C["lgrey"]); d.line((9, 1, 9, 14), fill=C["lgrey"])
    d.rectangle((3, 0, 12, 1), fill=C["lgrey"]); d.rectangle((3, 14, 12, 15), fill=C["lgrey"])
    return im

def altar():
    im = castle_floor()
    d = ImageDraw.Draw(im)
    d.rectangle((1, 5, 14, 14), fill=C["white"], outline=C["grey"])
    d.rectangle((6, 0, 9, 9), fill=C["gold"]); d.rectangle((3, 2, 12, 4), fill=C["gold"])
    return im

def bed():
    im = wood_floor()
    d = ImageDraw.Draw(im)
    d.rectangle((2, 1, 13, 15), fill=C["white"], outline=C["dk"])
    d.rectangle((2, 6, 13, 15), fill=C["blue"], outline=C["dk"])
    return im

def stairs(down=True):
    def f(im, d):
        d.rectangle((0, 0, 15, 15), fill=C["dk"])
        for i in range(4):
            shade = [C["lgrey"], C["grey"], (80, 80, 80, 255), (40, 40, 40, 255)][i if down else 3 - i]
            d.rectangle((1, 1 + i * 4, 14, 3 + i * 4), fill=shade)
    return draw(f)

def dungeon_floor():
    def f(im, d):
        d.rectangle((0, 0, 15, 15), fill=(88, 56, 40, 255))
        d.line((0, 0, 15, 0), fill=(56, 32, 24, 255)); d.line((0, 0, 0, 15), fill=(56, 32, 24, 255))
        d.line((8, 0, 8, 7), fill=(56, 32, 24, 255)); d.line((0, 8, 15, 8), fill=(56, 32, 24, 255))
        d.point([(4, 4), (12, 12), (11, 3)], fill=(136, 20, 0, 255))
    return draw(f)

def wall_torch():
    im = BRICK.copy()
    d = ImageDraw.Draw(im)
    d.rectangle((7, 7, 8, 12), fill=C["brown"])
    d.ellipse((5, 2, 10, 8), fill=C["orange"]); d.ellipse((6, 3, 9, 7), fill=C["gold"])
    return im

def fence(bg):
    im = bg.copy()
    d = ImageDraw.Draw(im)
    d.line((0, 6, 15, 6), fill=C["brown"]); d.line((0, 10, 15, 10), fill=C["brown"])
    for x in (2, 13):
        d.rectangle((x, 3, x + 1, 13), fill=C["dbrown"])
    return im

def sign(bg):
    im = bg.copy()
    d = ImageDraw.Draw(im)
    d.rectangle((7, 8, 8, 15), fill=C["dbrown"])
    d.rectangle((2, 2, 13, 9), fill=C["tan"], outline=C["dbrown"])
    d.line((4, 5, 11, 5), fill=C["dbrown"])
    return im

def stone_grass():
    """Petrified field next to the cursed bridge."""
    im = GRASS.copy()
    px = im.load()
    for y in range(16):
        for x in range(16):
            r, g, b, a = px[x, y]
            v = (r + g + b) // 3
            px[x, y] = nearest((v, v, v)) + (255,)
    return im

def shore():
    im = water()
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, 15, 4), fill=C["sand"])
    return im

TILES = [
    ("void", blank(C["black"])),
    ("grass", GRASS), ("grass2", GRASS2), ("flowers", FLOWERS), ("dirt", DIRT),
    ("stonepath", STONEPATH), ("forest", forest()), ("tree", over(GRASS, PINE2)), ("bush", over(GRASS, BUSH)),
    ("mushrooms", over(GRASS, MUSH)), ("water", water()), ("water2", water(1)), ("mountain", mountain()),
    ("hills", hills()), ("castle_icon", castle_icon()), ("barrow_icon", barrow_icon()), ("bridge", bridge()),
    ("stone_bridge", bridge(True)), ("stone_grass", stone_grass()),
    ("brick", BRICK), ("brick_odd", BRICK_ODD), ("banner", over(BRICK, BANNER)), ("wall_torch", wall_torch()),
    ("castle_floor", castle_floor()), ("wood_floor", wood_floor()), ("carpet", carpet()), ("throne", throne()),
    ("counter", counter()), ("door", door()), ("locked_door", locked_door()),
    ("pillar", pillar(castle_floor())), ("altar", altar()), ("bed", bed()),
    ("stairs_down", stairs(True)), ("stairs_up", stairs(False)), ("dungeon_floor", dungeon_floor()),
    ("chest", over(dungeon_floor(), CHEST)), ("chest_open", over(dungeon_floor(), CHEST_OPEN)),
    ("chest_t", over(castle_floor(), CHEST)), ("chest_open_t", over(castle_floor(), CHEST_OPEN)),
    ("fence", fence(GRASS)), ("sign", sign(GRASS)), ("shore", shore()), ("water_town", water(2)),
]

def build_tiles():
    cols = 16
    rows = math.ceil(len(TILES) / cols)
    sheet = Image.new("RGBA", (cols * 16, rows * 16), (0, 0, 0, 0))
    for i, (name, im) in enumerate(TILES):
        sheet.paste(im, ((i % cols) * 16, (i // cols) * 16))
    sheet.save(A / "tiles/tiles.png")
    lines = ["# Generated by tools/gen_art.py. Do not edit.", "extends RefCounted", "", "const COLS := %d" % cols, "const IDS := {"]
    for i, (name, _) in enumerate(TILES):
        lines.append('\t"%s": %d,' % (name, i))
    lines.append("}")
    (ROOT / "scripts/logic/tile_ids.gd").write_text("\n".join(lines) + "\n")

# ---------------- characters ----------------
def king():
    im = k(DUNG, 2, 7)
    d = ImageDraw.Draw(im)
    d.rectangle((4, 0, 11, 2), fill=C["gold"])
    d.point([(4, 0), (7, 0), (8, 0), (11, 0)], fill=C["gold"]); d.point([(5, 0), (6, 0), (9, 0), (10, 0)], fill=(0, 0, 0, 0))
    d.point([(7, 1)], fill=C["bred"])
    return im

CHARS = [
    ("hero", k(DUNG, 4, 9)), ("king", king()), ("chancellor", k(DUNG, 0, 7)), ("guard", k(DUNG, 0, 8)),
    ("guard2", k(DUNG, 1, 8)), ("scholar", k(DUNG, 3, 9)), ("innkeeper", k(DUNG, 4, 7)), ("smith", k(DUNG, 3, 7)),
    ("grocer", k(DUNG, 2, 8)), ("priest", k(DUNG, 4, 8)), ("townsman", k(DUNG, 1, 7)), ("townswoman", k(DUNG, 3, 8)),
    ("oldman", k(DUNG, 2, 7)), ("warden", k(DUNG, 1, 9)),
]

def build_chars():
    sheet = Image.new("RGBA", (16 * len(CHARS), 16), (0, 0, 0, 0))
    for i, (_, im) in enumerate(CHARS):
        sheet.paste(im, (i * 16, 0))
    sheet.save(A / "tiles/chars.png")
    lines = ["# Generated by tools/gen_art.py. Do not edit.", "extends RefCounted", "", "const IDS := {"]
    for i, (name, _) in enumerate(CHARS):
        lines.append('\t"%s": %d,' % (name, i))
    lines.append("}")
    (ROOT / "scripts/logic/char_ids.gd").write_text("\n".join(lines) + "\n")

# ---------------- monsters (original designs, 48x48) ----------------
def outline(im, color=(0, 0, 0, 255)):
    out = im.copy()
    src = im.load(); px = out.load()
    for y in range(im.height):
        for x in range(im.width):
            if src[x, y][3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < im.width and 0 <= ny < im.height and src[nx, ny][3] > 0:
                        px[x, y] = color
                        break
    return out

def mon_canvas():
    im = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)

def m_thornhare(p):
    im, d = mon_canvas()
    # body
    d.ellipse((10, 20, 38, 44), fill=p[0])
    d.ellipse((14, 28, 30, 44), fill=p[1])
    # head and ears
    d.ellipse((22, 10, 40, 28), fill=p[0])
    d.polygon([(26, 12), (22, 0), (29, 10)], fill=p[0]); d.polygon([(33, 11), (36, 0), (37, 12)], fill=p[0])
    # thorn antlers
    for (x0, y0, x1, y1) in ((24, 4, 18, 1), (35, 4, 42, 2), (21, 1, 17, 6), (39, 2, 44, 6)):
        d.line((x0, y0, x1, y1), fill=p[2], width=1)
    d.point([(17, 1), (44, 2), (16, 6), (45, 6)], fill=p[2])
    d.ellipse((32, 16, 35, 19), fill=p[3]); d.point([(33, 17)], fill=(252, 252, 252, 255))
    d.point([(39, 21), (40, 21)], fill=p[3])
    # feet
    d.ellipse((10, 40, 20, 46), fill=p[1]); d.ellipse((28, 40, 38, 46), fill=p[1])
    # tail of brambles
    d.line((10, 30, 4, 26), fill=p[2]); d.line((7, 28, 5, 33), fill=p[2])
    return outline(im)

def m_capshroom(p):
    im, d = mon_canvas()
    d.rectangle((17, 24, 31, 42), fill=p[1])
    d.ellipse((4, 6, 44, 30), fill=p[0])
    for (x, y, r) in ((12, 14, 3), (24, 10, 4), (35, 16, 3), (19, 21, 2), (31, 23, 2)):
        d.ellipse((x - r, y - r, x + r, y + r), fill=p[2])
    d.rectangle((19, 30, 21, 34), fill=p[3]); d.rectangle((27, 30, 29, 34), fill=p[3])
    d.line((20, 38, 28, 38), fill=p[3])
    d.ellipse((11, 40, 21, 47), fill=p[1]); d.ellipse((27, 40, 37, 47), fill=p[1])
    d.line((17, 30, 10, 36), fill=p[1], width=2); d.line((31, 30, 38, 36), fill=p[1], width=2)
    return outline(im)

def m_moth(p):
    im, d = mon_canvas()
    d.polygon([(24, 22), (2, 6), (4, 26), (20, 30)], fill=p[0])
    d.polygon([(24, 22), (46, 6), (44, 26), (28, 30)], fill=p[0])
    d.polygon([(22, 28), (8, 42), (20, 40)], fill=p[1]); d.polygon([(26, 28), (40, 42), (28, 40)], fill=p[1])
    d.ellipse((8, 12, 14, 18), fill=p[2]); d.ellipse((34, 12, 40, 18), fill=p[2])
    d.ellipse((20, 14, 28, 40), fill=p[3])
    d.ellipse((20, 10, 28, 18), fill=p[3])
    d.point([(22, 13), (26, 13)], fill=(252, 252, 252, 255))
    d.line((22, 10, 17, 3), fill=p[3]); d.line((26, 10, 31, 3), fill=p[3])
    for i in range(6):
        x = 12 + i * 5; d.point([(x, 44 - (i % 2) * 3)], fill=p[2])
    return outline(im)

def m_crab(p):
    im, d = mon_canvas()
    d.ellipse((6, 16, 42, 40), fill=p[0])
    d.polygon([(10, 22), (16, 14), (24, 18), (32, 13), (38, 22)], fill=p[1])
    for x in (12, 20, 28, 34):
        d.line((x, 22, x + 3, 30), fill=p[2])
    d.ellipse((0, 6, 12, 18), fill=p[0]); d.ellipse((36, 6, 48, 18), fill=p[0])
    d.polygon([(2, 8), (6, 12), (2, 14)], fill=(0, 0, 0, 0)); d.polygon([(46, 8), (42, 12), (46, 14)], fill=(0, 0, 0, 0))
    d.line((10, 18, 12, 22), fill=p[0], width=2); d.line((38, 18, 36, 22), fill=p[0], width=2)
    d.rectangle((18, 10, 20, 16), fill=p[2]); d.rectangle((28, 10, 30, 16), fill=p[2])
    d.ellipse((17, 7, 21, 11), fill=p[3]); d.ellipse((27, 7, 31, 11), fill=p[3])
    for x in (8, 14, 34, 40):
        d.line((x, 36, x - 3 if x < 24 else x + 3, 46), fill=p[1], width=2)
    return outline(im)

def m_wolf(p):
    im, d = mon_canvas()
    d.ellipse((4, 18, 34, 38), fill=p[0])
    d.polygon([(26, 12), (44, 18), (46, 24), (34, 30), (24, 26)], fill=p[0])
    d.polygon([(28, 14), (30, 4), (34, 14)], fill=p[0]); d.polygon([(34, 14), (38, 6), (39, 16)], fill=p[0])
    d.polygon([(36, 25), (46, 24), (42, 28)], fill=p[1])
    d.point([(42, 26), (44, 26)], fill=(252, 252, 252, 255))
    d.ellipse((34, 17, 37, 20), fill=p[3])
    for x in (8, 14, 22, 28):
        d.rectangle((x, 34, x + 3, 46), fill=p[1])
    # bramble mane and back thorns
    for i in range(7):
        x = 6 + i * 4
        d.polygon([(x, 20), (x + 2, 12 + (i % 2) * 3), (x + 4, 20)], fill=p[2])
    d.line((4, 24, 0, 16), fill=p[2], width=2)
    return outline(im)

def m_wisp(p):
    im, d = mon_canvas()
    d.ellipse((10, 4, 38, 32), fill=p[0])
    d.polygon([(10, 20), (38, 20), (34, 46), (28, 36), (24, 46), (20, 36), (14, 46)], fill=p[0])
    d.ellipse((14, 10, 34, 30), fill=p[1])
    d.ellipse((16, 14, 22, 22), fill=p[3]); d.ellipse((26, 14, 32, 22), fill=p[3])
    d.point([(19, 17), (29, 17)], fill=p[2])
    d.ellipse((21, 24, 27, 30), fill=p[3])
    for (x, y) in ((6, 10), (42, 14), (4, 30), (44, 34)):
        d.ellipse((x - 2, y - 2, x + 2, y + 2), fill=p[2])
    return outline(im)

def m_warden(p):
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    # stone knight of the barrow: hulking body, horned helm, great slab maul
    d.rectangle((16, 22, 48, 52), fill=p[0])
    d.polygon([(10, 22), (54, 22), (48, 30), (16, 30)], fill=p[1])
    d.rectangle((22, 6, 42, 24), fill=p[1])
    d.polygon([(22, 8), (12, 0), (18, 12)], fill=p[2]); d.polygon([(42, 8), (52, 0), (46, 12)], fill=p[2])
    d.rectangle((26, 13, 38, 16), fill=(0, 0, 0, 255))
    d.point([(29, 14), (35, 14)], fill=p[3]); d.point([(30, 14), (34, 14)], fill=p[3])
    for y in (34, 40, 46):
        d.line((18, y, 46, y), fill=p[2])
    d.line((32, 30, 32, 52), fill=p[2])
    d.rectangle((18, 52, 28, 62), fill=p[1]); d.rectangle((36, 52, 46, 62), fill=p[1])
    d.rectangle((52, 8, 55, 50), fill=p[2])
    d.rectangle((47, 2, 62, 14), fill=p[1])
    d.rectangle((6, 30, 14, 46), fill=p[1])
    d.ellipse((24, 36, 40, 50), fill=p[0]); d.ellipse((29, 40, 35, 46), fill=p[3])
    return outline(im)

def pal(*names):
    return [C[n] for n in names]

MONSTERS = [
    ("thornhare", m_thornhare, pal("lgold", "tan", "dgreen", "bred")),
    ("capshroom", m_capshroom, pal("purple", "sand", "violet", "dk")),
    ("cinder_moth", m_moth, pal("orange", "red", "gold", "dbrown")),
    ("pebblecrab", m_crab, pal("grey", "lgrey", "dk", "bred")),
    ("bramblewolf", m_wolf, pal("mud", "dbrown", "green", "gold")),
    ("gravewisp", m_wisp, pal("teal", "pblue", "white", "dk")),
    ("barrow_warden", m_warden, pal("grey", "lgrey", "dk", "bred")),
    # palette-swap tier examples for later regions (not used in this slice)
    ("thornhare_marsh", m_thornhare, pal("lgreen", "green", "purple", "gold")),
    ("pebblecrab_frost", m_crab, pal("pblue", "white", "dblue", "violet")),
]

def build_monsters():
    for name, fn, p in MONSTERS:
        fn(p).save(A / f"monsters/{name}.png")

# ---------------- battle backdrops (96x64 painted scenes) ----------------
def backdrop(kind):
    im = Image.new("RGBA", (128, 80), C["black"]); d = ImageDraw.Draw(im)
    if kind == "field":
        d.rectangle((0, 0, 127, 40), fill=C["lblue"])
        d.rectangle((0, 28, 127, 40), fill=C["pblue"])
        for x in range(0, 128, 18):
            d.polygon([(x - 4, 44), (x + 9, 26), (x + 22, 44)], fill=C["dgreen"])
        d.rectangle((0, 44, 127, 79), fill=C["green"])
        rr = random.Random(3)
        for _ in range(60):
            x, y = rr.randint(0, 127), rr.randint(46, 79)
            d.point([(x, y), (x + 1, y - 1)], fill=C["lgreen"])
    elif kind == "forest":
        d.rectangle((0, 0, 127, 79), fill=C["dgreen"])
        for x in range(-6, 128, 14):
            d.polygon([(x, 54), (x + 8, 4), (x + 16, 54)], fill=C["green"])
            d.rectangle((x + 7, 54, x + 9, 60), fill=C["dbrown"])
        d.rectangle((0, 60, 127, 79), fill=(0, 88, 0, 255))
    else:  # barrow
        d.rectangle((0, 0, 127, 79), fill=(24, 24, 56, 255))
        for y in range(0, 52, 8):
            off = 0 if (y // 8) % 2 == 0 else 8
            for x in range(-off, 128, 16):
                d.rectangle((x, y, x + 15, y + 7), outline=(56, 32, 24, 255), fill=(40, 40, 40, 255))
        d.rectangle((0, 52, 127, 79), fill=(88, 56, 40, 255))
        for x in (14, 112):
            d.rectangle((x, 20, x + 2, 32), fill=C["brown"]); d.ellipse((x - 2, 13, x + 4, 21), fill=C["gold"])
    return im

def build_backdrops():
    for k_ in ("field", "forest", "barrow"):
        backdrop(k_).save(A / f"ui/backdrop_{k_}.png")

# ---------------- UI ----------------
def build_ui():
    # d-pad 96x96, buttons 56x56. Drawn larger for touch.
    s = 96
    im = Image.new("RGBA", (s, s), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    body = (60, 60, 80, 230); edge = (24, 24, 56, 255); hi = (124, 124, 140, 255)
    d.rectangle((32, 2, 63, 93), fill=body, outline=edge, width=2)
    d.rectangle((2, 32, 93, 63), fill=body, outline=edge, width=2)
    d.rectangle((34, 34, 61, 61), fill=body)
    for pts in ([(48, 10), (40, 22), (56, 22)], [(48, 85), (40, 73), (56, 73)], [(10, 48), (22, 40), (22, 56)], [(85, 48), (73, 40), (73, 56)]):
        d.polygon(pts, fill=hi)
    im.save(A / "ui/dpad.png")
    for name, col, letter in (("btn_a", (168, 16, 0, 235), "A"), ("btn_b", (0, 0, 188, 235), "B")):
        b = Image.new("RGBA", (64, 64), (0, 0, 0, 0)); d = ImageDraw.Draw(b)
        d.ellipse((2, 2, 61, 61), fill=col, outline=(24, 24, 56, 255), width=3)
        d.ellipse((10, 8, 30, 22), fill=(255, 255, 255, 60))
        b.save(A / f"ui/{name}.png")
    # small pressed highlight
    hl = Image.new("RGBA", (32, 32), (255, 255, 255, 70)); hl.save(A / "ui/press.png")

def build_icon():
    s = 32
    im = Image.new("RGBA", (s, s), C["dk"]); d = ImageDraw.Draw(im)
    d.rectangle((0, 0, 31, 31), fill=(24, 24, 56, 255))
    d.polygon([(6, 22), (6, 10), (11, 16), (16, 6), (21, 16), (26, 10), (26, 22)], fill=C["gold"], outline=C["dbrown"])
    d.rectangle((6, 22, 26, 26), fill=C["gold"], outline=C["dbrown"])
    d.point([(16, 23), (11, 24), (21, 24)], fill=C["bred"])
    d.ellipse((13, 0, 19, 6), fill=C["orange"]); d.ellipse((14, 1, 18, 5), fill=C["gold"])
    im.resize((192, 192), Image.NEAREST).save(ROOT / "icon.png")
    im.resize((432, 432), Image.NEAREST).save(A / "ui/icon_432.png")

if __name__ == "__main__":
    build_tiles(); build_chars(); build_monsters(); build_backdrops(); build_ui(); build_icon()
    print("tiles", len(TILES), "chars", len(CHARS), "monsters", len(MONSTERS))
