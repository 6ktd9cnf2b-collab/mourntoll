"""Blender 5.3 · Dorfplatz mit vier Fachwerkhäusern, Markt und Brunnentor."""

from math import acos, sin, cos, pi, tau
from pathlib import Path
import sys
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import Part, export
from inlays import bell_seal
from vault import GOLD, Module, rotate
from greenery import LEAVES, flower, ivy, leaf
from guilds import baskets, blades, signboards
from gallows import gallows

OAK, WOOD, STONE = "583b30", "906143", "827d77"
IRON, TRIM, DARK = "37363e", "d89b54", "281d1b"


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
                      "ea7713" if sy > 0 else "ffb437", bevel=0)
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
            flower(wall, p + Vector((0, 0.099+0.03*cos(i), 0.129)), 0.087,
                   "ffdec1" if i < 0 else "d03727")
    ivy(wall, (-0.34, -0.384, 0.412), 0.49, -0.13, 5)
    for part, index in zip((wall, glass), start):
        turn = rotate(angle)
        part.vertices[index:] = [Vector(anchor) + turn @ Vector(v) for v in part.vertices[index:]]


def slate_roof(wall, side):
    # Flacher als die Sparren geneigt, damit jede Bruchkante die nächste
    # Reihe von oben überlappt. Kalt polierte Oberseite und dunkle Fugen.
    frame = rotate(0 if side > 0 else pi) @ rotate(-0.45, "Z")
    rim = [(-0.23, -0.213), (0.197, -0.213), (0.25, -0.172),
           (0.25, 0.169), (0.215, 0.213), (-0.23, 0.213)]
    colors = ("50647a", "28394c", "3e5264", "334857", "405269")
    for i in range(8):
        x = (i+0.5)*0.35
        for j in range(10):
            p = Vector((side*x, 4.00-0.578*x, -3.76+j*0.439-(i%2)*0.206))
            tilt = frame @ rotate(0.035*sin(6.9*i+3.1*j), "X")
            levels = [(-0.044, 1.0), (0.028, 1.0), (0.04, 0.95)]
            rows = [[p + tilt @ Vector((u*k, y, z*k)) for u, z in rim] for y, k in levels]
            start = wall.grid(rows, colors[(i*3+j*2+i*j) % len(colors)], "iron")
            for v in range(len(rim)):
                wall.tone(start+v, "121924")
            for v in (2, 3):
                wall.tone(start+len(rim)+v, "82939d")
            for v in (0, 5):
                wall.tone(start+2*len(rim)+v, "1e2b3a")
    wall.box((2.8*side, 2.306, -1.827), (0.177, 0.149, 4.65), DARK)
    for j in range(7):
        wall.box((2.8*side, 2.338, 0.35-j*0.716), (0.213, 0.171, 0.067),
                 TRIM, "brass", bevel=0)


def cottage():
    wall, glass = Part(), Part()
    wall.grid([[(x, y, z) for x, y in [(-2.61, 0), (-2.61, 2.45), (0, 3.96),
                                      (2.61, 2.45), (2.61, 0)]] for z in (-3.7, 0)], "a3876c", "bone")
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
        beam(wall, (0, 3.98, 0.36), (2.85*s, 2.34, 0.36), 0.2, DARK)
        wall.box((2.79*s, 2.37, 0.47), (0.175, 0.175, 0.043), TRIM, "brass", rotate(pi/4, "Z"))
        wall.box((2.79*s, 2.37, 0.495), (0.115, 0.115, 0.027), IRON, "iron", rotate(pi/4, "Z"))
        beam(wall, (0, 2.52, 0.12), (1.22*s, 3.22, 0.12), 0.14)
        casement(wall, glass, (1.76*s, 1.36, 0.079))
        slate_roof(wall, s)
        ivy(wall, (2.56*s, 2.36, 0.278), 1.52 if s > 0 else 0.96, -0.18*s, 13)
        ivy(wall, (2.34*s, 2.43, 0.245), 0.69, -0.26*s, 6)
    wall.tube([(0, 4, -4.17), (0, 4, 0.44)], 0.122, IRON, "iron")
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
    for s in (-1, 1):
        for z in (0.87, 1.54):
            for foot in (0.81, 1.91):
                stall.box((s*foot, 0.39, z), (0.14, 0.78, 0.13), OAK)
            stall.box((s*1.36, 0.61, z), (1.35, 0.21, 0.082), WOOD)
        for j in range(4):
            stall.box((s*1.36, 0.791, 0.88+j*0.22), (1.46, 0.095, 0.213), WOOD)
        for j, tint in enumerate(("766e5b", "65564c", "78786c")):
            x, z = s*(0.88+0.46*j), 1.29
            levels = [0.84, 0.91, 1.01, 1.14, 1.19, 1.27+j*0.047]
            stall.tube([(x, h, z) for h in levels], [0.106, 0.152, 0.17, 0.14, 0.06, 0.053],
                       tint, "eye", 12)
            stall.tube([(x, levels[-1]-0.02, z), (x, levels[-1]+0.024, z)], 0.071, TRIM, "brass")
            stall.tube([(x, levels[-1]+0.023, z), (x, levels[-1]+0.065, z)], 0.042, OAK, "leather")
            stall.box((x, 1.036, z+0.16), (0.132, 0.113, 0.017), "eac88c", "cloth",
                      rotate(pi/4, "Z"), bevel=0)
    baskets(stall)
    stall.build("Market", occlusion=0.41)


def crypt_arch():
    """Zwei gestaffelte Spitzbögen, gebrochene Fallgatterzähne und rostige Ketten."""
    arch = Module()
    stone = ("665c54", "897c6c", "7c7164", "534f4b", "716358")
    edge, rust = "b3a68e", "7a4c32"
    face = rotate(-pi/2, "X")
    for side in (-1, 1):
        x = side * 1.29
        for i in range(5):
            arch.box((x, i*0.306-0.44, 0), (0.53, 0.302, 1.11), stone[i], "bone", bevel=0.024)
        for h in (0.16, 0.89):
            arch.box((x, h, 0), (0.74, 0.16, 1.29), edge, "bone", bevel=0.031)
        for rib in (-1, 1):
            arch.profile((x+rib*0.15, 0, 0.54), [(0.23, 0.12), (0.29, 0.12), (0.33, 0.084),
                         (0.71, 0.084), (0.76, 0.121), (0.84, 0.121)], stone[1])
        # Keilsteine und zurückgesetzte Archivolte mit eigener Bogenlinie.
        for ring, (r, width, depth, z) in enumerate(((1.97, 0.49, 0.83, 0.16), (1.86, 0.41, 0.38, -0.43))):
            step = acos(0.68/r) / 10
            for i in range(10):
                turn = side * (pi/2 - (i+0.5)*step)
                center = (-side*0.68, 0.96, z)
                tint = stone[(3*i+side) % 5] if not ring else "393338"
                arch.arc(center, r, width, depth, turn, step*0.986, tint, frame=face, bevel=0.019)
                if not ring:
                    for rail in (-1, 1):
                        arch.arc((-side*0.68, 0.96, 0.59), r+rail*0.179, 0.082, 0.115,
                                 turn, step*0.99, edge, frame=face, bevel=0.012)
                    pin = (-side*0.68 + r*sin(turn), 0.96 + r*cos(turn))
                    arch.box((*pin, 0.586), (0.113, 0.113, 0.04), rust, "iron", rotate(turn+pi/4, "Z"))
        for i in range(4):
            u = 0.21 + i*0.221
            y = 0.96 + (1.78**2 - (u+0.68)**2)**0.5
            tooth = 0.19 + 0.24 * abs(sin(3.9*i + side))
            arch.tube([(u*side, y+0.08, 0.04), (u*side, y-tooth+0.132, 0.04),
                       (u*side, y-tooth, 0.04)], [0.062, 0.052, 0.006], "544238", "iron", 4)
        # Die Kette hängt zwischen dem Anker am Bogen und der äußeren Fiale.
        pier = 1.59 * side
        arch.box((pier, 0.64, -0.061), (0.43, 1.29, 0.71), stone[0], "bone", bevel=0.026)
        arch.profile((pier, 1.23, -0.061), [(0, 0.298), (0.16, 0.29), (0.21, 0.176),
                     (0.53, 0.162), (0.58, 0.21), (0.65, 0.19), (1.32, 0.012)], stone[1])
        for i in range(10):
            t = i/9
            pos = (side*(0.62+0.97*t), 2.45-0.61*t-1.42*t*(1-t), 0.66-0.58*t*t)
            arc = rotate(side*(pi/2 + 0.97 - 1.6*t), "Z") @ rotate(pi/2*(i%2))
            arch.loop(pos, 0.053, 0.105, 0.022, rust, arc, 10)
    arch.box((0, 2.79, 0.18), (0.51, 0.63, 1.021), stone[3], "bone", rotate(pi/4, "Z"), 0.029)
    arch.loop((0, 2.76, 0.686), 0.354, 0.373, 0.048, rust)
    arch.build("CryptArch", occlusion=0.39)


def plaza():
    paving = Part()
    # Unregelmäßige, abgelaufene Kanten am Einheitsstein. Die Fugen folgen dem Dorf-Seed.
    rim = [(-0.49, -0.37), (-0.34, -0.5), (0.41, -0.48), (0.5, -0.38),
           (0.48, 0.41), (0.36, 0.5), (-0.38, 0.5), (-0.5, 0.34)]
    paving.grid([[(x*k, y, z*k) for x, z in rim] for y, k in
                 [(-0.5, 1), (0.34, 1), (0.5, 0.91)]], "c2b9ba", "bone")
    paving.build("Cobble")
    ring = Part()
    ring.box((0, 0, 0), (0.256, 0.012, 0.39), "1c2733", "iron", bevel=0)
    ring.build("Inlay")
    bell_seal()
    fence = Part()
    for i in range(-4, 5):
        x = 1.35*i
        fence.box((x, 0.36, 0), (0.24, 1.1, 0.24), OAK, bevel=0.026)
        fence.box((x, 0.85, 0), (0.28, 0.1, 0.28), IRON, "iron", bevel=0)
        if abs(i) != 2:
            fence.grid([[(x+dx*r, y, dz*r) for dx, dz in ((1,1), (-1,1), (-1,-1), (1,-1))]
                        for y, r in [(0.888, 0.14), (0.908, 0.14), (0.98, 0.018)]], IRON, "iron")
            for dx in (-0.14, 0.14):
                fence.tube([(x+dx, 0.911, -0.14), (x, 0.988, 0), (x-dx, 0.911, 0.14)],
                           0.012, TRIM, "brass", 4)
        if i < 4:
            for y in (0.24, 0.63):
                fence.box((x+0.675, y, 0), (1.35, 0.14, 0.14), "704a36")
        for y in (0.24, 0.63):
            fence.box((x, y, 0.124), (0.082, 0.082, 0.021), GOLD, "brass", rotate(pi/4, "Z"), bevel=0)
            fence.box((x, y, 0.139), (0.043, 0.043, 0.015), IRON, "iron", rotate(pi/4, "Z"), bevel=0)
    fence.build("Fence")


def masonry(part, y, radius, width, height, angle, span, tint):
    """Die Stirnseiten und die untere Fase der Keilsteine liegen im Schatten."""
    first = len(part.vertices)
    part.arc((0, y+height/2, 0), radius, width, height, angle, span, tint,
             bevel=min(0.026, height*0.14))
    for i in range(first, len(part.vertices)):
        x, h, z = part.vertices[i]
        tangent = x*cos(angle) - z*sin(angle)
        edge = abs(tangent) > (x*x + z*z)**0.5*sin(span/2) - 0.006
        shade = 0.64 if edge else 1.0
        if h < y + 0.008:
            shade *= 0.52
        part.tone(i, tuple(c*shade for c in part.colors[i]))


def well():
    body, edges = Module(), Part()
    for i in range(2, 15):
        for j in range(1 if i in (2, 14) else 4):
            angle = tau/16*(i+(0.31 if j == 1 else 0))
            top = j == 3
            # Innen- und Außenseite jedes Keilsteins folgen demselben Bogen.
            height = 0.163 if top else 0.238
            tint = ("b1a99e", "a3978a", "c4b8a4")[i%3] if top else (STONE, "918780", "706d6a")[(i+j)%3]
            masonry(body, j*0.25, 1.18, 0.52 if top else 0.42, height, angle, 0.374, tint)
    for i in range(7):
        y, z = -0.058-0.045*i, 1.31-0.23*i
        body.box((0, y, z), (1.28, 0.12, 0.22), tuple(c*(1-0.12*i) for c in (0.54, 0.5, 0.5)))
        edges.box((0, y+0.066, z+0.08), (1.25, 0.014, 0.035),
                  tuple(c*(1-0.09*i)**2 for c in (0.93, 0.41, 0.098)), "brass")
    for s in (-1, 1):
        body.box((s*1.15, 1.73, 0), (0.22, 1.7, 0.22), OAK)
        for y in (1.03, 2.33):
            body.box((s*1.15, y, 0), (0.255, 0.13, 0.255), IRON, "iron")
            body.box((s*1.15, y+0.052, 0), (0.261, 0.023, 0.261), TRIM, "brass", bevel=0)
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


def gilt_sprig(roof, side):
    """Der Trieb neben dem Glasstern rollt sich an der Traufe ein."""
    def stroke(points, radii, tint=GOLD):
        roof.tube([(side*x, y, 0.626) for x, y in points], radii, tint, "brass", 4)

    stem = [(0.357, 2.691), (0.507, 2.772), (0.643, 2.809), (0.788, 2.807),
            (0.854, 2.753), (0.961, 2.698), (1.052, 2.719), (1.061, 2.783),
            (1.015, 2.819), (0.969, 2.801), (0.978, 2.773)]
    stroke(stem, 0.013)
    stroke([(0.466, 2.747), (0.57, 2.876), (0.609, 3.024), (0.564, 3.147)],
           [0.016, 0.014, 0.01, 0.004])
    for x, y, dx, dy in [(0.474, 2.788, -0.06, 0.139), (0.536, 2.85, 0.145, 0.122),
                         (0.571, 2.935, -0.091, 0.106), (0.601, 3.002, 0.107, 0.121),
                         (0.648, 2.807, 0.126, 0.121), (0.727, 2.809, 0.199, 0.063),
                         (0.56, 2.789, 0.159, -0.059), (0.824, 2.777, -0.018, -0.096)]:
        stroke([(x, y), (x+dx*0.49, y+dy*0.61), (x+dx, y+dy)], [0.006, 0.035, 0.003])
    stroke([(1.128, 2.708), (1.18, 2.735), (1.232, 2.684)], 0.012, TRIM)


def well_roof():
    """Das Joch bleibt leer. Über der Winde sitzt der Stern aus Glas."""
    roof = Module()
    copper = ("32656b", "467a7f", "315967", "3b7379")
    for s in (-1, 1):
        beam(roof, (0, 3.66, 0), (1.72*s, 2.48, 0), 0.145)
        # Überlappende Kupfertafeln und ein geknickter Traufrand.
        for i in range(6):
            x = 0.16 + 0.301*i
            for j in range(4):
                roof.box((s*x, 3.81-0.7*x, (j-1.5)*0.286+0.12),
                         (0.411, 0.086, 0.274), copper[(i+3*j)%4], "iron",
                         rotate(-s*0.545, "Z"), bevel=0.012)
            roof.tube([(s*(x+0.15), 3.77-0.7*x, z) for z in (-0.42, 0.69)],
                      0.011, "172e38", "iron", 4)
        for z in (-0.42, 0.69):
            beam(roof, (0, 3.79, z), (1.83*s, 2.49, z), 0.13, DARK)
            roof.tube([(0, 3.83, z+0.07), (1.67*s, 2.65, z+0.07),
                       (1.86*s, 2.58, z+0.07), (1.92*s, 2.71, z+0.07)],
                      [0.02, 0.02, 0.052, 0.015], GOLD, "brass", 6)
        roof.box((s*1.72, 2.49, 0.12), (0.176, 0.158, 1.24), WOOD)
        beam(roof, (1.13*s, 2.4, 0), (1.76*s, 2.4, 0), 0.16)
        for i in range(3):
            roof.loop((1.66*s, 2.33-0.106*i, 0), 0.041, 0.073,
                      0.015, TRIM, rotate(i * pi / 2), 8)
        gilt_sprig(roof, s)
    roof.profile((0, 3.8, 0), [(-0.48, 0.095), (0.75, 0.095), (0.788, 0.055)],
                 IRON, "iron", 8, rotate(pi/2, "X"))
    for z in (-0.47, 0.1, 0.72):
        roof.profile((0, 3.8, z), [(0, 0.102), (0.055, 0.102)], GOLD, "brass", frame=rotate(pi/2, "X"))
    roof.box((0, 3.8, 0.79), (0.15, 0.15, 0.048), GOLD, "brass", rotate(pi/4, "Z"))
    roof.box((0, 3.8, 0.82), (0.096, 0.096, 0.031), IRON, "iron", rotate(pi/4, "Z"))
    roof.grid([[(-1.53, 2.59, z), (0, 3.73, z), (1.53, 2.59, z)]
               for z in (0.4, 0.565)], "492d24", "leather")
    for i in range(-4, 5):
        h = 1.01 - abs(i)*0.198
        roof.box((i*0.27, 2.58+h/2, 0.57), (0.256, h, 0.092), "192329" if i % 2 else "1f2c30")
    roof.box((0, 2.584, 0.62), (3.17, 0.13, 0.157), DARK)
    roof.box((0, 2.61, 0.7), (3.13, 0.033, 0.034), TRIM, "brass")
    center = Vector((0, 3.024, 0.687))
    roof.tube([center, center+Vector((0, 0, 0.04))], 0.36, "102933", "iron", 16)
    roof.loop(center, 0.372, 0.372, 0.018, GOLD)
    eye = Part()
    for i in range(8):
        a = i*tau/8
        reach = 0.32 if i%2 == 0 else 0.227
        roof.tube([center+Vector((r*cos(a), r*sin(a), 0.056)) for r in (0.056, reach)],
                  [0.071, 0.007], "ffcf75", "brass", 4)
        eye.tube([center+Vector((r*cos(a), r*sin(a), 0.089)) for r in (0.05, reach*0.93)],
                 [0.044, 0.003], "ffe799", "eye", 4)
    roof.build("WellRoof", occlusion=0.42)
    eye.tube([(0, 3.024, 0.72), (0, 3.024, 0.78), (0, 3.024, 0.841)],
             [0.098, 0.085, 0.027], "fff5c3", "eye", 8)
    eye.build("WellGlass")


def planter():
    pot = Module()
    for j in range(3):
        for i in range(8):
            angle = tau/8*(i+0.5*(j%2))
            tint = ("997d64", "9e9288", "837267")[(i+j)%3]
            masonry(pot, j*0.146, 0.268+0.046*j, 0.142, 0.141, angle, 0.764, tint)
    pot.profile((0, 0, 0), [(0.432, 0.352), (0.447, 0.336)], DARK, "leather", 10)
    pot.build("Planter")


if __name__ == "__main__":
    cottage()
    market()
    crypt_arch()
    gallows()
    signboards()
    blades()
    plaza()
    well()
    well_roof()
    planter()
    export("square")
