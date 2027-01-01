"""Bauteile der Gewölbe. Die Z-Achse zeigt von der Wand in den Raum."""

from math import acos, ceil, cos, pi, sin, tau
from mathutils import Matrix, Vector
from workshop import Part

STONE, PALE, DARK = "95806a", "bdac94", "443b36"
IRON, STEEL, COPPER = "373336", "938683", "ad6945"
OAK, BRASS, GOLD = "896041", "bc8f55", "e4bf79"
SIDES = (-1, 1)


def rotate(angle, axis="Y"):
    return Matrix.Rotation(angle, 3, axis)


def segments(radius):
    """Sehnenfehler höchstens 0,7 mm. Volle Viertelkreise halten die Achsmaße exakt."""
    angle = acos(1 - min(1, 0.0007 / radius))
    return max(12, 4 * ceil(pi / (4 * angle)))


def disk(part, center, radius, thickness, tint, kind="brass"):
    """Die Schauseite sitzt auf der angegebenen Position und zeigt nach vorn."""
    part.profile(center, [(-thickness, radius), (0, radius)], tint, kind,
                 frame=rotate(pi/2, "X"))


class Module(Part):
    def beam(self, a, b, width, tint, depth=None, kind="leather", bevel=0.008):
        a, b = Vector(a), Vector(b)
        direction = b - a
        turn = Vector((0, 1, 0)).rotation_difference(direction).to_matrix()
        self.box((a + b) / 2, (width, direction.length, depth or width), tint, kind, turn, bevel)

    def profile(self, base, levels, tint, kind="bone", sides=16, frame=None, caps=True):
        """Rotationskörper aus einer Folge von Höhe und Radius, auch mit Innenwand."""
        sides = max(sides, segments(max(r for _, r in levels)))
        frame = frame if frame is not None else Matrix.Identity(3)
        base = Vector(base)
        ring = [(cos(i * tau / sides), sin(i * tau / sides)) for i in range(sides)]
        rows = [[base + frame @ Vector((x*r, h, z*r)) for x, z in ring] for h, r in levels]
        start = len(self.faces)
        self.grid(rows, tint, kind, caps=caps)
        self.smooth_mantle(start, caps)

    def tube(self, points, radii, tint, kind="skin", sides=8, flat=1.0):
        # Dreikantige Kerben und vierkantige Zierleisten sind keine Rundprofile.
        if sides <= 4:
            return super().tube(points, radii, tint, kind, sides, flat)
        radius = radii if isinstance(radii, (int, float)) else max(radii)
        start = len(self.faces)
        first = super().tube(points, radii, tint, kind, max(sides, segments(radius)), flat)
        self.smooth_mantle(start)
        return first

    def oval(self, center, scale, tint, kind="skin", sides=12, rings=8):
        # Kleine Nieten teilen sich den gleichen Glanz, brauchen aber weniger Breitenkreise.
        n = segments(max(scale))
        start = len(self.faces)
        first = super().oval(center, scale, tint, kind, max(sides, n), max(rings, n // 2 + 1))
        self.smooth_mantle(start)
        return first

    def loop(self, center, width, height, radius, tint, frame=None, sides=16):
        """Geschlossener Reif ohne überlagerte Endkappen oder sichtbare Naht."""
        frame = frame if frame is not None else Matrix.Identity(3)
        center = Vector(center)
        sides = max(sides, segments(max(width, height) + radius))
        n = segments(radius)
        rows = []
        for i in range(sides):
            c, s = cos(i*tau/sides), sin(i*tau/sides)
            point = center + frame @ Vector((c*width, s*height, 0))
            normal = frame @ Vector((c*height, s*width, 0)).normalized()
            rows.append([point + radius * (cos(j*tau/n)*normal + sin(j*tau/n)*frame.col[2])
                         for j in range(n)])
        start = len(self.faces)
        first = self.grid(rows, tint, "brass", caps=False)
        last = first + (sides - 1) * n
        for j in range(n):
            k = (j + 1) % n
            self.faces.append((last+j, first+j, first+k, last+k))
        self.smooth_mantle(start, caps=False)

    def arc(self, center, radius, width, height, angle, span, tint, kind="bone",
            frame=None, bevel=0.0):
        """Ein gebogener Stein. Der mittlere Radius liegt bei Winkel null auf +Z."""
        center = Vector(center)
        frame = frame if frame is not None else Matrix.Identity(3)
        a, b, h = radius - width/2, radius + width/2, height/2
        lip = min(bevel, h*0.6, width*0.3)
        section = [(a+lip, -h), (b-lip, -h), (b, -h+lip), (b, h-lip),
                   (b-lip, h), (a+lip, h), (a, h-lip), (a, -h+lip)]
        if not lip:
            section = section[::2]
        steps = ceil(segments(b) * span / tau)
        rows = []
        for j in range(steps + 1):
            t = angle + span * (j / steps - 0.5)
            rows.append([center + frame @ Vector((r*sin(t), y, r*cos(t))) for r, y in section])
        start = len(self.faces)
        self.grid(rows, tint, kind)
        self.smooth_mantle(start)
