"""Küferarbeit aus Einzeldauben, eisernen Reifen und eingesetzten Böden."""

from math import cos, sin, tau
from pathlib import Path
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import Part, export
from fracture import fracture

FORMS = [
    (0.61, 0.235, 0.89, 12, [0.09, 0.50, 0.91]),
    (0.76, 0.365, 0.74, 16, [0.08, 0.28, 0.72, 0.92]),
    (0.97, 0.32, 0.86, 15, [0.06, 0.2, 0.36, 0.64, 0.8, 0.94]),
    (0.72, 0.408, 0.83, 18, [0.08, 0.22, 0.78, 0.92]),
]
WOOD = ["985e37", "ad7743", "c28d52", "885435", "b67d50"]


def barrel(form):
    height, belly, taper, n, hoops = FORMS[form]
    parts = []

    def point(a, t, offset=0):
        radius = belly * (1 - (1 - taper) * (2 * t - 1) ** 2) + offset
        return (radius * sin(a), t * height, radius * cos(a))

    for i in range(n):
        stave = Part()
        left, right = tau * (i - 0.485) / n, tau * (i + 0.485) / n
        rows = [[point(left, t, -0.035), point(right, t, -0.035),
                 point(right, t), point(left, t)] for t in (j / 8 for j in range(9))]
        stave.grid(rows, WOOD[(i + form) % 5], "leather")
        parts.append(stave)
    for i, t in enumerate(hoops):
        hoop = Part()
        half = 0.027 / height
        rows = [[point(a, t - half, -0.009), point(a, t - half, 0.014),
                 point(a, t + half, 0.014), point(a, t + half, -0.009)]
                for a in (j * tau / 32 for j in range(33))]
        hoop.grid(rows, "494449", "iron", caps=False)
        for j in range(4):
            angle = j * tau / 4 + 0.23 * i
            hoop.tube([point(angle, t, 0.01), point(angle, t, 0.024)], 0.013, "b39974", "brass", 7)
        parts.append(hoop)
    for t in (0.058, 0.942):
        lid = Part()
        y = t * height
        radius = belly * taper - 0.012
        lid.tube([(0, y - 0.014, 0), (0, y + 0.014, 0)], radius, "b9834a", "leather", n)
        for i in range(-2, 3):
            z = radius * 0.34 * i
            span = 1.94 * (radius ** 2 - z ** 2) ** 0.5
            lid.box((0, y + 0.014, z), (span, 0.003, 0.006), "503224", bevel=0)
        if form == 3 and t > 0.5:
            lid.tube([(0.11, y, 0.06), (0.11, y + 0.06, 0.06)], [0.038, 0.049], "59311a")
        parts.append(lid)
    fracture(f"Barrel{form}", parts)


if __name__ == "__main__":
    for form in range(4):
        barrel(form)
    export("barrels", animated=True)
