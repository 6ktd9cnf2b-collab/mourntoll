"""Blender 5.3 · Holzstege, befestigtes Ufer und eine geklinkerte Fähre."""

from math import sin, cos, pi, tau
from pathlib import Path
import sys
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import Part, export

OAK, WOOD, ROCK = "71402b", "ad754a", "867875"
COPPER, IRON = "c6824a", "494456"


def bridge():
    part = Part()
    for i in range(-13, 14):
        x = i*0.3
        part.box((x, -0.047, 0.035*sin(i*3.1)), (0.289, 0.12, 2.67),
                 ("ad7450", "996d41", "935c38", "a6734c")[i%4], bevel=0.016)
        for z in (-0.96, 0.96):
            part.tube([(x, 0.013, z), (x, 0.029, z)], [0.031, 0.025], IRON, "iron", 6)
    for z in (-1.35, 1.35):
        part.box((0, -0.14, z), (7.41, 0.35, 0.23), OAK)
        for i in range(-2, 3):
            x = i*1.31
            part.tube([(x, -0.54, z), (x, 0.72, z)], [0.14, 0.114], OAK, "leather")
            part.tube([(x, 0.65, z), (x, 0.72, z), (x, 0.77, z)],
                      [0.14, 0.14, 0.094], COPPER, "brass")
            if i < 2:
                part.box((x+0.655, 0.57, z), (1.34, 0.126, 0.14), WOOD)
                for side in (-1, 1):
                    part.box((x+0.655, 0.3, z), (1.32, 0.058, 0.068), OAK,
                             rotation=Matrix.Rotation(side*0.39, 3, 'Z'))
    part.build("Bridge")


def quay():
    quay = Part()
    for i in range(-10, 11):
        x = i*0.51
        quay.box((x, -0.15, 0), (0.5, 0.73, 0.49), ROCK, "bone", bevel=0.024)
        quay.box((x, 0.218, 0), (0.5, 0.084, 0.54), "a89a90", "bone")
        if i%4 == 2:
            quay.box((x, 0.008, -0.45), (0.18, 0.022, 0.18), COPPER, "brass",
                     Matrix.Rotation(pi/4, 3, 'Y'))
        if i%4 == 0:
            quay.tube([(x, -0.65, 0.33), (x, 0.76, 0.33)], [0.186, 0.164], OAK, "leather", 10)
            for y in (0.19, 0.61):
                quay.tube([(x, y, 0.33), (x, y+0.11, 0.33)], 0.19, COPPER, "brass", 10)
    quay.build("Quay")
    rope = Part()
    rope.tube([(i*0.17, -sin(i*pi/12)*0.31, 0) for i in range(13)], 0.027, "cc9657", "leather")
    rope.build("Hawser")
    steps = Part()
    for i in range(7):
        steps.box((0, 0.237+i*0.013, 0.138*i), (1.09, 0.08, 0.131), WOOD)
    for x in (-0.42, 0.42):
        steps.box((x, 0.212, 0.41), (0.08, 0.091, 0.91), OAK, rotation=Matrix.Rotation(-0.094, 3, 'X'))
    steps.build("Gangway")
    for mill in (True, False):
        apron = Part()
        for i in range(24):
            turn = Matrix.Rotation(i*tau/24, 3, 'Y')
            apron.box(turn @ Vector((2.34, 0, 0)), (0.148, 0.012, 0.59), COPPER, "brass", turn)
            if i%2:
                radius = 1.75 if mill else 1.63+0.42*cos(i*pi/3)
                apron.box(turn @ Vector((radius, 0, 0)), (0.35, 0.015, 0.35), "aba092", "bone",
                          turn @ Matrix.Rotation(0.24 if mill else pi/4, 3, 'Y'))
        apron.build("Paddles" if mill else "Rosette")
    leaf, chip = Part(), Part()
    leaf.oval((0, 0, 0), (0.086, 0.009, 0.041), "fff3ea", "bone", 6, 4)
    leaf.build("Leaf")
    chip.tube([(-0.126, 0, 0), (0.04, 0, 0), (0.13, 0.026, 0.025)],
              [0.012, 0.009, 0.004], "f9ede2", "leather", 4)
    chip.build("Shaving")


def ferry():
    hull, lights = Part(), Part()
    # Querschnitte vom Heck zum Bug. Die Außenplanken überlappen sich am oberen Rand.
    def station(i, t, side):
        u = i/12
        rise = u*u
        width = (0.74-0.67*rise)*(0.55+0.45*t)
        return Vector((u*(2.03+0.17*t), -0.19+0.46*rise+0.55*t, side*width))

    def strip(t, s, depth, width, tint, kind):
        sections = []
        for i in range(-12, 13):
            p = station(i, t, s)
            sections.append([p+Vector((0, y, z)) for y, z in
                             [(0, -width), (0, width), (depth, width), (depth, -width)]])
        hull.grid(sections, tint, kind)

    for s in (-1, 1):
        for j in range(4):
            strip(j/4, s, 0.15, 0.059, (OAK, "945c3c", "a3663b", WOOD)[j], "leather")
        strip(1, s, 0.06, 0.074, COPPER, "brass")
        for i in range(-9, 10, 3):
            hull.tube([station(i, 0, s)*Vector((1, 1, 0.73)), station(i, 0.91, s)*Vector((1, 1, 0.86))],
                      0.04, OAK, "leather", 5)
    floor = []
    for i in range(-12, 13):
        a, b = station(i, 0, -1), station(i, 0, 1)
        floor.append([a, b, b+Vector((0, 0.089, 0)), a+Vector((0, 0.089, 0))])
    hull.grid(floor, "75442b", "leather")
    for x in (-1, 0, 1):
        hull.box((x, 0.229+0.066*x*x, 0), (0.27, 0.076, 1.35-0.27*x*x), WOOD)
    for s in (-1, 1):
        hull.tube([(s*2.03, 0.24, 0), (s*2.19, 0.83, 0), (s*2.17, 0.96, 0)],
                  [0.09, 0.129, 0.046], OAK, "leather")
        x = s*1.95
        hull.tube([(x, 0.31, 0), (x, 1.03, 0)], [0.102, 0.067], OAK, "leather")
        hull.tube([(x, 0.962, 0), (x, 1.03, 0)], [0.093, 0.163], COPPER, "brass")
        lights.tube([(x, 1.027, 0), (x, 1.36, 0)], [0.126, 0.154], "ffffff", "eye", 6)
        hull.tube([(x, 1.36, 0), (x, 1.575, 0)], [0.19, 0.021], IRON, "iron")
        for j in range(4):
            a = j*pi/2
            hull.tube([(x+r*cos(a), h, r*sin(a)) for h, r in [(1.018, 0.129), (1.367, 0.156)]],
                      0.013, COPPER, "brass", 5)
    hull.build("Hull")
    lights.build("CabinLights")


if __name__ == "__main__":
    bridge()
    quay()
    ferry()
    export("waterfront")
