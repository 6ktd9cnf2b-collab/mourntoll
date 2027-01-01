"""Blender 5.3 · blender -b --factory-startup -P tools/pilgrim_weapons.py -- --gallery"""

from math import cos, sin, tau, pi
from pathlib import Path
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from characters import FINISH, rgb
from workshop import Part, export

# Vom Zentrum der hinteren Faust in Richtung -Z, in Metern. Die Schlagdistanz
# des exportierten Netzes prüft tests/test_strikes.gd gegen den Beutekatalog.
LENGTH = {
    "PilgrimBlade": 0.95, "Bronze": 0.95, "Dirk": 0.50,
    "Greatsword": 1.45, "Hatchet": 0.65, "Greataxe": 1.35,
    "Cleaver": 0.75, "Mallet": 0.70, "Maul": 1.30,
    "Mace": 0.80, "Pike": 2.37, "Fork": 1.97,
    "Halberd": 1.87, "Blacksword": 1.01, "Diamondaxe": 1.33,
    "Firewhip": 1.80, "Hrunting": 0.96, "Greenaxe": 1.37,
    "Carnwennan": 0.46, "Ruyi": 1.88, "Balmung": 1.43,
    "Harpe": 0.87, "Mjolnir": 0.69, "Gaebolg": 2.10,
    "Parashu": 1.30, "Kusanagi": 0.94, "Rostam": 0.84,
    "Trident": 2.08, "Durendal": 1.02, "Gram": 1.49,
    "Pelias": 2.27, "Trishula": 2.00, "Heracles": 1.31,
    "Gungnir": 2.21, "Vajra": 0.70, "Excalibur": 1.47,
}
ADJUSTABLE = ("Bronze", "Dirk", "Hatchet", "Cleaver", "Mallet", "Mace")
GRIPS = {"": 0, "Short": -0.07, "Long": 0.22}
GOLD, BRONZE, GILT = "ad8753", "825b42", "caae77"
SILVER, STEEL, EDGE = "a0a9b0", "515864", "d8dedf"
EBONY, HIDE, OAK = "241f24", "513a2f", "694937"
JADE, RUBY, FROST = "397f71", "a12719", "93c2cd"
FINISH.update(enamel=(0.22, 0.16), ember=(0.15, 0.04), crystal=(0.244, 0.22),
              wood=(0.535, 0), wire=(0.46, 0.52))


class Forging(Part):
    """Polierte Rundungen nur an gedrechselten und gebogenen Teilen."""

    def tube(self, points, radii, tint, kind="skin", sides=8, flat=1.0):
        start = len(self.faces)
        first = super().tube(points, radii, tint, kind, sides, flat)
        if sides >= 8 or kind in ("leather", "wire", "ember"):
            self.smooth_mantle(start)
        return first

    def oval(self, center, scale, tint, kind="skin", sides=12, rings=8):
        start = len(self.faces)
        first = super().oval(center, scale, tint, kind, sides, rings)
        self.smooth_mantle(start)
        return first


def collar(m, center, width, radius, tint=GOLD, kind="brass", sides=16):
    rim = min(width * 0.21, 0.006)
    points = [(0, 0, -center + t) for t in (width/2, width/2-rim, -width/2+rim, -width/2)]
    m.tube(points, [radius*0.9, radius, radius, radius*0.9], tint, kind, sides)


def braid(m, start, end, radius, turns, tint, thickness=0.004, kind="wire"):
    count = int(abs(turns)*15)
    m.tube([(radius*cos(tau*turns*i/count), radius*sin(tau*turns*i/count),
             -start-(end-start)*i/count) for i in range(count+1)], thickness, tint, kind, 5)


def handle(m, end, long=False, dye=HIDE, trim=GOLD, shaft=OAK):
    # Die Hand umschließt den Wickel. Beschläge und Nietköpfe liegen daneben.
    grip = min(end, 0.38 if long else 0.093)
    m.tube([(0, 0, -z) for z in (-0.112, -0.04, grip, end)],
           [0.026, 0.026, 0.023, 0.021], shaft, "wood", 14)
    # Umgeschlagene, leicht überlappende Lederstreifen statt eines glatten Griffs.
    rows = []
    turns = round((grip + 0.082) / (0.021 if long else 0.017))
    for j in range(16*turns+1):
        a = tau*j/16
        u = j/(16*turns)
        r = 0.0295 + 0.0016*cos(u*tau) - 0.002*u
        d = -0.082 + (grip+0.082)*u
        rows.append([((r+t)*cos(a), (r+t)*sin(a), -d-h) for h,t in
                     [(-0.011,-0.002), (-0.008,0.001), (0.006,0.0015), (0.011,-0.0007)]])
    start = len(m.faces)
    m.grid(rows, dye, "leather", False, False, True)
    m.smooth_mantle(start, False)
    if dye in (EBONY, "eee1c5"):
        braid(m, -0.085, grip, 0.031, -turns/2, trim, 0.00135)
    for d in (-0.091, grip):
        collar(m, d, 0.023, 0.034, STEEL, "iron")
        for t in (-0.009, 0.009):
            collar(m, d+t, 0.005, 0.035, trim)
    if end > grip + 0.36:
        if long:
            # Eiserne Schaftfedern mit Rundkopfnieten schützen das Holz.
            for s in (-1, 1):
                m.tube([(0.023*s, 0, -end+z) for z in (0.02, 0.19, 0.33)],
                       [0.018, 0.012, 0.002], STEEL, "iron", 6, 0.44)
                for z in (0.12, 0.21):
                    m.oval((0.028*s, 0, -end+z), (0.004, 0.006, 0.006), trim, "brass", 8, 4)
        d = grip+(end-0.1-grip)*0.43
        collar(m, d, 0.024, 0.026, STEEL, "iron")
        collar(m, d, 0.007, 0.028, trim)
    if end > grip + 0.1:
        collar(m, end-0.052, 0.073, 0.033, STEEL, "iron")
        for d in (end-0.086, end-0.021):
            collar(m, d, 0.012, 0.036, trim)
    collar(m, -0.114, 0.043, 0.036, STEEL, "iron")
    collar(m, -0.127, 0.009, 0.038, trim)


def jewel(m, d, color, size, offset=0, side=False, setting=GOLD):
    # Rund geschliffene Einlage mit abgesetzter Zarge und Treibrand.
    for sign in (-1, 1):
        def at(x, y, z):
            return (sign*y, x, -d+z) if side else (x, sign*y, -d+z)
        def disc(start, stop, r, s, tint, kind):
            m.tube([at(0, offset+size*t, 0) for t in (start, stop)],
                   [size*r, size*s], tint, kind, 16)
        disc(-0.31, 0.11, 1, 0.91, setting, "brass")
        disc(0.1, 0.17, 0.88, 0.79, STEEL, "iron")
        disc(0.16, 0.27, 0.69, 0.6, setting, "brass")
        if color:
            disc(0.25, 0.46, 0.49, 0.37, color, "enamel")
        else:
            disc(0.25, 0.32, 0.46, 0.44, SILVER, "iron")


def edge(m, start, end, width, tint=SILVER, shape=None, bend=0, gleam=EDGE):
    # Hohlkehle, Mittelsteg, dunkle Flanken und schmale blanke Schneidfasen.
    shape = shape or [(0, 0.53), (0.36, 1), (0.72, 0.65), (1, 0.01)]
    section = [(-1, 0), (-0.84, -0.16), (-0.29, -0.32), (0, -0.22),
               (0.29, -0.32), (0.84, -0.16), (1, 0)]
    section += [(x, -y) for x, y in section[-2:0:-1]]
    rows = []
    for t, w in shape:
        rows.append([(x*width*w+bend*sin(t*pi), y*width*w, -start-(end-start)*t)
                     for x, y in section])
    first = m.grid(rows, tint, "iron")
    for j in range(first, len(m.vertices)):
        i = (j-first) % 6
        if not i:
            m.tone(j, gleam)
        elif i == 3:
            m.tone(j, [v*0.42 for v in rgb(tint)])


def quillons(m, d, width, bow, trim, wings):
    for sign in (-1, 1):
        def arc(t):
            return (sign*width*t, 0, -d+bow*(1.9*t*t-0.9*t))
        # Die beiden Arme verjüngen sich bis zum aufgestauchten Ende.
        path = [arc(i/14) for i in range(15)]
        radii = [0.013 + 0.02*(1-i/14)**2 + 0.003*(i/14)**10 for i in range(15)]
        m.tube(path, radii, trim, "brass", 10, 0.78)
        m.oval(path[-1], (0.014, 0.017, 0.021), trim, "brass")
        if width >= 0.125:
            for face in (-1, 1):
                line = [(x, face*r*0.83, z) for (x,y,z), r in zip(path, radii)]
                m.tube(line, 0.0021, SILVER if not wings else GILT, "wire", 5)
        for i in range(wings):
            x = 0.77 - i*0.18
            h = 0.163-i*0.036
            base = arc(x-0.13)
            m.tube([(base[0]+sign*h*0.21*sin(t*2.7), 0, base[2]-h*t) for t in
                    (0, 0.19, 0.42, 0.71, 1)], [0.016, 0.014, 0.009, 0.004, 0.0007],
                   trim, "brass", 7, 0.49)


def pommel(m, trim, stone, broad):
    d = -0.162
    r = 0.057 if broad else 0.043
    m.tube([(0, r*y, -d) for y in (-0.52, -0.37, -0.23, 0.23, 0.37, 0.52)],
           [r*scale for scale in (0.63, 0.96, 1, 1, 0.96, 0.63)], trim, "brass", 22)
    jewel(m, d, stone, r*0.61, r*0.5, setting=trim)
    for i in range(16):
        a = i*tau/16
        m.tube([(0.9*r*cos(a), r*y, -d+0.9*r*sin(a)) for y in (-0.39, 0.39)],
               0.0028, STEEL, "iron", 5)


# Halbbreite der Klinge und Parierstange, Biegung, Stahl, Beschlag, Stein.
SWORDS = {
    "PilgrimBlade": (0.052, 0.146, 0.026, SILVER, STEEL, None),
    "Bronze": (0.076, 0.117, -0.039, "a4774d", BRONZE, None),
    "Dirk": (0.053, 0.088, 0.03, SILVER, BRONZE, None),
    "Greatsword": (0.066, 0.234, 0.015, SILVER, BRONZE, None),
    "Blacksword": (0.077, 0.195, -0.095, "272733", "796855", RUBY),
    "Hrunting": (0.059, 0.104, 0.005, "879bb1", SILVER, "b8633a"),
    "Carnwennan": (0.046, 0.077, -0.033, "dddcef", GILT, JADE),
    "Balmung": (0.079, 0.237, -0.08, "8298b0", GILT, RUBY),
    "Harpe": (0.066, 0.117, 0.064, "b0ccbf", GOLD, "768d79"),
    "Kusanagi": (0.055, 0.11, 0.0, "8faea8", GOLD, JADE),
    "Durendal": (0.063, 0.178, 0.008, "adc7de", GOLD, "3d5577"),
    "Gram": (0.069, 0.225, 0.105, "896259", GILT, RUBY),
    "Excalibur": (0.074, 0.248, -0.123, "c1e6ff", GILT, "65869a"),
}
GREAT = ("Greatsword", "Balmung", "Gram", "Excalibur")


def sword(m, name, length, change):
    width, span, bow, metal, trim, stone = SWORDS[name]
    width *= 0.71
    d = (0.426 if name in GREAT else 0.131) + max(0, change)
    leather = "eee1c5" if name == "Carnwennan" else EBONY if name in ("Blacksword", "Excalibur") else HIDE
    handle(m, d, name in GREAT, leather, trim)
    shape = [(0, 0.82), (0.12, 1), (0.69, 0.82), (0.90, 0.58), (1, 0.01)]
    curve = 0
    if name == "Bronze":
        shape = [(0, 0.56), (0.31, 0.62), (0.66, 1), (0.86, 0.71), (1, 0.01)]
    elif name in ("Dirk", "Carnwennan", "Harpe"):
        curve = {"Dirk": 0.009, "Carnwennan": -0.026, "Harpe": 0.063}[name]
        shape = [(i/14, 1.0-0.99*(i/14)**3) for i in range(15)]
    elif name in ("Blacksword", "Excalibur", "Gram"):
        shape = [(0, 0.91), (0.08, 1), (0.19, 0.91), (0.68, 0.82), (0.91, 0.49), (1, 0.01)]
    elif name == "Hrunting":
        shape = [(0, 1), (0.8, 0.83), (0.96, 0.60), (1, 0.015)]
    edge(m, d, length, width, metal, shape, curve, "a9b5c8" if name == "Blacksword" else EDGE)
    wings = {"Blacksword": 2, "Balmung": 1, "Excalibur": 3}.get(name, 0)
    if name == "Kusanagi":
        collar(m, d, 0.027, span, GOLD, "brass", 8)
        collar(m, d+0.02, 0.048, 0.059, JADE, "enamel")
    elif name == "Hrunting":
        m.box((0, 0, -d), (2*span, 0.072, 0.053), SILVER, "iron")
        m.oval((0, 0, 0.152), (0.076, 0.046, 0.052), trim, "brass", 10, 5)
    else:
        quillons(m, d, span, bow, trim, wings)
    if name == "Greatsword":
        quillons(m, d+0.19, 0.105, -0.022, STEEL, 0)
    if name == "Harpe":
        m.tube([(0.057, 0, -0.51), (-0.049, 0, -0.6), (-0.182, 0, -0.64),
                (-0.27, 0, -0.61)], [0.059, 0.05, 0.029, 0.001], metal, "iron", 4, 0.44)
    jewel(m, d, stone, 0.034 if name in GREAT else 0.027, 0.027, setting=trim)
    if name != "Hrunting":
        pommel(m, trim, stone, name in GREAT)
    if not curve and stone:
        inlay = stone if name in ("Blacksword", "Gram", "Excalibur") else trim
        for sign in [-1, 1]:
            m.tube([(0, width*sign*h, -d-t*(length-d)) for t, h in
                    [(0.01, 0.24), (0.17, 0.24), (0.48, 0.21), (0.78, 0.185)]],
                   [0.0045, 0.003, 0.002, 0.0005], inlay, "enamel", 4)
        if name in ("Blacksword", "Excalibur", "Balmung", "Gram"):
            for face in (-1, 1):
                for s in (-1, 1):
                    for i in range(6):
                        z = -d-(0.27+0.052*i)*(length-d)
                        x = width*s*(0.39-0.009*i)
                        y = face*width*(0.296-0.006*i)
                        m.tube([(x*0.46,y,z-0.015), (x,y,z), (x*0.77,y,z-0.017)],
                               [0.0005,0.0018,0.0004], GILT, "brass", 4)
        if name in GREAT:
            jewel(m, d+0.123, stone, 0.014, width*0.23, setting=trim)

# Länge der Schneide, Abstand vom Schaft und Tiefe des Barts.
AXES = {
    "Hatchet": (0.213, 0.156, 0.08, SILVER, BRONZE),
    "Cleaver": (0.26, 0.19, 0.36, "899cb3", GILT),
    "Greataxe": (0.41, 0.221, 0.082, SILVER, GOLD),
    "Diamondaxe": (0.406, 0.231, 0.13, "7198ac", GILT),
    "Greenaxe": (0.408, 0.264, 0.24, "416c5d", GILT),
    "Parashu": (0.468, 0.233, 0.01, "986551", GILT),
}


def crescent(m, center, span, drop, beard, metal, trim, crystal=False):
    # Der hohle Ausschnitt öffnet sich am Schaft. Die dünne Schneide sitzt
    # auf einem zweiten Halbmond, mit eigener Fase und beidseitiger Zierlinie.
    def arc(t, r, face):
        h = sin(t*pi)
        offset = (t-0.5-beard*(1-t)**3)*span
        inside = (0.60-0.38*h)*drop
        y = inside + ((0.60+0.40*h)*drop-inside)*r
        return (face, y, -center-offset)

    count = 16 if crystal else 24
    for side in (-1, 1):
        for j in range(count):
            a, b = j/count, (j+1)/count
            rows = []
            for t in (a, b):
                height = (0.002+0.026*sin(t*pi))*side
                cut = [(0, 0), (0.14, 0.76), (0.52, 1), (0.85, 0.45), (1, 0)]
                row = []
                for i, (r, s) in enumerate(cut):
                    u = t
                    if crystal and i in (1, 2, 3):
                        phase = tau*(t*6.37+i*0.35)
                        r += 0.092*sin(phase)
                        s += 0.22*cos(phase*0.77)
                        u += 0.038*sin(phase+2.7)*sin(pi*t)
                    row.append(arc(u, r, height*s))
                rows.append(row)
            if crystal:
                # Gebrochene Reflexe auf unregelmäßig versetzten Dreiecksflächen.
                colors = ("668498", "9fbfcb", "9fbdc8", "819da9", "8caebd", "739aac", "6b8795")
                for col in range(4):
                    quad = [rows[0][col], rows[1][col], rows[1][col+1], rows[0][col+1]]
                    if (j+col) % 2:
                        quad = quad[1:]+quad[:1]
                    for k, indices in enumerate([(0,1,2), (0,2,3)]):
                        tint = colors[(j*3+k*4+col*5+side) % len(colors)]
                        tri = []
                        for idx in indices:
                            p = quad[idx]
                            hue = EDGE if abs(p[0]) < 0.0001 else tint
                            tri.append(m.vertex(p, hue, "crystal"))
                        m.faces.append(tuple(tri if side*drop > 0 else tri[::-1]))
                continue
            first = m.grid(rows, metal, "iron", False, False, side*drop < 0)
            for i in [first, first+5]:
                m.tone(i, trim)
                m.tone(i+4, EDGE)
        points = [arc(i/count, 0.32, side*(0.002+0.024*sin(i*pi/count))) for i in range(1, count)]
        if not crystal:
            m.tube(points, 0.0021, trim, "brass", 5)
    # Der Steg verbindet die Sichel mit dem Schaft.
    m.tube([(0, 0, -center), (0, drop*0.18, -center), (0, drop*0.4, -center)],
           [0.053, 0.042, 0.058], metal, "iron", 8, 0.67)


def axe(m, name, length):
    span, drop, beard, metal, trim = AXES[name]
    d = length-span/2
    handle(m, d, d > 0.8, "153634" if name == "Greenaxe" else HIDE, trim)
    collar(m, d, 0.136, 0.049, STEEL, "iron", 8)
    for sign in (-1, 1):
        collar(m, d+sign*0.064, 0.018, 0.055, trim)
    crescent(m, d, span, -drop, beard, metal, trim, name == "Diamondaxe")
    if name in ("Greataxe", "Diamondaxe"):
        crescent(m, d, span, drop, beard, metal, trim, name == "Diamondaxe")
    elif name in ("Greenaxe", "Parashu"):
        m.tube([(0, 0, -d), (0, 0.108, -d), (0, 0.215, -d+0.078)],
               [0.079, 0.042, 0.001], trim, "brass", 5)
        edge(m, d+0.077, length, 0.047, metal)
    else:
        m.box((0, 0.066, -d), (0.089, 0.082, 0.111), BRONZE, "brass")
        m.box((0, 0.117, -d), (0.096, 0.032, 0.122), trim, "brass")
    jewel(m, d, FROST if name == "Diamondaxe" else None, 0.031, 0.052, True, trim)
    if name == "Diamondaxe":
        collar(m, d+0.098, 0.069, 0.038, STEEL, "iron")
        collar(m, d+0.119, 0.009, 0.042, trim)
        for side in (-1, 1):
            for face in (-1, 1):
                for sign in (-1, 1):
                    m.tube([(face*x, sign*y, -d+side*z) for x,y,z in
                            [(0.036,0,0.038), (0.032,0.041,0.035), (0.022,0.074,0.046),
                             (0.019,0.107,0.093), (0.012,0.132,0.127)]],
                           [0.012,0.009,0.007,0.004,0.0007], trim, "brass", 7)
        collar(m, d-0.132, 0.052, 0.038, STEEL, "iron")
        for i in range(5):
            a = tau*i/5
            m.tube([(0.037*cos(a), 0.037*sin(a), -d-0.078),
                    (0.043*cos(a), 0.043*sin(a), -d-0.119),
                    (0.028*cos(a), 0.028*sin(a), -d-0.164)],
                   [0.006, 0.018, 0.001], "738ea0", "crystal", 5)


def hammer(m, name, length):
    if name == "Maul":
        d = length-0.166
        handle(m, d, True)
        profile = [(-0.28, 0.149), (-0.255, 0.166), (-0.185, 0.144), (-0.08, 0.096),
                   (0.094, 0.105), (0.162, 0.094), (0.21, 0.059), (0.259, 0.031)]
        m.tube([(0, y, -d) for y, _ in profile], [r for _, r in profile], BRONZE, "brass", 16)
        for y, r in [(-0.267, 0.166), (0.125, 0.112), (-0.08, 0.11)]:
            m.tube([(0, y-0.014, -d), (0, y+0.014, -d)], r, GOLD, "brass", 16)
        for i in range(12):
            a = i*tau/12
            m.tube([(r*cos(a), y, -d+r*sin(a)) for y, r in [(-0.213, 0.144), (-0.08, 0.095)]],
                   [0.009, 0.007], SILVER, "iron", 6)
    else:
        thunder = name == "Mjolnir"
        d = length-(0.099 if thunder else 0.078)
        handle(m, d)
        width = 0.126 if thunder else 0.103
        m.box((0, 0, -d), (0.117, 2.2*width, 0.146 if thunder else 0.112), STEEL, "iron", bevel=0.023)
        for s in [-1, 1]:
            m.box((0, s*width, -d), (0.128, 0.066, 2*(length-d)), SILVER, "iron", bevel=0.021)
            m.box((0, s*(width-0.033), -d), (0.131, 0.012, 1.8*(length-d)), GOLD, "brass")
            if thunder:
                for side in [-1, 1]:
                    m.tube([(s*0.059, side*y*0.82, -d+z*0.81) for y, z in
                            [(0.064,-0.085), (0.095,-0.012), (0.06,0.008), (0.097,0.074)]],
                           0.003, SILVER, "iron", 4)
    jewel(m, d, FROST if name == "Mjolnir" else None, 0.029, 0.098 if name == "Maul" else 0.061, True)


def club(m, name, length):
    if name == "Heracles":
        handle(m, 0.66, True)
        m.tube([(0, 0, -t) for t in (0.57, 0.78, 1.03, 1.21, length)],
               [0.035, 0.082, 0.099, 0.117, 0.091], OAK, "wood", 14)
        for d, r in [(0.785, 0.088), (1.189, 0.119)]:
            collar(m, d, 0.087, r, BRONZE)
            collar(m, d, 0.024, r+0.005)
        for i in range(13):
            a, t = i*2.4, 0.83+i*0.023
            m.tube([(0.085*cos(a), 0.085*sin(a), -t), (0.142*cos(a), 0.142*sin(a), -t+0.066)],
                   [0.032, 0.008], "947556", "wood", 6)
        return
    if name == "Rostam":
        d = length-0.22
        handle(m, d, shaft=EBONY)
        # Stirn, Maul, Nasenring und nach hinten gebogene Hörner.
        m.oval((0, 0, -d), (0.084, 0.126, 0.109), "765044", "brass")
        m.oval((0, -0.115, -d+0.013), (0.066, 0.11, 0.061), BRONZE, "brass")
        for s in (-1, 1):
            m.tube([(s*x, y, -d-z) for x, y, z in
                    [(0.028,0.053,0.054), (0.119,0.085,0.126), (0.135,0.16,0.189), (0.114,0.22,0.22)]],
                   [0.047, 0.034, 0.02, 0.001], GILT, "brass")
            m.oval((s*0.072,-0.051,-d-0.021), (0.017,0.013,0.013), RUBY, "enamel", 8, 5)
            m.tube([(s*0.069,-0.066,-d+0.04), (s*0.093,0.021,-d+0.009),
                    (s*0.063,0.041,-d-0.062)], 0.006, GOLD, "brass", 6)
        m.tube([(0,-0.22+0.046*cos(tau*i/16),-d+0.046*sin(tau*i/16)) for i in range(17)],
               0.008, GOLD, "brass", 6)
        return
    vajra = name == "Vajra"
    handle(m, length-0.29, shaft=EBONY)
    if not vajra:
        braid(m, 0.122, length-0.33, 0.03, 8, SILVER, 0.004)
    # Spangen des Donnerkeils bzw. geschmiedete Flügel des Streitkolbens.
    for sign in (1, -1) if vajra else (1,):
        tip = length if sign == 1 else 0.28
        size = 0.328 if sign == 1 else 0.164
        m.tube([(0,0,sign*(-tip+size*t)) for t in (1, 0.66, 0.3, 0)],
               [0.057, 0.046, 0.063, 0.009], "719e92" if vajra else BRONZE, "enamel" if vajra else "brass")
        collar(m, sign*(tip-size*0.96), 0.034, 0.072)
        for i in range(6):
            a = i*tau/6
            path = [(0.09,1), (0.33,0.64), (0.29,0.27), (0.035,0.035)] if vajra else [
                    (0.22,1), (0.27,0.75), (0.46,0.49), (0.31,0.43), (0.23,0.21), (0.24,0.08)]
            m.tube([(size*r*cos(a), size*r*sin(a), sign*(-tip+size*t)) for r, t in path],
                   [size*0.096]*(len(path)-1)+[size*0.034], GILT if vajra else SILVER, "brass" if vajra else "iron",
                   6 if vajra else 4, 1 if vajra else 0.46)

POLES = ("Pike", "Fork", "Halberd", "Ruyi", "Gaebolg", "Trident", "Pelias", "Trishula", "Gungnir")


def pole(m, name, length):
    neck = length-0.51
    tint = {"Trident": "507f7e", "Gungnir": GILT, "Gaebolg": "964436",
            "Trishula": "bc894e", "Fork": BRONZE}.get(name, SILVER)
    handle(m, neck, True, shaft="a82d22" if name == "Ruyi" else OAK)
    if name == "Ruyi":
        m.tube([(0,0,-neck+0.02), (0,0,-length)], [0.036,0.043], "9c1724", "leather", 12)
        for d in (length-0.11, 0.53):
            collar(m, d, 0.21, 0.05, GOLD)
            for i in range(-2,3):
                collar(m, d+0.041*i, 0.016, 0.055, BRONZE if i%2 else GILT)
        return
    collar(m, neck, 0.09, 0.056, GOLD)
    edge(m, neck, length, 0.059 if name in ("Pelias", "Gungnir") else 0.039, tint)
    if name == "Halberd":
        crescent(m, neck, 0.367, -0.192, 0.07, SILVER, GILT)
        m.tube([(0,0,-neck), (0,0.138,-neck+0.037), (0,0.188,-neck+0.144)],
               [0.081,0.045,0.003], SILVER, "iron", 4)
        jewel(m, neck, RUBY, 0.04, 0.062, True)
    elif name in ("Trident", "Trishula", "Fork"):
        for s in (-1, 1):
            if name == "Trishula":
                path = [(0,0), (0.157,0.11), (0.182,0.23), (0.13,0.34), (0.179,0.458)]
            elif name == "Trident":
                path = [(0,0), (0.12,0.064), (0.136,0.14), (0.136,0.38), (0.15,0.473)]
                m.tube([(s*0.136,0,-neck-0.373), (s*0.209,0,-neck-0.316)],
                       [0.041, 0.002], GILT, "brass", 4)
            else:
                path = [(0,0), (0.15,0.008), (0.157,0.055), (0.157,0.383), (0.157,0.428)]
            m.tube([(s*x,0,-neck-z) for x, z in path], [0.044, 0.035, 0.023, 0.031, 0.001], tint, "brass", 6)
        jewel(m, neck, RUBY if name == "Trishula" else FROST, 0.034, 0.05)
    elif name == "Gaebolg":
        for i in range(3):
            for s in (-1, 1):
                d = neck+0.31-i*0.094
                m.tube([(0,0,-d), (s*0.074,0,-d+0.071), (s*(0.092+i*0.027),0,-d+0.165)],
                       [0.036, 0.027, 0.001], EDGE, "bone", 5)
    elif name in ("Pelias", "Gungnir"):
        quillons(m, neck, 0.12, 0.066, GOLD, 2 if name == "Gungnir" else 0)
        jewel(m, neck, FROST if name == "Gungnir" else RUBY, 0.042, 0.046)
        for i in range(3):
            jewel(m, neck+0.118+0.061*i, JADE, 0.016, 0.019)
    if name in ("Pike", "Gungnir", "Trishula"):
        cloth = {"Pike": "216b78", "Gungnir": "344579", "Trishula": "bb2c11"}[name]
        for j in range(2):
            # Die Quasten liegen neben dem Schaft, unterhalb der vordersten Hand.
            m.tube([(0,0,-neck+0.055), (0.026,-0.092,-neck+0.115),
                    (0.08-j*0.123,-0.18,-neck+0.244), (0.034-j*0.168,-0.121,-neck+0.407-j*0.089)],
                   [0.019, 0.047, 0.041, 0.003], cloth, "cloth", 4, 0.32)


def whip(m, length):
    # Der Griff bleibt fest. Acht Bogenformen in gleich langen Schritten
    # vermeiden das Schrumpfen einer einfachen Überblendung zur Spirale.
    pivot = 0.306
    handle(m, 0.172, dye="492720")
    # Gebogener Pferdehals aus patinierter Bronze mit Mähne, Trense und Öse.
    patina = "40766a"
    collar(m, 0.133, 0.054, 0.036, patina, "brass")
    for d in (0.117, 0.129, 0.161):
        collar(m, d, 0.005, 0.037, GOLD)
    m.tube([(x,0,-z) for x,z in [(0,0.154), (0,0.192), (-0.017,0.222), (-0.027,0.248),
            (-0.026,0.271), (-0.015,0.281), (0.002,0.281), (0.023,0.268), (0.041,0.261)]],
           [0.029,0.037,0.033,0.028,0.024,0.025,0.022,0.016,0.015], patina, "brass", 16)
    m.oval((-0.003,0,-0.262), (0.025,0.026,0.025), patina, "brass")
    m.oval((0.045,0,-0.26), (0.016,0.018,0.017), patina, "brass")
    for s in (-1, 1):
        m.tube([(-0.02,s*0.012,-0.287), (-0.024,s*0.014,-0.305), (-0.035,s*0.015,-0.314)],
               [0.007,0.005,0.001], GOLD, "brass", 8)
        m.oval((0.005,0.023*s,-0.275), (0.005,0.006,0.004), RUBY, "enamel")
        m.oval((0.051,0.015*s,-0.263), (0.004,0.003,0.004), EBONY, "leather", 8, 5)
        m.tube([(-0.03,s*0.01,-0.29), (-0.014,s*0.026,-0.261), (0.04,s*0.018,-0.25),
                (0.037,s*0.011,-0.277)], 0.0025, GOLD, "brass", 5)
    for i in range(10):
        t = i/10
        x, z = -0.02-0.032*sin(t*pi/1.26), -0.289+0.091*t
        m.tube([(x,0,z), (x-0.012,0,z+0.015), (x-0.014,0,z+0.031)],
               [0.009,0.008,0.001], BRONZE, "brass", 7)
    m.tube([(0.015*cos(tau*i/20),0,-0.297+0.015*sin(tau*i/20)) for i in range(21)],
           0.005, GOLD, "brass", 8)
    start = len(m.vertices)
    knots = 80
    tail = length-pivot
    for j in range(3):
        points, radii = [], []
        for i in range(knots+1):
            t = i/knots
            r = (0.011-0.007*t)*(1-t**18)
            a = tau*(7*t+j/3)
            points.append((r*cos(a), r*sin(a), -pivot-t*tail))
            radii.append(0.0125-0.0105*t)
        m.tube(points, radii, ("ff7a0e","831e0b","341711")[j], "ember" if j == 0 else "leather", 6)
    for i in range(34):
        d = pivot+0.024+i/40*tail
        flare = 0.45+0.55*sin(i*1.72)**2
        twist = i*2.39996
        points = []
        for j in range(11):
            t = j/10
            angle = twist + t*1.19
            r = 0.008+flare*t*(0.043+0.017*sin(t*tau+i))
            points.append((r*cos(angle), r*sin(angle), -d-flare*t*0.161))
        m.tube(points, [0.009*flare*(1-j/10)**1.37+0.0002 for j in range(11)],
               "ed4905" if i%3 else "ff970e", "ember", 5)
    # Leicht gewellt für das Standbild in Inventar und Waffenkammer.
    m.shapes["Serpent"] = {
        i: (x+0.156*sin(2.6*pi*(-z-pivot)/tail), y, (z+pivot)*0.82-pivot)
        for i, (x, y, z) in enumerate(m.vertices) if i >= start
    }
    for k in range(1,9):
        angle = k*0.84
        radius = tail/angle
        shape = {}
        for i in range(start,len(m.vertices)):
            x,y,z = m.vertices[i]
            a = angle*(-z-pivot)/tail
            shape[i] = ((radius+x)*cos(a)-radius, y+0.013*a, -pivot-(radius+x)*sin(a))
        m.shapes[f"Coil{k}"] = shape


def make(name, length, change):
    m = Forging()
    if name in SWORDS:
        sword(m, name, length, change)
    elif name in AXES:
        axe(m, name, length)
    elif name in POLES:
        pole(m, name, length)
    elif name in ("Maul", "Mallet", "Mjolnir"):
        hammer(m, name, length)
    elif name == "Firewhip":
        whip(m, length)
    else:
        club(m, name, length)
    assert abs(min(p[2] for p in m.vertices)+length) < 0.006, name
    return m


def build():
    originals = {}
    for name, length in LENGTH.items():
        grips = GRIPS if name in ADJUSTABLE else {"": 0}
        for grip, change in grips.items():
            obj = make(name, length+change, change).build(name+grip, 0.044)
            if not grip:
                originals[name] = obj
    export("pilgrim_weapons")
    if "--gallery" in sys.argv or "--proof" in sys.argv:
        from armory_gallery import render
        render(originals)


if __name__ == "__main__":
    build()
