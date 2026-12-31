"""Kleine Kampfmodelle für die gemeinsame Zeichenfläche. blender -b -t 4 -P tools/particles.py -- --preview"""

from math import cos, sin, tau
from pathlib import Path
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import Part, export


def facets(name, points, faces, bright, colors):
    """Helle und dunkle Flächen getrennt färben. Godot liest die beiden Stufen aus Dye."""
    assert int(colors[0][:2], 16) > 127 >= int(colors[1][:2], 16)
    mesh = Part()
    for i, face in enumerate(faces):
        tint = colors[0 if i in bright else 1]
        mesh.faces.append(tuple(mesh.vertex(points[j], tint, "cloth") for j in face))
    mesh.build(name)


def bat():
    # Die Flughaut liegt an der Schulter an. Die äußeren Zacken folgen den Fingerstrahlen.
    p = [
        (0, 0.109, 0),
        (-0.052, 0.041, 0),
        (0, -0.139, 0),
        (0.052, 0.041, 0),
        (0, 0.032, 0.054),
        (-0.041, 0.129, 0),
        (0.041, 0.129, 0),
    ]
    facets(
        "Bat",
        p,
        [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4), (1, 5, 0), (0, 6, 3)],
        {0, 1, 4},
        ("955172", "352334"),
    )
    p = [
        (0, 0.085, 0),
        (0, -0.105, 0),
        (0.13, 0.129, 0.027),
        (0.31, 0.084, 0),
        (0.248, 0.025, -0.013),
        (0.206, -0.049, 0),
        (0.163, -0.017, -0.015),
        (0.116, -0.081, 0),
        (0.058, -0.064, -0.015),
    ]
    faces = [(0, 1, 2), (2, 1, 8), (2, 8, 7), (2, 7, 6), (2, 6, 5), (2, 5, 4), (2, 4, 3)]
    facets("Wing", p, faces, {0, 2, 4, 6}, ("8d4862", "482336"))


def dirk():
    # Die Parierstange ist der Drehpunkt der geworfenen Klinge.
    p = [
        (0, 1, 0),
        (-0.71, 0.19, 0),
        (-0.52, 0.04, 0),
        (0, 0.08, 0.42),
        (0.52, 0.04, 0),
        (0.71, 0.19, 0),
        (-1, 0.09, 0),
        (-0.9, -0.04, 0),
        (0.9, -0.04, 0),
        (1, 0.09, 0),
        (-0.29, 0, 0),
        (-0.26, -0.46, 0),
        (0.26, -0.46, 0),
        (0.29, 0, 0),
    ]
    faces = [(0, 1, 3), (1, 2, 3), (0, 3, 5), (3, 4, 5), (6, 7, 9), (7, 8, 9), (10, 11, 12), (10, 12, 13)]
    p = [(x * 0.08, y * 0.52, z * 0.036) for x, y, z in p]
    facets("Dirk", p, faces, {0, 1, 2, 3}, ("dfeaf0", "745737"))


def spike(ice):
    # Die Spitze liegt bei (0, 1, 0), auch bei den schief aus dem Boden wachsenden Dornen.
    n = 5 if ice else 4
    points = []
    for y, r, bend in (
        (0, 0.69 if ice else 1, 0),
        (0.62 if ice else 0.55, 1 if ice else 0.53, 0 if ice else -0.51),
    ):
        for i in range(n):
            a = tau * i / n
            points.append((r * cos(a) + bend, y, r * sin(a)))
    points.append((0, 1, 0))
    faces = []
    light = set()
    for i in range(n):
        j = (i + 1) % n
        if i % 2 == 0:
            light.add(len(faces) + 2)
        else:
            light.add(len(faces) + 1)
        faces.extend([(i, i + n, j + n), (i, j + n, j), (i + n, 2 * n, j + n)])
    if not ice:
        points.append((-1.63, 0.69, 0.08))
        faces.extend([(2, 6, 9), (6, 5, 9)])
        light.add(len(faces) - 1)
    points = [(x * 0.16, y, z * 0.16) for x, y, z in points]
    facets(
        "Ice" if ice else "Thorn",
        points,
        faces,
        light,
        ("c4ebff", "416d95") if ice else ("c1d883", "2d5541"),
    )


def fragments():
    # Eine geknickte Mittelrippe ersetzt in der Entfernung einzelne Federäste und Blattadern.
    for name, palette, edge, stem in (
        ("Feather", ("cde1f5", "54738f"), [(-0.5, -0.69), (-1, 0.03), (-0.72, 0.51)], -1.37),
        ("Leaf", ("b3cf62", "3e612c"), [(-0.76, -0.55), (-1, -0.06), (-0.84, 0.23)], -1.12),
        ("Scale", ("e49869", "75344f"), [(-0.27, -0.67), (-0.94, 0.39), (-0.8, 0.72)], -0.96),
    ):
        points = [(0, stem, 0), (0, -0.67, 0.11), (0, 1, 0), (0.19, -0.68, 0)]
        faces = [(0, 3, 1)]
        for s in (-1, 1):
            start = len(points)
            points += [(s * x, y, 0.15 * (j + 1)) for j, (x, y) in enumerate(edge)]
            faces.extend([(1, start, start + 1), (1, start + 1, 2), (2, start + 1, start + 2)])
        height = 0.262 if name == "Feather" else 0.146
        points = [(x * 0.043, y * height, z * 0.034) for x, y, z in points]
        facets(name, points, faces, {0, 1, 2, 3}, palette)
    points = [
        (0, -1, 0),
        (-1, 0.28, 0.24),
        (-0.44, 1, 0.4),
        (0, 0.74, 0.08),
        (0.44, 1, 0.4),
        (1, 0.28, 0.24),
    ]
    facets("Petal", points, [(0, 1, 2), (0, 2, 3), (0, 3, 4), (0, 4, 5)], {0, 1}, ("e8ad60", "763741"))
    p = [(-1, 0.05, 0), (0.08, -0.64, 0.1), (0.89, 0.056, 0), (0.23, 1, 0.17), (-0.12, 0.14, 0.82)]
    facets(
        "Chip",
        p,
        [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4), (0, 3, 2), (2, 1, 0)],
        {0, 3},
        ("d8bb99", "765d48"),
    )


if __name__ == "__main__":
    bat()
    dirk()
    spike(False)
    spike(True)
    fragments()
    export("particles")
