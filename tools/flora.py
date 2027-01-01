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


def pine():
    tree = Part()
    tree.tube([(0, -0.07, 0), (0, 0.13, 0), (0.008, 0.83, 0)], [0.072, 0.049, 0.018],
              "714230", "leather", 7)
    for i, tint in enumerate(("23443a", "285346", "31594c", "446956", "4b7262")):
        base = 0.168+i*0.134
        reach = 0.277-i*0.044
        rows = []
        for r, h in ((0.215, -0.029), (1, 0), (0.51, 0.126), (0.047, 0.286)):
            row = []
            for j in range(14):
                a = j*tau/14+i*1.41
                radius = r*reach*((0.95+0.086*sin(a*3)) if j%2 else 0.63)
                point = radial(a)*radius
                point.y = base+h+r*(0.01 if j%2 else 0.06)
                row.append(point)
            rows.append(row)
        tree.grid(rows, tint, "bone")
    tree.build("Pine")


def meadow():
    clump = Part()
    for j in range(6):
        ray = radial(j*2.4)
        clump.tube([(0, 0, 0), ray*0.38+Vector((0, 0.44, 0)), ray*0.94+Vector((0, 0.52, 0))],
                   [0.118, 0.31, 0.02], "eeecc6", "bone", 4, flat=0.36)
    clump.build("Bedding")
    grass = Part()
    for j in range(4):
        ray = radial(j*2.4)
        grass.tube([ray*0.022, (0, 0.47, 0), ray*0.085+Vector((0, 0.735+j*0.089, 0))],
                   [0.023, 0.029, 0.002], ("978344", "9e934e", "b19a4d", "94853b")[j],
                   "bone", 3, flat=0.48)
    grass.build("Grass")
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
