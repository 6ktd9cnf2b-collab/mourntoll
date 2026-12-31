"""Blender 5.3 · Dorfplatz mit vier Fachwerkhäusern, Markt und Brunnentor."""

from math import sin, cos, pi, tau
from pathlib import Path
import sys
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import Part, export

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
                      "ff8834" if sy > 0 else "ffbd64", bevel=0)
            for sign in (-1, 1):
                wall.box((x+sx, y+sy, z+0.089), (0.021, 0.55, 0.018), DARK, "iron",
                         Matrix.Rotation(sign*0.68, 3, 'Z'), bevel=0)


def cottage():
    wall, glass = Part(), Part()
    wall.grid([[(x, y, z) for x, y in [(-2.61, 0), (-2.61, 2.45), (0, 3.96),
                                      (2.61, 2.45), (2.61, 0)]] for z in (-3.7, 0)], "d6af87", "bone")
    for row in range(2):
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
        for z in (-1.88, -3.64):
            beam(wall, (s*2.6, 0.54, z), (s*2.6, 2.41, z+1.67), 0.14)
        beam(wall, (0, 3.98, 0.36), (2.85*s, 2.34, 0.36), 0.2)
        beam(wall, (0, 2.52, 0.12), (1.22*s, 3.22, 0.12), 0.14)
        panes(wall, glass, 1.76*s, 1.36, 0.077)
        # Überlappende Reihen mit versetzten Fugen. Die Dachfarbe folgt der Hausrolle.
        for i in range(8):
            x = (i+0.5)*0.35
            for j in range(10):
                z = -3.82 + j*0.439 - (i%2)*0.09
                wall.box((x*s, 3.98-0.578*x, z), (0.45, 0.102, 0.432),
                         ("747580", "5a5862", "6b6669")[(i+j*2)%3], "cloth",
                         Matrix.Rotation(-s*0.61, 3, 'Z'), bevel=0.006)
    wall.tube([(0, 4, -4.17), (0, 4, 0.44)], 0.122, WOOD, "leather")
    wall.box((0, 0.99, 0.09), (1.36, 2, 0.18), DARK)
    for i in range(-2, 3):
        wall.box((i*0.233, 0.95, 0.19), (0.23, 1.87, 0.074), OAK if i%2 else WOOD)
    for y in (0.37, 1.61):
        wall.box((0, y, 0.24), (1.29, 0.11, 0.065), IRON, "iron")
        for x in (-0.52, -0.22, 0.24, 0.49):
            wall.tube([(x, y, 0.27), (x, y, 0.29)], 0.026, TRIM, "brass")
    wall.tube([(0.42, 0.93, 0.21), (0.42, 0.93, 0.31)], [0.09, 0.066], TRIM, "brass")
    wall.build("Cottage")
    glass.build("CottageGlass")


def market():
    stall = Part()
    # Eine Stoffbahn pro Streifen. Die freie Kante hängt in kleinen Bögen durch.
    for i in range(-4, 5):
        rows = []
        for j in range(7):
            x = (i+j/6-0.5)*0.51
            sag = sin(j*pi/6)
            profile = [(2.63, 0.02), (2.31-0.055*sag, 0.81), (2.18, 1.68),
                       (2.01-0.091*sag, 1.705)]
            rows.append([(x, y, z) for y, z in profile] +
                        [(x, y-0.03, z-0.029) for y, z in reversed(profile)])
        stall.grid(rows, "f7da94" if i%2 else "38988c", "cloth", flip=True)
    stall.tube([(-2.27, 2.11, 1.59), (2.27, 2.11, 1.59)], 0.063, OAK, "leather")
    for s in (-1, 1):
        x = s*2.12
        stall.tube([(x, 0, 1.59), (x, 2.23, 1.59)], [0.075, 0.052], WOOD, "leather")
        stall.tube([(x, 2.23, 1.59), (x, 2.36, 1.59)], [0.089, 0.023], TRIM, "brass")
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
    stall.build("Market")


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
    inserts = Part()
    for i in range(16):
        rot = Matrix.Rotation(i*tau/16, 3, 'Y')
        inserts.box(rot @ Vector((0, 0.009, 2.19)), (0.135, 0.012, 0.135), TRIM, "brass",
                    rot @ Matrix.Rotation(pi/4, 3, 'Y'))
    inserts.build("Diamonds")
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
    body.build("BrokenWell")
    edges.build("Treads")
    plaque = Part()
    plaque.box((0, 0, 0), (2.12, 0.68, 0.086), TRIM, "brass", bevel=0.025)
    plaque.box((0, 0, 0.042), (2.03, 0.59, 0.024), "623721", "iron")
    plaque.build("Plaque")


if __name__ == "__main__":
    cottage()
    market()
    plaza()
    well()
    export("square")
