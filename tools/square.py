"""Blender 5.3 · Dorfplatz mit vier Fachwerkhäusern, Markt und Brunnentor."""

from math import sin, cos, pi, tau
from pathlib import Path
import sys
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import Part, export
from inlays import bell_seal
from vault import Module, rotate
from greenery import LEAVES, flower, ivy, leaf
from guilds import baskets, blades, herbs, signboards

OAK, WOOD, STONE = "653827", "a46b44", "92878a"
IRON, TRIM, DARK = "575567", "d89b54", "2e1d1b"


def beam(part, a, b, width, tint=OAK):
    a, b = Vector(a), Vector(b)
    rotation = Vector((0, 0, 1)).rotation_difference(b - a).to_matrix()
    part.box((a+b)/2, (width, width, (b-a).length), tint, rotation=rotation)


def panes(wall, glass, x, y, z):
    wall.box((x, y, z), (1.01, 1.14, 0.13), DARK)
    wall.box((x, y-0.58, z), (1.2, 0.13, 0.39), WOOD)
    for sx in (-0.21, 0.21):
        for sy in (-0.24, 0.24):
            glass.box((x+sx, y+sy, z+0.07), (0.36, 0.43, 0.02),
                      "c24b11" if sy > 0 else "ff9330", bevel=0)
            for sign in (-1, 1):
                wall.box((x+sx, y+sy, z+0.089), (0.021, 0.55, 0.018), DARK, "iron",
                         Matrix.Rotation(sign*0.68, 3, 'Z'), bevel=0)


def casement(wall, glass, anchor, angle=0.0):
    start = len(wall.vertices), len(glass.vertices)
    panes(wall, glass, 0, 0, 0)
    for s in (-1, 1):
        x = s*0.702
        # Die Läden stehen leicht von der Wand ab.
        swing = rotate(-s * 0.39)
        center = Vector((x, 0, 0.14))
        for i in (-1, 0, 1):
            wall.box(center + swing @ Vector((0.113*i, 0, 0)),
                     (0.108, 1.091, 0.058), "49716a" if i else "39615e",
                     "leather", swing, bevel=0)
        for y in (-0.33, 0.33):
            wall.box(center + swing @ Vector((0, y, 0.048)),
                     (0.345, 0.071, 0.041), IRON, "iron", swing, bevel=0)
        wall.box((s*0.403, -0.666, 0.17), (0.069, 0.36, 0.344), IRON, "iron", bevel=0)
    wall.box((0, -0.492, 0.24), (1.017, 0.254, 0.26), OAK)
    wall.box((0, -0.398, 0.24), (1.075, 0.036, 0.309), TRIM, "brass", bevel=0)
    for i in range(-4, 5):
        p = Vector((0.113*i, -0.394, 0.28))
        for j in range(3):
            tip = p + Vector((0.155*cos(i+j*3), 0.167*sin(i*1.3+j), 0.106+0.073*j))
            leaf(wall, p, tip, 0.068, LEAVES[(i+j) % len(LEAVES)])
        if i % 2:
            flower(wall, p + Vector((0, 0.099+0.03*cos(i), 0.129)), 0.079,
                   "e48e38" if i < 0 else "bb4240")
    ivy(wall, (-0.34, -0.384, 0.412), 0.49, -0.13, 5)
    for part, index in zip((wall, glass), start):
        turn = rotate(angle)
        part.vertices[index:] = [Vector(anchor) + turn @ Vector(v) for v in part.vertices[index:]]


def slate_roof(wall, side):
    # Schiefer im Bogenschnitt. Die helle Bruchkante liegt über der nächsten Reihe.
    frame = rotate(0 if side > 0 else pi) @ rotate(-0.664, "Z")
    rim = [(-0.258, -0.216), (0.156, -0.216), (0.234, -0.159), (0.267, -0.05),
           (0.267, 0.049), (0.229, 0.158), (0.156, 0.216), (-0.258, 0.216)]
    colors = ("75777e", "524f5e", "616674", "6e6771", "5e5e68")
    for i in range(8):
        x = (i+0.5)*0.35
        for j in range(10):
            p = Vector((side*x, 3.98-0.578*x, -3.76+j*0.439-(i%2)*0.206))
            levels = [(-0.063, 1.0), (0.021, 1.0), (0.047, 0.94)]
            rows = [[p + frame @ Vector((u*k, y, z*k)) for u, z in rim] for y, k in levels]
            start = wall.grid(rows, colors[(i*3+j*2+i*j) % len(colors)], "cloth")
            for v in range(8):
                wall.tone(start+v, "303041")
    wall.box((2.8*side, 2.306, -1.827), (0.177, 0.149, 4.65), DARK)
    for j in range(7):
        wall.box((2.8*side, 2.338, 0.35-j*0.716), (0.213, 0.171, 0.067),
                 TRIM, "brass", bevel=0)


def cottage():
    wall, glass = Part(), Part()
    wall.grid([[(x, y, z) for x, y in [(-2.61, 0), (-2.61, 2.45), (0, 3.96),
                                      (2.61, 2.45), (2.61, 0)]] for z in (-3.7, 0)], "d6af87", "bone")
    # Die Wasserseite des Hauses steht bis unter die Wasserlinie auf Quadern.
    for row in (-1, 0, 1):
        for i in range(8):
            wall.box(((i-3.5)*0.67, 0.11+row*0.255, -1.85), (0.663, 0.25, 3.83),
                     (STONE, "8c7d76", "83757b")[(i+row)%3], bevel=0.024)
    for x in (-2.57, -1, 1, 2.57):
        wall.box((x, 1.37, 0), (0.18, 2.42, 0.21), OAK)
    for y in (0.5, 2.05, 2.49):
        wall.box((0, y, 0), (5.33, 0.17, 0.25), OAK)
    wall.box((0, 3.15, 0.06), (0.18, 1.44, 0.16), OAK)
    for s in (-1, 1):
        for y in (0.5, 2.4):
            wall.box((s*2.6, y, -1.85), (0.19, 0.18, 3.72), OAK)
        for end in (-1, 1):
            beam(wall, (s*2.6, 0.54, -1.85+1.76*end), (s*2.6, 2.41, -1.85+0.87*end), 0.14)
        casement(wall, glass, (s*2.68, 1.39, -1.85), s*pi/2)
        beam(wall, (0, 3.98, 0.36), (2.85*s, 2.34, 0.36), 0.2)
        beam(wall, (0, 2.52, 0.12), (1.22*s, 3.22, 0.12), 0.14)
        casement(wall, glass, (1.76*s, 1.36, 0.079))
        slate_roof(wall, s)
        ivy(wall, (2.56*s, 2.36, 0.278), 1.52 if s > 0 else 0.96, -0.18*s, 13)
        ivy(wall, (2.34*s, 2.43, 0.245), 0.69, -0.26*s, 6)
    wall.tube([(0, 4, -4.17), (0, 4, 0.44)], 0.122, WOOD, "leather")
    wall.box((0, 0.99, 0.09), (1.36, 2, 0.18), DARK)
    for i in range(-2, 3):
        wall.box((i*0.233, 0.95, 0.19), (0.23, 1.87, 0.074), OAK if i%2 else WOOD)
    for y in (0.37, 1.61):
        wall.box((0, y, 0.24), (1.29, 0.11, 0.065), IRON, "iron")
        for x in (-0.52, -0.22, 0.24, 0.49):
            wall.tube([(x, y, 0.27), (x, y, 0.29)], 0.026, TRIM, "brass")
    wall.tube([(0.42, 0.93, 0.21), (0.42, 0.93, 0.31)], [0.09, 0.066], TRIM, "brass")
    wall.build("Cottage", occlusion=0.52)
    glass.build("CottageGlass")


def market():
    stall = Module()
    # Eine Stoffbahn pro Streifen. Die freie Kante hängt in kleinen Bögen durch.
    for i in range(-4, 5):
        rows = []
        for j in range(7):
            x = (i+j/6-0.5)*0.51
            sag = sin(j*pi/6)
            profile = [(2.785, 0.22), (2.531-0.083*sag, 0.79), (2.463-0.036*sag, 1.26),
                       (2.4, 1.68), (2.27-0.157*sag, 1.705)]
            rows.append([(x, y, z) for y, z in profile] +
                        [(x, y-0.03, z-0.029) for y, z in reversed(profile)])
        stall.grid(rows, "d9ba84" if i%2 else "27776d", "cloth", flip=True)
        fringe = [(row[4][0], row[4][1], 1.714) for row in rows]
        stall.tube(fringe, 0.019, TRIM, "brass", 5)
        stall.box((i*0.51, 2.296, 1.722), (0.115, 0.115, 0.023),
                  "478f84" if i % 2 else "f5cb79", "cloth", rotate(pi/4, "Z"), bevel=0)
        for z, h in [(1.26, 2.458), (1.43, 2.432)]:
            stall.tube([(row[0][0], h-0.031*sin(j*pi/6), z) for j, row in enumerate(rows)],
                       0.016, TRIM, "brass", 5)
    rail = 2.33
    stall.tube([(-2.27, rail, 1.59), (2.27, rail, 1.59)], 0.063, OAK, "leather")
    stall.tube([(-1.7, rail, 1.59), (-1.7, rail, 1.77), (-1.7, 1.916, 1.77)], 0.021, IRON, "iron")
    for s in (-1, 1):
        x = s*2.12
        stall.tube([(x, 0, 1.59), (x, 2.45, 1.59)], [0.075, 0.052], WOOD, "leather")
        stall.tube([(x, 2.45, 1.59), (x, 2.58, 1.59)], [0.089, 0.023], TRIM, "brass")
        for z in (0.87, 1.54):
            for foot in (0.81, 1.91):
                stall.box((s*foot, 0.39, z), (0.14, 0.78, 0.13), OAK)
            stall.box((s*1.36, 0.61, z), (1.35, 0.21, 0.082), WOOD)
        for j in range(4):
            stall.box((s*1.36, 0.791, 0.88+j*0.22), (1.46, 0.095, 0.213), WOOD)
        for j, tint in enumerate(("5ca891", "c25261", "dfa033")):
            x, z = s*(0.88+0.46*j), 1.29
            levels = [0.84, 0.91, 1.01, 1.14, 1.19, 1.27+j*0.047]
            stall.tube([(x, h, z) for h in levels], [0.106, 0.152, 0.17, 0.14, 0.06, 0.053],
                       tint, "bone", 12)
            stall.tube([(x, levels[-1]-0.02, z), (x, levels[-1]+0.024, z)], 0.071, TRIM, "brass")
            stall.tube([(x, levels[-1]+0.023, z), (x, levels[-1]+0.065, z)], 0.042, OAK, "leather")
            stall.box((x, 1.036, z+0.16), (0.132, 0.113, 0.017), "eac88c", "cloth",
                      rotate(pi/4, "Z"), bevel=0)
    baskets(stall)
    herbs(stall, rail)
    stall.build("Market", occlusion=0.41)


def plaza():
    paving = Part()
    # Unregelmäßige, abgelaufene Kanten am Einheitsstein. Die Fugen folgen dem Dorf-Seed.
    rim = [(-0.49, -0.37), (-0.34, -0.5), (0.41, -0.48), (0.5, -0.38),
           (0.48, 0.41), (0.36, 0.5), (-0.38, 0.5), (-0.5, 0.34)]
    paving.grid([[(x*k, y, z*k) for x, z in rim] for y, k in
                 [(-0.5, 1), (0.34, 1), (0.5, 0.91)]], "c2b9ba", "bone")
    paving.build("Cobble")
    ring = Part()
    ring.box((0, 0, 0), (0.256, 0.012, 0.39), IRON, "iron")
    ring.build("Inlay")
    bell_seal()
    fence = Part()
    for i in range(-4, 5):
        x = 1.35*i
        fence.box((x, 0.36, 0), (0.24, 1.1, 0.24), OAK, bevel=0.026)
        fence.box((x, 0.85, 0), (0.28, 0.1, 0.28), IRON, "iron")
        if i < 4:
            for y in (0.24, 0.63):
                fence.box((x+0.675, y, 0), (1.35, 0.14, 0.14), WOOD)
        for y in (0.24, 0.63):
            fence.tube([(x, y, 0.11), (x, y, 0.136)], 0.04, TRIM, "brass")
    fence.build("Fence")


def well():
    body, edges = Part(), Part()
    for i in range(2, 15):
        for j in range(1 if i in (2, 14) else 4):
            angle = tau/16*(i+(0.31 if j == 1 else 0))
            top = j == 3
            # Innen- und Außenseite jedes Keilsteins folgen demselben Bogen.
            rows = []
            for h, pad in [(0, 0.018), (0.025, 0), (0.143 if top else 0.217, 0),
                           (0.163 if top else 0.24, 0.018)]:
                d = 0.26 if top else 0.21
                rows.append([(r*sin(a), h+j*0.25, r*cos(a)) for s,t in
                             [(-1, -1), (1, -1), (1, 1), (-1, 1)]
                             for r in [1.18+t*(d-pad)] for a in [angle+s*(0.19-pad)]])
            body.grid(rows, "bca488" if top else (STONE, "93817a", "877b7a")[(i+j)%3], "bone")
    for i in range(7):
        y, z = -0.058-0.045*i, 1.31-0.23*i
        body.box((0, y, z), (1.28, 0.12, 0.22), tuple(c*(1-0.12*i) for c in (0.54, 0.5, 0.5)))
        edges.box((0, y+0.066, z+0.08), (1.25, 0.014, 0.035),
                  tuple(c*(1-0.09*i)**2 for c in (0.93, 0.41, 0.098)), "brass")
    for s in (-1, 1):
        body.box((s*1.15, 1.73, 0), (0.22, 1.7, 0.22), OAK)
        for y in (1.03, 2.33):
            body.box((s*1.15, y, 0), (0.255, 0.13, 0.255), TRIM, "brass")
        beam(body, (1.15*s, 1.88, 0), (0.55*s, 2.47, 0), 0.13, WOOD)
        for i, x in enumerate((0.89, 1.19, 0.97, 1.38)):
            body.box((s*x, 0.081, 0.95+i*0.19), (0.35, 0.23, 0.22), STONE, "bone",
                     Matrix.Rotation(i+0.4, 3, 'Y') @ Matrix.Rotation(s*0.26, 3, 'Z'), bevel=0.05)
    body.box((0, 2.53, 0), (2.94, 0.24, 0.29), WOOD)
    body.box((0, 2.54, 0), (0.51, 0.32, 0.34), TRIM, "brass")
    body.box((0, 2.54, 0.19), (0.21, 0.21, 0.06), IRON, "iron", Matrix.Rotation(pi/4, 3, 'Z'))
    body.tube([(0.8, 2.52, 0), (0.8, 1.93, 0)], 0.021, "cd9e65", "leather")
    body.tube([(0.8+0.188*cos(j*pi/8), 1.74+0.19*sin(j*pi/8), 0) for j in range(9)],
              0.018, IRON, "iron")
    body.tube([(0.8, 1.42, 0), (0.8, 1.74, 0)], [0.148, 0.193], WOOD, "leather", 12)
    for h, r in [(1.48, 0.165), (1.72, 0.201)]:
        body.tube([(0.8, h, 0), (0.8, h+0.038, 0)], r, IRON, "iron", 12)
    body.build("BrokenWell", occlusion=0.55)
    edges.build("Treads")
    plaque = Part()
    plaque.box((0, 0, 0), (2.12, 0.68, 0.086), TRIM, "brass", bevel=0.025)
    plaque.box((0, 0, 0.042), (2.03, 0.59, 0.024), "623721", "iron")
    plaque.build("Plaque")


def well_roof():
    """Das Joch bleibt leer. Über der Winde sitzt ein Auge aus grünem Glas."""
    roof = Module()
    copper = ("386762", "4b8075", "376060", "477372")
    for s in (-1, 1):
        beam(roof, (0, 3.66, 0), (1.72*s, 2.48, 0), 0.145)
        # Überlappende Kupfertafeln und ein geknickter Traufrand.
        for i in range(6):
            x = 0.16 + 0.301*i
            for j in range(4):
                roof.box((s*x, 3.81-0.7*x, (j-1.5)*0.286+0.12),
                         (0.418, 0.086, 0.28), copper[(i+3*j)%4], "iron",
                         rotate(-s*0.68, "Z"), bevel=0.012)
        for z in (-0.42, 0.69):
            beam(roof, (0, 3.79, z), (1.83*s, 2.49, z), 0.13, DARK)
            roof.tube([(0, 3.83, z+0.07), (1.67*s, 2.65, z+0.07),
                       (1.86*s, 2.58, z+0.07), (1.92*s, 2.71, z+0.07)],
                      [0.045, 0.045, 0.06, 0.017], TRIM, "brass", 6)
        roof.box((s*1.72, 2.49, 0.12), (0.176, 0.158, 1.24), WOOD)
        beam(roof, (1.13*s, 2.4, 0), (1.76*s, 2.4, 0), 0.16)
        for i in range(3):
            roof.loop((1.66*s, 2.33-0.106*i, 0), 0.041, 0.073,
                      0.015, TRIM, rotate(i * pi / 2), 8)
    roof.profile((0, 3.8, 0), [(-0.48, 0.115), (0.75, 0.115), (0.788, 0.055)],
                 TRIM, "brass", 8, rotate(pi/2, "X"))
    roof.grid([[(-1.53, 2.59, z), (0, 3.73, z), (1.53, 2.59, z)]
               for z in (0.4, 0.565)], "492d24", "leather")
    for i in range(-4, 5):
        h = 1.01 - abs(i)*0.198
        roof.box((i*0.27, 2.58+h/2, 0.57), (0.256, h, 0.092), OAK if i % 2 else WOOD)
    roof.box((0, 2.584, 0.62), (3.17, 0.13, 0.157), DARK)
    roof.box((0, 2.61, 0.7), (3.13, 0.033, 0.034), TRIM, "brass")
    center = Vector((0, 3.024, 0.687))
    roof.tube([center, center+Vector((0, 0, 0.04))], 0.349, "253035", "iron", 16)
    roof.loop(center, 0.376, 0.376, 0.046, TRIM)
    for i in range(8):
        a = i*tau/8
        roof.tube([center+Vector((r*cos(a), r*sin(a), 0.06)) for r in (0.125, 0.322)],
                  [0.057, 0.009], "efbd74", "brass", 4)
    roof.build("WellRoof", occlusion=0.42)
    eye = Part()
    eye.tube([(0, 3.024, 0.72), (0, 3.024, 0.78), (0, 3.024, 0.841)],
             [0.158, 0.14, 0.027], "37edcb", "eye", 8)
    eye.build("WellGlass")


def planter():
    pot = Module()
    pot.profile((0, 0, 0), [(0, 0.314), (0.057, 0.334), (0.119, 0.286),
                            (0.375, 0.431), (0.428, 0.424), (0.433, 0.352)],
                "907264", "bone", 10)
    pot.profile((0, 0, 0), [(0.261, 0.384), (0.312, 0.412)], TRIM, "brass", 10)
    pot.profile((0, 0, 0), [(0.432, 0.352), (0.447, 0.336)], DARK, "leather", 10)
    pot.build("Planter")


if __name__ == "__main__":
    cottage()
    market()
    signboards()
    blades()
    plaza()
    well()
    well_roof()
    planter()
    export("square")
