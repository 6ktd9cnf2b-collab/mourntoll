"""Gießerei, Kipprahmen und Gussformen. blender -b -t 4 -P tools/casting.py -- --preview"""

from math import cos, sin, pi
from pathlib import Path
import sys
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import export
from vault import Module, rotate, STONE, PALE, BRASS, IRON, STEEL, SIDES, COPPER, GOLD


X_AXIS = rotate(pi/2, "Z")
HEAT = "ff5b15"


def ovens():
    m = Module()
    # Zurückgesetzte Öffnung lässt die Glut hinter den Stäben sichtbar.
    m.box((0, 1.41, -.21), (1.72, 2.04, .403), IRON, bevel=.036)
    for s in SIDES:
        m.box((s*.755, 1.16, -.109), (.25, 1.41, .361), STEEL)
        for i in range(5):
            m.box((s*.774, .61+i*.27, .046), (.23, .256, .19), STONE)
    m.box((0, 1.16, .025), (1.34, 1.31, .068), "281e21")
    for y in (.49, 1.844, 2.37):
        m.box((0, y, -.12), (1.8, .124, .501), COPPER)
        for i in range(-3, 4):
            m.oval((i*.25, y, .13), (.043, .043, .028), BRASS, "brass", 6, 4)
    m.grid([[(-w, h, -.58), (w, h, -.58), (w, h, d), (-w, h, d)] for h, w, d in
            [(2.41, .867, .05), (2.78, .51, -.125)]], STEEL)
    m.box((0, 2.73, -.31), (1.16, .11, .562), COPPER)
    m.build("Furnace")
    m = Module()
    m.profile((0, 0, -.34), [(0, .304), (.77, .39), (.94, .391), (1, .425),
              (1, .283), (.81, .281)], IRON, "iron", 12)
    for y in (.29, .72, .947):
        m.profile((0, y, -.34), [(-.037, .419), (.037, .419)], COPPER, "iron", 12)
    m.build("Stack")
    m = Module()
    m.tube([(.74, .39, -.13), (.74, 3.42, -.04)] +
           [(.33+.41*cos(i*pi/12), 3.42+.41*sin(i*pi/12), -.04) for i in range(1, 7)]
           + [(-.66, 3.83, -.04), (-.66, 2.85, -.04)], .18, STEEL, "iron", 12)
    for y in (.67, 2.22, 3.28):
        m.profile((.74, y, -.06), [(0, .237), (.08, .237)], BRASS, sides=12)
    m.profile((-.66, 3.56, -.04), [(0, .23), (.08, .23)], BRASS)
    m.build("Pipe")
    m = Module()
    m.tube([(-.5, 0, 0), (.5, 0, 0)], .13, STEEL, sides=10)
    m.tube([(-.498, 0, 0), (-.38, 0, 0)], .19, IRON, sides=10)
    m.build("Conduit")
    m = Module()
    for i in range(8):
        turn = rotate(i*pi/4)
        m.box(turn @ Vector((0, 1.44, .57)), (.347, 2.2, .17), STEEL, rotation=turn)
        m.box(turn @ Vector((0, 2.8+i%2*.133, .56)), (.44, .76, .17), IRON,
              rotation=turn @ rotate(-.21, "X"))
        for y in (.52, 1.09, 2.25, 2.52):
            m.oval(turn @ Vector((0, y, .71)), (.061, .051, .059), GOLD, "brass", 6, 4)
    for y in (.52, 1.09, 2.25, 2.52):
        m.profile((0, y, 0), [(-.06, .55), (-.06, .732), (.06, .732), (.06, .55)],
                  COPPER, "iron", 16, caps=False)
    for i in range(-1, 2):
        m.box((i*.22, 2.85, 0), (.075, .11, 1.01), IRON)
    m.build("Crucible")


def lifting():
    m = Module()
    m.loop((0, 0, 0), .068, .111, .024, STEEL, sides=12)
    m.build("Link")
    m = Module()
    m.box((0, .4, 0), (1.46, .16, 1.46), IRON)
    m.box((0, 3.21, -.49), (1.46, .24, .29), STEEL)
    for y in (3.09, 3.33):
        m.box((0, y, -.49), (1.48, .06, .34), IRON)
    for s in SIDES:
        x = s*.545
        m.box((x, 1.78, -.48), (.21, 2.7, .25), IRON)
        m.box((x, 3.27, -.31), (.26, .22, .65), STEEL)
        for y in (.59, 2.13, 3.0):
            m.box((x, y, -.48), (.31, .18, .34), COPPER)
            for k in SIDES:
                m.oval((x+k*.08, y, -.31), (.036, .037, .029), GOLD, "brass", 6, 4)
        m.profile((x, 0, -.12), [(.46, .128), (1.43, .127), (1.46, .059), (2.14, .059)], STEEL)
        for y in (.53, 1.29, 1.42):
            m.profile((x, y, -.12), [(0, .155), (.076, .155)], COPPER)
        m.profile((x, 2.14, -.12), [(-.088, .135), (.089, .135)], BRASS, frame=X_AXIS)
        for i in range(7):
            m.loop((x, 2.318+.138*i, -.049), .051, .087, .016, STEEL, rotate(i*pi/2), 10)
    m.tube([(-.721, 2.14, -.12), (.725, 2.14, -.12)], .071, BRASS)
    center = Vector((.666, 2.14, -.12))
    m.loop(center, .454, .454, .044, COPPER, rotate(pi/2), 24)
    for i in range(6):
        end = center+Vector((0, .454*cos(i*pi/3), .454*sin(i*pi/3)))
        m.tube([center, end], .031, PALE)
    m.box((-.09, .55, .423), (1.24, .18, .614), IRON)
    for s in SIDES:
        m.box((-.09+s*.58, .646, .423), (.09, .145, .615), STEEL)
        m.box((-.09, .646, .423+s*.27), (1.087, .14, .09), "873923")
    for i in range(-2, 3):
        m.box((-.09+i*.24, .581, .692), (.069, .25, .11), COPPER)
    m.build("Frame")

    m = Module()
    tilt = rotate(.87, "X")
    pivot = Vector((-.04, 2.14, -.12))
    m.profile(pivot, [(-.413, .341), (.379, .439), (.39, .359), (-.338, .285)], IRON, "iron", 20, tilt)
    for y in (-.29, .19, .379):
        r = .413+.121*y
        m.profile(pivot, [(y-.042, r-.07), (y-.042, r), (y+.042, r), (y+.042, r-.07)],
                  BRASS if y > .3 else STEEL, "iron", 20, tilt, False)
    for s in SIDES:
        m.box(pivot+Vector((.131*s, -.042, .467)), (.05, .113, .22), COPPER, rotation=rotate(.24, "X"))
    m.build("Ladle")
    m = Module()
    # Die freie Oberfläche bleibt trotz der Schräglage waagerecht.
    m.oval((-.04, 2.069, -.15), (.289, .033, .466), "ffffff", sides=20)
    m.box((-.09, .647, .423), (1.069, .036, .463), "ffffff")
    lip, pool = Vector((-.04, 2.095, .32)), Vector((-.26, .66, .54))
    path = []
    for i in range(13):
        t = i/12
        pos = lip.lerp(pool, t)
        pos.y = lip.y+(pool.y-lip.y)*t*t
        path.append(pos)
    m.tube(path, [.099-.003*i for i in range(13)], "ffffff")
    m.oval(pool, (.152, .065, .13), "ffffff")
    for i in range(7):
        pos = pool+rotate(.45*i) @ Vector((.135+.05*(i%3), .085+.11*(i%3), 0))
        m.oval(pos, (.022, .044, .022), "ffffff", sides=6, rings=4)
    m.build("Pour")


def moulds():
    m = Module()
    m.box((0, .95, -.091), (1.32, 1.4, .45), COPPER, bevel=.036)
    # Der vertiefte Glockenabdruck weitet sich zum Schlagring hin.
    m.box((0, .957, .134), (1.02, 1.137, .058), "241f24")
    for s in SIDES:
        for i in range(12):
            w = .08 if i > 9 else .22+.24*(1-i*.1)**3
            m.box((s*(.53+w)/2, .455+i*.093, .179), (.53-w, .095, .134), PALE, bevel=.002)
        m.box((s*.59, .95, -.02), (.135, 1.55, .609), IRON)
        for y in (.42, .97, 1.51):
            m.oval((s*.59, y, .291), (.059, .06, .038), BRASS, "brass", 8, 4)
    for y in (.35, 1.57):
        m.box((0, y, -.02), (1.39, .121, .591), STEEL)
    m.build("MouldHalf")
    m = Module()
    m.profile((0, 0, 0), [(0, .771), (.13, .70)], IRON)
    for s in SIDES:
        for i in range(12):
            frame = rotate(s*pi*(i+.5)/12)
            for band in range(4):
                r = .49-.045*band
                pos = Vector((s*.14, .23+band*.19, 0))+frame @ Vector((0, 0, r))
                m.box(pos, (r*.275, .20, .14), "834736", rotation=frame, bevel=0)
                if band in (0, 3):
                    m.box(pos+Vector((0, .09, 0)), (r*.28, .04, .19), BRASS, rotation=frame, bevel=0)
        m.box((s*.27, .2, 0), (.15, .08, .55), HEAT)
    m.build("Order")


def sluice():
    m = Module()
    m.box((0, .07, 0), (.76, .14, .72), IRON)
    for s in SIDES:
        m.box((s*.22, .224, 0), (.097, .31, .44), COPPER)
        m.profile((s*.22, .32, 0), [(-.064, .14), (.064, .14)], BRASS, frame=X_AXIS)
    m.tube([(-.31, .32, 0), (.31, .32, 0)], .078, STEEL)
    m.build("Bearing")
    m = Module()
    m.profile((0, 0, 0), [(-.043, .07), (.29, .056), (.65, .041), (.83, .067)], COPPER)
    m.tube([(-.34, .82, 0), (.34, .82, 0)], .082, "ff9942")
    for s in SIDES:
        m.profile((s*.34, .82, 0), [(-.04, .103), (.04, .103)], GOLD, frame=X_AXIS)
    m.build("Lever")
    m = Module()
    for s in SIDES:
        m.box((s*1.25, 0, 0), (.13, .018, 10), COPPER, bevel=0)
        for i in range(11):
            m.box((s*1.25, .01, i-5), (.09, .01, .09), PALE, rotation=rotate(pi/4), bevel=0)
    for i in range(40):
        m.box((0, 0, (i-19.5)*.25), (2.4, .014, .14), IRON, bevel=0)
    m.build("Grate")
    m = Module()
    for s in SIDES:
        for e in SIDES:
            m.profile((s*.89, 0, e*.39), [(0, .05), (.012, .036)], COPPER, sides=6)
    m.build("FloorPlate")
    m = Module()
    for i in range(-3, 4):
        m.box((i*.16, 0, 0), (.09, .004, .54), "101321", bevel=0)
    m.build("Vents")
    m = Module()
    m.box((0, 0, 0), (.64, .009, .153), IRON, bevel=0)
    m.build("Bar")
    m = Module()
    m.box((0, 0, 0), (.64, .009, .2), IRON, bevel=0)
    for s in SIDES:
        m.box((s*.31, .006, 0), (.1, .009, .15), COPPER, bevel=0)
    m.build("Clamp")


if __name__ == "__main__":
    ovens()
    lifting()
    moulds()
    sluice()
    export("casting")
