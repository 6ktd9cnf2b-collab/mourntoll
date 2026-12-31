"""Bauteile der Gewölbe. Die Z-Achse zeigt von der Wand in den Raum."""

from math import cos, sin, tau
from mathutils import Matrix, Vector
from workshop import Part

STONE, PALE, DARK = "95806a", "bdac94", "443b36"
IRON, STEEL, COPPER = "373336", "938683", "ad6945"
OAK, BRASS, GOLD = "896041", "bc8f55", "e4bf79"
SIDES = (-1, 1)


def rotate(angle, axis="Y"):
    return Matrix.Rotation(angle, 3, axis)


class Module(Part):
    def beam(self, a, b, width, tint, depth=None, kind="leather", bevel=0.008):
        a, b = Vector(a), Vector(b)
        direction = b - a
        turn = Vector((0, 1, 0)).rotation_difference(direction).to_matrix()
        self.box((a + b) / 2, (width, direction.length, depth or width), tint, kind, turn, bevel)

    def profile(self, base, levels, tint, kind="bone", sides=16, frame=None, caps=True):
        """Rotationskörper aus einer Folge von Höhe und Radius, auch mit Innenwand."""
        frame = frame if frame is not None else Matrix.Identity(3)
        base = Vector(base)
        ring = [(cos(i * tau / sides), sin(i * tau / sides)) for i in range(sides)]
        rows = [[base + frame @ Vector((x*r, h, z*r)) for x, z in ring] for h, r in levels]
        self.grid(rows, tint, kind, caps=caps)

    def loop(self, center, width, height, radius, tint, frame=None, sides=16):
        frame = frame if frame is not None else Matrix.Identity(3)
        points = [Vector(center) + frame @ Vector((cos(i*tau/sides)*width,
                  sin(i*tau/sides)*height, 0)) for i in range(sides + 1)]
        self.tube(points, radius, tint, "brass", 6)
