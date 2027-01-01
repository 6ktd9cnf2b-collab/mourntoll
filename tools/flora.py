"""Blender 5.3 · Kiefern und niedrige Vegetation für Dorf, Ufer und Nebenpfade."""

from math import sin, cos, tau
from pathlib import Path
import sys
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import Part, export
from greenery import hedgerow, rowan


def radial(angle):
    return Vector((cos(angle), 0, sin(angle)))


def bough(tree, angle, y, reach, drop, spread, tint):
    """Einzelne überhängende Zweige. Die Faltung fängt Licht an der Mittelrippe."""
    origin = Vector((0, y, 0))
    ray = radial(angle)
    span = radial(angle + tau/4)
    down = Vector((0, -drop, 0))

    def point(t):
        return origin + t*reach*ray + t**1.4*down

    stem = tree.vertex(origin, "10242a", "bone")
    crown = tree.vertex(point(0.44), tint, "bone")
    tip = tree.vertex(point(1), "819995", "bone")
    for side in (-1, 1):
        # Die gezackte Silhouette entsteht ohne ausgeschnittene Texturen.
        border = []
        for t, width in [(0.23, 0.81), (0.693, 1.18), (0.62, 0.48),
                         (0.94, 0.74), (0.76, 0.31), (1.01, 0.42)]:
            p = point(t) + span*(side*spread*width) + down*(0.21*width)
            shade = "1c3932" if side < 0 else "102b2e"
            border.append(tree.vertex(p, tint if t > 0.9 else shade, "bone"))
        a, b, c, d, e, f = border
        for face in [(stem, a, crown), (crown, a, b), (crown, b, c), (crown, c, d),
                     (crown, d, e), (crown, e, tip), (tip, e, f)]:
            tree.faces.append(face if side > 0 else face[::-1])


def pine():
    tree = Part()
    tree.tube([(0, -0.07, 0), (0, 0.13, 0), (0, 0.83, 0)], [0.066, 0.043, 0.019],
              "553529", "leather", 7)
    # Der dunkle Kern bindet die Zweige auch von der Schattenseite zusammen.
    tree.tube([(0, 0.13, 0), (0, 0.29, 0), (0, 0.8, 0), (0, 0.993, 0)],
              [0.147, 0.151, 0.058, 0.003], "132c2c", "bone", 9)
    for i in range(10):
        height = 0.34 + 0.071*i
        count = 10-i//2
        for j in range(count):
            angle = j*tau/count + i*2.39
            length = (0.245-0.023*i) * (1.0+0.132*sin(3*angle+i))
            drop = (0.201-0.011*i) * (0.91+0.14*cos(5*angle))
            tint = ("597d72", "426358", "729587")[(i+j)%3]
            bough(tree, angle, height, length, drop, 2.67*length/count, tint)
    tree.build("Pine")


def tuft():
    grass = Part()
    # Schmale, nach außen hängende Halme teilen sich die dunkle Wurzel.
    # Der Lichtsaum an der Spitze bleibt auch ohne weitere Lampen sichtbar.
    for j, length in enumerate((0.72, 0.98, 0.54, 0.84, 0.61)):
        direction = radial(j*2.4)
        span = radial(j*2.4 + tau/4)
        bend = (j%3)*0.041+0.162
        rows = []
        for t, h, w in [(0, 0, 0.018), (0.36, 0.65, 0.014), (0.75, 1.0, 0.008), (1, 0.92, 0.001)]:
            p = direction*(0.014 + bend*t*t) + Vector((0, length*h, 0))
            rows.append([p+w*span, p-w*span])
        # Zweiseitiges Band ohne innere oder verdeckte Flächen.
        for flip in (False, True):
            start = grass.grid(rows, "999257", "bone", closed=False, caps=False, flip=flip)
            for k in range(2):
                grass.tone(start+k, "302f12")
                grass.tone(start+4+k, "ebbd59" if j % 2 else "b9c773")
                grass.tone(start+6+k, "ffdfa4")
    grass.build("Grass")


def meadow():
    clump = Part()
    for j in range(6):
        ray = radial(j*2.4)
        clump.tube([(0, 0, 0), ray*0.38+Vector((0, 0.54, 0)), ray*0.92+Vector((0, 0.45, 0))],
                   [0.061, 0.124, 0.006], "eeecc6", "bone", 3, flat=0.32)
    clump.build("Bedding")
    tuft()
    for blooming in (False, True):
        reed = Part()
        reed.tube([(0, 0, 0), (0.014, 0.71, 0), (0, 1, 0)],
                  [0.022, 0.021, 0.013 if blooming else 0.002], "689756", "bone", 4)
        if blooming:
            reed.tube([(0, 1, 0), (0, 1.26, 0), (0, 1.31, 0)], [0.048, 0.04, 0.014], "ac6438", "bone", 5)
        reed.build("Cattail" if blooming else "Reed")
    bloom = Part()
    for i in range(5):
        bloom.tube([(0, 0, 0), radial(i*tau/5)*0.064+Vector((0, 0.064, 0))],
                   [0.013, 0.041], "ffe8e5", "bone", 5)
    bloom.oval((0, 0.057, 0), (0.032, 0.028, 0.032), "ffc877", "bone", 5, 3)
    bloom.build("Bloom")


def frond(name, tint):
    sprig = Part()
    sprig.tube([(0, 0, 0), (0.6, 0.72, 0), (1.08, 0.89, 0)], [0.017, 0.021, 0.009],
               tint[0], "bone", 3)
    for i, width in enumerate((0.23, 0.278, 0.22, 0.13)):
        t = 0.25+0.191*i
        pt = Vector((t, min(0.6, t)*1.2+max(0, t-0.6)*0.35, 0))
        for s in (-1, 1):
            sprig.tube([pt, pt+Vector((0.103, 0.029, width*s*0.49)), pt+Vector((0.209, -0.036, width*s))],
                       [0.022, 0.063, 0.002], tint[i%2+1], "bone", 3, flat=0.52)
    sprig.build(name)


def lily():
    # Das Wasser nutzt lineare Farben. Blattadern liegen zwischen den Falten.
    flower = Part()
    up = Vector((0, 1, 0))
    for j in range(3):
        turn = j*tau/3
        center = radial(turn)*0.217+up*(0.021+j*0.005)
        for i in range(16):
            shade = (0.125, 0.31-j*0.034-i%2*0.05, 0.072)
            a = turn+0.28+i*(tau-0.56)/16
            b = turn+0.28+(i+1)*(tau-0.56)/16
            radius = 0.233-j*0.01
            flower.faces.append((flower.vertex(center, (0.024, 0.083, 0.034)),
                                 flower.vertex(center+radial(b)*radius, shade),
                                 flower.vertex(center+radial(a)*radius, shade)))
    for i in range(14):
        axis = radial(i*tau/14)
        tip = axis*(0.184 if i%2 else 0.115)+up*(0.119 if i%2 else 0.172)
        flower.tube([up*0.039, axis*0.088+up*0.068, tip],
                    [0.021, 0.061, 0.003], (1, 0.59 if i%2 else 0.78, 0.63), "bone", 3, flat=0.48)
    flower.oval(up*0.108, (0.06, 0.055, 0.06), (1, 0.65, 0.068), "bone", 6, 4)
    flower.build("Lily")


if __name__ == "__main__":
    pine()
    meadow()
    frond("Fern", ("365843", "50864d", "739c5a"))
    frond("RedFern", ("863351", "ba4926", "d98c4b"))
    blade = Part()
    blade.tube([(-0.09, 0, 0), (0.02, 0.008, 0), (0.125, 0.014, 0)],
               [0.002, 0.044, 0.001], "fff7d9", "bone", 5, flat=0.2)
    blade.build("FallenLeaf")
    lily()
    hedgerow()
    rowan()
    export("flora")
