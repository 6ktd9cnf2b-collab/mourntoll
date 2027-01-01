"""Blender 5.3 · Spitzbögen, Maßwerk, Fensterrose und die ruhenden Grabkreuze."""

from math import sin, cos, pi, tau, sqrt
from pathlib import Path
import sys
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import Part, export
from square import beam
from vault import GOLD, Module, SIDES, rotate
from greenery import ivy

STONE, SLATE, OAK = "827981", "3e4659", "8a5132"
LEAD, COPPER = "11162a", "bf8344"
BLUE, LILAC, JADE, WINE, HONEY = "235ff1", "5a30b6", "137b85", "871631", "ff9523"


def portal(body):
    # Der Bogen und die oberen Brettenden haben dieselbe Laibung.
    for i in range(-5, 6):
        x = i * 0.151
        top = [(u, 1.77 + 1.043*sqrt(1 - abs(u)/0.851)) for u in (x-0.073, x+0.073)]
        profile = [(x-0.073, 0), *top, (x+0.073, 0)]
        body.grid([[(u, h, z) for u, h in profile] for z in (-0.174, 0.024)],
                  "643521" if i % 2 else OAK, "leather")
    body.box((0, 1.37, 0.04), (0.047, 2.73, 0.043), LEAD, "iron")
    for s in SIDES:
        for i, tint in enumerate(("9b9190", COPPER, "8c8385")):
            x = s*(0.85+0.118*i)
            z = 0.079 + i*0.049
            r = 0.073 if i != 1 else 0.04
            kind = "bone" if i != 1 else "brass"
            body.profile((x, 0, z), [(0, 0.106), (0.17, 0.105), (0.25, r), (1.55, r),
                         (1.673, 0.092), (1.754, 0.092)], tint, kind, 8)
            arch = [(x*(1-(k/12)**2), 1.749+(1.08+0.067*i)*k/12, z) for k in range(13)]
            body.tube(arch, r, tint, kind, 8)
        body.box((s*0.954, 1.704, 0.118), (0.47, 0.089, 0.383), "aba3a1", "bone")
        for y in (0.473, 1.722):
            body.box((s*0.511, y, 0.062), (0.613, 0.094, 0.064), LEAD, "iron")
            for f in SIDES:
                body.tube([(s*x, y+f*h, 0.077) for x, h in
                           [(0.449, 0), (0.288, 0.12), (0.19, 0.119), (0.151, 0.046)]],
                          [0.026, 0.024, 0.023, 0.015], COPPER, "brass", 6)
            for x in (0.783, 0.532, 0.283):
                body.tube([(s*x, y, 0.089), (s*x, y, 0.118)], 0.029, GOLD, "brass", 6)
        body.box((s*0.511, 1.049, 0.085), (0.237, 0.237, 0.124), LEAD, "iron", rotate(pi/4, "Z"))
        body.loop((s*0.511, 0.94, 0.167), 0.122, 0.142, 0.027, GOLD, sides=12)
        body.oval((s*0.511, 1.092, 0.172), (0.067,)*3, COPPER, "brass", 7, 4)
    body.box((0, 2.832, 0.226), (0.279, 0.279, 0.138), COPPER, "brass", rotate(pi/4, "Z"))
    body.box((0, 2.832, 0.307), (0.153, 0.153, 0.036), JADE, "eye", rotate(pi/4, "Z"))


def votives(body):
    lights = Part()
    for s in SIDES:
        body.box((s*1.666, 0.201, 0.153), (0.881, 0.422, 0.546), STONE, "bone", bevel=0.034)
        body.box((s*1.666, 0.418, 0.173), (0.974, 0.091, 0.604), SLATE, "bone")
        for i, height in enumerate((0.23, 0.406, 0.147, 0.277, 0.36, 0.179, 0.255)):
            x, z = (1.303+i*0.121)*s, 0.344 - 0.172*(i%2)
            body.profile((x, 0.465, z), [(0, 0.081), (0.046, 0.067),
                         (height, 0.054), (height+0.009, 0.038)], "f0d39a", "bone", 7)
            lights.tube([(x+offset, 0.465+height+y, z) for offset, y in
                         [(0, 0.004), (0, 0.059), (0.02*sin(i), 0.16)]],
                        [0.021, 0.043, 0.002], "ff720c", "eye", 6)
    lights.build("VotiveLights")


def facade():
    body = Module()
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
        for y in (0.324, 1.043, 2.911):
            body.box((s*2.628, y, -0.153), (0.686, 0.158, 0.779), "998e8a", "bone", bevel=0.03)
        ivy(body, (2.68*s, 2.938, 0.253), 1.451, 0.232*s, 13)
        x = s*1.64
        body.box((x, 1.05, 0), (0.96, 0.14, 0.47), STONE)
        for e in (-1, 1):
            body.box((x+0.38*e, 1.75, -0.044), (0.08, 1.35, 0.251), STONE)
            beam(body, (x+0.38*e, 2.39, 0.039), (x, 2.88, 0.039), 0.098, STONE)
            body.tube([(x+e*u, h, 0.106) for u, h in
                       [(0.33, 1.12), (0.33, 2.36), (0.221, 2.53), (0, 2.813)]],
                      0.026, COPPER, "brass", 6)
        body.box((x, 1.825, 0.074), (0.034, 1.451, 0.052), LEAD, "iron", bevel=0)
    portal(body)
    votives(body)
    for i in range(32):
        angle = i*tau/32
        body.box((0.916*cos(angle), 3.91+0.916*sin(angle), -0.045),
                 (0.149, 0.179, 0.27), STONE if i%4 else COPPER, "bone", Matrix.Rotation(angle, 3, 'Z'))
    for r, tint in [(0.15, COPPER), (0.646, LEAD), (0.808, COPPER)]:
        body.loop((0, 3.91, 0.062), r, r, 0.021, tint, sides=48)
    body.build("Chapel", occlusion=0.48)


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
    for i, width in enumerate((0.233, 0.192, 0.251, 0.112)):
        cross.box((0, 0.509-0.049*i, 0.129), (width, 0.017, 0.015), LEAD, "iron", bevel=0)
    cross.build("Cross", occlusion=0.29)


if __name__ == "__main__":
    facade()
    windows()
    grave()
    export("chapel")
