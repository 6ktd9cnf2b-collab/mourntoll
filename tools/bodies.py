"""Gelenkte Unterkleidung und Harnischteile. blender -b -t 4 -P tools/bodies.py -- --preview"""

from math import cos, sin
from pathlib import Path
import sys
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import Part, export

from vesture import profile, BRASS, IRON

HIDE = "523527"
DARK = "281c1b"
SILVER = "b9c9d1"
BRONZE = "a87543"
# Wams, Platten und Beschläge. Die ersten drei tragen ihre Kürasse aus Wardrobe.
GARB = {
    "Hero": ("21464a", IRON, BRASS),
    "Warden": ("5b2920", "535b64", BRONZE),
    "Boss": ("581c1e", "372c32", BRASS),
    "Archer": ("795239", "604838", BRASS),
    "Lancer": ("354f77", IRON, SILVER),
    "Mage": ("7a1723", "372437", BRONZE),
    "Cantor": ("3c244e", "593859", BRASS),
    "Stalker": ("285445", "213930", "8bddb6"),
}


def legs():
    m = Part()
    profile(
        m,
        [
            (-0.416, 0.075, 0.09),
            (-0.34, 0.079, 0.102),
            (-0.16, 0.112, 0.115),
            (-0.05, 0.108, 0.122),
            (0.048, 0.084, 0.08),
        ],
        HIDE,
        "leather",
        sides=16,
    )
    for i in range(3):
        y, r = -0.24 - 0.048 * i, 0.105 - 0.007 * i
        profile(m, [(y, r, 0.111), (y + 0.016, r + 0.002, 0.112)], DARK, "leather", sides=16)
    m.oval((0, -0.407, -0.078), (0.092, 0.107, 0.081), IRON, "iron", 14, 7)
    m.tube(
        [(0, -0.378, -0.144), (0, -0.411, -0.172), (0, -0.463, -0.131)],
        [0.032, 0.043, 0.012],
        BRASS,
        "brass",
        4,
        0.37,
    )
    for side in (-1, 1):
        m.oval((side * 0.086, -0.413, -0.07), (0.014, 0.028, 0.026), BRONZE, "brass", 8, 5)
    m.build("Thigh")

    m = Part()
    m.tube(
        [(0, -y, y * 0.17) for y in (0, 0.11, 0.19, 0.32, 0.42)],
        [0.069, 0.102, 0.094, 0.065, 0.076],
        HIDE,
        "leather",
        16,
    )
    # Der Mittelgrat führt von der Kniekachel zum schmalen Spann.
    m.oval((0, -0.2, -0.038), (0.076, 0.15, 0.046), IRON, "iron")
    m.tube(
        [(0, -0.073, -0.064), (0, -0.175, -0.082), (0, -0.331, -0.05)],
        [0.006, 0.014, 0.004],
        SILVER,
        "iron",
        4,
    )
    for y, r in ((0.09, 0.105), (0.165, 0.102), (0.31, 0.075)):
        m.tube([(0, -y, y * 0.17), (0, -y - 0.027, y * 0.17)], r, DARK, "leather", 16)
        m.box((0.58 * r, -y - 0.014, y * 0.17 - 0.8 * r), (0.022, 0.035, 0.025), BRONZE, "brass")
    m.build("Boot")

    m = Part()
    m.oval((0, 0, -0.085), (0.086, 0.064, 0.165), HIDE, "leather")
    for j in range(3):
        m.oval(
            (0, 0.006 - 0.009 * j, -0.124 - 0.034 * j),
            (0.087 - 0.003 * j, 0.059 - 0.004 * j, 0.073),
            IRON,
            "iron",
            12,
            6,
        )
    # Die Auflagepunkte an Zehe und Ferse verwendet Gait auch beim Abrollen.
    profile(
        m,
        [(-0.068, 0.083, 0.158), (-0.051, 0.088, 0.161), (-0.042, 0.084, 0.154)],
        DARK,
        "leather",
        (0, 0, -0.1),
        16,
    )
    m.build("Foot")


def cuirass(m, plate, trim):
    profile(
        m,
        [
            (0.085, 0.18, 0.139),
            (0.16, 0.175, 0.149),
            (0.35, 0.228, 0.183),
            (0.435, 0.254, 0.196),
            (0.53, 0.252, 0.154),
            (0.59, 0.225, 0.123),
            (0.645, 0.114, 0.088),
        ],
        plate,
        "iron",
    )
    for i in range(3):
        y, r = 0.16 + 0.064 * i, 0.193 + 0.013 * i
        profile(m, [(y, r, 0.84 * r), (y + 0.07, r + 0.014, 0.85 * r + 0.01)], plate, "iron", sides=16)
        profile(m, [(y - 0.01, r, 0.84 * r), (y, r + 0.004, 0.86 * r)], BRONZE, "brass", sides=16)
    for s in (-1, 1):
        m.tube(
            [(s * 0.174, 0.529, -0.112), (s * 0.117, 0.427, -0.176), (0, 0.34, -0.186)],
            [0.017, 0.012, 0.007],
            trim,
            "brass",
            6,
        )
        for j in range(3):
            m.oval(
                (s * 0.128, 0.179 + j * 0.064, -0.127 - j * 0.016),
                (0.012, 0.012, 0.012),
                trim,
                "brass",
                6,
                4,
            )
    m.oval((0, 0.825, -0.022), (0.136, 0.15, 0.13), DARK, "leather")


def body(name, cloth, plate, trim):
    m = Part()
    profile(
        m,
        [
            (-0.181, 0.257, 0.168),
            (-0.146, 0.255, 0.172),
            (0, 0.208, 0.157),
            (0.135, 0.169, 0.128),
            (0.41, 0.208, 0.142),
            (0.53, 0.21, 0.116),
        ],
        cloth,
        "cloth",
        sides=32,
        fold=0.085,
    )
    if name not in ("Hero", "Warden", "Boss"):
        cuirass(m, plate, trim)
    for s in (-1, 1):
        m.oval((s * 0.168, -0.07, -0.103), (0.082, 0.114, 0.046), plate, "iron", 10, 6)
        for j in range(3):
            m.oval((s * 0.168, -0.13 + 0.055 * j, -0.145), (0.013, 0.013, 0.011), trim, "brass", 6, 4)
    profile(m, [(0.035, 0.217, 0.177), (0.134, 0.19, 0.156)], HIDE, "leather")
    for i in range(-5, 6):
        a = i * 0.27
        m.oval((0.204 * sin(a), 0.084, -0.169 * cos(a)), (0.012, 0.012, 0.012), trim, "brass", 6, 4)
    m.box((0, 0.085, -0.177), (0.119, 0.093, 0.027), trim, "brass")
    m.box((0, 0.085, -0.192), (0.086, 0.066, 0.015), DARK, "leather")
    m.tube([(-0.051, 0.085, -0.201), (0.028, 0.085, -0.201)], 0.008, trim, "brass", 6)
    # Die weiche Tasche zieht über dem Beschlag zur Gürtelschlaufe ein.
    profile(
        m,
        [
            (-0.068, 0.038, 0.045),
            (-0.042, 0.076, 0.081),
            (0.046, 0.079, 0.087),
            (0.073, 0.061, 0.071),
            (0.118, 0.042, 0.053),
        ],
        HIDE,
        "leather",
        (-0.222, 0, 0),
        12,
    )
    m.box((-0.271, 0.071, 0), (0.049, 0.082, 0.134), "724936", "leather", bevel=0.021)
    m.oval((-0.301, 0.039, 0), (0.013, 0.026, 0.032), trim, "brass", 8, 6)
    profile(m, [(0.55, 0.092, 0.092), (0.805, 0.063, 0.063)], DARK, "leather", sides=12)
    profile(
        m,
        [
            (0.54, 0.185, 0.135),
            (0.58, 0.165, 0.139),
            (0.609, 0.146, 0.139),
            (0.622, 0.157, 0.148),
            (0.639, 0.144, 0.139),
            (0.652, 0.132, 0.132),
            (0.683, 0.107, 0.112),
        ],
        cloth,
        "cloth",
        sides=32,
        fold=0.047,
    )
    m.oval((0.075, 0.622, -0.128), (0.024, 0.024, 0.012), trim, "brass", 10, 5)
    m.oval((0.075, 0.622, -0.139), (0.012, 0.012, 0.012), BRONZE, "brass", 8, 5)
    m.build(name + "Body")


def glove(m, grip, s, depth):
    # Die Fingerschienen schließen sich um den Griffpunkt der Waffenanimation.
    m.oval(grip, (0.069, 0.065, depth), HIDE, "leather", 12, 7)
    for i in range(4):
        x = 0.03 * (i - 1.5)
        joints = [
            Vector(grip) + Vector((x, y, z * depth))
            for y, z in (
                (0.054, 0.42),
                (0.063 - abs(x) * 0.3, -0.3),
                (0.033, -0.924),
                (-0.045, -0.782),
                (-0.059, -0.192),
            )
        ]
        m.tube(joints[:3], [0.012, 0.018, 0.016], SILVER, "iron", 6)
        m.tube(joints[2:], [0.016, 0.015, 0.011], IRON, "iron", 6)
    m.tube(
        [
            Vector(grip) + Vector((x * s, y, z * depth))
            for x, y, z in ((-0.047, 0.029, 0.49), (-0.066, -0.038, -0.204), (-0.023, -0.061, -0.604))
        ],
        [0.03, 0.026, 0.02],
        IRON,
        "iron",
    )


def fist(s, name):
    # X verläuft durch die Griffwicklung, +Z führt zurück zum Handgelenk.
    # Der Raum zwischen Handballen und Fingerspitzen bleibt für den Schaft frei.
    m = Part()
    m.oval((0, 0, 0.065), (0.068, 0.059, 0.035), HIDE, "leather")
    m.oval((0, 0.04, 0.045), (0.068, 0.033, 0.043), IRON, "iron")
    for i in range(4):
        x = (1.5 - i) * 0.032 * s
        knuckle = (x, 0.057, 0.026)
        middle = (x, 0.051, -0.037)
        tip = (x, -0.027, -0.055)
        m.tube([(x, 0.05, 0.052), knuckle, (x, 0.063, -0.011), middle],
               [0.015, 0.019, 0.018, 0.016], SILVER, "iron")
        m.tube([middle, (x, 0.017, -0.061), tip, (x, -0.053, -0.02 + i * 0.005)],
               [0.016, 0.018, 0.015, 0.013], IRON, "iron")
    m.tube([(-s * 0.04, 0, 0.065), (-s * 0.058, -0.048, 0.04),
            (-s * 0.04, -0.065, -0.016), (-s * 0.005, -0.052, -0.05)],
           [0.028, 0.026, 0.023, 0.018], IRON, "iron")
    m.build(name)


def sleeve(s, title):
    # Der Abstand Schulter – Ellenbogen bzw. Ellenbogen – Griff ist jeweils eine Einheit.
    m = Part()
    m.tube([(0, 0, 0), (0, 0, -1)], [0.089, 0.063], HIDE, "leather", 12)
    m.oval((0, 0, -1), (0.078, 0.078, 0.2), DARK, "leather")
    m.oval((s * 0.078, 0, -0.938), (0.012, 0.027, 0.063), BRASS, "brass", 8, 5)
    for i in range(3):
        r, z = 0.096 - i * 0.006, -0.28 - i * 0.114
        m.tube([(0, 0, z), (0, 0, z - 0.127)], [r, r - 0.004], IRON, "iron", 12)
        m.tube([(0, 0, z), (0, 0, z - 0.024)], r + 0.005, BRASS, "brass", 12)
    m.build(title + "Sleeve")
    m = Part()
    m.tube(
        [(0, 0, z) for z in (0.17, -0.043, -0.198, -0.68, -0.8)],
        [0.053, 0.078, 0.089, 0.057, 0.052],
        IRON,
        "iron",
        12,
    )
    for j in range(3):
        z = -0.45 - 0.104 * j
        m.tube(
            [(0, 0, z), (0, 0, z - 0.045)],
            0.079,
            BRASS if j == 1 else DARK,
            "brass" if j == 1 else "leather",
            12,
        )
    m.oval((0, 0, -0.785), (0.052, 0.052, 0.11), DARK, "leather")
    m.build(title + "Gauntlet")
    if s < 0:
        fist(s, "RightFist")
    else:
        fist(s, "LeftGrip")
        # Ohne Schaft liegen die Fingerspitzen an der Innenhand.
        m = Part()
        glove(m, (0, 0, 0), s, 0.072)
        m.build("LeftFist")


def arm(name, s, title, plate, trim):
    m = Part()
    m.oval((0, 0, 0), (0.129, 0.117, 0.129), plate, "iron")
    for i in range(3):
        y, r = -0.04 - 0.063 * i, 0.129 * (1 - i * 0.075)
        profile(m, [(y, r, 0.86 * r), (y + 0.061, r - 0.008, 0.84 * r)], plate, "iron", sides=12)
        profile(
            m, [(y - 0.007, r + 0.005, 0.88 * r), (y + 0.005, r + 0.005, 0.88 * r)], trim, "brass", sides=12
        )
    if name == "Archer":
        if s < 0:
            grip = Vector((0.28, 0, -0.84))
            m.tube([(0, 0, 0), grip], [0.093, 0.063], plate, "leather", 12)
            m.tube([grip * 0.65, grip * 0.9], [0.086, 0.071], BRONZE, "brass", 12)
            glove(m, grip, s, 0.088)
        else:
            m.tube([(0, 0, 0), (0.06, -0.15, -0.31)], [0.12, 0.09], DARK, "leather", 12)
    else:
        elbow = Vector((0, -0.312, -0.024))
        grip = Vector((0, -0.39, -0.27))
        m.tube([(0, 0, 0), elbow], [0.106, 0.082], HIDE, "leather", 12)
        m.oval(elbow, (0.087, 0.088, 0.09), IRON, "iron")
        m.tube([elbow, grip], [0.097, 0.062], IRON, "iron", 12)
        m.tube([elbow.lerp(grip, 0.6), elbow.lerp(grip, 0.75)], [0.08, 0.075], trim, "brass", 12)
        glove(m, grip, s, 0.08)
    m.build(name + title)


def bracer():
    m = Part()
    m.tube([(0, 0, 0), (0, 0, -1)], [0.105, 0.085], GARB["Archer"][1], "leather", 12)
    for i in range(3):
        z = -0.2 - i * 0.26
        m.tube([(0, 0, z), (0, 0, z - 0.09)], [0.107 - i * 0.005, 0.104 - i * 0.005], BRASS, "brass", 12)
    glove(m, (0, 0, -1), 1, 0.123)
    m.build("Bracer")


if __name__ == "__main__":
    legs()
    bracer()
    for name, palette in GARB.items():
        body(name, *palette)
    for side, title in ((-1, "Right"), (1, "Left")):
        sleeve(side, title)
        for name, (cloth, plate, trim) in GARB.items():
            if name not in ("Hero", "Warden", "Boss"):
                arm(name, side, title, plate, trim)
    export("bodies")
