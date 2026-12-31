"""Blender 5.3 · Mühle am Westufer und Wehrtechnik im Schöpfwerk."""

from math import sin, cos, tau, pi
from pathlib import Path
import sys
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import Part, export
from square import beam, panes

OAK, WOOD, STONE = "6a402b", "ad7647", "605f69"
IRON, TRIM, SLATE = "514e53", "c17c44", "484c60"


def mill_house():
    home, glass = Part(), Part()
    home.box((0, 1.86, -1.79), (6.4, 3.94, 3.47), "d4af87", "bone")
    for x in (-3.15, -1.58, 0, 1.58, 3.15):
        home.box((x, 1.95, 0), (0.193, 4, 0.26), OAK)
    for y in (0.44, 2.1, 3.78):
        home.box((0, y, 0), (6.5, 0.22, 0.28), WOOD)
    for i in range(4):
        x = (i-1.5)*1.58
        beam(home, (x-0.707, 2.1, 0.08), (x+0.707, 3.81, 0.08), 0.159)
        panes(home, glass, x, 1.23, 0.05)
    for i in range(9):
        home.box((0, 3.77+0.25*i, 0.57-i*0.38), (6.74, 0.17, 0.571),
                 ("484d5b", SLATE, "4c5267")[i%3], "bone", Matrix.Rotation(0.59, 3, 'X'))
    for i in range(8):
        x, z = -2.31+i%3*0.487, 1.052-i//3*0.349
        h = 0.68+0.082*(i%2)
        home.tube([(x, y*h, z) for y in (0, 0.19, 0.7, 0.89, 1.025)],
                  [0.193, 0.246, 0.218, 0.066, 0.136], "b89b6d", "cloth", 10, flat=0.78)
        home.tube([(x, 0.85*h, z), (x, 0.904*h, z)], 0.101, OAK, "leather")
    home.build("MillHouse")
    glass.build("MillGlass")
    shed = Part()
    for x in (-1.32, 1.32):
        for z in (-1.2, 1.2):
            shed.box((x, 1.38, z), (0.212, 2.76, 0.212), OAK)
            beam(shed, (x, 1.91, z), (x*0.52, 2.49, z), 0.16, WOOD)
    for i in range(8):
        shed.box((0, 2.73-i*0.047, -1.4+0.39*i), (3.15, 0.134, 0.441), SLATE,
                 rotation=Matrix.Rotation(0.155, 3, 'X'))
    for i in range(5):
        for j in range(5-i):
            x, y = 0.435*(j-2+0.5*i), 0.218+i*0.371
            shed.tube([(x, y, -1.2), (x, y, 1.23)], 0.215, OAK, "leather", 10)
            shed.tube([(x, y, 1.23), (x, y, 1.24)], 0.184, WOOD, "leather", 10)
    shed.build("Shed")


def rotor():
    # Nabe und Welle laufen um Z. Die Lager sind Teil der feststehenden Gerüste.
    wheel = Part()
    wheel.tube([(0, 0, -1.06), (0, 0, 1)], 0.128, IRON, "iron", 12)
    wheel.tube([(0, 0, -0.5), (0, 0, 0.5)], 0.286, OAK, "leather", 12)
    for z in (-0.35, 0.35):
        wheel.tube([(0, 0, z*1.35), (0, 0, z*1.52)], 0.221, TRIM, "brass", 12)
    for i in range(24):
        turn = Matrix.Rotation(tau*i/24, 3, 'Z')
        for z in (-0.35, 0.35):
            wheel.box(turn @ Vector((0, 1.54, z)), (0.411, 0.191, 0.136), WOOD, rotation=turn)
            if i%3 == 0:
                wheel.box(turn @ Vector((0, 0.77, z)), (0.14, 1.54, 0.135), OAK, rotation=turn)
                wheel.box(turn @ Vector((0, 1.54, z*1.24)), (0.124, 0.121, 0.066), TRIM, "brass", turn)
        wheel.box(turn @ Vector((0, 1.68, 0)), (0.092, 0.37, 0.94), "925b36",
                  rotation=turn @ Matrix.Rotation(0.193, 3, 'Z'))
        wheel.box(turn @ Vector((-0.03, 1.849, 0)), (0.118, 0.042, 0.97), IRON, "iron", turn)
    wheel.build("Rotor")


def supports(part, height, z):
    for s in (-1, 1):
        beam(part, (1.51*s, 0.108, z), (0, height, z), 0.26)
    part.tube([(0, height, z-0.139), (0, height, z+0.139)], 0.262, TRIM, "brass", 12)


def race():
    frame = Part()
    supports(frame, 1.55, -0.796)
    for s in (-1, 1):
        frame.box((s*1.035, 0.076, -0.15), (0.17, 0.26, 2.92), OAK)
        frame.box((s*0.98, 0.63, -1.31), (0.19, 1.31, 0.19), WOOD)
    frame.box((0, 0.065, 1.31), (2.15, 0.15, 0.12), OAK)
    for i in range(4):
        frame.box((0, 0.459+0.201*i, -1.35), (2.035, 0.196, 0.102), WOOD)
    for x in (-0.73, 0.73):
        frame.box((x, 0.763, -1.28), (0.1, 0.817, 0.069), IRON, "iron")
    frame.build("MillraceFrame")


def quay():
    masonry = Part()
    masonry.box((0, 0, 0), (0.98, 0.42, 0.86), "e6e5e9", "bone", bevel=0.04)
    masonry.build("QuarryBlock")
    for rows in (2, 6):
        post = Part()
        h = rows*0.43
        post.tube([(0, -0.32, 0), (0, h, 0)], [0.4, 0.34], OAK, "leather", 10)
        post.tube([(0, h-0.053, 0), (0, h+0.115, 0)], 0.396, TRIM, "brass", 10)
        for y in (0.16, h-0.31):
            post.tube([(0, y, 0), (0, y+0.079, 0)], 0.407, IRON, "iron", 10)
        post.build("HighPost" if rows == 6 else "LowPost")
    edge = Part()
    edge.box((0, -0.22, 0), (0.98, 0.49, 0.25), WOOD)
    for x in (-0.36, 0.36):
        edge.box((x, -0.215, 0), (0.075, 0.49, 0.28), IRON, "iron")
    edge.build("BankEdge")
    pier = Part()
    for i in range(5):
        pier.box((0, 0.17+0.34*i, 0), (1.38, 0.333, 1.38), STONE, "bone", bevel=0.029)
    for y in (0.17, 1.37, 1.73):
        pier.box((0, y, 0), (1.48, 0.12, 1.48), TRIM, "brass")
    pier.tube([(0, 1.78, 0), (0, 1.96, 0)], [0.5, 0.34], IRON, "iron")
    pier.build("Pier")
    plank = Part()
    plank.box((0, -0.04, 0), (0.995, 0.1, 0.38), "c9936a")
    plank.build("Plank")


def weir():
    weir = Part()
    weir.box((0, 0.38, 0), (4.2, 0.76, 3.1), STONE, "bone", bevel=0.05)
    for x in (-1, 1):
        for i in range(-4, 5):
            weir.box((x+0.18*i, 0.804, 0), (0.175, 0.1, 2.92), WOOD)
    for x in (-1.97, 0, 1.97):
        weir.box((x, 1, 0), (0.24, 0.44, 3.17), TRIM, "brass")
        weir.box((x, 1.326, -0.8), (0.25, 0.74, 0.27), OAK)
    weir.build("Sluice")
    gate = Part()
    for i in range(3):
        gate.box((0, 0.94+0.19*i, 0), (1.838, 0.183, 0.18), OAK)
    for x in (-0.79, 0.79):
        gate.box((x, 1.13, 0.086), (0.08, 0.57, 0.051), IRON, "iron")
    gate.tube([(0, 1.378, 0), (0, 1.94, 0)], 0.07, TRIM, "brass")
    for i in range(7):
        y = 1.474+i*0.052
        gate.tube([(0, y, 0), (0, y+0.021, 0)], 0.09, IRON, "iron")
    gate.tube([(0.335*cos(i*tau/20), 1.89, 0.335*sin(i*tau/20)) for i in range(21)], 0.042, TRIM, "brass")
    for i in range(3):
        gate.box((0, 1.89, 0), (0.67, 0.038, 0.044), TRIM, "brass", Matrix.Rotation(i*pi/3, 3, 'Y'))
    gate.build("Gate")


def machine():
    stand = Part()
    supports(stand, 1.94, 0.74)
    stand.box((0, 0, 0), (4.4, 0.13, 2.45), IRON, "iron")
    for x in (-1.96, 1.96):
        stand.tube([(x, 0, 0), (x, 2.85, 0)], [0.221, 0.171], OAK, "leather")
        for y in (0.11, 1.15, 2.68):
            stand.tube([(x, y, 0), (x, y+0.17, 0)], 0.245, TRIM, "brass")
    stand.build("MachineBed")
    bar = Part()
    for s in (-1, 1):
        bar.box((0, 0, 0.058*s), (3.43, 0.21, 0.16), WOOD, rotation=Matrix.Rotation(s*0.26, 3, 'Z'))
    bar.box((0, 0, 0), (0.52, 0.53, 0.31), TRIM, "brass")
    bar.build("Barrier")
    stop = Part()
    stop.box((0, 0, 0), (4.27, 0.28, 0.22), TRIM, "brass")
    for x in (-1.81, -0.36, 0.36, 1.81):
        stop.box((x, 0, 0), (0.118, 0.347, 0.271), IRON, "iron")
    stop.build("WheelStop")


if __name__ == "__main__":
    mill_house()
    rotor()
    race()
    quay()
    weir()
    machine()
    export("mill")
