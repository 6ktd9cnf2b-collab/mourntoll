"""Kleidung und Werkzeuge der Dorfbewohner. blender -b -t 4 -P tools/residents.py -- --preview"""

from math import cos, sin, tau
from pathlib import Path
import sys
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import Part, export

from vesture import profile, BRASS, DARK

LEATHER = "6a3926"
SKIN = "ca885f"
WOOL = "e0cba6"
ROLE = {"Smith": "514642", "Merchant": "a93649", "Elder": "495873", "Miller": "537c69", "Sexton": "705057"}
STAFF = Vector((0.39, 0, 0.439))


def sleeve(m, role, s, width, tint):
    shoulder = Vector((s * width, 1.343, 0))
    elbow = Vector((s * (width + 0.072), 1.053, 0.045))
    palm = Vector((s * 0.106, 0.942, 0.26))
    if s == 1 and role in ("Elder", "Sexton"):
        elbow.z = 0.126
        palm = STAFF + Vector((0, 1.08, 0))
    if role == "Smith":
        palm = Vector((-0.385, 1.21, 0.295) if s < 0 else (0.246, 0.794, 0.124))
    if role == "Smith":
        tint = "918176"
    m.oval(shoulder, (0.092, 0.096, 0.089), tint, "cloth")
    m.tube([shoulder, shoulder.lerp(elbow, 0.45), elbow], [0.09, 0.096, 0.077], tint, "cloth", 12)
    if role == "Smith":
        rolled = [shoulder.lerp(elbow, t) for t in (0.56, 0.62, 0.76, 0.79)]
        m.tube(rolled, [0.092, 0.105, 0.103, 0.092], "b5a590", "cloth", 12)
    m.oval(elbow, (0.081, 0.077, 0.081), tint, "cloth")
    m.tube(
        [elbow, elbow.lerp(palm, 0.42), palm],
        [0.081, 0.074, 0.042],
        SKIN if role == "Smith" else tint,
        "skin" if role == "Smith" else "cloth",
        12,
    )
    m.tube([elbow.lerp(palm, k) for k in (0.62, 0.83)], [0.074, 0.058], LEATHER, "leather")
    m.tube([elbow.lerp(palm, k) for k in (0.76, 0.79)], [0.067, 0.065], BRASS, "brass")
    m.oval(palm, (0.049, 0.067, 0.054), SKIN)
    for i in range(4):
        offset = palm + Vector((-0.019 * s, 0.042 - 0.027 * i, 0.037))
        m.oval(offset, (0.046, 0.016, 0.027), SKIN, "skin", 8, 5)
    m.oval(palm + Vector((-0.042 * s, 0.03, 0.021)), (0.025, 0.037, 0.026), SKIN, "skin", 8, 5)


def dress(m, role):
    tint = ROLE[role]
    smith = role == "Smith"
    waist = 0.192 if smith else 0.149
    width = 0.232 if smith else 0.201
    for s in (-1, 1):
        p = Vector((s * (0.166 if smith else 0.12), 0, 0.052 * s))
        m.oval(p + Vector((0, 0.064, 0.043)), (0.084, 0.064, 0.159), DARK, "leather")
        profile(
            m, [(0, 0.086, 0.158), (0.026, 0.085, 0.157)], DARK, "leather", p + Vector((0, 0, 0.043)), 12
        )
        if smith:
            profile(
                m,
                [(0.05, 0.072, 0.097), (0.19, 0.069, 0.073), (0.349, 0.099, 0.098), (0.426, 0.096, 0.101)],
                LEATHER,
                "leather",
                p,
            )
            m.tube([p + Vector((0, 0.375, 0)), p + Vector((0, 0.44, 0))], 0.109, DARK, "leather")
            m.tube([p + Vector((0, 0.412, 0)), (0.102 * s, 0.881, 0)], [0.085, 0.129], "33303c", "cloth")
        sleeve(m, role, s, width, tint)
    hem = (0.64, 0.24, 0.175) if smith else (0.087, 0.334, 0.256)
    profile(
        m,
        [
            hem,
            (0.75, 0.215, 0.169),
            (0.958, waist, 0.131),
            (1.103, waist + 0.013, 0.139),
            (1.28, width, 0.168),
            (1.393, width, 0.142),
            (1.474, 0.102, 0.093),
        ],
        tint,
        "cloth",
        sides=40,
        fold=0.074,
    )
    profile(m, [(0.895, waist + 0.033, 0.155), (0.989, waist + 0.029, 0.153)], LEATHER, "leather")
    m.box((0, 0.941, 0.164), (0.116, 0.069, 0.024), BRASS, "brass")
    m.box((0, 0.941, 0.178), (0.082, 0.043, 0.009), DARK, "leather")
    profile(
        m, [(1.403, 0.081, 0.084), (1.472, 0.064, 0.061), (1.55, 0.058, 0.068)], SKIN, "skin", (0, 0, 0.014)
    )
    if role in ("Smith", "Merchant", "Miller"):
        profile(
            m,
            [
                (0.535 if smith else 0.304, 0.18, 0.087 if smith else 0.124),
                (0.745, 0.173, 0.068),
                (0.911, 0.141, 0.029),
            ],
            LEATHER if smith else WOOL,
            "leather",
            (0, 0, 0.143),
            32,
            0.072,
        )
    if smith:
        profile(
            m,
            [(0.963, 0.161, 0.026), (1.109, 0.153, 0.037), (1.289, 0.126, 0.055)],
            LEATHER,
            "leather",
            (0, 0, 0.15),
        )
        for s in (-1, 1):
            stud = (0.09 * s, 1.264, 0.185)
            m.tube([(0.136 * s, 1.45, 0.017), (0.129 * s, 1.394, 0.138), stud], 0.021, LEATHER, "leather")
            m.oval(stud, (0.023, 0.024, 0.021), BRASS, "brass", 8, 5)
    else:
        tone = {"Merchant": "204941", "Elder": "253047", "Sexton": "4e3546", "Miller": "375842"}[role]
        profile(
            m,
            [(1.288, 0.314, 0.2), (1.37, 0.308, 0.181), (1.448, 0.195, 0.162), (1.485, 0.121, 0.11)],
            tone,
            "cloth",
            sides=40,
            fold=0.047,
        )
        m.oval((-0.106, 1.35, 0.174), (0.042, 0.044, 0.022), BRASS, "brass")


def spade(m):
    m.tube([STAFF + Vector((0, 0.18, 0)), STAFF + Vector((0, 1.53, 0))], 0.029, LEATHER, "leather")
    m.tube([STAFF + Vector((x, 1.53, 0)) for x in (-0.11, 0.11)], 0.033, DARK, "leather")
    profile(
        m,
        [(0, 0.026, 0.008), (0.09, 0.119, 0.022), (0.247, 0.126, 0.034), (0.26, 0.119, 0.031)],
        "8291a8",
        "iron",
        STAFF,
        12,
    )
    m.tube([STAFF + Vector((0, y, 0)) for y in (0.16, 0.365)], [0.048, 0.033], "687285", "iron")
    for i in range(3):
        at = Vector((-0.148 + 0.058 * i, 0.945, 0.151 + 0.024 * i))
        loop = [at + Vector((0.025 * cos(a), 0.033 * sin(a), 0)) for a in (j * tau / 10 for j in range(11))]
        m.tube(loop, 0.0086, BRASS, "brass", 6)
        end = at + Vector((0, -0.139 - 0.011 * i, 0))
        m.tube([loop[8], end], 0.009, BRASS, "brass", 6)
        for h in (0.015, 0.034):
            m.box(end + Vector((0.012, h, 0)), (0.034, 0.012, 0.014), BRASS, "brass", bevel=0)


def sheaf(m):
    center = Vector((0, 0.974, 0.264))
    for j in range(11):
        ray = Vector(((j - 5) * 0.056, 0.34 + 0.04 * sin(j * 3.63), 0.062 * cos(j * 2.4)))
        m.tube([center - 0.51 * ray, center + ray], [0.012, 0.006], "c4954f", "cloth", 6)
        for i in range(6):
            ear = center + ray * (0.8 + i * 0.058)
            m.tube([ear, ear + Vector((0.02 * (-1) ** i, 0.036, 0))], [0.013, 0.003], "ebc36c", "cloth", 6)
    m.tube([center + Vector((0, y, 0)) for y in (-0.039, 0.016)], [0.077, 0.068], LEATHER, "leather")


for role in ROLE:
    m = Part()
    dress(m, role)
    if role == "Miller":
        sheaf(m)
    elif role == "Sexton":
        spade(m)
    elif role == "Elder":
        m.tube([STAFF, STAFF + Vector((0, 1.348, 0))], [0.038, 0.029], DARK, "leather")
        for y in [0.012, 0.134, 1.234, 1.293]:
            m.tube([STAFF + Vector((0, y, 0)), STAFF + Vector((0, y + 0.024, 0))], 0.044, BRASS, "brass")
    m.build(role + "Body", occlusion=0.34 if role in ("Smith", "Merchant", "Elder") else 0)

hat = Part()
profile(
    hat,
    [
        (0.207, 0.193, 0.208),
        (0.218, 0.213, 0.211),
        (0.233, 0.117, 0.12),
        (0.317, 0.099, 0.113),
        (0.332, 0.073, 0.092),
    ],
    LEATHER,
    "leather",
    sides=32,
)
profile(hat, [(0.23, 0.126, 0.129), (0.262, 0.119, 0.124)], DARK, "leather", sides=32)
profile(hat, [(0.235, 0.129, 0.132), (0.243, 0.127, 0.134)], BRASS, "brass", sides=32)
hat.build("ElderHat")
export("residents")
