"""Verwittertes Gerüst und zwei verhüllte Erwachsene im Winkel hinter der Schmiede."""

from math import cos, sin, tau
from mathutils import Vector
from vault import Module, SIDES, rotate

OAK, BEAM, IRON, ROPE = "675243", "433833", "393434", "9f8966"


def figure(sign, coat, hood):
    body = Module()
    # Nach vorn gesunkener Kopf, nach hinten fallende Schultern und lose Stiefel.
    for side in SIDES:
        knee = Vector((0.106*side, 0.486, 0.041*sign*side))
        heel = Vector((0.098*side, 0.123 + 0.041*side*sign, -0.07 + 0.09*side*sign))
        body.tube([(0.116*side, 0.88, 0), knee, heel], [0.115, 0.084, 0.056], "453d3c", "cloth")
        toe = heel + Vector((side*0.043, -0.114, 0.131))
        body.tube([heel.lerp(knee, 0.51), heel, toe], [0.083, 0.067, 0.049], BEAM, "leather")
        body.tube([heel.lerp(knee, t) for t in (0.44, 0.53)], 0.089, OAK, "leather")
        shoulder = Vector((side*0.19, 1.33, -0.012))
        elbow = Vector((side*0.236, 1.05, -0.129))
        body.tube([shoulder, elbow, (0.034*side, 0.89, -0.19)], [0.103, 0.084, 0.058], coat, "cloth")
    rows = []
    for h, width, depth in [(0.56+0.13*sign, 0.261, 0.19), (0.97, 0.166, 0.141),
                            (1.24, 0.225, 0.161), (1.361, 0.247, 0.142), (1.463, 0.09, 0.071)]:
        row = []
        for i in range(24):
            a = tau*i/24
            fold = 1 + 0.064*cos(a*9)
            hem = 0.068*sin(2.6*i) if h < 0.8 else 0
            row.append((width*fold*cos(a), h+hem, depth*fold*sin(a)))
        rows.append(row)
    body.grid(rows, coat, "cloth")
    body.profile((0, 0.966, 0), [(0, 0.185), (0.071, 0.183)], BEAM, "leather", 12)
    head = Vector((0.039*sign, 1.49, 0.071))
    body.profile(head, [(-0.109, 0.159), (0.002, 0.093), (0.081, 0.122), (0.206, 0.135),
                        (0.271, 0.094), (0.296, 0.018)], hood, "cloth", 12,
                 rotate(-0.29*sign, "Z") @ rotate(0.61, "X"))
    body.build("ShroudedWest" if sign < 0 else "ShroudedEast", occlusion=0.21)


def gallows():
    frame = Module()
    for side in SIDES:
        x = side*1.93
        frame.box((x, 1.98, 0), (0.27, 4.12, 0.29), OAK, bevel=0.018)
        frame.box((x, 0.16, 0), (0.44, 0.33, 2.21), BEAM)
        for end in SIDES:
            frame.beam((x, 0.26, 0.96*end), (x, 1.37, 0.04*end), 0.19, OAK)
        frame.beam((x, 2.71, 0), (x*0.53, 3.75, 0), 0.18, BEAM)
        for y in (0.3, 1.31, 2.83, 3.61, 3.96):
            frame.box((x, y, 0), (0.31, 0.11, 0.33), IRON, "iron")
            frame.tube([(x, y, 0.14), (x, y, 0.192)], 0.035, "786045", "iron", 6)
        rope_x = side*0.778
        frame.tube([(rope_x, 3.87, 0.062), (rope_x, 2.39+0.134*side, 0.062)], 0.024, ROPE, "leather")
        for j in range(4):
            frame.loop((rope_x+j*0.044, 3.79, 0), 0.203, 0.236, 0.023, ROPE, rotate(1.57))
    for j in range(3):
        frame.box((0, 0.18, (j-1)*0.324), (4.72, 0.158, 0.311), OAK if j else BEAM)
    frame.box((0, 3.79, 0), (4.78, 0.324, 0.284), OAK, bevel=0.026)
    frame.build("Gallows", occlusion=0.48)
    figure(-1, "695443", "857569")
    figure(1, "424448", "685d4b")
