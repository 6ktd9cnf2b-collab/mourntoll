"""Ausleger und Waren von Raban und Enna, mit dem Dorfplatz exportiert."""

from math import cos, pi, sin, tau
from mathutils import Vector
from greenery import leaf, LEAVES
from vault import Module, rotate, SIDES, GOLD, BRASS

IRON, STEEL, OAK = "403e48", "b3bec6", "74422c"


def anvil(sign, center):
    profile = [(-0.2, -0.164), (0.193, -0.164), (0.185, -0.105), (0.132, -0.085),
               (0.132, -0.027), (0.215, 0.047), (0.267, 0.047), (0.267, 0.151),
               (-0.204, 0.151), (-0.204, 0.117), (-0.357, 0.117), (-0.25, 0.035),
               (-0.18, 0.024), (-0.11, -0.039), (-0.111, -0.085), (-0.18, -0.107)]
    sign.grid([[center + Vector((x, y, z)) for x, y in profile] for z in (0.062, 0.101)],
              "d29c5c", "brass", flip=True)
    sign.box(center + Vector((0.031, 0.145, 0.105)), (0.471, 0.027, 0.018),
             "ffe9ac", "brass", bevel=0)
    for side in SIDES:
        sign.box(center + Vector((0.012, 0.018, 0.108+side*0.0015)), (0.021, 0.133, 0.019),
                 BRASS, "brass", rotate(side*pi/4, "Z"), bevel=0)
    for i in (-1, 0, 1):
        x = i * 0.119
        sign.tube([center + Vector((x, 0.201, 0.083)), center + Vector((x*1.41, 0.289, 0.083))],
                  [0.023, 0.008], GOLD, "brass", 5)


def flask(sign, center):
    p = center + Vector((0, 0, 0.084))
    outline = [(-0.074, 0.252), (-0.074, 0.102), (-0.186, -0.056), (-0.186, -0.156),
               (-0.111, -0.228), (0.111, -0.228), (0.186, -0.156), (0.186, -0.056),
               (0.074, 0.102), (0.074, 0.252), (-0.074, 0.252)]
    sign.tube([p + Vector((x, y, 0)) for x, y in outline], 0.022, "ffde9a", "brass", 6)
    sign.box(p + Vector((0, 0.203, 0)), (0.244, 0.054, 0.059), GOLD, "brass")
    sign.oval(p + Vector((0, -0.104, 0)), (0.152, 0.103, 0.038), "d9a54c", "brass", 10, 5)
    for s in SIDES:
        leaf(sign, p + Vector((s*0.153, 0.075, 0)), p + Vector((s*0.268, 0.219, 0)), 0.061, GOLD)


def signboards():
    for side, name, tint, relief in [(1, "SmithSign", "261e1d", anvil), (-1, "HerbSign", "16242a", flask)]:
        sign = Module()
        sign.profile((0, 0, 0), [(0, 0.161), (0.23, 0.159), (0.37, 0.098), (2.76, 0.081)],
                     OAK, "leather", 8)
        for y in (0.12, 0.37, 2.13, 2.62):
            sign.profile((0, y, 0), [(0, 0.17 if y < 0.3 else 0.117),
                                     (0.069, 0.17 if y < 0.3 else 0.117)], BRASS, "brass", 8)
        sign.profile((0, 2.7, 0), [(0, 0.104), (0.108, 0.142), (0.287, 0.012)], IRON, "iron", 6)
        sign.profile((0, 2.797, 0), [(0, 0.144), (0.021, 0.143)], GOLD, "brass", 6)
        sign.box((side*0.63, 2.518, 0), (1.42, 0.103, 0.107), IRON, "iron")
        curl = [(0.064, 2.13), (0.26, 2.41), (0.39, 2.528), (0.84, 2.719),
                (0.97, 2.766), (1.081, 2.767), (1.154, 2.719), (1.16, 2.653),
                (1.119, 2.621), (1.068, 2.635), (1.073, 2.679)]
        sign.tube([(side*x, y, 0) for x, y in curl], 0.019, GOLD, "brass", 6)
        sign.box((side*0.68, 2.56, 0.054), (1.335, 0.019, 0.019), BRASS, "brass", bevel=0)
        sign.oval((side*1.341, 2.518, 0), (0.077,)*3, GOLD, "brass", 6, 4)
        center = Vector((0.746*side, 1.73, 0))
        for s in SIDES:
            x = center.x + s*0.232
            for i in range(4):
                sign.loop((x, 2.456-i*0.115, 0), 0.041, 0.071, 0.013, BRASS, rotate(i*pi/2), 8)
        sign.profile(center, [(-0.068, 0.444), (0.026, 0.474), (0.072, 0.43)],
                     tint, "bone", 12, rotate(pi/2, "X"))
        # Gedrücktes Messingblech statt zweier Vollringe. Der Facettenschliff
        # lässt die schmale Fassung auch aus der Spielkamera aufblitzen.
        sign.profile(center, [(0.029, 0.477), (0.076, 0.47), (0.091, 0.459),
                              (0.077, 0.448), (0.066, 0.437)], "dca85c", "brass",
                     frame=rotate(pi/2, "X"), caps=False)
        for i in range(8):
            turn = rotate(i*pi/4, "Z")
            spot = center + turn @ Vector((0, 0.455, 0.094))
            sign.box(spot, (0.061, 0.061, 0.034), GOLD, "brass", rotate(pi/4, "Z"))
        sign.profile((center.x, 1.291, 0), [(-0.162, 0.004), (-0.059, 0.063), (0.05, 0.034)],
                     BRASS, "brass", 6)
        relief(sign, center)
        sign.build(name, occlusion=0.25)


def blades():
    rack = Module()
    for x in (1.12, 2.29):
        rack.box((x, 0.366, 2.046), (0.101, 0.731, 0.128), OAK)
        rack.box((x, 0.071, 2.046), (0.134, 0.127, 0.54), IRON, "iron")
    for h in (0.174, 0.59):
        rack.box((1.705, h, 2.042), (1.426, 0.119, 0.112), "9b5b39")
        for x in (1.121, 2.289):
            rack.tube([(x, h, 2.101), (x, h, 2.128)], 0.039, GOLD, "brass", 6)
    for i, length in enumerate((0.91, 1.121, 0.984)):
        x = 1.336 + 0.368*i
        # Die beiden Flanken der geschliffenen Klinge brechen das Feuerlicht.
        rows = []
        for h, width in [(0.07, 0.016), (0.32, 0.069), (length, 0.093)]:
            rows.append([(x + dx, h, 2.223 - 0.131*h + dz)
                         for dx, dz in [(width, 0), (0, 0.035), (-width, 0), (0, -0.035)]])
        rack.grid(rows, STEEL, "iron")
        z = 2.223 - 0.131*length
        rack.box((x, length, z), (0.313, 0.057, 0.078), GOLD, "brass")
        rack.tube([(x, length, z), (x, length+0.259, z-0.034)], 0.04, "4b2623", "leather")
        rack.oval((x, length+0.269, z-0.035), (0.069,)*3, BRASS, "brass", 7, 4)
    rack.build("SwordRack", occlusion=0.36)
    blank = Module()
    blank.box((-1.12, 1.094, 1.18), (0.726, 0.051, 0.112), "ff4106", "iron", rotate(-0.26))
    blank.box((-1.065, 1.122, 1.193), (0.437, 0.009, 0.052), "ffbb34", "eye", rotate(-0.26))
    blank.build("HotSteel")


def baskets(stall):
    for s, fruit in [(-1, ("e79e2f", "b45b24")), (1, ("bf3341", "ed5552"))]:
        p = Vector((-1.406 if s < 0 else 0.773, 0, 2.013))
        stall.profile(p, [(0, 0.289), (0.32, 0.395), (0.378, 0.398),
                          (0.38, 0.356), (0.249, 0.314)], "9f6439", "leather", 14)
        for i in range(14):
            a = tau * i / 14
            stall.tube([p + Vector((r*cos(a), h, r*sin(a))) for r, h in [(0.287, 0.011), (0.405, 0.362)]],
                       0.019, "d6974e", "leather", 4)
        for i in range(4):
            r = 0.319 + 0.028*i
            stall.profile(p + Vector((0, 0.076+0.091*i, 0)),
                          [(-0.027, r-0.016), (-0.014, r+0.018), (0.014, r+0.022), (0.027, r)],
                          "8c5e32" if i%2 else "b78045", "leather", caps=False)
        for i in range(13):
            a = i * 2.39996
            r = 0.077 * i**0.5
            center = p + Vector((r*cos(a), 0.544-0.65*r, r*sin(a)))
            stall.oval(center, (0.098, 0.095, 0.097), fruit[i % 2], "bone", 7, 5)
            leaf(stall, center + Vector((0, 0.083, 0)),
                 center + Vector((0.106*cos(a), 0.139, 0.083*sin(a))), 0.043, LEAVES[i % 5])


def herbs(stall, rail):
    for i, x in enumerate((-1.12, -0.736, 0.691, 1.112, 1.57, 1.911)):
        base = Vector((x, rail - 0.29 + sin(i*1.6)*0.064, 1.674))
        stall.tube([(x, rail, 1.627), base], 0.015, "d2a968", "leather", 4)
        for j in range(7):
            a = j * tau / 7
            tip = base + Vector((0.116*cos(a), -0.241 + 0.068*sin(j*4), 0.081*sin(a)))
            leaf(stall, base, tip, 0.051, LEAVES[(i+j) % 5])
            if j % 2:
                stall.tube([tip, tip + Vector((0, -0.104, 0))], [0.048, 0.015],
                           "ad81c9" if i % 2 else "cd462a", "bone", 5)
        stall.tube([base, base - Vector((0, 0.052, 0))], 0.058, "cb824c", "leather", 6)
