"""Blender 5.3 · Dorfschmiede und Werkzeuge der Glutgießerei."""

from math import sin
from pathlib import Path
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import Part, export

IRON, STEEL, COPPER = "4f4b51", "a49fa0", "cf8440"
OAK, SOOT = "895331", "241f24"


def plinth(part, levels, tint, kind):
    """Gerade Kanten bei unterschiedlichen Breiten und Tiefen."""
    part.grid([[(-x, y, -z), (x, y, -z), (x, y, z), (-x, y, z)]
               for y, x, z in levels], tint, kind)


def hearth():
    frame = Part()
    frame.box((0, 0.22, 0), (1.33, 0.44, 1.24), SOOT, bevel=0.034)
    for i in range(-2, 3):
        for j in range(2):
            frame.box((0.253*i, 0.108+j*0.202, 0.628), (0.25, 0.192, 0.138),
                      ("885445", "77483a", "956252")[(i+j)%3], "bone", bevel=0.018)
    frame.box((0, 0.46, 0), (1.56, 0.118, 1.42), IRON, "iron")
    frame.box((0, 0.9, -0.55), (1.24, 0.96, 0.175), SOOT)
    for side in (-1, 1):
        for z in (-0.48, 0.48):
            frame.box((0.64*side, 0.89, z), (0.14, 0.97, 0.16), IRON, "iron")
            for y in (0.57, 1.19):
                frame.box((0.64*side, y, z), (0.18, 0.097, 0.19), COPPER, "brass")
    plinth(frame, [(1.26, 0.84, 0.71), (1.43, 0.84, 0.71), (2.27, 0.37, 0.31)], "595565", "iron")
    frame.box((0, 1.35, 0), (1.72, 0.118, 1.46), SOOT, "iron")
    for h in (1.29, 1.412):
        frame.box((0, h, 0), (1.733, 0.019, 1.469), COPPER, "brass", bevel=0.004)
    frame.box((0, 2.26, 0), (0.778, 0.076, 0.663), IRON, "iron")
    frame.box((0, 2.293, 0), (0.794, 0.024, 0.681), COPPER, "brass", bevel=0.006)
    for x in range(-3, 4):
        frame.tube([(0.24*x, 1.35, 0.714), (0.24*x, 1.35, 0.752)], 0.033, COPPER, "brass")
    for x in (-0.68, 0, 0.68):
        frame.tube([(x, 1.42, 0.705), (x*0.43, 2.26, 0.31)], 0.029, IRON, "iron")
    for i in range(10):
        for j in (-1, 1):
            frame.box((0.18*j, 2.35+i*0.22, 0), (0.351, 0.212, 0.609),
                      ("916c5b", "7c6664", "777078")[(i+j)%3], "bone", bevel=0.026)
    frame.box((0, 4.49, 0), (0.86, 0.15, 0.73), IRON, "bone")
    frame.box((0, 4.57, 0), (0.62, 0.021, 0.53), SOOT, bevel=0)
    frame.build("Hearth", occlusion=0.38)
    coals = Part()
    # Schwarze Schlacke zwischen den glühenden Stücken bleibt durch die Flammen sichtbar.
    for i in range(-5, 6):
        for j in range(7):
            h = 0.561 + 0.036*sin(i*3.4+j*4.3) - 0.004*abs(i)
            at = (i*0.094+0.013*sin(j*3), h, j*0.121-0.28+0.027*sin(i*7.4))
            tint = ("be3d15", "482827", "fa7c23", "862419", "ffb331")[(i*3+j*j)%5]
            coals.oval(at, (0.074, 0.046, 0.081), tint, "bone", 5, 3)
    coals.build("Coals")


def anvil():
    part = Part()
    part.tube([(0, 0, 0), (0, 0.584, 0)], [0.368, 0.329], OAK, "leather", 14)
    for y, radius in [(0.063, 0.375), (0.464, 0.347)]:
        part.tube([(0, y, 0), (0, y+0.067, 0)], radius, IRON, "iron", 14)
    plinth(part, [(0.575, 0.31, 0.203), (0.64, 0.31, 0.203),
                  (0.738, 0.134, 0.101), (0.822, 0.134, 0.103),
                  (0.944, 0.29, 0.146)], IRON, "iron")
    part.box((0.03, 0.948, 0), (0.74, 0.135, 0.315), "6a6b75", "iron")
    part.box((0.086, 1.032, 0), (0.699, 0.062, 0.35), STEEL, "iron")
    part.tube([(-0.299, 0.951, 0), (-0.392, 0.958, 0), (-0.58, 0.996, 0), (-0.699, 1.028, 0)],
              [0.112, 0.099, 0.046, 0.013], STEEL, "iron", 12)
    part.build("Anvil")


def hand_hammer():
    # Ursprung in Rabans Faust, die Bahn liegt an der negativen Z-Seite.
    tool = Part()
    tool.tube([(0, h, 0) for h in (-0.183, -0.147, 0.13, 0.377, 0.409)],
              [0.034, 0.037, 0.026, 0.031, 0.026], OAK, "leather", 10)
    tool.tube([(0, 0.21, 0), (0, 0.276, 0)], 0.043, COPPER, "brass")
    tool.box((0, 0.338, -0.029), (0.138, 0.136, 0.212), IRON, "iron")
    tool.box((0, 0.338, -0.139), (0.141, 0.139, 0.039), STEEL, "iron")
    tool.tube([(0, 0.338, 0.061), (0, 0.338, 0.173)], [0.08, 0.034], STEEL, "iron", 6)
    tool.build("HandHammer")


def foundry():
    rack = Part()
    for i, h in enumerate((0.84, 1.045)):
        x = i*0.34-0.58
        rack.tube([(x-0.13, 0.019, 0.098), (x, h, -0.056)], [0.039, 0.035], OAK, "leather")
        rack.box((x, h, -0.056), (0.23, 0.129, 0.134), IRON, "iron")
        for s in (-1, 1):
            rack.box((x+s*0.113, h, -0.056), (0.037, 0.11, 0.122), STEEL, "iron")
    for s in (-1, 1):
        jaw = [(0.212+s*x, y, s*0.021+0.075-y*0.17) for x, y in
               [(-0.052, 0.02), (-0.095, 0.094), (0, 0.25), (0.107, 0.91)]]
        rack.tube(jaw, [0.028, 0.026, 0.031, 0.019], STEEL, "iron")
    rack.tube([(0.212, 0.25, -0.022), (0.212, 0.25, 0.09)], 0.046, COPPER, "brass")
    rack.build("ToolRack")
    bars = Part()
    for row in range(4):
        for i in range(4-row):
            bars.box((0.13*i+0.065*row, 0.044+row*0.087, 0), (0.125, 0.086, 0.279),
                     ("b9774c", "be895c", "b26642")[(i+row)%3], "brass", bevel=0.013)
    bars.build("Ingots")
    chip = Part()
    chip.oval((0, 0, 0), (0.026, 0.008, 0.033), "ffffff", "bone", 5, 4)
    chip.build("Slag")


if __name__ == "__main__":
    hearth()
    anvil()
    hand_hammer()
    foundry()
    export("forge")
