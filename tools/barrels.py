"""Küferarbeit aus Einzeldauben, eisernen Reifen und eingesetzten Böden."""

from math import ceil, cos, sin, tau
from pathlib import Path
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import export
from vault import Module, segments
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

    def width(t):
        return belly * (1 - (1 - taper) * (2 * t - 1) ** 2)

    def point(a, t, offset=0):
        radius = width(t) + offset
        return (radius * sin(a), t * height, radius * cos(a))

    # Dieselbe Zahl von Bruchstücken. Jede einzelne Daube folgt der Fasswölbung.
    steps = ceil(segments(belly) / n)
    levels = [j / 12 for j in range(13)]
    for i in range(n):
        stave = Module()
        left, right = tau * (i - 0.485) / n, tau * (i + 0.485) / n
        rows = []
        for j in range(steps + 1):
            angle = left + (right-left)*j/steps
            rows.append([point(angle, t) for t in levels] +
                        [point(angle, t, -0.035) for t in reversed(levels)])
        stave.grid(rows, WOOD[(i + form) % 5], "leather")
        stave.smooth_mantle(0)
        parts.append(stave)
    for i, t in enumerate(hoops):
        hoop = Module()
        half = 0.027 / height
        lower, upper = width(t-half), width(t+half)
        hoop.profile((0, height*t, 0), [(-0.027, lower-0.009), (-0.027, lower+0.009),
                     (-0.022, lower+0.014), (0.022, upper+0.014), (0.027, upper+0.009),
                     (0.027, upper-0.009), (-0.027, lower-0.009)], "494449", "iron", caps=False)
        for j in range(4):
            angle = j * tau / 4 + 0.23 * i
            hoop.tube([point(angle, t, 0.01), point(angle, t, 0.024)], 0.013, "b39974", "brass", 7)
        parts.append(hoop)
    for t in (0.058, 0.942):
        lid = Module()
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
