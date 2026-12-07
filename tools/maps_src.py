#!/usr/bin/env python3
"""Source for every map in the slice. Writes scripts/logic/map_data.gd and preview PNGs.
Run from the project folder: python3 tools/maps_src.py
"""
import random
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent

class Grid:
    def __init__(self, w, h, fill):
        self.w, self.h = w, h
        self.g = [[fill] * w for _ in range(h)]
    def rect(self, x0, y0, x1, y1, ch):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if 0 <= x < self.w and 0 <= y < self.h:
                    self.g[y][x] = ch
    def set(self, x, y, ch):
        self.g[y][x] = ch
    def get(self, x, y):
        return self.g[y][x]
    def ellipse(self, cx, cy, rx, ry, ch):
        for y in range(self.h):
            for x in range(self.w):
                if ((x - cx) / (rx + 0.5)) ** 2 + ((y - cy) / (ry + 0.5)) ** 2 <= 1.0:
                    self.g[y][x] = ch
    def rows(self):
        return ["".join(r) for r in self.g]

# ---------------- Greenvale overworld (40 x 36) ----------------
def overworld():
    r = random.Random(42)
    g = Grid(40, 36, ".")
    g.rect(0, 0, 39, 0, "~"); g.rect(0, 33, 39, 35, "~"); g.rect(0, 0, 0, 35, "~"); g.rect(39, 0, 39, 35, "~")
    g.rect(1, 1, 38, 2, "M")
    for x in range(1, 29):
        if r.random() < 0.55:
            g.set(x, 3, "h")
    g.rect(1, 3, 2, 8, "M")
    # forests
    g.rect(3, 5, 7, 9, "T"); g.rect(20, 3, 26, 5, "T"); g.rect(2, 21, 13, 31, "T"); g.rect(19, 24, 27, 31, "T")
    g.rect(22, 16, 26, 19, "T"); g.rect(10, 2, 13, 3, "T")
    # hills and a small ridge
    g.rect(14, 27, 18, 31, "h"); g.rect(1, 10, 3, 13, "h"); g.rect(24, 8, 27, 11, "h"); g.rect(18, 20, 20, 21, "h")
    g.rect(14, 21, 16, 24, "M"); g.set(15, 20, "M"); g.set(13, 23, "M")
    # twin ponds
    g.ellipse(6, 17, 1.6, 1.2, "~"); g.ellipse(12, 18, 1.6, 1.2, "~")
    # south shore
    g.rect(1, 32, 28, 32, "~")
    for x in range(1, 29):
        if r.random() < 0.3:
            g.set(x, 31, "~")
    # river and the cursed east bank
    g.rect(29, 3, 30, 32, "~")
    g.rect(31, 1, 38, 32, "M")
    g.rect(31, 11, 37, 17, "x"); g.rect(36, 13, 37, 15, "x")
    g.set(37, 14, "S")
    g.set(29, 14, "X"); g.set(30, 14, "X")
    # clearings and roads
    g.rect(5, 25, 8, 27, ".")
    g.rect(17, 8, 17, 14, "="); g.rect(9, 14, 28, 14, "="); g.rect(9, 14, 9, 23, "=")
    g.rect(7, 26, 9, 26, "="); g.rect(9, 23, 9, 26, "=")
    # decorations
    for y in range(4, 12):
        for x in range(12, 23):
            if g.get(x, y) == "." and r.random() < 0.12:
                g.set(x, y, ",")
    for y in range(21, 32):
        for x in range(2, 28):
            if g.get(x, y) == "T" and r.random() < 0.05:
                g.set(x, y, "m")
    g.set(17, 7, "C")
    g.set(6, 26, "D")
    return g.rows()

# ---------------- Emberhold castle and town (24 x 30) ----------------
TOWN = [
    "########################",
    "#ffff#pfffffYffffp#ffff#",
    "#ffff#ffffffrfffff#ffff#",
    "#ffff#ffffffrfffff#ffff#",
    "#ffffdffffffrfffffdffff#",
    "#ffff#pfffffrffffp#ffff#",
    "######ffffffrfffff######",
    "#kffffffffffrfffffffffk#",
    "#fffffffffffrffffffffff#",
    "#fffffffffffrffffffffff#",
    "############d###########",
    "tt..........=.........tt",
    "t#######....=...#######t",
    "t#zwwwz#....=...#wwwww#t",
    "t#wwwww#,...=..,#wwwww#t",
    "t#ccccc#.WW.=...#ccccc#t",
    "t#wwwww#.WW.=...#wwwww#t",
    "t###d###....=...###d###t",
    "t...================...t",
    "t...================...t",
    "t###d###....=...###d###t",
    "t#wwwww#....=...#fffff#t",
    "t#ccccc#.,..=..,#fffff#t",
    "t#wwwww#....=...#fffff#t",
    "t#wwwww#....=...#ffaff#t",
    "t#######....=...#######t",
    "t...........=..........t",
    "tt,.........=........,tt",
    "tttt........=.......tttt",
    "ttttt.......=......ttttt",
]

# ---------------- Briar Barrow ----------------
def barrow1():
    g = Grid(24, 20, "#")
    g.rect(8, 14, 16, 18, "_")       # entrance hall
    g.rect(12, 7, 12, 13, "_")       # central corridor
    g.set(12, 6, "L")                # locked door
    g.rect(10, 2, 14, 5, "_")        # stairs room
    g.set(12, 3, ">")
    g.rect(2, 16, 7, 16, "_"); g.rect(2, 5, 2, 16, "_"); g.rect(2, 2, 6, 4, "_")  # west wing and key room
    g.rect(3, 10, 8, 10, "_")        # west branch
    g.rect(17, 16, 21, 16, "_"); g.rect(21, 8, 21, 16, "_")  # east wing
    g.rect(13, 12, 20, 12, "_")      # east loop
    g.set(21, 7, "%")                # hidden passage (odd stone)
    g.rect(21, 3, 21, 6, "_"); g.rect(18, 2, 21, 3, "_")     # secret room
    g.set(12, 18, "<")
    for (x, y) in ((11, 6), (13, 6), (7, 13), (17, 13), (1, 9), (22, 14)):
        g.set(x, y, "j")
    return g.rows()

def barrow2():
    g = Grid(24, 20, "#")
    g.rect(2, 10, 2, 18, "_"); g.rect(2, 10, 9, 10, "_"); g.rect(9, 10, 9, 15, "_"); g.rect(9, 15, 14, 15, "_")
    g.rect(5, 4, 5, 10, "_"); g.rect(5, 4, 11, 4, "_"); g.rect(11, 4, 11, 12, "_"); g.rect(11, 12, 17, 12, "_")
    g.rect(17, 12, 17, 17, "_"); g.rect(17, 7, 17, 12, "_")
    g.rect(2, 7, 5, 7, "_"); g.rect(2, 2, 2, 7, "_")
    g.rect(11, 8, 14, 8, "_")
    g.rect(15, 2, 21, 6, "_")        # warden's hall
    g.set(2, 18, "<")
    return g.rows()

MAPS = {
    "greenvale": overworld(),
    "emberhold": TOWN,
    "barrow1": barrow1(),
    "barrow2": barrow2(),
}

LEGEND = {  # char: (tile name, walkable)
    ".": ("grass", True), ",": ("flowers", True), "=": ("dirt", True), ":": ("stonepath", True),
    "T": ("forest", True), "t": ("tree", False), "b": ("bush", False), "m": ("mushrooms", True),
    "~": ("water", False), "M": ("mountain", False), "h": ("hills", True), "C": ("castle_icon", True),
    "D": ("barrow_icon", True), "B": ("bridge", True), "X": ("stone_bridge", False), "x": ("stone_grass", True),
    "#": ("brick", False), "%": ("brick_odd", True), "k": ("banner", False), "j": ("wall_torch", False),
    "f": ("castle_floor", True), "w": ("wood_floor", True), "r": ("carpet", True), "Y": ("throne", False),
    "c": ("counter", False), "d": ("door", True), "L": ("locked_door", False), "p": ("pillar", False),
    "a": ("altar", False), "z": ("bed", False), ">": ("stairs_down", True), "<": ("stairs_up", True),
    "_": ("dungeon_floor", True), "F": ("fence", False), "S": ("sign", False), "W": ("water_town", False),
}

def write_gd():
    out = ["# Generated by tools/maps_src.py. Do not edit by hand.", "extends RefCounted", "", "const LEGEND := {"]
    for ch, (name, walk) in LEGEND.items():
        out.append('\t"%s": ["%s", %s],' % (ch.replace("\\", "\\\\").replace('"', '\\"'), name, "true" if walk else "false"))
    out.append("}")
    out.append("")
    out.append("const ROWS := {")
    for name, rows in MAPS.items():
        w = len(rows[0])
        for i, row in enumerate(rows):
            assert len(row) == w, (name, i, len(row), w)
            for ch in row:
                assert ch in LEGEND, (name, ch)
        out.append('\t"%s": [' % name)
        for row in rows:
            out.append('\t\t"%s",' % row)
        out.append("\t],")
    out.append("}")
    (ROOT / "scripts/logic/map_data.gd").write_text("\n".join(out) + "\n")

def previews():
    tiles = Image.open(ROOT / "assets/tiles/tiles.png")
    import re
    ids = {}
    for line in (ROOT / "scripts/logic/tile_ids.gd").read_text().splitlines():
        m = re.match(r'\s*"(\w+)": (\d+),', line)
        if m:
            ids[m.group(1)] = int(m.group(2))
    for name, rows in MAPS.items():
        im = Image.new("RGBA", (len(rows[0]) * 16, len(rows) * 16))
        for y, row in enumerate(rows):
            for x, ch in enumerate(row):
                i = ids[LEGEND[ch][0]]
                im.paste(tiles.crop(((i % 16) * 16, (i // 16) * 16, (i % 16) * 16 + 16, (i // 16) * 16 + 16)), (x * 16, y * 16))
        im.save(f"/tmp/coe-dl/map_{name}.png")

if __name__ == "__main__":
    write_gd(); previews(); print("maps ok", {k: (len(v[0]), len(v)) for k, v in MAPS.items()})
