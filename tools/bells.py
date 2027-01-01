"""Bronzeguss und Doppeljoch. blender -b -t 4 -P tools/bells.py -- --preview"""

from math import cos, sin, pi, tau
from pathlib import Path
import sys
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import export
from vault import Module, rotate, DARK, BRASS, IRON, OAK, SIDES, COPPER, GOLD
from characters import rgb


BODY = [
    (-0.355, 0.04, 0), (-0.40, 0.303, 0), (-0.55, 0.368, 0),
    (-0.95, 0.403, 0), (-1.22, 0.483, 0), (-1.39, 0.563, 3),
    (-1.52, 0.654, 3), (-1.55, 0.702, 1), (-1.55, 0.769, 2),
    (-1.528, 0.79, 2), (-1.488, 0.79, 1), (-1.465, 0.759, 3),
    (-1.44, 0.733, 2), (-1.422, 0.735, 2), (-1.413, 0.718, 0),
    (-1.365, 0.656, 1), (-1.328, 0.622, 1), (-1.318, 0.628, 2),
    (-1.299, 0.616, 2), (-1.294, 0.596, 0), (-1.203, 0.552, 3),
    (-1.194, 0.563, 2), (-1.174, 0.554, 2), (-1.165, 0.536, 3),
    (-1.08, 0.507, 1), (-0.99, 0.48, 1), (-0.89, 0.463, 1),
    (-0.871, 0.46, 1), (-0.673, 0.445, 1), (-0.665, 0.458, 2),
    (-0.646, 0.458, 2), (-0.64, 0.446, 3), (-0.559, 0.441, 3),
    (-0.55, 0.453, 2), (-0.526, 0.453, 2), (-0.515, 0.442, 3),
    (-0.478, 0.439, 1), (-0.412, 0.419, 1), (-0.356, 0.368, 1),
    (-0.315, 0.309, 1), (-0.283, 0.204, 3), (-0.276, 0.176, 2),
    (-0.246, 0.177, 2), (-0.226, 0.111, 1), (-0.045, 0.098, 3),
    (0, 0.098, 0),
]
CLAPPER = [
    (-1.52, 0.025, 3), (-1.49, 0.105, 2), (-1.435, 0.151, 1),
    (-1.375, 0.16, 1), (-1.292, 0.138, 1), (-1.22, 0.053, 3),
    (-1.15, 0.052, 3), (-0.05, 0.041, 3), (0, 0.068, 0),
]
COLORS = ("402d22","a47245","e6ad65","69513b")


def fracture(h):
    if h < -1.32:
        return -0.22
    if h < -1.16:
        return -0.22 + 1.65*(h+1.32)
    return 0.044 - 0.54*(h+1.16)


def relief(bell, broken, glow):
    # Die Ornamente folgen dem Mantel. Über dem Sprung bleibt die Bronze offen.
    for i in range(16):
        turn = rotate(i*tau/16)
        if i or not broken:
            base = turn @ Vector((0,-1.013,.487))
            slope = turn @ rotate(-.248,"X")
            bell.box(base,(.141,.141,.029),BRASS,"brass",slope @ rotate(pi/4,"Z"))
            bell.box(base+slope.col[2]*.019,(.11,.11,.022),"305653","brass",
                     slope @ rotate(pi/4,"Z"))
            bell.oval(base+slope.col[2]*.039,(.029,.041,.029),GOLD,"brass",8,5)
        for side in SIDES:
            edge = turn @ rotate(side*.092)
            at = edge @ Vector((0,-.441,.431))
            bell.box(at,(.068,.071,.036),GOLD,"brass",edge @ rotate(pi/4,"Z"),.006)
    glow.extend([.21]*(len(bell.vertices)-len(glow)))
    for i in range(12):
        turn = rotate((i+.5)*tau/12)
        bell.oval(turn @ Vector((0,-.827,.457)),(.021,.036,.021),GOLD,"brass",8,4)
        top = turn @ Vector((0,-.66,.443))
        for s in SIDES:
            tip = rotate(s*.131) @ (top - Vector((0,.078,0)))
            bell.beam(top,tip,.018,GOLD,.028,"brass",.005)
    glow.extend([.88]*(len(bell.vertices)-len(glow)))


def turn(profile, steps, name, broken=False):
    bell = Module()
    patina = Vector(rgb("44786a"))
    glow = []
    for row,(h,r,shade) in enumerate(profile):
        for i in range(steps+1):
            t = i*tau/steps
            y = h - (0.157*abs(sin(t*6)) if -0.673 <= h <= -0.64 and r > 0.4 else 0)
            opening = max(0, -h-0.887) if broken else 0
            if opening > 0:
                t += fracture(h)*min(1,opening*12) + (1-2*i/steps)*opening*0.15
            x, z = -sin(t)*r, cos(t)*r
            wear = (0.31+0.29*sin(19*x+6*z-13*y)*cos(8*z+3*y))**2
            tint = Vector(rgb(COLORS[shade])).lerp(patina,wear*(0.35 if shade==2 else 1))
            heat = 0.96 if shade == 2 else 0.16-0.08*wear
            if opening and i in (0,steps):
                tint, heat = rgb("ffd883"),1.0
            bell.vertex((x,y,z),tint,"brass")
            glow.append(heat)
            if row and i:
                j = row*(steps+1)+i
                bell.faces.append((j-steps-2,j-1,j,j-steps-1))
    bell.smooth_mantle(0, caps=False)
    # Die Bruchflächen laufen durch beide Wände bis zum offenen Schlagring.
    if broken:
        for i in (0,steps):
            for anchor, first, last in [(6,7,10),(5,10,16),(4,16,23),(3,23,26),(2,26,27)]:
                for n in range(first,last):
                    indices = tuple(row*(steps+1)+i for row in (anchor,n,n+1))
                    bell.faces.append(indices if i else indices[::-1])
                if anchor > 2:
                    indices = tuple(row*(steps+1)+i for row in (anchor-1,anchor,last))
                    bell.faces.append(indices if i else indices[::-1])
    bell.faces.append(tuple(range(steps)))
    top = (len(profile)-1)*(steps+1)
    bell.faces.append(tuple(reversed(range(top,top+steps))))
    if name != "Knocker":
        relief(bell, broken, glow)
        for side in SIDES:
            bell.loop((0.116*side,-0.166,0),0.099,0.12,0.031,BRASS)
    obj = bell.build(name)
    layer = obj.data.uv_layers.new(name="Heat")
    for loop in obj.data.loops:
        n = loop.vertex_index
        layer.data[loop.index].uv = (glow[n] if n < len(glow) else 0.22,0.5)


def framework():
    frame = Module()
    for i in range(7):
        frame.box((-1.6,-3.36+0.54*i,0),(0.24,0.53,4.0),IRON if i%2 else DARK,bevel=0.024)
    frame.box((0,0,0),(0.5,0.23,4.5),BRASS,"brass")
    frame.box((0,0.16,0),(0.64,0.1,4.7),IRON,"iron")
    for s in SIDES:
        z = 2*s
        frame.box((-0.65,-1.7,z),(1.85,3.6,0.47),IRON,bevel=0.03)
        frame.beam((-1.25,-2.61,z+s*0.25),(0,-0.27,z+s*0.25),0.15,OAK)
        for i in range(5):
            frame.box((0,-0.78*i,z),(0.74,0.17,0.57),COPPER)
            frame.tube([(0.35,-0.78*i,z),(0.399,-0.78*i,z)],0.051,GOLD,"brass",6)
        frame.box((0,0,0.54*s),(0.69,0.48,0.23),IRON,"iron")
    frame.tube([(0,0,-0.68),(0,0,0.68)],0.119,BRASS,"brass")
    # Bronzeanker sitzen auf beiden Wangen des Jochs.
    for s in SIDES:
        z = 2*s
        for y in (-.39,-1.17,-1.95,-2.73):
            frame.box((.281,y,z),(.054,.373,.373),"5c3528","iron",rotate(pi/4,"X"))
            frame.tube([(.29,y,z),(.338,y,z),(.35,y,z)],[.12,.117,.089],BRASS,"brass")
            frame.tube([(.348,y,z),(.371,y,z)],.054,"477477","iron")
        for i in range(3):
            frame.box((0,.039,s*(.79+.41*i)),(.704,.382,.078),COPPER,"brass")
    frame.box((.262,-.013,0),(.116,.337,.96),COPPER,"brass")
    frame.tube([(.3,0,0),(.368,0,0)],.221,GOLD,"brass")
    frame.tube([(.368,0,0),(.401,0,0)],.175,"375555","iron")
    frame.box((.405,0,0),(.036,.178,.178),GOLD,"brass",rotate(pi/4,"X"))
    frame.build("BellFrame",.19)
    yoke = Module()
    yoke.box((0,0,0),(1.86,0.16,0.34),OAK)
    for s in SIDES:
        yoke.box((s*0.76,0,0),(0.13,0.28,0.39),COPPER)
        yoke.tube([(s*0.74,0,0),(s*0.74,0,0.22)],0.069,GOLD,"brass")
        yoke.box((s*0.21,0,0),(0.078,0.21,0.37),IRON)
    yoke.box((0,0,.174),(.388,.131,.044),BRASS,"brass")
    for x in (-.152,0,.152):
        yoke.tube([(x,0,.194),(x,0,.225)],.045,GOLD,"brass")
    yoke.build("Yoke")


if __name__ == "__main__":
    turn(BODY,96,"Toll")
    turn(BODY,96,"SplitToll",True)
    turn(CLAPPER,40,"Knocker")
    framework()
    export("bells")
