"""Schilde, Mäntel und Kopfschmuck. blender -b -t 4 -P tools/vesture.py -- --preview"""

from math import cos, sin, pi, tau
from pathlib import Path
import sys
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import Part, export
from vault import Module

BRASS = "cb9956"
IRON = "66768c"
BONE = "dac590"
DARK = "442f26"


def profile(m, levels, tint, finish, origin=(0, 0, 0), sides=24, fold=0):
    rows = []
    for y, rx, rz in levels:
        row = []
        for i in range(sides):
            a = tau * i / sides
            r = 1 + fold * sin(8 * a + 1.23 * y)
            row.append(Vector(origin) + Vector((rx * cos(a) * r, y, rz * sin(a) * r)))
        rows.append(row)
    m.grid(rows, tint, finish)


def handle(m):
    m.tube(
        [(0, -0.12, -0.137), (0, -0.12, 0), (0, 0.12, 0), (0, 0.12, -0.137)],
        [0.047, 0.037, 0.037, 0.047],
        DARK,
        "leather",
    )
    for s in (-1, 1):
        m.tube([(0, s * 0.081, 0), (0, s * 0.108, 0)], 0.042, BRASS, "brass")


def shield(name):
    m = Module() if name == "Buckler" else Part()
    handle(m)
    if name == "Buckler":
        for z, r, tint in [(-0.137, 0.29, BRASS), (-0.172, 0.232, IRON)]:
            m.tube([(0, 0, z + 0.049), (0, 0, z), (0, 0, z - 0.014)], [r, r, r - 0.018], tint, "iron", 24)
        m.oval((0, 0, -0.176), (0.134, 0.134, 0.081), BRASS, "brass", 16, 7)
        for i in range(12):
            m.oval(
                (0.255 * cos(tau * i / 12), 0.255 * sin(tau * i / 12), -0.155),
                (0.018, 0.018, 0.018),
                BONE,
                "brass",
                7,
                4,
            )
    else:
        tower = name == "Tower"
        spans = (
            [(-0.509, 0.268), (-0.358, 0.34), (0.42, 0.34), (0.51, 0.302)]
            if tower
            else [(-0.51, 0.018), (-0.37, 0.157), (-0.164, 0.267), (0.22, 0.303), (0.332, 0.278)]
        )
        rings = []
        for y, r in spans:
            face = [(x * r, y, -0.211 + 0.086 * x * x) for x in [i / 6 for i in range(-6, 7)]]
            rings.append(face + [(x, y, z + 0.065) for x, y, z in reversed(face)])
        m.grid(rings, "7291a7" if tower else "2c626a", "iron")
        for s in (-1, 1):
            m.tube([(s * r, h, -0.135) for h, r in spans], 0.029, BRASS, "brass")
            for h, r in spans:
                m.oval((s * r, h, -0.159), (0.029, 0.029, 0.019), BONE, "brass", 7, 4)
        for ring in [rings[0], rings[-1]]:
            m.tube(ring[:13], 0.024, BRASS, "brass")
        m.tube([(0, spans[0][0], -0.214), (0, spans[-1][0], -0.214)], 0.027, IRON, "iron")
        m.oval((0, 0.091, -0.214), (0.104, 0.156, 0.054), BRASS, "brass", 10, 7)
    m.build(name)


def mantle(m, length, width, fringe, cloth, trim=BRASS):
    rows = []
    for i in range(14):
        t = i / 13
        row = []
        for j in range(41):
            u = (j - 20) / 20
            ripple = cos(13 * u + 0.55 * sin(pi * t + 2 * u)) + 0.24 * sin(32 * u + t * 2.1)
            x = u * (0.225 + (width - 0.225) * t**0.7)
            y = 0.01 - t * (
                length - 0.12 * u * u + fringe * t**3 * (0.25 + 0.32 * ripple - 0.18 * cos(39 * u))
            )
            z = 0.21 * t + 0.071 + ripple * (0.019 + 0.024 * t) - u * u * (0.105 + 0.064 * t)
            row.append((x, y, z))
        rows.append(row + [(x, y, z - 0.013) for x, y, z in reversed(row)])
    m.grid(rows, cloth, "cloth")
    for j in (0, 40):
        m.tube([r[j] for r in rows], 0.009, trim, "brass", 6)
    m.tube(rows[-1][:41], 0.011, trim, "brass", 6)
    for x, y, z in rows[-1][2:40:4]:
        m.tube([(x, y, z), (x, y - 0.35 * fringe, z + 0.015)], [0.016, 0.005], trim, "cloth", 5)


def cloak(name, length, width, fringe, tint):
    m = Part()
    mantle(m, length, width, fringe, tint)
    m.oval((0, -0.171, 0.151), (0.082, 0.069, 0.028), BRASS, "brass")
    if name == "Shroud":
        levels = [
            (-0.119, 0.243, 0.124),
            (-0.04, 0.285, 0.14),
            (0.067, 0.321, 0.146),
            (0.089, 0.324, 0.149),
        ]
        profile(m, levels, BONE, "cloth", (0, 0, 0.047), 36, 0.032)
        profile(m, [(0.067, 0.334, 0.158), (0.086, 0.338, 0.16)], BRASS, "brass", (0, 0, 0.047))
    m.build(name)


def crest(name):
    m = Part()
    for s in (-1, 1):
        start = (s * 0.126, 0.167, 0.022)
        m.oval(start, (0.039, 0.042, 0.053), BRASS, "brass")
        if name == "Sentinel":
            for j in range(5):
                m.tube(
                    [
                        start,
                        (s * (0.225 + j * 0.012), 0.319 - 0.021 * j, 0.036 * j),
                        (s * (0.269 + j * 0.006), 0.44 - 0.046 * j, 0.061 + 0.048 * j),
                    ],
                    [0.023, 0.039, 0.002],
                    "a4bdd2",
                    "iron",
                    6,
                    0.61,
                )
        else:
            arm = (s * 0.229, 0.259, 0.068)
            bend = (s * 0.309, 0.396, 0.128)
            m.tube(
                [start, arm, bend, (s * 0.264, 0.525, 0.078)], [0.041, 0.033, 0.019, 0.002], BONE, "bone"
            )
            m.tube([arm, (s * 0.25, 0.379, 0.015)], [0.021, 0.001], BRASS, "brass")
            m.tube([bend, (s * 0.386, 0.458, 0.171)], [0.019, 0.001], BRASS, "brass")
    m.build(name)


if __name__ == "__main__":
    for name in ("Buckler", "Kite", "Tower"):
        shield(name)
    cloak("Shawl", 0.62, 0.32, 0.07, "594674")
    cloak("Cape", 0.82, 0.47, 0.21, "88352c")
    cloak("Shroud", 0.94, 0.44, 0.24, "2d5a5c")
    crest("Sentinel")
    crest("Ranger")
    export("vesture")
