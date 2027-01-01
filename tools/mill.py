"""Blender 5.3 · Mühle am Westufer und Wehrtechnik im Schöpfwerk."""

from math import sin, cos, tau, pi
from pathlib import Path
import sys
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import Part, export
from square import beam, panes
from greenery import ivy
from vault import Module, rotate, GOLD, SIDES

OAK, WOOD, STONE = "6a402b", "ad7647", "605f69"
IRON, TRIM, SLATE = "514e53", "c17c44", "484c60"


def mill_house():
    home, glass = Module(), Part()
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
        for j in range(15):
            x = (j-7)*0.46 + 0.071*(i%2)
            slate = ("42475a", SLATE, "50546a", "3e4353")[int(127*sin(i*7.61+j*9.23)) % 4]
            home.box((x, 3.77+0.25*i, 0.57-i*0.38), (0.454, 0.116, 0.621), slate, "bone",
                     rotate(0.699, "X"), bevel=0.011)
    home.box((0, 3.514, 0.748), (6.91, 0.224, 0.176), OAK)
    for i in range(-4, 5):
        x = i * 0.79
        home.box((x, 3.527, 0.75), (0.105, 0.264, 0.213), TRIM, "brass")
        if not i % 2:
            beam(home, (x, 2.67, 0.052), (x, 3.538, 0.736), 0.144, WOOD)
        if abs(i) >= 2:
            ivy(home, (x, 3.456, 0.815), 0.39+0.091*(3*i % 7), 0.18*sin(i), 7)
    millstone(home)
    home.build("MillHouse", occlusion=0.49)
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


def millstone(home):
    p = Vector((1.84, 0.571, 0.711))
    tilt = rotate(0.18, "Y") @ rotate(-0.177, "X")
    face = tilt @ rotate(pi/2, "X")
    home.profile(p, [(-0.167, 0.114), (-0.167, 0.547), (-0.142, 0.594),
                     (0.116, 0.594), (0.152, 0.556), (0.152, 0.139), (0.124, 0.114),
                     (-0.168, 0.114)], "ada194", "bone", 32, face, caps=False)
    for i in range(16):
        turn = tilt @ rotate(i*tau/16, "Z")
        home.tube([p + turn @ Vector(v) for v in [(0.136, 0.074, 0.152), (0.49, 0.185, 0.152)]],
                  [0.019, 0.008], STONE, "bone", 4)
    home.loop(p + tilt @ Vector((0, 0, 0.158)), 0.158, 0.158, 0.022, TRIM, tilt)
    for x in (1.51, 2.29):
        home.box((x, 0.093, 0.819), (0.209, 0.184, 0.62), OAK)


def cartwheel(cart, z):
    hub = Vector((0, 0.449, z))
    cart.profile(hub, [(-0.081, 0.37), (-0.081, 0.437), (0.081, 0.437),
                       (0.081, 0.37), (-0.081, 0.37)], WOOD, "leather", 20,
                 rotate(pi/2, "X"), caps=False)
    cart.loop(hub, 0.431, 0.431, 0.032, IRON, sides=20)
    for i in range(10):
        arm = rotate(tau*i/10, "Z") @ Vector((0.39, 0, 0))
        cart.tube([hub, hub+arm], [0.041, 0.024], WOOD, "leather", 5)
    cart.tube([hub-Vector((0, 0, 0.142)), hub+Vector((0, 0, 0.142))], 0.116, TRIM, "brass", 10)


def wheat(cart, at, tilt):
    turn = rotate(tilt, "Z")
    for i in range(12):
        a = i * 2.4
        d = Vector((cos(a), 0, sin(a)))
        h = 0.93 + 0.104 * sin(i*1.52)
        tip = at + turn @ (Vector((0, h, 0)) + d * 0.205)
        cart.tube([at+d*0.16, at + turn @ (Vector((0, 0.537, 0))+d*0.073), tip],
                  [0.041, 0.036, 0.014], "c98536", "cloth", 5)
        cart.tube([tip+turn @ Vector((0, y, 0))+d*y*0.49 for y in (0, 0.097, 0.201)],
                  [0.029, 0.055, 0.003], GOLD if i % 2 else "efab39", "bone", 5)
    for y in (0.471, 0.526):
        cart.profile(at+turn @ Vector((0, y, 0)), [(0, 0.131), (0.047, 0.124)], OAK, "leather", 10, turn)


def grain_cart():
    cart = Module()
    for s in SIDES:
        z = s*0.41
        cart.box((-0.41, 0.479, z), (2.672, 0.105, 0.107), OAK)
        cart.box((-0.712, 0.244, z), (0.111, 0.494, 0.101), WOOD)
        for x in (-0.819, 0.819):
            cart.box((x, 0.771, z), (0.114, 0.689, 0.133), OAK)
            cart.box((x, 1.011, z), (0.124, 0.099, 0.145), TRIM, "brass")
        for y in (0.696, 0.88):
            cart.box((0, y, z), (1.657, 0.162, 0.081), "965432")
            cart.box((0.81*s, y, 0), (0.087, 0.162, 0.81), WOOD)
        cartwheel(cart, s*0.571)
    cart.box((0, 0.569, 0), (1.65, 0.088, 0.83), OAK)
    cart.tube([(0, 0.45, -0.643), (0, 0.45, 0.643)], 0.071, IRON, "iron")
    for x, z, h in [(0.467, -0.168, 0.86), (0.51, 0.137, 0.671), (0.038, 0.152, 0.733)]:
        cart.profile((x, 0.62, z), [(y*h, r) for y, r in [(0, 0.169), (0.19, 0.226),
                     (0.67, 0.215), (0.89, 0.061), (1.02, 0.116)]], "c3ad81", "cloth", 10)
        cart.tube([(x, 0.62+0.849*h, z), (x, 0.62+0.904*h, z)], 0.098, OAK, "leather")
    wheat(cart, Vector((-0.436, 0.62, 0.091)), 0.228)
    wheat(cart, Vector((-0.248, 0.62, -0.187)), -0.103)
    cart.build("GrainCart", occlusion=0.51)


def rotor():
    # Nabe und Welle laufen um Z. Die Lager sind Teil der feststehenden Gerüste.
    wheel = Module()
    wheel.tube([(0, 0, -1.06), (0, 0, 1)], 0.128, IRON, "iron", 12)
    wheel.tube([(0, 0, -0.5), (0, 0, 0.5)], 0.286, OAK, "leather", 12)
    for z in (-0.35, 0.35):
        wheel.tube([(0, 0, z*1.35), (0, 0, z*1.52)], 0.221, TRIM, "brass", 12)
    for i in range(24):
        turn = Matrix.Rotation(tau*i/24, 3, 'Z')
        for z in (-0.35, 0.35):
            wheel.arc((0, 0, z), 1.54, 0.191, 0.136, -tau*i/24, 0.995*tau/24,
                      WOOD, "leather", rotate(-pi/2, "X"), bevel=0.008)
            if i%3 == 0:
                wheel.box(turn @ Vector((0, 0.77, z)), (0.14, 1.54, 0.135), OAK, rotation=turn)
                wheel.box(turn @ Vector((0, 1.54, z*1.24)), (0.124, 0.121, 0.066), TRIM, "brass", turn)
        wheel.box(turn @ Vector((0, 1.68, 0)), (0.092, 0.37, 0.94), "925b36",
                  rotation=turn @ Matrix.Rotation(0.193, 3, 'Z'))
        wheel.box(turn @ Vector((-0.03, 1.849, 0)), (0.118, 0.042, 0.97), IRON, "iron", turn)
    # Der Eisenreifen läuft mit. Das vordere Lager darunter bleibt im Gerinne stehen.
    for r in (1.448, 1.618):
        wheel.loop((0, 0, 0.422), r, r, 0.037, IRON, sides=48)
    wheel.profile((0, 0, 0.41), [(0, 0.375), (0.062, 0.384), (0.128, 0.31),
                                 (0.134, 0.19)], "57706a", "iron", 16, rotate(pi/2, "X"))
    wheel.loop((0, 0, 0.488), 0.376, 0.376, 0.032, TRIM, sides=24)
    for i in range(24):
        frame = rotate(i*tau/24, "Z")
        wheel.tube([frame @ Vector((0, 1.537, z)) for z in (0.407, 0.482)],
                   0.041, GOLD, "brass", 6)
        if i % 3 == 0:
            wheel.box(frame @ Vector((0, 0.512, 0.354)), (0.19, 0.127, 0.169), TRIM, "brass", frame)
            for side in SIDES:
                beam(wheel, frame @ Vector((0, 0.947, 0.353)),
                     frame @ Vector((side*0.419, 1.431, 0.353)), 0.081, WOOD)
    wheel.build("Rotor", occlusion=0.46)


def supports(part, height, z):
    for s in (-1, 1):
        beam(part, (1.51*s, 0.108, z), (0, height, z), 0.26)
    part.tube([(0, height, z-0.139), (0, height, z+0.139)], 0.262, TRIM, "brass", 12)


def race():
    frame = Module()
    supports(frame, 1.55, -0.796)
    for s in (-1, 1):
        frame.beam((s*0.946, 0.113, 0.788), (0, 1.55, 0.788), 0.157, OAK)
        frame.box((s*0.958, 0.198, 0.788), (0.252, 0.264, 0.303), IRON, "iron")
        frame.box((s*0.958, 0.326, 0.788), (0.266, 0.055, 0.318), TRIM, "brass")
        frame.box((s*1.035, 0.076, -0.15), (0.17, 0.26, 2.92), OAK)
        frame.box((s*0.98, 0.63, -1.31), (0.19, 1.31, 0.19), WOOD)
    frame.box((0, 0.065, 1.31), (2.15, 0.15, 0.12), OAK)
    for i in range(4):
        frame.box((0, 0.459+0.201*i, -1.35), (2.035, 0.196, 0.102), WOOD)
    for x in (-0.73, 0.73):
        frame.box((x, 0.763, -1.28), (0.1, 0.817, 0.069), IRON, "iron")
    frame.profile((0, 1.55, 0.764), [(-0.109, 0.211), (0.109, 0.238),
                  (0.184, 0.222)], IRON, "iron", 12, rotate(pi/2, "X"))
    frame.loop((0, 1.55, 0.952), 0.193, 0.193, 0.031, GOLD)
    frame.build("MillraceFrame", occlusion=0.47)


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
    grain_cart()
    rotor()
    race()
    quay()
    weir()
    machine()
    export("mill")
