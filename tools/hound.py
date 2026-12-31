"""Hetzer mit getrennten Kiefer-, Lauf- und Pfotengelenken. blender -b -t 4 -P tools/hound.py -- --preview"""

from math import cos, sin, pi, tau
from pathlib import Path
import sys
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import Part, export

from vesture import BRASS, BONE, profile

FUR = "63584b"
RUSSET = "815c3f"
GUARD = "433933"
DARK = "251e1d"
CREAM = "baa78c"
BRONZE = "96603a"


def contours(m, sections, tint, facets=16):
    # Der Widerrist liegt höher als die Kruppe. Die Bauchlinie steigt zur Weiche an.
    rows = []
    for z, cy, width, height in sections:
        rows.append(
            [(sin(tau * i / facets) * width, cy + cos(tau * i / facets) * height, z) for i in range(facets)]
        )
    m.grid(rows, tint, "hair")


def body():
    m = Part()
    contours(
        m,
        [
            (-0.513, 0.128, 0.145, 0.158),
            (-0.384, 0.088, 0.204, 0.259),
            (-0.288, 0.057, 0.222, 0.293),
            (-0.151, 0.054, 0.208, 0.246),
            (0.024, 0.068, 0.186, 0.187),
            (0.16, 0.073, 0.146, 0.148),
            (0.269, 0.057, 0.157, 0.165),
            (0.413, 0.021, 0.184, 0.204),
            (0.522, 0.005, 0.139, 0.149),
            (0.566, -0.006, 0.082, 0.103),
        ],
        FUR,
        20,
    )
    m.oval((0, -0.037, -0.315), (0.161, 0.2, 0.125), RUSSET, "hair")
    for s in (-1, 1):
        for j in range(5):
            p = Vector((s * (0.074 + 0.028 * j), 0.21 - j * 0.048, -0.359))
            m.tube(
                [p, p + Vector((s * 0.047, -0.039, 0.103)), p + Vector((s * 0.082, -0.081, 0.19))],
                [0.074, 0.058, 0.003],
                GUARD if j % 2 else RUSSET,
                "hair",
                6,
                0.61,
            )
    neck = Vector((0, 0.13, -0.394))
    axis = Vector((0, 0.18, -0.98)).normalized()
    m.tube([neck, neck + 0.113 * axis], [0.229, 0.198], "762e25", "leather", 24)
    for t, r in ((0, 0.233), (0.098, 0.207)):
        m.tube([neck + axis * t, neck + axis * (t + 0.021)], r, BRONZE, "brass", 24)
    for i in range(12):
        a = tau * i / 12
        ray = Vector((cos(a), 0.98 * sin(a), 0.18 * sin(a))).normalized()
        p = neck + axis * 0.05 + ray * 0.21
        m.tube([p, p + ray * 0.059], [0.032, 0.003], BRASS, "brass", 6)
    for i in range(-2, 3):
        base = Vector((0.081 * i, 0.298 - abs(i) * 0.056, -0.301))
        tip = base + Vector((i * 0.043, 0.208, 0.312))
        m.tube(
            [base, base.lerp(tip, 0.5) + Vector((0, 0.031, 0)), tip],
            [0.077, 0.046, 0.001],
            "a6adb6",
            "iron",
            6,
            0.46,
        )
        m.tube(
            [base, base.lerp(tip, 0.26) + Vector((0, 0.017, 0))], [0.082, 0.066], BRONZE, "brass", 6, 0.49
        )
    m.build("Ribs")


def head():
    m = Part()
    m.oval((0, 0.029, -0.094), (0.181, 0.164, 0.186), FUR, "hair", 16)
    contours(
        m,
        [
            (-0.469, -0.014, 0.078, 0.054),
            (-0.423, -0.009, 0.095, 0.073),
            (-0.354, 0.003, 0.085, 0.064),
            (-0.261, 0.031, 0.102, 0.087),
            (-0.152, 0.073, 0.117, 0.123),
        ],
        RUSSET,
    )
    m.oval((0, -0.009, -0.47), (0.077, 0.048, 0.04), DARK, "leather")
    for s in (-1, 1):
        root = Vector((0.101 * s, 0.117, -0.043))
        tip = Vector((0.211 * s, 0.383, 0.092))
        m.tube([root, root.lerp(tip, 0.37), tip], [0.113, 0.079, 0.003], FUR, "hair", 8, 0.56)
        m.tube(
            [root + Vector((0, 0.022, -0.042)), tip.lerp(root, 0.174)],
            [0.08, 0.002],
            "69392e",
            "leather",
            6,
            0.43,
        )
        m.oval((s * 0.113, 0.04, -0.211), (0.047, 0.031, 0.042), DARK, "leather", 10, 6)
        m.tube(
            [(0.041 * s, 0.092, -0.246), (0.119 * s, 0.088, -0.212), (0.153 * s, 0.132, -0.117)],
            [0.021, 0.034, 0.045],
            CREAM,
            "hair",
        )
        for j in range(3):
            p = Vector((s * 0.115, 0.045 - 0.046 * j, -0.162))
            m.tube(
                [
                    p,
                    p + Vector((s * 0.066, -0.016, 0.063)),
                    p + Vector((s * (0.1 - 0.012 * j), -0.057, 0.155)),
                ],
                [0.056, 0.044, 0.001],
                CREAM if j == 1 else GUARD,
                "hair",
                6,
                0.57,
            )
        m.oval((0.063 * s, -0.016, -0.392), (0.052, 0.056, 0.079), RUSSET, "hair")
        for j in range(4):
            tooth = Vector((0.079 * s, -0.043, -0.381 + j * 0.037))
            length = 0.118 if j == 0 else 0.058
            m.tube(
                [tooth, tooth + Vector((0, -length * 0.58, 0.004)), tooth + Vector((0, -length, 0.024))],
                [0.018, 0.012, 0.002],
                BONE,
                "bone",
                6,
            )
    m.build("Head")


def jaw():
    m = Part()
    contours(
        m,
        [
            (-0.32, -0.06, 0.062, 0.032),
            (-0.267, -0.056, 0.079, 0.045),
            (-0.085, -0.037, 0.091, 0.057),
            (0, -0.031, 0.109, 0.064),
        ],
        GUARD,
        12,
    )
    m.oval((0, -0.015, -0.177), (0.072, 0.028, 0.141), "943837", "skin", 12, 6)
    for s in (-1, 1):
        for j in range(4):
            p = Vector((0.053 * s, -0.022, -0.276 + j * 0.046))
            m.tube([p, p + Vector((0, 0.058 if not j else 0.038, 0.009))], [0.015, 0.002], BONE, "bone", 6)
    m.build("Jaw")


def tail():
    m = Part()
    centers = []
    radii = []
    for i in range(11):
        t = i / 10
        p = Vector((0.184 * t, 0.27 * sin(t * 3.64), 0.734 * t))
        r = 0.051 + 0.05 * sin(t * pi) - 0.046 * t
        if i in (3, 5, 7):
            m.tube([p, p + Vector((0.014, -0.144, 0.138))], [r * 0.89, 0.002], GUARD, "hair", 6, 0.55)
        centers.append(p)
        radii.append(r)
    m.tube(centers[:8], radii[:8], FUR, "hair", 10)
    m.tube(centers[7:], radii[7:], DARK, "hair", 10)
    m.build("Brush")


def limb(rear):
    prefix = "Hind" if rear else "Fore"
    m = Part()
    # Alle Läufe sind im Ruhezustand nach unten gerichtet, die Gelenke 31 cm voneinander entfernt.
    m.oval((0, -0.025, 0), (0.116, 0.205, 0.152 if rear else 0.137), FUR, "hair")
    m.tube(
        [(0, 0, 0), (0, -0.166, 0.021 if rear else -0.021), (0, -0.31, 0)],
        [0.107, 0.11 if rear else 0.089, 0.067],
        FUR,
        "hair",
        12,
    )
    m.oval((0, -0.303, 0), (0.075, 0.078, 0.076), RUSSET, "hair", 10, 6)
    m.build(prefix + "Upper")
    m = Part()
    bend = 0.054 if rear else -0.016
    m.tube(
        [(0, 0, 0), (0, -0.078, bend), (0, -0.214, 0), (0, -0.31, 0)],
        [0.069, 0.059, 0.044, 0.041],
        FUR,
        "hair",
        10,
    )
    m.tube([(0, -0.205, 0), (0, -0.289, 0)], 0.047, GUARD, "leather", 10)
    for y in (-0.215, -0.285):
        m.tube([(0, y, 0), (0, y - 0.017, 0)], 0.05, BRONZE, "brass", 10)
    m.build(prefix + "Lower")


def paw():
    m = Part()
    m.oval((0, -0.005, -0.015), (0.068, 0.063, 0.071), GUARD, "hair")
    profile(m, [(-0.073, 0.052, 0.065), (-0.049, 0.067, 0.081)], DARK, "leather", (0, 0, -0.039), 12)
    for i in range(-1, 2):
        toe = Vector((i * 0.042, -0.022, -0.082 + 0.024 * abs(i)))
        m.oval(toe, (0.038, 0.05, 0.058), FUR, "hair", 8, 5)
        m.tube(
            [
                toe + Vector((0, 0, -0.037)),
                toe + Vector((0, -0.008, -0.064)),
                toe + Vector((0, -0.04, -0.094)),
            ],
            [0.019, 0.014, 0.001],
            BONE,
            "bone",
            5,
        )
    m.build("Paw")


if __name__ == "__main__":
    body()
    head()
    jaw()
    tail()
    limb(False)
    limb(True)
    paw()
    export("hound")
