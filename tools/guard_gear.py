"""Wachwaffen, Zauberstäbe und Standestracht. blender -b -t 4 -P tools/guard_gear.py -- --preview"""

from math import cos, sin, pi, tau
from pathlib import Path
import sys
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import Part, export
from vault import Module, segments

from bodies import BRONZE, GARB, HIDE, SILVER
from vesture import BONE, BRASS, DARK, IRON, mantle, profile

JADE = "8bddb6"


def hammer(forge):
    # Die Tiefe des Kopfes und die Höhe des Schlagrings entsprechen der Bahn aus Hammer.
    m = Part()
    z = -1.05 if forge else -0.97
    head = Vector((0, 0, z))
    r = 0.064 if forge else 0.043
    end = 0.38 if forge else 0.285
    m.tube([head, (0, 0, end)], r, HIDE, "leather", 12)
    m.tube([(0, 0, end - 0.065), (0, 0, end)], [r * 1.35, r * 1.15], BRONZE, "brass", 10)
    for i in range(8):
        grip = -0.025 - 0.107 * i
        m.tube([(0, 0, grip), (0, 0, grip - 0.026)], r * 1.15, BRONZE, "brass", 10)
    if forge:
        m.tube([head, (0, 0, -1.5)], [0.24, 0.004], BRASS, "brass", 4)
        core = [(-0.2, 0.27), (-0.035, 0.314), (0.035, 0.314), (0.2, 0.27)]
        rim = [(0.18, 0.29), (0.33, 0.36)]
        face = [(0.33, 0.36), (0.39, 0.34)]
        facets = 6
    else:
        core = [
            (-0.24, 0.18),
            (-0.196, 0.179),
            (-0.158, 0.158),
            (-0.075, 0.14),
            (0, 0.135),
            (0.075, 0.14),
            (0.158, 0.158),
            (0.196, 0.179),
            (0.24, 0.18),
        ]
        rim = [(0.239, 0.188), (0.287, 0.189)]
        face = [(0.286, 0.191), (0.305, 0.168)]
        facets = 16
    profile(m, [(y, a, a) for y, a in core], "372c32" if forge else IRON, "iron", head, facets)
    radius = 0.325 if forge else 0.166
    profile(
        m,
        [(-0.037, radius, radius), (0.037, radius, radius)],
        "883022" if forge else BRONZE,
        "brass",
        head,
        facets,
    )
    for s in (-1, 1):
        for strip, tint, finish in ((rim, BRONZE, "brass"), (face, BRASS if forge else SILVER, "iron")):
            profile(m, sorted((s * y, a, a) for y, a in strip), tint, finish, head, facets)
        if forge:
            # Hier sitzen die beiden separaten Glutflächen.
            m.tube([(s * 0.29, 0, z), (s * 0.37, 0, z)], [0.19, 0.13], BRASS, "brass", 4)
            for i in range(6):
                a = tau * i / 6
                radial = Vector((cos(a), 0, sin(a)))
                m.tube(
                    [
                        head + radial * 0.29 + Vector((0, s * 0.188, 0)),
                        head + radial * 0.36 + Vector((0, s * 0.33, 0)),
                    ],
                    0.016,
                    BRASS,
                    "brass",
                    6,
                )
        else:
            for i in range(8):
                a = tau * i / 8
                radial = Vector((cos(a), 0, sin(a)))
                m.tube(
                    [head + radial * 0.133, head + radial * 0.181 + Vector((0, s * 0.224, 0))],
                    [0.011, 0.017],
                    BRONZE,
                    "brass",
                    5,
                )
                m.oval(
                    head + radial * 0.186 + Vector((0, s * 0.262, 0)),
                    (0.014, 0.014, 0.014),
                    BRASS,
                    "brass",
                    6,
                    4,
                )
                if s > 0:
                    m.tube(
                        [head + radial * 0.149, head + radial * 0.192], [0.033, 0.014], BRASS, "brass", 4
                    )
    m.build("ForgeHammer" if forge else "WardHammer")


def hood(m, tint, trim):
    # Dunkles Futter und die Naht laufen um die freie Öffnung der Revenant-Maske.
    rows = []
    for j in range(-1, 13):
        t = max(0, j) / 12
        h = max(0, (t - 0.643) / 0.427)
        r = 1.015 - 0.779 * h * h * (3 - 2 * h)
        ring = []
        for i in range(32):
            a = tau * i / 32
            f = r * (1 - 0.046 * sin(8 * a + t * 4))
            x = 0.158 * sin(a) * f
            y = 0.204 * cos(a) * f
            z = -0.114 + t * 0.323 - 0.081 * cos(a) * r * (1 - t)
            if j < 0:
                x, y, z = x * 0.604, y * 0.66, z + 0.117
            elif j == 0:
                x, z = x * 0.847, z - 0.003
            ring.append((x, 0.833 + y, z))
        rows.append(ring)
    m.grid(rows[:2], DARK, "cloth", caps=False)
    m.grid(rows[1:3], trim, "brass", caps=False)
    m.grid(rows[2:], tint, "cloth", caps=False)
    m.oval((0, 0.828, 0.19), (0.072, 0.081, 0.058), tint, "cloth")


def archer():
    m = Part()
    hood(m, GARB["Archer"][0], BRONZE)
    rim = Vector((0.32, 0.69, 0.31))
    bottom = Vector((-0.17, 0.041, 0.39))
    axis = (rim - bottom).normalized()
    m.tube([bottom, rim], [0.074, 0.108], HIDE, "leather", 16)
    for t in (0.07, 0.152, 0.832, 0.926, 0.968):
        p = bottom.lerp(rim, t)
        m.tube([p, p + 0.016 * axis], 0.082 + t * 0.036, BRASS if t > 0.91 else BRONZE, "brass", 16)
    m.tube([rim, rim + 0.015 * axis], 0.096, DARK, "leather", 16)
    for i in range(-2, 3):
        start = rim + Vector((0, 0, 0.029 * i))
        shaft = Vector((0.224 + 0.042 * i, 0.298 - 0.036 * i, 0))
        m.tube([start, start + 1.36 * shaft], 0.011, HIDE, "leather", 6)
        m.tube(
            [start + shaft, start + 1.23 * shaft, start + 1.36 * shaft],
            [0.017, 0.043, 0.039],
            BONE,
            "bone",
            4,
            0.36,
        )
    m.build("ArcherGear")
    m = Part()
    x = 0.28
    m.tube([(x, -0.127, -0.84), (x, 0.127, -0.84)], 0.052, HIDE, "leather", 10)
    for s in (-1, 1):
        bend = (x, s * 0.53, -0.75)
        tip = (x, s * 0.88, -0.54)
        m.tube(
            [(x, s * 0.09, -0.84), (x, s * 0.28, -0.831), bend], [0.056, 0.051, 0.042], BRASS, "brass", 10
        )
        m.tube(
            [bend, (x, s * 0.655, -0.693), (x, s * 0.79, -0.593), tip],
            [0.045, 0.039, 0.031, 0.025],
            BONE,
            "bone",
        )
        m.tube([tip, (x, s * 0.95, -0.53), (x, s, -0.59)], [0.032, 0.024, 0.008], BRASS, "brass")
        m.tube([(x, s * 0.098, -0.84), (x, s * 0.147, -0.84)], 0.061, BRONZE, "brass")
    m.build("Bow")
    m = Part()
    for s in (-1, 1):
        m.tube([(0, s * 0.88, 0), (0, 0, 0.5)], 0.012, BONE, "bone", 4)
    m.build("String")
    m = Part()
    m.tube([(0, 0, 0), (0, 0, -0.98)], 0.022, BONE, "bone")
    m.tube([(0, 0, -0.95), (0, 0, -1.21)], [0.077, 0.003], SILVER, "iron", 4, 0.55)
    for s in (-1, 1):
        m.tube([(0, s * 0.011, -0.21), (0, s * 0.043, -0.055)], [0.012, 0.03], BRONZE, "cloth", 4, 0.38)
    m.build("Arrow")


def lancer():
    m = Part()
    pivot = (0, 0, -0.027)
    profile(m, [(0.73, 0.118, 0.098), (0.8, 0.163, 0.134)], SILVER, "iron")
    profile(
        m,
        [(0.889, 0.177, 0.176), (0.932, 0.164, 0.163), (0.994, 0.135, 0.137), (1.047, 0.097, 0.104)],
        IRON,
        "iron",
        pivot,
    )
    profile(
        m,
        [(0.866, 0.189, 0.186), (0.876, 0.198, 0.191), (0.893, 0.19, 0.186), (0.902, 0.174, 0.174)],
        SILVER,
        "iron",
        pivot,
    )
    profile(m, [(1.021, 0.123, 0.126), (1.052, 0.115, 0.119), (1.13, 0.057, 0.078)], BRASS, "brass", pivot)
    for i in range(-4, 5):
        rivet = (sin(0.345 * i) * 0.193, 0.881, -0.027 - cos(0.345 * i) * 0.188)
        m.oval(rivet, (0.011, 0.011, 0.011), BRONZE, "brass", 6, 4)
    for j in range(-2, 3):
        plume = [(0.018 * j, 1.117, 0)]
        for i in range(1, 10):
            a = i * 0.281
            plume.append((0.026 * j, 1.12 + 0.234 * sin(a * 1.8) - 0.023 * abs(j), 0.369 * (1 - cos(a))))
        m.tube(
            plume, [0.046 - 0.004 * i for i in range(10)], "892b22" if j % 2 else "b03420", "cloth", 7, 1.4
        )
    m.build("LancerGear")
    m = Module()
    # Der Griff liegt am linken Handschuh und läuft unter die Schildwölbung.
    m.tube(
        [(0, -0.31, -0.42), (0, -0.31, -0.27), (0, -0.49, -0.27), (0, -0.49, -0.42)], 0.032, HIDE, "leather"
    )
    blue = GARB["Lancer"][0]
    for depth, r, tint, finish in ((-0.38, 0.35, SILVER, "iron"), (-0.416, 0.31, blue, "cloth")):
        count = segments(1.42 * r)
        rows = []
        for z, k in ((depth, 0.96), (depth - 0.019, 1), (depth - 0.064, 0.95)):
            rows.append(
                [
                    (0.08 + r * k * sin(a * tau / count), -0.37 + 1.42 * r * k * cos(a * tau / count), z)
                    for a in range(count)
                ]
            )
        start = len(m.faces)
        m.grid(rows, tint, finish, flip=True)
        m.smooth_mantle(start)
    for i in range(8):
        a = tau * i / 8
        m.oval(
            (0.08 + 0.313 * sin(a), -0.37 + 0.447 * cos(a), -0.446),
            (0.016, 0.016, 0.016),
            BRASS,
            "brass",
            6,
            4,
        )
    m.tube(
        [(0.08, -0.37, -0.48), (0.08, -0.37, -0.548), (0.08, -0.37, -0.616)],
        [0.15, 0.122, 0.018],
        BRASS,
        "brass",
        4,
        1.5,
    )
    m.build("Shield")
    m = Part()
    m.tube([(0, 0, 0.82), (0, 0, -1.54)], [0.051, 0.039], BRONZE, "brass", 12)
    for z in (0.79, 0.14, -0.099, -1.42, -1.485):
        m.tube([(0, 0, z), (0, 0, z - 0.039)], 0.057, BRASS, "brass")
    m.tube([(0, 0, -1.54), (0, 0, -1.73), (0, 0, -2.2)], [0.076, 0.156, 0.001], SILVER, "iron", 4, 0.6)
    m.tube(
        [(0, 0, -1.42), (0.039, -0.14, -1.16), (0.011, -0.28, -0.85)],
        [0.129, 0.09, 0.003],
        blue,
        "cloth",
        4,
        0.45,
    )
    m.build("Lance")


def mage():
    m = Part()
    cloth, plate, trim = GARB["Mage"]
    profile(
        m,
        [(-0.77, 0.49, 0.39), (-0.54, 0.4, 0.32), (0.12, 0.22, 0.18)],
        cloth,
        "cloth",
        sides=40,
        fold=0.09,
    )
    profile(m, [(-0.74, 0.5, 0.4), (-0.70, 0.48, 0.385)], trim, "brass", sides=40, fold=0.09)
    for s in (-1, 1):
        bend = (s * 0.35, 1.04, 0.04)
        m.tube(
            [(s * 0.11, 0.88, 0), (s * 0.261, 0.916, 0.022), bend], [0.105, 0.082, 0.069], trim, "brass", 12
        )
        m.tube(
            [bend, (s * 0.35, 1.156, 0.009), (s * 0.31, 1.239, -0.033), (s * 0.25, 1.29, -0.095)],
            [0.069, 0.048, 0.025, 0.003],
            BONE,
            "bone",
            12,
        )
        m.tube([(s * 0.19, 0.52, 0), (s * 0.38, 0.77, 0)], [0.15, 0.01], plate, "iron")
        m.tube(
            [(s * 0.18, 0.57, -0.122), (s * 0.118, 0.392, -0.201), (0, 0.18, -0.2)],
            [0.032, 0.024, 0.018],
            BRASS,
            "brass",
        )
    m.build("MageGear")
    m = Module()
    crown = (0, 0.82, 0)
    m.tube([(0, -0.75, 0), crown], [0.035, 0.05], DARK, "leather", 12)
    m.tube([(0, 0.72, 0), crown], [0.055, 0.08], BRASS, "brass", 12)
    for y in (-0.72, -0.16, 0.11, 0.39):
        m.tube([(0, y, 0), (0, y + 0.031, 0)], 0.055, BRONZE, "brass", 10)
    for s in (-1, 1):
        tine = (s * 0.17, 0.99, 0)
        m.tube([crown, (s * 0.119, 0.873, 0), tine], [0.063, 0.052, 0.038], BRONZE, "brass")
        m.tube([tine, (s * 0.148, 1.122, 0), (s * 0.085, 1.2, 0)], [0.038, 0.023, 0.002], BRASS, "brass")
    m.build("HellStaff")


def cantor():
    m = Module()
    violet = GARB["Cantor"][1]
    profile(
        m,
        [(-0.812, 0.43, 0.37), (-0.27, 0.32, 0.293), (0.08, 0.217, 0.186)],
        violet,
        "cloth",
        sides=40,
        fold=0.108,
    )
    profile(m, [(-0.794, 0.45, 0.392), (-0.759, 0.438, 0.388)], BRASS, "brass", sides=40, fold=0.108)
    pivot = (0, 0, -0.025)
    profile(
        m,
        [(0.89, 0.18, 0.177), (1.079, 0.211, 0.193), (1.091, 0.208, 0.19), (1.43, 0.01, 0.01)],
        BONE,
        "cloth",
        pivot,
        32,
        0.032,
    )
    profile(m, [(0.875, 0.195, 0.19), (0.91, 0.196, 0.19)], BRASS, "brass", pivot)
    for s in (-1, 1):
        sash = [
            (s * 0.156, 0.602, -0.104),
            (s * 0.121, 0.431, -0.184),
            (s * 0.127, 0.105, -0.179),
            (s * 0.152, -0.655, -0.367),
        ]
        m.tube(sash, [0.056, 0.058, 0.053, 0.079], BRASS, "cloth", 8, 0.28)
        m.tube([sash[-1], (s * 0.152, -0.688, -0.367)], [0.081, 0.078], BRONZE, "brass", 8, 0.28)
        # Der unterbrochene Nimbus sitzt hinter der Mitra.
        center = Vector((0, 0.9, 0.28))

        def ray(a):
            return Vector((s * sin(a), -cos(a), 0))

        steps = segments(0.659) // 2
        ring = [center + ray(0.875 * pi * i / steps) * 0.62 for i in range(steps + 1)]
        m.tube(ring, 0.039, BRASS, "brass")
        for i in (6, 10, 12):
            radial = ray(i * pi / 16)
            at = center + radial * 0.62
            m.tube([at, at + radial * 0.22], [0.065, 0.005], BRASS, "brass")
            m.oval(at, (0.059, 0.059, 0.059), BRONZE, "brass", 8, 5)
    m.build("CantorGear")
    m = Module()
    m.tube([(0, 0, 0), (0, -0.38, -0.2)], [0.125, 0.22], violet, "cloth", 16)
    m.tube([(0, -0.33, -0.18), (0, -0.37, -0.2)], [0.215, 0.227], BRASS, "brass", 16)
    m.build("Cuff")
    m = Part()
    m.tube(
        [
            (0.07, -0.69, 0),
            (0, 0, 0),
            (-0.1, 0.9, 0),
            (-0.155, 1.043, 0),
            (-0.27, 1.12, 0),
            (-0.45, 1.12, 0),
        ],
        [0.039, 0.044, 0.059, 0.063, 0.065, 0.068],
        BRASS,
        "brass",
        12,
    )
    # Der Klöppel ragt unter den geschwungenen Schlagring.
    bell = (-0.45, 0, 0)
    profile(
        m,
        [(0.862, 0.16, 0.16), (0.92, 0.125, 0.125), (1.053, 0.104, 0.104), (1.12, 0.069, 0.069)],
        BRONZE,
        "brass",
        bell,
    )
    profile(m, [(0.81, 0.21, 0.21), (0.829, 0.212, 0.212), (0.882, 0.145, 0.145)], BRASS, "brass", bell)
    m.oval((-0.45, 0.764, 0), (0.055, 0.078, 0.055), IRON, "iron")
    m.build("BellStaff")


def stalker():
    m = Part()
    hood(m, GARB["Stalker"][0], SILVER)
    for s in (-1, 1):
        beam = []
        for j in range(9):
            t = j / 8
            p = Vector((s * (0.111 + 0.54 * sin(t * pi * 0.71)), 0.92 + 0.49 * t * t, -0.165 * t))
            beam.append(p)
            if j in (3, 5, 7):
                m.tube(
                    [p, p + Vector((s * 0.092, 0.086, 0.055)), p + Vector((s * 0.121, 0.189, 0.083))],
                    [0.038, 0.024, 0.002],
                    JADE,
                    "bone",
                )
        m.tube(beam, [0.077 - 0.009 * j for j in range(9)], BONE, "bone", 10)
    m.build("StalkerGear")
    m = Part()
    profile(m, [(-0.22, 0.01, 0.01), (0, 0.22, 0.18)], GARB["Stalker"][0], "eye", sides=8)
    profile(m, [(0, 0.22, 0.18), (0.28, 0.01, 0.01)], JADE, "eye", sides=8)
    for i in range(4):
        axis = Vector((cos(i * pi / 2), 0, sin(i * pi / 2)))
        m.tube([axis * 0.174, axis * 0.42], [0.094, 0.005], JADE, "eye", 4, 0.6)
    m.build("Crystal")
    m = Part()
    for i in (-1, 0, 1):
        knuckle = (i * 0.081, -0.41, -0.27)
        bend = (i * 0.135, -0.65, -0.4)
        m.tube([knuckle, (i * 0.109, -0.571, -0.323), bend], [0.059, 0.054, 0.044], BONE, "bone")
        m.tube(
            [bend, (i * 0.135, -0.714, -0.511), (i * 0.135, -0.73, -0.63)],
            [0.046, 0.031, 0.002],
            JADE,
            "bone",
        )
    m.build("Claws")


if __name__ == "__main__":
    eye = Part()
    eye.oval((0, 0, 0), (0.5, 0.5, 0.5), "ff9c45", "eye", 10, 7)
    eye.build("Eye")
    coal = Part()
    profile(
        coal,
        [(-0.5, 0.04, 0.04), (-0.135, 0.5, 0.48), (0.26, 0.36, 0.33), (0.5, 0.023, 0.023)],
        "ff722c",
        "eye",
        sides=6,
    )
    coal.build("Ember")
    hammer(False)
    hammer(True)
    for name, equip in (
        ("Archer", archer),
        ("Lancer", lancer),
        ("Mage", mage),
        ("Cantor", cantor),
        ("Stalker", stalker),
    ):
        equip()
        cloak = Part()
        cloth, _, trim = GARB[name]
        mantle(cloak, 0.83 if name in ("Archer", "Stalker") else 1.13, 0.34, 0.225, cloth, trim)
        cloak.build(name + "Mantle")
    export("guard_gear")
