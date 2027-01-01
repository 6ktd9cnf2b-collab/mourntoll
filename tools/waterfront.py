"""Blender 5.3 · Holzstege, befestigtes Ufer und eine geklinkerte Fähre."""

from math import sin, cos, pi
from pathlib import Path
import sys
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import Part, export
from figureheads import owl, stag
from inlays import mill_wheel, rose
from vault import Module, rotate, GOLD, SIDES

OAK, WOOD, ROCK = "71402b", "ad754a", "867875"
COPPER, IRON = "c6824a", "494456"


def planks(part):
    for i in range(-13, 14):
        x = i*0.3
        # Die Fugen wechseln in der Breite. Dunkles Hirnholz und kurze
        # Trocknungsrisse unterbrechen die langen, ausgetretenen Bohlen.
        height = 0.009 + 0.003*sin(i*1.93)
        length = 2.61 + 0.097*cos(i*2.7)
        tint = ("986544", "896342", "70442d", "805034", "926045")[(3*i+i//3)%5]
        part.box((x, height-0.084, 0.029*sin(i*1.71)), (0.287, 0.168, length),
                 tint, bevel=0.021)
        for j in range(3):
            z = sin(i*1.2+j*4.11) * 0.69
            u = x + (j-1)*0.073
            part.tube([(u, height, z-0.49), (u+0.013, height, z), (u, height, z+0.35)],
                      [0.002, 0.009, 0.001], "593625" if j != 1 else "b07a4d", "leather", 3)
        for z in (-0.96, 0.96):
            part.tube([(x, 0.009, z), (x, 0.029, z)], [0.038, 0.027], IRON, "iron", 6)
            if i % 4 == 0:
                part.box((x, 0.018, z), (0.139, 0.012, 0.139), COPPER, "brass",
                         rotate(pi/4), bevel=0)


def bollard(part, x, z, lamp):
    part.profile((x, 0, z), [(-0.74, 0.176), (0.086, 0.161), (0.224, 0.137),
                             (0.599, 0.123), (0.743, 0.144)], OAK, "leather", 8)
    for y, r in [(0.131, 0.17), (0.606, 0.15)]:
        part.profile((x, y, z), [(-0.063, r), (0.024, r+0.007), (0.048, r)], IRON, "iron", 8)
        part.tube([(x, y, z+0.132), (x, y, z+r+0.023)], 0.039, GOLD, "brass", 6)
    coils = [(x+0.146*cos(i*pi/5), 0.211+0.0048*i, z+0.146*sin(i*pi/5)) for i in range(34)]
    part.tube(coils, 0.026, "c4985f", "leather", 5)
    cap = [(0.673, 0.142), (0.724, 0.176), (0.789, 0.169), (0.794 if lamp else 0.924, 0.044)]
    part.profile((x, 0, z), cap, "473833", "iron", 8)
    part.profile((x, 0, z), [(0.771, 0.174), (0.792, 0.172)], GOLD, "brass", 8, caps=False)
    if not lamp:
        for i in range(8):
            dx, dz = cos(i*pi/4), sin(i*pi/4)
            part.tube([(x+dx*0.17, 0.791, z+dz*0.17), (x+dx*0.044, 0.925, z+dz*0.044)],
                      [0.012, 0.005], GOLD, "brass", 4)


def parapet(part, x, z, side):
    # Ein durchhängendes Hanftau und ein geschmiedeter Bogen zwischen den Pfosten.
    for y, sag, r, color, kind in [(0.653, 0.104, 0.047, "d2a261", "leather"),
                                   (0.524, 0.361, 0.039, "4d6260", "iron")]:
        path = [(x+1.31*t/12, y-sag*(1-(t/6-1)**2), z) for t in range(13)]
        part.tube(path, r, color, kind, 6)
    center = Vector((x+0.655, 0.356, z))
    part.loop(center, 0.164, 0.183, 0.023, COPPER, sides=12)
    part.box(center, (0.164, 0.164, 0.07), "463830", "iron", rotate(pi/4, "Z"))
    part.box(center+Vector((0, 0, 0.047)), (0.068, 0.068, 0.043), GOLD, "brass", rotate(pi/4, "Z"))
    for hand in SIDES:
        part.beam((x+0.655+hand*0.572, 0.006, z), (x+0.655+hand*0.211, -0.31, z),
                  0.118, OAK)
        part.box((x+0.655+hand*0.483, -0.081, z+0.116*side),
                 (0.108, 0.307, 0.057), IRON, "iron")


def bridge():
    part = Module()
    planks(part)
    for side in SIDES:
        z = side*1.35
        part.box((0, -0.137, z), (7.39, 0.334, 0.23), OAK)
        part.box((0, 0.034, z), (7.43, 0.062, 0.25), "464047", "iron")
        for i in range(-2, 3):
            x = i*1.31
            bollard(part, x, z, side == -1 and abs(i) == 1)
            if i < 2:
                parapet(part, x, z, side)
    part.build("Bridge", occlusion=0.34)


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
    mill_wheel()
    rose()
    leaf, chip = Part(), Part()
    leaf.oval((0, 0, 0), (0.086, 0.009, 0.041), "fff3ea", "bone", 6, 4)
    leaf.build("Leaf")
    chip.tube([(-0.126, 0, 0), (0.04, 0, 0), (0.13, 0.026, 0.025)],
              [0.012, 0.009, 0.004], "f9ede2", "leather", 4)
    chip.build("Shaving")


def outfitting(hull):
    for x in (-1, 0, 1):
        y = 0.229+0.066*x*x
        span = 1.35-0.27*x*x
        hull.box((x, y, 0), (0.32, 0.076, span), WOOD)
        for side in SIDES:
            hull.box((x, y+0.013, (span/2-0.12)*side), (0.328, 0.069, 0.062), COPPER, "brass")
    # Ein Paar Riemen auf den Bänken, das aufgeschossene Tau auf der mittleren Ducht.
    for side in SIDES:
        hull.tube([(-1.41*side, 0.396, 0.372*side), (0.754*side, 0.403, 0.372*side)],
                  [0.039, 0.051], "cb9353", "leather")
        hull.tube([(-1.32*side, 0.397, 0.372*side), (-1.09*side, 0.397, 0.372*side)],
                  0.053, OAK, "leather")
        hull.beam((0.746*side, 0.402, 0.372*side), (1.432*side, 0.4, 0.31*side),
                  0.058, "a2582a", 0.192)
    for i in range(3):
        hull.loop((0, 0.304+i*0.047, 0.035), 0.134, 0.213, 0.031, "c59358", rotate(pi/2, "X"))


def ferry():
    hull, lights = Module(), Part()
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
            strip(j/4, s, 0.15, 0.059, (OAK, "945c3c", "b67c44", "398578")[j],
                  "cloth" if j == 3 else "leather")
        strip(1, s, 0.06, 0.074, COPPER, "brass")
        for i in range(-10, 11, 2):
            point = station(i, 0.9, s) + Vector((0, 0, 0.069*s))
            hull.box(point, (0.093, 0.093, 0.082), GOLD, "brass", rotate(pi/4, "Z"))
        for i in range(-9, 10, 3):
            hull.tube([station(i, 0, s)*Vector((1, 1, 0.73)), station(i, 0.91, s)*Vector((1, 1, 0.86))],
                      0.04, OAK, "leather", 5)
    # Auch am Tiefpunkt der Bewegung muss der Innenboden über dem Fluss bleiben.
    floor = []
    for i in range(-12, 13):
        floor.append([station(i, 0, -1), station(i, 0, 1),
                      station(i, 0.46, 1), station(i, 0.46, -1)])
    hull.grid(floor, "75442b", "leather")
    outfitting(hull)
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
    hull.build("Hull", occlusion=0.29)
    lights.build("CabinLights")
    stag()
    owl()


if __name__ == "__main__":
    bridge()
    quay()
    ferry()
    export("waterfront")
