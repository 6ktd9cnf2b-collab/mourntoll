"""Mourntoll · Dorfgeschichten. blender -b -t 4 -P tools/story_props.py -- --preview"""

from math import cos, sin, pi, tau
from pathlib import Path
import sys
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import Part, export
from vault import Module, rotate, BRASS, COPPER, GOLD, IRON, OAK, SIDES

WOOD, BARK, IVORY = "bf8954", "603923", "ffe4ac"


def bridge():
    p = Module()
    # Der Aufhängepunkt liegt eine Handbreit landeinwärts vor dem alten Stumpf.
    p.tube([(.65, -.43, .21), (.65, .108, .21), (.65, .14, .21)],
           [.156, .131, .109], "483429", "leather")
    for r in (.043, .092):
        p.loop((.65, .142, .21), r, r*.87, .007, "271f1c", rotate(pi/2, "X"))
    post = Vector((-.41, 0, .07))
    p.box(post + Vector((0, .68, 0)), (.191, 2.26, .19), WOOD, bevel=.018)
    for y in (.072, .67, 1.56, 1.7):
        p.box(post + Vector((0, y, 0)), (.221, .059, .222), COPPER, "brass")
        p.tube([(-.41, y, .18), (-.41, y, .203)], [.027, .019], GOLD, "brass")
    coils = [post + Vector((.136*cos(i*.49), .241+i*.0034, .136*sin(i*.49))) for i in range(43)]
    p.tube(coils, .023, "d3ac74", "leather")
    p.beam((-.41, 1.66, .07), (.118, 1.66, 0), .095, WOOD)
    p.beam((-.41, 1.32, .07), (-.16, 1.66, 0), .054, COPPER, kind="brass")
    p.profile((0, 1.665, 0), [(-.081, .046), (.09, .038), (.131, .013)], GOLD, "brass")
    p.build("WestPost", occlusion=.24)
    ladder = Module()
    for s in SIDES:
        ladder.box((.27*s, .76, 0), (.077, 1.52, .085), OAK)
        for i in range(5):
            ladder.box((.27*s, .14+.28*i, 0), (.09, .086, .095), IRON, "iron")
    for i in range(5):
        ladder.tube([(-.34, .14+.28*i, 0), (.34, .14+.28*i, 0)], .038, WOOD, "leather")
    ladder.build("Ladder", occlusion=.16)


def buckets():
    p = Module()
    for s in SIDES:
        base = Vector((1.04*s, .91, .48))
        p.profile(base, [(0, .17), (.39, .23), (.39, .205), (.014, .151)], WOOD, "leather")
        for i in range(12):
            turn = rotate(tau*i/12)
            p.tube([base + turn @ Vector((0, y, r)) for y, r in [(0, .17), (.39, .23)]],
                   .006, BARK, "leather", 4)
        for y, r in [(.056, .19), (.323, .232)]:
            p.profile(base, [(y, r), (y+.045, r+.007)], "575468", "iron", caps=False)
            p.loop(base + Vector((0, y+.04, 0)), r, r, .01, BRASS, rotate(pi/2, "X"))
        p.profile(base, [(.326, .196), (.34, .197)], "428f9d", "eye")
        # Die Bügel sind umgeschlagen. Der zweite lehnt noch am Rand.
        tilt = rotate(.44 if s < 0 else -.98, "X")
        handle = [base + Vector((0, .357, 0)) +
                  tilt @ Vector((.24*cos(t*pi/16), .29*sin(t*pi/16), 0)) for t in range(17)]
        p.tube(handle, .017, "e3af5b", "brass")
        p.tube(handle[6:11], .028, BARK, "leather")
    p.build("Buckets", occlusion=.15)


def straw():
    p = Part()
    for i in range(15):
        hue = ("efbc51", "c49644", "ffde7a", "bf7e31")[i % 4]
        z = (i-7)*.078
        bend = Vector((0, .073+.026*sin(i), z*.21))
        ear = Vector((-.46-.22*sin(2.29*i), .06, z))
        head = (ear-bend).normalized()
        p.tube([(.74-.119*sin(i*3.8), .024, -z*.64), bend, ear, ear+head*.39],
               [.019, .016, .012, .003], hue, "cloth", 4)
        for j in range(5):
            seed = ear + head*(.049*j)
            axis = rotate(.66 if j % 2 else -.66) @ head
            p.tube([seed, seed+.054*axis, seed+.125*axis], [.009, .032, .002], hue, "cloth", 5)
    for i in range(3):
        p.tube([(-.16, .025, .32+i*.08), (.21, .03, .4+i*.06), (.68, .012, .41-i*.14)],
               [.004, .015, .01], "bc9e4e", "cloth", 4)
    p.build("Straw")


def door_iron():
    p = Module()
    for i in (-1, 0, 1):
        p.box((.31*i, .022, .11*i), (.303, .088, 1.33-.19*abs(i)), OAK)
        for j in range(4):
            x = .31*i + (j-1.5)*.064
            p.tube([(x, .06, .16), (x+.023, .06, .49+.11*i), (x, .04, .69+.09*cos(j)+.11*i)],
                   [.043, .047, .004], WOOD, "leather", 4, .48)
    p.box((0, .097, -.212), (1.01, .066, .185), IRON, "iron")
    p.box((0, .108, -.212), (.48, .091, .48), "434452", "iron", rotate(pi/4), .023)
    for s in SIDES:
        p.profile((.38*s, .127, -.212), [(0, .05), (.046, .03)], GOLD, "brass")
    p.profile((0, .15, -.212), [(0, .15), (.092, .092), (.131, .062)], COPPER, "brass")
    p.loop((0, .173, .117), .311, .339, .044, GOLD, rotate(1.38, "X"))
    p.loop((0, .211, -.224), .097, .082, .026, BRASS, rotate(pi/2))
    p.build("DoorIron", occlusion=.23)


def carved_bench():
    p = Module()
    for s in SIDES:
        p.box((s*.74, .295, 0), (.193, .59, .54), BARK)
        p.box((0, .583, s*.151), (1.91, .106, .294), WOOD)
        for x in (-.74, .74):
            p.tube([(x, .633, s*.152), (x, .65, s*.152)], [.027, .021], IRON, "iron")
    p.box((0, .309, .216), (1.71, .429, .123), BARK, rotation=rotate(-.33, "X"))
    # Zwei Paar Sohlen. Die großen Zehen weisen nach innen.
    for pair in (-.331, .331):
        for s in SIDES:
            base = Vector((pair+s*.133, .305, .285))
            pads = [(-.142, .001, .021), (-.102, .006, .053), (-.048, .017, .042),
                    (.007, .023, .054), (.057, .013, .079), (.095, .002, .051)]
            p.grid([[base+Vector((s*dx+w*cos(i*pi/8), h, .023*sin(i*pi/8)-.33*h))
                     for i in range(16)] for h, dx, w in pads], "dda567", "bone")
            for i in range(5):
                offset = Vector((s*(.035*i-.054), .134-.0014*i*i, -.041))
                r = .024-.0027*i
                p.oval(base+offset, (r, r, r), IVORY, "bone")
    p.build("CarvedBench", occlusion=.13)


def shell():
    p = Module()
    p.profile((0, 0, 0), [(0, .39), (.11, .38), (.19, .23), (.55, .221), (.69, .36)], "84787a")
    p.profile((0, .57, 0), [(0, .265), (.06, .317)], BRASS, "brass")
    # Die Muschelrippen weiten sich aus der schmalen Öffnung zum gewellten Rand.
    rows = []
    for i in range(49):
        a = (i/48-.5)*2.77
        rib = .5+.5*cos(i*pi/2)
        rim = .81+.06*rib-.19*abs(a)
        profile = []
        for j in range(9):
            t = j/8
            h = .696+.24*(1-t)**3+.148*t**3+.04*abs(a)+.045*t*rib
            profile.append(Vector(((.053+t*rim)*sin(a), h, .34-(.053+t*rim)*cos(a))))
        rows.append(profile+[v-Vector((0, .043, 0)) for v in reversed(profile)])
    p.grid(rows, "ebba82", "bone")
    p.tube([row[8] for row in rows], .022, IVORY, "bone")
    p.tube([(-.2, .4, .361), (-.19, .96, .353), (-.1, .938, .25),
            (.04, .894, .056), (.2, .81, -.12), (.32, .84, -.157)],
           [.06, .065, .067, .055, .074, .059], "fff0ca", "cloth", 8, .51)
    for s in SIDES:
        p.tube([(.071*s+.109*cos(i*pi/8), .927+.091*sin(i*pi/8), .057+.037*s*sin(i*pi/8))
                for i in range(17)], .037, "f5dbc0", "cloth")
    p.build("Shell", occlusion=.16)


def bird_scale():
    p = Module()
    p.profile((0, 0, 0), [(0, .23), (.083, .241), (.139, .146), (.784, .112),
                           (.861, .221)], OAK, "leather")
    p.profile((0, .859, 0), [(0, .228), (.071, .192), (.096, .046), (.81, .035),
                             (.878, .088), (.973, .023)], BRASS, "brass")
    # Die beladene Schale zieht den linken Arm der Waage nach unten.
    p.beam((-.551, 1.557, 0), (.551, 1.73, 0), .059, IRON, kind="iron")
    for s in SIDES:
        x, y = .482*s, 1.22+.075*s
        p.profile((x, y, 0), [(0, .141), (.085, .252), (.103, .246), (.035, .132)], GOLD, "brass")
        for i in range(3):
            a = tau*i/3
            p.tube([(x+.228*cos(a), y+.086, .228*sin(a)), (x, y+.421, 0)], .009, BRASS, "brass")
    p.oval((-.5, 1.31, .038), (.165, .11, .099), COPPER, "brass")
    p.oval((-.61, 1.416, .072), (.079, .079, .076), GOLD, "brass")
    p.oval((-.62, 1.437, .149), (.019, .021, .014), IRON, "eye")
    p.tube([(-.655, 1.413, .103), (-.776, 1.375, .103)], [.043, .003], GOLD, "brass")
    p.tube([(-.776, 1.31, .103), (-.776, 1.33, .103), (-.776, 1.375, .103)],
           [.008, .024, .002], "9cf8ff", "eye")
    for i in range(3):
        p.tube([(-.548, 1.325, .134), (-.456, 1.31+i*.023, .144), (-.238, 1.324+i*.037, .114)],
               [.029, .042, .004], BRASS if i % 2 else GOLD, "brass")
    p.build("BirdScale", occlusion=.17)


def coat():
    p = Module()
    p.tube([(0, 2.337, -.37), (0, 2.338, 0), (0, 1.906, 0)], .025, BRASS, "brass")
    p.beam((-.371, 1.879, 0), (.371, 1.879, 0), .046, OAK)
    rows = []
    for h, w, d in [(.497, .406, .134), (.62, .38, .138), (1.26, .276, .105),
                    (1.72, .297, .133), (1.872, .316, .107), (1.946, .115, .072)]:
        row = []
        for i in range(32):
            a = i*tau/32
            row.append((w*cos(a), h+.025*sin(3*a), (d+.021*cos(7*a))*sin(a)))
        rows.append(row)
    p.grid(rows, "365789", "cloth")
    p.tube(rows[0]+rows[0][:1], .026, "e0b775", "cloth")
    p.tube([(0, row[8][1], row[8][2]+.01) for row in rows], .016, IVORY, "cloth")
    p.tube([(.234, 1.772, 0), (.452, 1.556, .074), (.511, 1.037, .11)],
           [.134, .127, .102], "476795", "cloth")
    p.tube([(.509, 1.076, .11), (.52, .976, .116)], .113, "ebb871", "cloth")
    p.tube([(-.29, 1.79, 0), (-.366, 1.583, .022), (-.319, 1.446, .018)],
           .009, IVORY, "cloth", 4)
    for i in range(3):
        p.oval((0, 1.726-.158*i, .15), (.045, .045, .028), GOLD, "brass")
    p.build("TornCoat", occlusion=.16)


if __name__ == "__main__":
    bridge()
    buckets()
    straw()
    door_iron()
    carved_bench()
    shell()
    bird_scale()
    coat()
    export("story_props")
