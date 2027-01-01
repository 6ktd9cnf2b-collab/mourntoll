"""Flache Intarsien aus Bronze, Schiefer und farbigem Glas für die drei Dorfplätze."""

from math import ceil, cos, sin, tau
from vault import segments
from workshop import Part

BRONZE, GILT = "bc8551", "f0c983"
JADE, ICE, WINE = "50988c", "99bcd1", "925064"


def radial(r, a):
    return r * cos(a), r * sin(a)


def tile(part, points, tint, y=0.002, kind="brass"):
    # Nur die Sichtfläche liegt über dem Pflaster. Von oben gesehen läuft
    # der Rand gegen den Uhrzeigersinn, auch bei gespiegelten Ornamenten.
    area = sum(x * v - z * u for (x, z), (u, v) in zip(points, points[1:] + points[:1]))
    rim = points[::-1] if area > 0 else points
    part.faces.append(tuple(part.vertex((x, y, z), tint, kind) for x, z in rim))


def band(part, inner, outer, tint, count=48, y=0.002):
    steps = ceil(segments(outer) / count)
    for i in range(count):
        a, b = tau * (i + 0.035) / count, tau * (i + 0.965) / count
        # Fugen bleiben an ihrem Platz, die Steinkanten folgen dem Kreis.
        for j in range(steps):
            start = a + (b-a)*j/steps
            end = a + (b-a)*(j+1)/steps
            tile(part, [radial(inner,start),radial(outer,start),radial(outer,end),radial(inner,end)], tint, y)


def jewel(part, angle, r, length, width, tint):
    # Die zwei Facetten tragen verschiedene Farben, auch abseits der Laternen.
    for side, color in [(1, tint), (-1, BRONZE)]:
        tile(part, [radial(r - length, angle), radial(r, angle + width * side),
                    radial(r + length, angle)], color, 0.007)


def bell_seal():
    seal = Part()
    band(seal, 1.94, 1.99, BRONZE, y=0.009)
    band(seal, 2.36, 2.405, BRONZE, y=0.009)
    band(seal, 1.11, 1.16, JADE, 36)
    for i in range(16):
        a = i * tau / 16
        jewel(seal, a, 2.18, 0.164, 0.056, GILT)
        jewel(seal, a, 1.52, 0.374 if not i % 2 else 0.238, 0.071, JADE)
        for side in (-1, 1):
            tile(seal, [radial(1.38, a + side * 0.093), radial(1.74, a + side * 0.101),
                        radial(1.88, a + side * 0.17)], BRONZE)
    # Die Fuge läuft zackig durch die Glocke und bleibt am Schlagring offen.
    levels = [(-0.74, 0.15, 0.0), (-0.63, 0.39, 0.0), (-0.44, 0.51, 0.14),
              (-0.02, 0.565, -0.086), (0.03, 0.58, 0.064), (0.31, 0.69, -0.11),
              (0.46, 0.806, -0.04), (0.54, 0.818, -0.08)]
    for i, (start, end) in enumerate(zip(levels, levels[1:])):
        for side in (-1, 1):
            points = []
            for z, width, split in (start, end):
                points.extend([(side * width, z), (split + side * 0.037, z)])
            color = GILT if i in (0, 5) else ("cc9759" if side < 0 else "a97245")
            tile(seal, points[:2] + points[2:][::-1], color, kind="bone")
    # Öse und Klöppel überlappen die Glocke und brauchen eine eigene Höhe.
    for z, r in [(-0.82, 0.115), (0.693, 0.154)]:
        n = segments(r)
        rim = [radial(r, i * tau / n) for i in range(n)]
        tile(seal, [(x, v + z) for x, v in rim], GILT, y=0.004)
    seal.build("BellSeal")


def mill_wheel():
    part = Part()
    for radius in (0.35, 1.66, 1.99, 2.38):
        band(part, radius - 0.064, radius, BRONZE, y=0.005)
    for i in range(12):
        a = tau * i / 12
        tile(part, [radial(0.39, a - 0.16), radial(0.39, a + 0.16),
                    radial(1.56, a + 0.05), radial(1.56, a - 0.05)], "a87849")
        for j in range(2):
            t = a + j * tau / 24
            tile(part, [radial(1.7, t - 0.12), radial(1.7, t + 0.096),
                        radial(2.26, t + 0.174), radial(2.19, t + 0.016)],
                 "af906a" if j else JADE, kind="bone")
        jewel(part, a, 1.825, 0.166, 0.065, GILT)
    band(part, 0.06, 0.248, JADE, 12)
    part.build("Paddles")


def rose():
    part = Part()
    for radius in (0.41, 1.68, 2.28, 2.39):
        band(part, radius - 0.041, radius, "b69b76")
    for i in range(12):
        a = tau * i / 12
        for side, tint in [(1, "5477a1"), (-1, ICE if i % 2 else WINE)]:
            tile(part, [radial(0.45, a), radial(1.03, a + side * 0.197), radial(1.56, a)],
                 tint, kind="bone")
            tile(part, [radial(1.73, a), radial(1.88, a + side * 0.19), radial(2.17, a)],
                 "79577f" if side == 1 else "7273a1", kind="bone")
        jewel(part, a + tau / 24, 1.62, 0.38, 0.07, GILT)
        jewel(part, a, 0.248, 0.114, 0.167, ICE)
    part.build("Rosette")
