"""Blender 5.3 · Spitzbögen, Maßwerk, Fensterrose und die ruhenden Grabkreuze."""

from math import sin, cos, pi, tau
from pathlib import Path
import sys
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import Part, export
from square import beam

STONE, SLATE, OAK = "827981", "3e4659", "8a5132"
LEAD, COPPER = "11162a", "bf8344"
BLUE, LILAC, JADE, WINE, HONEY = "235ff1", "5a30b6", "137b85", "871631", "ff9523"


def facade():
    body = Part()
    body.grid([[(x, y, z) for x, y in [(-2.66, -0.19), (-2.66, 3.78), (0, 6.96),
                                      (2.66, 3.78), (2.66, -0.19)]] for z in (-4.65, -0.28)], SLATE, "bone")
    for row in range(13):
        for j in range(7):
            body.box(((j-3)*0.748, 0.146+0.29*row, -0.26), (0.735, 0.283, 0.186),
                     ("505267", "555263", "53556b")[(j+row*2)%3], "bone", bevel=0.014)
    for s in (-1, 1):
        for i in range(12):
            body.box((s*2.64, i*0.398, -0.21), (0.68-0.027*i, 0.389, 0.67-i*0.015),
                     STONE, "bone", bevel=0.026)
        for i in range(16):
            point = (s*(i+0.5)*0.185, 7.079-(i+0.5)*0.223, -2.31)
            body.box(point, (0.343, 0.156, 5.02), SLATE if i%2 else "464b62", "bone",
                     Matrix.Rotation(-s*0.9, 3, 'Z'))
        beam(body, (2.96*s, 3.51, 0.142), (0, 7.08, 0.142), 0.21, COPPER)
        body.box((s*0.908, 1.07, -0.039), (0.146, 2.17, 0.272), STONE)
        beam(body, (s*0.913, 2.12, -0.042), (0, 2.884, -0.042), 0.151, STONE)
        x = s*1.64
        body.box((x, 1.05, 0), (0.96, 0.14, 0.47), STONE)
        for e in (-1, 1):
            body.box((x+0.38*e, 1.75, -0.044), (0.08, 1.35, 0.251), STONE)
            beam(body, (x+0.38*e, 2.39, 0.039), (x, 2.88, 0.039), 0.098, STONE)
    for i in range(-4, 5):
        h = 2.767-abs(i)*0.147
        body.box((i*0.184, h/2, -0.065), (0.179, h, 0.159), OAK if i%2 else "975a36")
    for y in (0.54, 1.86):
        body.box((0, y, 0.039), (1.72, 0.128, 0.092), COPPER, "brass")
        for i in range(-3, 4):
            body.tube([(i*0.229, y, 0.075), (i*0.229, y, 0.106)], 0.033, LEAD, "iron")
    for i in range(32):
        angle = i*tau/32
        body.box((0.916*cos(angle), 3.91+0.916*sin(angle), -0.045),
                 (0.149, 0.179, 0.27), STONE if i%4 else COPPER, "bone", Matrix.Rotation(angle, 3, 'Z'))
    body.build("Chapel")


def windows():
    glass = Part()

    def pane(points, tint, z=0.031):
        # Die Fassung liegt tiefer als die einzeln eingesetzten Gläser.
        glass.grid([[(p.x, p.y, h) for p in points] for h in (z-0.019, z)], tint, "eye")

    center = Vector((0, 3.91))

    def radial(r, angle):
        return center + Vector((r*cos(angle), r*sin(angle)))

    glass.tube([(0, 3.91, -0.16), (0, 3.91, 0)], 0.858, LEAD, "iron", 48)
    glass.tube([(0, 3.91, 0.001), (0, 3.91, 0.03)], 0.14, HONEY, "eye", 24)
    for i in range(48):
        a, b = tau*(i+0.08)/48, tau*(i+0.92)/48
        pane([radial(0.65, a), radial(0.65, b), radial(0.793, b), radial(0.793, a)],
             BLUE if i%4 < 2 else WINE)
        pane([radial(0.808, a), radial(0.808, b), radial(0.842, b), radial(0.842, a)], COPPER)
    for i in range(12):
        a = i*tau/12
        for sign in (-1, 1):
            pane([radial(0.167, a), radial(0.401, a+sign*0.212), radial(0.609, a)],
                 (LILAC if sign > 0 else BLUE) if i%2 else (JADE if sign > 0 else HONEY))
        a += pi/12
        pane([radial(0.448, a), radial(0.541, a+0.11), radial(0.627, a), radial(0.541, a-0.11)],
             HONEY if i%2 else JADE)
    for s in (-1, 1):
        root = Vector((s*1.64, 1.15))
        pane([root+Vector(p) for p in [(-0.346, 0), (-0.346, 1.228), (0, 1.679),
                                       (0.346, 1.228), (0.346, 0)]], LEAD, 0)
        for e in (-1, 1):
            for i in range(5):
                c = root + Vector((0.166*e, 0.172+0.224*i))
                u, v = Vector((0.134, 0)), Vector((0, 0.1))
                pane([c+u, c-v, c-u, c+v], BLUE if i%2 else LILAC)
                for k in (-1, 1):
                    edge = c+v*k
                    pane([edge, edge+u, c+u], JADE if i%2 else WINE)
                    pane([edge, edge-u, c-u], HONEY if i == 2 else BLUE)
            pane([root+Vector((e*x, y)) for x, y in [(0.01, 1.2), (0.29, 1.2), (0.01, 1.6)]], HONEY)
    glass.build("StainedGlass")


def grave():
    base, cross, flame = Part(), Part(), Part()
    base.box((0, 0.057, 0), (0.745, 0.219, 0.557), STONE, "bone", bevel=0.033)
    base.tube([(0.19, h, 0.205) for h in (0.155, 0.209, 0.306)], [0.082, 0.057, 0.064],
              COPPER, "brass", 10)
    base.build("Gravestone")
    flame.tube([(0.19, h, 0.205) for h in (0.301, 0.36, 0.442)], [0.031, 0.045, 0.005],
               "ff9525", "eye")
    flame.build("GraveLight")
    cross.box((0, 0.569, 0), (0.383, 0.979, 0.257), "807881", "bone", bevel=0.035)
    cross.box((0, 0.732, 0), (0.711, 0.23, 0.288), STONE, "bone", bevel=0.021)
    cross.box((0, 1.022, 0), (0.508, 0.076, 0.309), STONE, "bone", bevel=0.017)
    cross.box((0, 0.732, 0.152), (0.178, 0.178, 0.027), COPPER, "brass", Matrix.Rotation(pi/4, 3, 'Z'))
    cross.build("Cross")


if __name__ == "__main__":
    facade()
    windows()
    grave()
    export("chapel")
