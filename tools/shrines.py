"""Erlenbruch, Frostchor und Nachtwald · Überwege, Gewölbe und Einlegearbeiten."""

from math import cos, sin, tau
from pathlib import Path
import sys
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import Part, export
from vault import Module, segments

GOLD = "d99852"
BRASS = "b17037"
OLD = "71432f"
SLATE = "596684"


def shaft(part, lo, hi, base, tip, tint, kind="bone", sides=8):
    part.tube([(0, lo, 0), (0, hi, 0)], [base, tip], tint, kind, sides)


def pin(part, x, y, z, radius):
    part.tube([(x, y, z), (x, y + 0.012, z)], [radius, radius * 0.85], GOLD, "brass", 6)


def crossings():
    for frost in (False, True):
        tint = SLATE if frost else OLD
        post = Module()
        shaft(post, 0, 1.28, 0.29, 0.225, tint, sides=8 if frost else 6)
        for y in (0.09, 1.14):
            shaft(post, y, y + 0.089, 0.31, 0.31, BRASS, "brass")
            shaft(post, y, y + 0.018, 0.323, 0.323, GOLD, "brass")
        shaft(post, 1.24, 1.32, 0.28, 0.19, GOLD, "brass")
        post.build("ColdPost" if frost else "DoorPost")
        sill = Part()
        sill.box((0, 0, 0), (3.12, 0.15, 0.26), "738ab2" if frost else "a47246", bevel=0.019)
        for side in (-1, 1):
            sill.box((side * 1.19, 0.072, 0), (0.14, 0.024, 0.21), "454353", "iron")
            pin(sill, side * 1.19, 0.083, 0, 0.04)
        sill.build("Slate" if frost else "Sill")

    plank = Part()
    plank.box((0, 0, 0), (0.313, 0.155, 1), "b47c51", bevel=0.016)
    for side in (-1, 1):
        pin(plank, 0.018 * side, 0.075, 0.39 * side, 0.025)
        plank.tube([(0.09*side, 0.075, -0.49*side), (0.064*side, 0.078, -0.18*side),
                    (0.087*side, 0.078, 0.07*side)], [0.012, 0.006, 0.001], OLD, sides=3)
    plank.build("Plank")
    rail = Module()
    shaft(rail, 0, 1.08, 0.14, 0.13, OLD, sides=6)
    shaft(rail, 0.91, 1, 0.155, 0.155, BRASS, "brass")
    shaft(rail, 1.08, 1.14, 0.14, 0.06, GOLD, "brass")
    rail.build("RailPost")
    bar = Part()
    bar.box((0, 0, 0), (1, 0.122, 0.14), "a67245", bevel=0.016)
    bar.box((0, -0.32, 0), (1, 0.067, 0.083), OLD)
    for x in (-0.39, 0.39):
        pin(bar, x, 0.058, 0, 0.026)
    bar.build("Handrail")
    beam = Part()
    beam.box((0, 0, 0), (1, 0.29, 0.21), SLATE, bevel=0.024)
    for x in (-0.37, 0, 0.37):
        beam.box((x, 0, 0), (0.065, 0.315, 0.235), "677994", "iron")
    beam.build("Sunken")


def choir():
    pillar = Module()
    shaft(pillar, 0.08, 0.97, 0.44, 0.35, "a1a0a9")
    for j in range(8):
        x, z = cos(tau*j/8), sin(tau*j/8)
        pillar.tube([(0.38*x, 0.12, 0.38*z), (0.31*x, 0.9, 0.31*z)],
                    [0.104, 0.079], "c2c2bf", "bone", sides=5)
    shaft(pillar, 0, 0.13, 0.57, 0.52, "86818a")
    shaft(pillar, 0.88, 0.96, 0.46, 0.53, BRASS, "brass")
    shaft(pillar, 0.96, 1, 0.55, 0.55, "c4c0b9")
    pillar.build("ChoirPillar")
    arch = Part()
    # Keilsteine mit schmalerer Laibung und einer Fassung um die innere Kante.
    arch.grid([[(-w, y, -d), (w, y, -d), (w, y, d), (-w, y, d)]
               for w, y, d in [(0.402, -0.275, 0.29), (0.44, -0.19, 0.355),
                               (0.56, 0.21, 0.355), (0.571, 0.275, 0.3)]], "c1bec0", "bone")
    arch.box((0, -0.301, 0), (0.77, 0.09, 0.64), BRASS, "brass")
    arch.box((0, -0.09, 0.357), (0.22, 0.26, 0.057), GOLD, "brass")
    arch.build("ArchStone")
    drop = Part()
    shaft(drop, -1, 0, 0.029, 0.022, "c1a582", "brass", 5)
    shaft(drop, -0.79, -0.68, 0.092, 0.034, BRASS, "brass", 6)
    shaft(drop, -0.93, -0.79, 0.026, 0.092, GOLD, "brass", 6)
    drop.build("Pendant")
    jewel = Part()
    shaft(jewel, -0.5, 0.21, 0.02, 0.5, "ffffff", sides=6)
    shaft(jewel, 0.21, 0.5, 0.5, 0.15, "ffffff", sides=6)
    jewel.build("Jewel")


def polar(angle, r, y):
    return Vector((r*cos(angle), y, r*sin(angle)))


def band(m, radius, width, tint, y=0.012, sides=64, wave=0):
    # Durchgehende flache Ringe mit optionalem Blütenrand, die Mitte bleibt frei.
    sides = max(sides, segments(radius + width/2 + abs(wave)))
    rings = []
    for r in (radius - width / 2, radius + width / 2):
        rings.append([polar(tau*i/sides, r + wave*cos(8*tau*i/sides), y) for i in range(sides)])
    m.grid(rings, tint, "brass", caps=False, flip=True)


def altar(name, tint):
    m = Part()
    band(m, 0.348, 0.089, BRASS)
    band(m, 1.82, 0.19, tint, 0.008)
    band(m, 1.94, 0.039, GOLD)
    for i in range(8):
        a = i * tau / 8
        tip = polar(a, 1.51 if name != "SnowStar" or i % 2 == 0 else 1.13, 0.021)
        for side in (-1, 1):
            arc = [polar(a + 0.29*side, 0.34, 0.015), polar(a + 0.21*side, 0.81, 0.023)]
            if name == "Flower":
                arc.append(polar(a + 0.22*side, 1.22, 0.024))
            arc.append(tip)
            m.tube(arc, 0.038, GOLD, "brass", sides=5, flat=0.65)
            if name == "Thorns":
                m.tube([arc[1], polar(a + 0.36*side, 1.035, 0.09)],
                       [0.055, 0.003], "ad7141", "leather", sides=4)
        m.tube([polar(a, 0.49, 0.02), polar(a, 0.93, 0.025), tip],
               [0.016, 0.075, 0.007], tint, "bone", sides=5, flat=0.42)
    m.build(name)


def inlays():
    altar("Flower", "b64561")
    altar("SnowStar", "87ceff")
    altar("Thorns", "4fc786")
    bloom = Part()
    band(bloom, 2.14, 0.118, "a83857", 0.008, 128, 0.52)
    band(bloom, 2.22, 0.025, GOLD, 0.012, 128, 0.52)
    bloom.build("Petals")
    eyes = Module()
    band(eyes, 0.63, 0.056, "a63e59")
    band(eyes, 0.52, 0.041, GOLD)
    band(eyes, 0.31, 0.024, "e07143")
    shaft(eyes, -0.02, 0.013, 0.18, 0.17, "482538", sides=16)
    eyes.build("Eyes")
    tick = Part()
    tick.box((0, 0, 0), (0.112, 0.013, 0.094), "f8eddb", "brass", bevel=0)
    tick.build("Inlay")
    spoke = Part()
    spoke.grid([[(x, 0, w), (x, 0.02, 0), (x, 0, -w), (x, -0.02, 0)]
                for x, w in [(-0.27, 0.004), (0, 0.047), (0.27, 0.005)]], "fff0e4", "brass")
    spoke.build("Starpoint")


if __name__ == "__main__":
    crossings()
    choir()
    inlays()
    export("shrines")
