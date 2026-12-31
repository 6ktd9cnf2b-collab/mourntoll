"""Bruchkanten, Gruben und Quarz für Dorf und Nebenpfade."""

from math import cos, sin, tau
from pathlib import Path
import sys
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import Part, export


def prism(part, base, stem, radius, shader):
    axis = Vector(stem).normalized()
    arm = (Vector((1, 0, 0)) - axis * axis.x).normalized() * radius
    tip = Vector(base) + Vector(stem)
    ribs = []
    for i in range(6):
        ray = Matrix.Rotation(-tau * i / 6, 3, axis) @ arm
        shoulder = tip + ray - axis * radius * (1.3 + 0.33 * (i % 2))
        ribs.append((Vector(base) + ray, shoulder))
    for i, (a, b) in enumerate(ribs):
        d, c = ribs[(i + 1) % 6]
        # Die beiden Ränder jeder Facette bilden eigene UV-Nähte für den Glanz.
        indices = []
        for point, tint, uv in [(a, "514c95", (0, 0)), (b, "71c5df", (0, 0.78)),
                                (c, "a5d6e8", (1, 0.78)), (d, "6765b0", (1, 0)),
                                (tip, "d2fcff", (0.5, 1))]:
            index = part.vertex(point, tint, "bone")
            if shader:
                part.finishes[index] = uv
            indices.append(index)
        p, q, r, s, t = indices
        part.faces.extend([(p, q, r, s), (q, t, r)])


def ice():
    cluster = Part()
    prism(cluster, (0, 0, 0), (0.074, 1, -0.035), 0.139, True)
    for i in range(7):
        ray = Vector((cos(2.4 * i), 0, -sin(2.4 * i)))
        stem = ray * (0.18 + 0.056 * (i % 3)) + Vector((0, 0.36 + 0.106 * (i % 4), 0))
        prism(cluster, ray * 0.1, stem, 0.082 + (i % 2) * 0.02, True)
    cluster.build("Quartz")
    shards = Part()
    prism(shards, (0, 0, 0), (0.12, 1, 0.04), 0.21, False)
    prism(shards, (-0.19, 0, 0.05), (-0.22, 0.74, 0.13), 0.13, False)
    prism(shards, (0.13, 0, -0.09), (0.26, 0.58, -0.12), 0.15, False)
    shards.build("Needles")

    # Platz bis zur Böschung auch bei maximaler Streckung im Wasser bewahren.
    floe = Part()
    rim = [(-0.43, 0.21), (-0.36, -0.15), (-0.14, -0.28), (0.28, -0.37),
           (0.46, 0.05), (0.32, 0.29), (0.04, 0.25), (-0.24, 0.40)]
    rows = [[(x * r, y + sin(i * 3.8) * 0.017, z * r) for i, (x, z) in enumerate(rim)]
            for r, y in [(1, -0.11), (0.96, 0.049), (0.88, 0.093), (0.78, 0.12)]]
    first = floe.grid(rows, "ffffff")
    # Der unbeleuchtete Wellenshader liest die Farben linear.
    for j, tint in enumerate(["061132", "195080", "667fba", "94aff4"]):
        for i in range(len(rim)):
            floe.tone(first + j * len(rim) + i, tint)
    floe.tube([(0.027, 0.129, 0.2), (-0.011, 0.132, 0.084), (0.09, 0.132, -0.11)],
              [0.017, 0.01, 0.002], "4b73ae", sides=3)
    floe.build("Floe")


def stone(part, levels, tint="ffffff"):
    rim = [1, 0.86, 0.97, 0.91, 1, 0.87, 0.97, 0.81, 0.9]
    rings = []
    for i, (height, radius) in enumerate(levels):
        row = []
        for j, size in enumerate(rim):
            a = tau * j / len(rim) + i * 0.13
            wear = 0.0 if i == 0 else 0.041 * (1 + sin(3.21 * j + i))
            row.append((size * radius * cos(a), height - wear, size * radius * sin(a)))
        rings.append(row)
    part.grid(rings, tint, "bone")


def shores():
    reef = Part()
    stone(reef, [(-0.5, 0.36), (-0.2, 0.48), (0.15, 0.5), (0.45, 0.35), (0.5, 0.21)])
    reef.build("Rock")
    bank = Part()
    stone(bank, [(0, 1), (0.56, 0.89), (0.89, 0.8), (1, 0.56)])
    bank.build("Bank")
    ledge = Part()
    # Beide Stirnseiten stoßen lückenlos aneinander, die Brüche zeigen zur Grube.
    ledge.grid([[(x, y, z * reach) for x, z in
                 [(-0.5, -0.5), (0.5, -0.5), (0.5, 0.5), (0.1, 0.81), (-0.26, 0.38), (-0.5, 0.5)]]
                for y, reach in [(-0.5, 1.2), (0.13, 1), (0.48, 1.1), (0.5, 0.9)]],
               "fff6da", "bone")
    ledge.build("Ledge")

    soil = Part()
    stone(soil, [(0, 1.0), (0.68, 0.74), (0.88, 0.81), (1, 0.63)], "fff1e0")
    footing = Part()
    stone(footing, [(0, 1), (0.19, 0.98), (0.28, 0.77), (0.33, 0.51)])
    for i in range(5):
        x, z = cos(tau * i / 5), sin(tau * i / 5)
        soil.tube([(0.28*x, 0.96, 0.28*z), (0.75*x, 0.91, 0.75*z),
                   (0.78*x, 0.49, 0.78*z), (0.81*x, 0.29, 0.81*z)],
                  [0.085, 0.059, 0.035, 0.01], "ffbc96", "leather", sides=4)
        footing.tube([(0.32*x, 0.21, 0.32*z), (0.71*x, 0.16, 0.71*z), (1.02*x, 0.01, 1.02*z)],
                     [0.15, 0.13, 0.039], "efe2cc", "bone", sides=5)
    soil.build("Soil")
    footing.build("Footing")


if __name__ == "__main__":
    ice()
    shores()
    export("coast")
