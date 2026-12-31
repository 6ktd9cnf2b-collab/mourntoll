"""Ausrüstung des Pilgers. blender -b -t 4 -P tools/pilgrim_weapons.py -- --preview"""

from math import cos, sin, tau
from pathlib import Path
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import Part, export

GOLD, BRONZE, SILVER, EDGE = "cfa559", "966039", "8ba6c9", "e5f6ff"
# Modellmaß vom hinteren Griff bis zur Spitze in Metern. Die Schlagdistanz prüft test_strikes.
LENGTH = {
    "PilgrimBlade": 0.95,
    "Bronze": 0.95,
    "Dirk": 0.5,
    "Hatchet": 0.65,
    "Cleaver": 0.75,
    "Greataxe": 1.35,
    "Mallet": 0.70,
    "Maul": 1.30,
    "Mace": 0.80,
    "Greatsword": 1.45,
    "Pike": 2.37,
    "Fork": 1.97,
    "Halberd": 1.87,
}
GRIPS = {"": 0, "Short": -0.07, "Long": 0.22}


def handle(m, end):
    m.tube([(0, 0, 0.135), (0, 0, -end)], [0.036, 0.031], "734324", "leather", 10)
    m.tube([(0, 0, 0.17), (0, 0, 0.13), (0, 0, 0.095)], [0.042, 0.068, 0.049], GOLD, "brass", 10)
    for i in range(6):
        z = 0.098 - i * 0.032
        m.tube([(0, 0, z), (0, 0, z - 0.028)], [0.044, 0.041], "532c20", "leather")
    for d in (end * 0.72, end):
        m.tube([(0, 0, -d + 0.03), (0, 0, -d)], [0.05, 0.054], BRONZE, "brass", 10)


def point(m, start, end, width, tint, waist=0.31):
    # Die Gratlinie in der Mitte trennt die beiden Schneidfasen.
    rows = []
    for t, w in [(0, 0.69), (waist, 1), (0.82, 0.59), (1, 0.004)]:
        z = -start - (end - start) * t
        rows.append(
            [
                (w * width * x, w * width * y, z)
                for x, y in [
                    (-1, 0),
                    (-0.74, -0.18),
                    (0, -0.32),
                    (0.74, -0.18),
                    (1, 0),
                    (0.74, 0.18),
                    (0, 0.32),
                    (-0.74, 0.18),
                ]
            ]
        )
    first = m.grid(rows, tint, "iron")
    for i in range(first, len(m.vertices), 4):
        m.tone(i, EDGE)


def sword(m, name, length, extension):
    guard = (0.55 if name == "Greatsword" else 0.135) + max(0, extension)
    handle(m, guard)
    width, quillon, bow, waist = {
        "PilgrimBlade": (0.071, 0.215, 0.024, 0.2),
        "Bronze": (0.117, 0.186, -0.071, 0.63),
        "Greatsword": (0.126, 0.344, 0.046, 0.16),
        "Dirk": (0.096, 0.144, 0.035, 0.23),
    }[name]
    point(m, guard, length, width, GOLD if name == "Bronze" else SILVER, waist)
    for s in (-1, 1):
        end = (s * quillon, 0, -guard + bow)
        m.tube(
            [(0, 0, -guard), (s * quillon * 0.6, 0, -guard - bow * 0.23), end],
            [0.048, 0.026, 0.037],
            GOLD,
            "brass",
        )
        m.oval(end, (0.029, 0.035, 0.031), BRONZE, "brass", 8, 5)
    m.oval((0, 0, -guard), (0.064, 0.061, 0.061), "45877d", "eye", 8, 5)
    m.tube([(0, 0, 0.132), (0, 0, 0.204)], [0.072, 0.022], SILVER, "iron", 6)


def bit(m, center, span, drop, beard=False):
    for side in (-1, 1):
        slope = [
            (-0.21, 0),
            (0.25, 0),
            (0.5, 0.82),
            (0.32, 0.94),
            (0.06, 1),
            (-0.29, 0.98),
            (-0.79 if beard else -0.5, 0.81),
            (-0.31, 0.69),
            (-0.16, 0.43),
        ]
        ridge = m.vertex((0.069 * side, drop * 0.48, -center), SILVER, "iron")
        edge = [
            m.vertex((0, drop * y, -center - span * x), EDGE if y > 0.8 else SILVER, "iron")
            for x, y in slope
        ]
        for j, q in enumerate(edge):
            tri = (ridge, edge[j - 1], q)
            m.faces.append(tri if side * drop > 0 else tri[::-1])


def head(m, name, length):
    if name in ("Hatchet", "Cleaver", "Greataxe"):
        span = 0.34 if name == "Hatchet" else 0.56
        center = length - span * 0.5
        handle(m, center)
        m.box((0, 0, -center), (0.149, 0.205, span * 0.48), BRONZE, "brass")
        bit(
            m,
            center,
            span,
            {"Hatchet": -0.26, "Cleaver": -0.32, "Greataxe": -0.41}[name],
            name == "Cleaver",
        )
        if name == "Greataxe":
            bit(m, center, span, 0.41)
        else:
            m.box((0, 0.112, -center), (0.151, 0.05, 0.132), GOLD, "brass")
    elif name == "Maul":
        center = length - 0.25
        handle(m, center)
        m.tube(
            [(0, y, -center) for y in [-0.375, -0.297, -0.045, 0.16, 0.23, 0.33]],
            [0.23, 0.25, 0.159, 0.16, 0.146, 0.054],
            BRONZE,
            "brass",
            16,
        )
        for y, r in [(-0.338, 0.25), (0.16, 0.18), (-0.06, 0.169)]:
            m.tube([(0, y - 0.024, -center), (0, y + 0.024, -center)], r, GOLD, "brass", 16)
        for i in range(12):
            a = i * tau / 12
            m.tube(
                [(r * cos(a), y, -center + r * sin(a)) for y, r in [(-0.298, 0.235), (-0.04, 0.15)]],
                [0.015, 0.012],
                SILVER,
                "iron",
                6,
            )
    elif name == "Mallet":
        center = length - 0.145
        handle(m, center)
        m.box((0, 0, -center), (0.208, 0.352, 0.207), "475066", "iron", bevel=0.034)
        for side in [-1, 1]:
            m.box((0, side * 0.18, -center), (0.27, 0.094, 0.29), SILVER, "iron", bevel=0.021)
            m.box((0, side * 0.127, -center), (0.24, 0.029, 0.24), GOLD, "brass")
    elif name == "Mace":
        handle(m, length - 0.268)
        m.tube([(0, 0, -length + t) for t in [0.32, 0.14, 0]], [0.082, 0.114, 0.007], BRONZE, "brass")
        for i in range(7):
            a = i * tau / 7
            m.tube(
                [
                    (r * cos(a), r * sin(a), -length + t)
                    for r, t in [(0.071, 0.33), (0.187, 0.15), (0.076, 0.056)]
                ],
                [0.053, 0.031, 0.028],
                SILVER,
                "iron",
                4,
            )


def pole(m, name, length):
    neck = length - 0.54
    handle(m, neck)
    point(m, neck, length, 0.112, GOLD if name == "Fork" else SILVER)
    if name == "Fork":
        for s in [-1, 1]:
            m.tube(
                [(0, 0, -neck), (s * 0.208, 0, -neck - 0.114), (s * 0.208, 0, -neck - 0.465)],
                [0.052, 0.039, 0.004],
                GOLD,
                "brass",
                6,
            )
    if name == "Halberd":
        bit(m, neck, 0.536, -0.36, True)
        m.tube([(0, 0, -neck), (0, 0.254, -neck + 0.191)], [0.079, 0.004], SILVER, "iron", 4)
    if name == "Pike":
        m.tube(
            [(0, 0, -neck), (0, -0.141, -neck + 0.216), (0, -0.201, -neck + 0.483)],
            [0.058, 0.094, 0.003],
            "285d64",
            "cloth",
            4,
            0.36,
        )


for name, base in LENGTH.items():
    custom = name in ("Bronze", "Dirk", "Hatchet", "Cleaver", "Mallet", "Mace")
    for grip, change in GRIPS.items() if custom else [("", 0)]:
        m = Part()
        if name in ("PilgrimBlade", "Bronze", "Dirk", "Greatsword"):
            sword(m, name, base + change, change)
        elif name in ("Pike", "Fork", "Halberd"):
            pole(m, name, base)
        else:
            head(m, name, base + change)
        m.build(name + grip)
export("pilgrim_weapons")
