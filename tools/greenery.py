"""Gefaltete Blätter, Blüten und Ranken für die Dorfmodelle."""

from math import cos, sin, tau
from random import Random
from mathutils import Vector
from workshop import Part

LEAVES = ("4b7f4e", "79a053", "427450", "65974c", "a49a46")


def leaf(part, start, tip, width, tint, normal=(0, 0, 1)):
    """Ein leicht geknicktes Blatt mit Mittelrippe und dunkler Unterseite."""
    base, end = Vector(start), Vector(tip)
    span = (end - base).cross(Vector(normal)).normalized() * width
    axis = span.cross(end - base).normalized()
    mid = base.lerp(end, 0.39)
    rim = [base, mid + span, end, mid - span]
    border = [part.vertex(p, tint, "bone") for p in rim]
    for side in (-1, 1):
        rib = part.vertex(mid + side * axis * (0.33 * width),
                          tint if side > 0 else "284031", "bone")
        for i in range(4):
            part.faces.append((rib, border[i], border[(i + side) % 4]))


def flower(part, center, size, tint):
    p = Vector(center)
    for i in range(5):
        a = i * tau / 5
        axis = Vector((cos(a), 0.73 * sin(a), -0.65 * sin(a)))
        part.tube([p, p + size * axis * 0.67, p + size * axis],
                  [size * 0.16, size * 0.43, size * 0.19], tint, "bone", 3)
    part.oval(p + Vector((0, 0.18, 0.18)) * size, (0.32 * size,) * 3, "ffbf52", "bone", 5, 3)


def ivy(part, start, length, drift, count=9):
    base = Vector(start)
    points = []
    for i in range(count):
        t = i / (count - 1)
        p = base + Vector((drift * t + 0.054 * sin(t * 9), -length * t, 0.031 * cos(i)))
        points.append(p)
        for s in (-1, 1):
            tip = p + Vector((s * (0.104 + 0.054 * sin(i * 3.7)), -0.137, 0.072 + 0.053 * s))
            leaf(part, p, tip, 0.085 - 0.036*t, LEAVES[(i * 3 + s) % len(LEAVES)])
    part.tube(points, 0.015, "6c6433", "leather", 4)


def calyx(spike, origin, angle, lift, tint):
    """Fünf gerundete Lippen um einen vertieften Blütenschlund."""
    axis = Vector((cos(angle), lift, sin(angle))).normalized()
    u = Vector((-sin(angle), 0, cos(angle)))
    v = u.cross(axis)
    base = spike.vertex(origin, "853e2d", "bone")
    core = spike.vertex(origin + axis*0.099, "ac4f23", "bone")
    # Zwei Kränze reichen für den gewellten Rand und die bauchige Blüte.
    inner, outer = [], []
    for i in range(10):
        ray = u*cos(i*tau/10) + v*sin(i*tau/10)
        p = origin + axis*(0.12 if i%2 else 0.133)
        inner.append(spike.vertex(origin + axis*0.076 + ray*0.052, tint, "bone"))
        outer.append(spike.vertex(p + ray*(0.052 if i%2 else 0.064),
                                  "f3a295" if i%2 else "fff4dc", "bone"))
    for i in range(10):
        j = (i+1)%10
        spike.faces.extend([(base, inner[i], inner[j]), (inner[i], outer[i], outer[j], inner[j]),
                            (outer[i], core, outer[j])])


def hedgerow():
    bush = Part()
    rng = Random(4003)
    for i in range(9):
        a = i * 2.4
        axis = Vector((cos(a), 0, sin(a)))
        height = rng.uniform(0.39, 0.76)
        end = axis * rng.uniform(0.22, 0.52) + Vector((0, height, 0))
        bush.tube([(0, 0, 0), end*0.48, end], [0.033, 0.021, 0.009], "593129", "leather", 4)
        for j in range(7):
            turn = a + 2.4 * j
            tip = end * (0.32 + j * 0.108)
            arc = Vector((cos(turn), 0.17 + j * 0.063, sin(turn))) * 0.249
            leaf(bush, tip, tip + arc, 0.094, LEAVES[(i+j) % 5], (0, 1, 0))
        if i % 2:
            for j in range(3):
                p = end + Vector((0.058*cos(j*2.1), -0.024*j, 0.058*sin(j*2.1)))
                bush.oval(p, (0.043,)*3, "d9552b", "bone", 5, 3)
    bush.build("Briar", occlusion=0.25)
    spike = Part()
    fork = Vector((-0.055, 0.34, 0))
    top = Vector((0.031, 0.695, 0))
    spike.tube([(0, 0, 0), fork, top], [0.024, 0.015, 0.007], "809454", "bone", 4)
    for i in range(7):
        p = fork.lerp(top, (1+i)/7)
        calyx(spike, p, i*2.4, -0.22+0.09*i, "f79489" if i%2 else "ffe0c5")
    spike.build("Foxglove")


def crown(part, rng, center, size, palette):
    # Unter den einzelnen Blättern liegen dunkle, unregelmäßige Laubpolster.
    for i in range(3):
        r = (0.48 if i else 0.75) * size
        p = center + Vector((cos(2.4*i), 0.13*i, sin(2.4*i))) * size * (0.53 if i else 0.0)
        part.oval(p, (r, r*0.59, r*0.81), palette[0], "bone", 7, 4)
    for i in range(54):
        a = i*2.4
        axis = Vector((cos(a), 0, sin(a)))
        lift = rng.uniform(-0.49, 0.61)
        dist = rng.uniform(0.44, 0.93) * (1.0 - lift*lift)
        p = center + (axis * dist + Vector((0, lift, 0))) * size
        arc = size * (axis * rng.uniform(0.18, 0.49) + Vector((0, rng.uniform(-0.27, 0.23), 0)))
        color = rng.choice(palette[:3] if lift < 0 else palette[1:])
        leaf(part, p-arc*0.42, p+arc, 0.164*size, color, (0, 1, 0))


def rowan():
    tree = Part()
    rng = Random(1862)
    bark = "674033"
    tree.tube([(0, -0.28, 0), (0, 0.41, 0), (0.18, 1.15, 0), (0.04, 1.88, 0.12),
               (-0.21, 2.68, 0.076), (0.07, 3.48, 0), (-0.19, 4.52, -0.12)],
              [0.516, 0.34, 0.251, 0.214, 0.181, 0.12, 0.04], bark, "leather", 9)
    for i in range(8):
        axis = Vector((cos(i*2.4), 0, sin(i*2.4)))
        tree.tube([(0, 0.8, 0), axis*0.48 + Vector((0, 0.22, 0)), axis*0.96, axis*1.17],
                  [0.178, 0.152, 0.083, 0.009], "56342b", "leather", 6)
    colors = [("98321e", "c74c24", "de6824", "e79b37"),
              ("8c4021", "c35b21", "ed8625", "f9be44"),
              ("7c2d26", "a83d21", "cc5129", "e07b2d")]
    for i in range(12):
        a = 0.18 + i * 2.4
        axis = Vector((cos(a), 0, sin(a)))
        base = Vector((0.17 if i < 3 else -0.12, 1.14+0.211*i, 0))
        end = axis * (1.66 - 0.089*i) + Vector((0, base.y + rng.uniform(0.91, 1.51), 0))
        elbow = base.lerp(end, 0.71) - Vector((0, 0.33, 0))
        tree.tube([base, base.lerp(end, 0.22), elbow, end], [0.142, 0.108, 0.081, 0.027],
                  bark, "leather", 7)
        twig = (end + Vector((0.47*sin(a), -0.26, -0.47*cos(a))))
        tree.tube([elbow, twig], [0.057, 0.012], "714434", "leather", 5)
        crown(tree, rng, end, rng.uniform(0.68, 0.991), colors[i % 3])
        crown(tree, rng, twig, 0.49, colors[(i+2) % 3])
    tree.build("Rowan", occlusion=0.43)
