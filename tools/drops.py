"""Bodenfunde. blender -b -t 4 -P tools/drops.py -- --preview"""

from math import cos, sin, pi, tau
from pathlib import Path
import sys
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import Part, export
from vault import Module

BRASS = "f8c46f"
IRON = "7693b4"
SILVER = "cee6f3"


def turned(m, profile, tint, kind="iron"):
    m.tube([(0, h, 0) for h, r in profile], [r for h, r in profile], tint, kind, 12)


def leather_bag():
    m = Module()
    rows = []
    for y, r in [(0, 0.17), (0.04, 0.26), (0.22, 0.31), (0.4, 0.103), (0.5, 0.15), (0.56, 0.13)]:
        rows.append(
            [
                ((r + 0.02 * sin(7 * a)) * cos(a), y, r * 0.78 * sin(a))
                for a in (i * tau / 56 for i in range(56))
            ]
        )
    m.grid(rows, "ab5934", "leather")
    m.smooth_mantle(0)
    turned(m, [(0.37, 0.148), (0.42, 0.143), (0.45, 0.123)], BRASS, "brass")
    for s in (-1, 1):
        m.tube([(0, 0.412, 0.125), (0.07 * s, 0.33, 0.18), (0.14 * s, 0.22, 0.225)], 0.015, BRASS)
        m.oval((0.14 * s, 0.22, 0.225), (0.028, 0.04, 0.028), BRASS, "brass")
    m.box((0, 0.395, 0.135), (0.11, 0.09, 0.047), "684023")
    m.box((0, 0.395, 0.16), (0.065, 0.048, 0.03), BRASS, "brass")
    m.build("Purse")


def flask(mana, small):
    m = Module()
    if small:
        profile = [(0, 0.061), (0.014, 0.076), (0.036, 0.08), (0.33, 0.08),
                   (0.351, 0.075), (0.376, 0.051), (0.41, 0.051)]
        bands = [(0.397, 0.07)]
        neck, radius, height, depth, width = 0.406, 0.055, 0.176, 0.078, 0.144
    else:
        profile = [(0, 0.15), (0.03, 0.17), (0.082, 0.216), (0.142, 0.249), (0.19, 0.261),
                   (0.242, 0.263), (0.31, 0.246), (0.36, 0.222), (0.416, 0.161),
                   (0.46, 0.10), (0.5, 0.09), (0.56, 0.09)]
        bands = [(0.02, 0.17), (0.45, 0.115), (0.533, 0.12)]
        neck, radius, height, depth, width = 0.54, 0.082, 0.235, 0.256, 0.297
    turned(m, profile, "347dff" if mana else "dc2330", "eye")
    for y, r in bands:
        turned(m, [(y - 0.012, r), (y, r + 0.015), (y + 0.023, r)], "bd853f", "brass")
    turned(m, [(neck, radius), (neck + radius, radius * 1.2),
               (neck + radius * 1.25, radius * 1.07)], "a16736", "leather")
    seal = (0, height, depth)
    if mana:
        m.box(seal, (width * 0.65, width * 0.65, 0.035), BRASS, "brass", Matrix.Rotation(pi / 4, 3, "Z"))
    else:
        for i in range(2):
            m.box(seal, (width, width * 0.27, 0.035 + i * 0.004), BRASS, "brass",
                  Matrix.Rotation(pi / 2 * i, 3, "Z"))
    m.build(("Mana" if mana else "Healing") + ("Small" if small else ""))


def armour():
    m = Part()
    turned(m, [(0, 0.225), (0.18, 0.212), (0.42, 0.322), (0.53, 0.296), (0.64, 0.148)], IRON)
    turned(m, [(0.067, 0.234), (0.126, 0.234)], BRASS, "brass")
    for s in (-1, 1):
        m.oval((0.31 * s, 0.488, 0), (0.145, 0.124, 0.215), SILVER, "iron", 10, 5)
        m.tube([(0, 0.174, 0.23), (0.123 * s, 0.44, 0.302), (0.185 * s, 0.54, 0.22)], 0.025, BRASS, "brass")
    m.build("Harness")


def weapon(kind):
    m = Part()
    shaft = {"Blade": 0.29, "Spear": 0.69}.get(kind, 0.85)
    turned(m, [(0, 0.075), (0.1, 0.064), (shaft, 0.044)], "895139", "leather")
    turned(m, [(0.02, 0.091), (0.081, 0.079)], BRASS, "brass")
    if kind == "Hammer":
        m.box((0, 0.792, 0), (0.55, 0.205, 0.211), IRON, "iron", bevel=0.041)
        for s in (-1, 1):
            m.box((0.261 * s, 0.792, 0), (0.078, 0.242, 0.253), SILVER, "iron")
    elif kind == "Axe":
        m.box((0, 0.761, 0), (0.15, 0.16, 0.152), IRON, "iron")
        for a, b, tone in [(0.016, 0.253, IRON), (0.253, 0.34, SILVER)]:
            rim = []
            for x in (a, b):
                h = 0.07 + x * 0.425
                z = 0.059 - x * 0.148
                center = 0.765 - 0.15 * x
                rim.append(
                    [(x, center - h, -z), (x, center - h, z), (x, center + h, z), (x, center + h, -z)]
                )
            m.grid(rim, tone, "iron")
    else:
        start = 0.26 if kind == "Blade" else 0.663
        m.tube(
            [(0, start, 0), (0, start + 0.111, 0), (0, 0.86, 0), (0, 1.036, 0)],
            [0.103, 0.14, 0.088, 0.004],
            SILVER,
            "iron",
            4,
            0.36,
        )
        if kind == "Blade":
            m.box((0, 0.27, 0), (0.55, 0.074, 0.115), BRASS, "brass")
    rotation = Matrix.Rotation(-0.49, 3, "Z")
    m.vertices = [rotation @ Vector(v) for v in m.vertices]
    low = min(v.y for v in m.vertices)
    m.vertices = [(x - 0.192, y - low, z) for x, y, z in m.vertices]
    m.build(kind)


def book():
    m = Part()
    for s in (-1, 1):
        slope = Matrix.Rotation(0.23 * s, 3, "Z")
        for y, size, tint in [
            (0.045, (0.44, 0.064, 0.616), "683329"),
            (0.129, (0.407, 0.112, 0.572), "eac891"),
        ]:
            m.box(slope @ Vector((0.216 * s, y, 0)), size, tint, rotation=slope)
        for z in (-0.272, 0.272):
            m.box(slope @ Vector((0.405 * s, 0.055, z)), (0.078, 0.084, 0.086),
                  "bf894c", "brass", slope)
        for j in range(5):
            m.box(
                slope @ Vector((0.212 * s, 0.186, 0.087 * (j - 2))),
                (0.235 if j else 0.129, 0.009, 0.022),
                "763448",
                rotation=slope,
                bevel=0,
            )
    m.tube([(0, 0.083, -0.324), (0, 0.083, 0.324)], 0.083, "53291e", "leather")
    for z in [-0.288, 0.288]:
        m.tube([(0, 0.083, z - 0.018), (0, 0.083, z + 0.018)], 0.09, BRASS, "brass")
    m.vertices = [Matrix.Rotation(0.42, 3, "X") @ Vector(v) for v in m.vertices]
    bottom = min(v.y for v in m.vertices)
    m.vertices = [(x, y - bottom, z) for x, y, z in m.vertices]
    m.build("Tome")
    sparks = Part()
    for x, y in [(0.18, 0.675), (-0.116, 0.813), (0.054, 0.93)]:
        for i in range(2):
            sparks.box(
                (x, y, 0.004 * i),
                (0.132, 0.041, 0.039),
                "d793ff",
                "eye",
                Matrix.Rotation(pi / 2 * i, 3, "Z"),
            )
    sparks.build("Glint")


def crown():
    m = Part()
    m.box((0, 0.014, 0), (0.47, 0.077, 0.09), BRASS, "brass")
    for s in [-1, 0, 1]:
        p = (0.225 * s, 0.197 if s else 0.276, 0)
        m.tube([(0.144 * s, 0.02, 0), p], [0.081, 0.029], BRASS, "brass")
        m.oval(p, (0.047, 0.048, 0.05), "fff2ab", "brass", 8, 5)
    m.build("Crown")


leather_bag()
armour()
for name in ["Blade", "Axe", "Hammer", "Spear"]:
    weapon(name)
for small in (False, True):
    flask(False, small)
    flask(True, small)
book()
crown()
export("drops")
