"""Brunnen, Spiegel und Spurentafeln der Grabkammer. Siehe docs/blender/86.md."""

from math import sin, cos, pi, tau
from pathlib import Path
import sys
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import export
from vault import Module, rotate, BRASS, COPPER, STONE, SIDES

SLATE = "283042"
IVORY = "ffe7a4"
GLASS = "91e7eb"


def source():
    column = Module()
    column.profile((0, 0, 0), [(0, .54), (.16, .55), (.23, .36), (1.3, .31),
                              (1.38, .44), (1.7, .12), (1.9, .02)], STONE, sides=8)
    for y in (.22, .39, 1.33):
        column.profile((0, y, 0), [(0, .39), (.04, .4), (.064, .39)], BRASS, "brass")
    for i in range(8):
        frame = rotate(i * tau / 8)
        column.box(frame @ Vector((0, .86, .32)), (.062, .83, .06), COPPER, "brass", frame)
    column.build("Source")
    spout = Module()
    spout.box((.34, .37, 0), (.31, .32, .61), BRASS, "brass", bevel=.041)
    spout.box((.5, .31, 0), (.03, .19, .47), GLASS, "eye")
    spout.build("Spout")
    gem = Module()
    gem.box((.33, 1.58, 0), (.38, .31, .31), IVORY, "brass", rotate(pi / 4, "X"), .055)
    gem.build("Emitter")


def water():
    for hand in (True, False):
        rim = Module()
        if hand:
            rim.profile((0, -.83, 0), [(0, .48), (.15, .41), (.55, .28), (.76, .52), (.83, .64)],
                        STONE, sides=8)
            rim.profile((0, -.28, 0), [(0, .38), (.06, .38)], BRASS, "brass")
        rim.profile((0, 0, 0), [(0, .72), (.09, .81)], SLATE, sides=24)
        for i in range(24):
            if not hand and i in (17, 18, 19):
                continue
            frame = rotate(i * tau / 24)
            for y, h, tint in [(.159, .25, STONE), (.302, .04, BRASS)]:
                rim.box(frame @ Vector((0, y, .77)), (.196, h, .17), tint, "bone", frame)
            if i % 4 == 0:
                rim.oval(frame @ Vector((0, .155, .86)), (.045, .066, .035), COPPER, "brass", 7, 4)
        rim.build("Font" if hand else "Basin")
    rill = Module()
    rill.box((0, .05, 0), (1, .1, .66), SLATE)
    for i in range(16):
        for side in SIDES:
            x = (i + .5) / 16 - .5
            rill.box((x, .12, .36 * side), (.061, .24, .13), STONE, "bone", bevel=.003)
            if i % 2 == 0:
                rill.box((x, .248, .36 * side), (.007, .019, .147), BRASS, "brass")
    rill.build("Channel")
    wedge = Module()
    wedge.grid([[(-x, y, -.4), (x, y, -.4), (x, y, .4), (-x, y, .4)]
                for x, y in [(.036, .01), (.14, .74)]], COPPER, "brass")
    for y in (.28, .68):
        wedge.box((0, y, 0), (.3, .075, .86), BRASS, "brass")
    wedge.profile((0, .71, 0), [(0, .107), (.24, .081), (.32, .14)], SLATE)
    wedge.tube([(0, 1.05, -.42), (0, 1.05, .42)], .095, IVORY, "brass")
    wedge.build("Wedge")


def light():
    stand = Module()
    stand.profile((0, 0, 0), [(0, .56), (.21, .48), (.27, .47), (.39, .16), (.92, .09),
                             (1.06, .22)], COPPER, "brass", 12)
    stand.profile((0, .21, 0), [(0, .49), (.06, .49)], BRASS, "brass", 12)
    stand.build("Stand")
    disk = Module()
    disk.loop((0, 0, 0), .51, .51, .057, BRASS, sides=32)
    for i in range(8):
        a = i * tau / 8
        disk.box((.51 * cos(a), .51 * sin(a), 0), (.112, .112, .15), IVORY,
                 "brass", rotate(a + pi/4, "Z"))
    disk.build("Mirror")
    silver = Module()
    silver.profile((0, 0, 0), [(-.036, .49), (.036, .49)], GLASS, "eye", 32, rotate(pi/2, "X"))
    for side in SIDES:
        silver.box((.2, -.2, side * .04), (.49, .028, .009), IVORY, "eye", rotate(pi/4, "Z"))
    silver.build("Silver")
    for copy in (False, True):
        panel = Module()
        panel.box((0, .11, 0), (2.42, .22, .68), STONE, bevel=.052)
        panel.box((0, 1.06, 0), (2.09, 1.77, .31), SLATE, bevel=.053)
        for side in SIDES:
            panel.box((side * 1.07, 1.1, 0), (.14, 1.83, .46), STONE)
            panel.box((side * .96, 1.1, .17), (.038, 1.7, .04), BRASS, "brass")
            panel.beam((side * 1.11, 1.94, 0), (0, 2.34, 0), .12, BRASS, kind="brass")
        for y in (.35, 1.89):
            panel.box((0, y, .18), (1.97, .04, .065), BRASS, "brass")
        if copy:
            panel.box((0, 1.12, .185), (1.86, 1.4, .025), IVORY, "cloth")
        panel.box((0, 1.58, .21), (.18, .18, .052), BRASS, "brass", rotate(pi/4, "Z"))
        panel.build("Print" if copy else "Tablet")


def marks():
    for wet in (False, True):
        trace = Module()
        tint = GLASS if wet else IVORY
        for side in SIDES:
            turn = rotate(.9 * side)
            trace.box((side * .19, 0, 0), (.13, .018, .57), SLATE, rotation=turn)
            trace.box((side * .19, .013, 0), (.06, .012, .53), tint, rotation=turn)
        if wet:
            trace.profile((0, 0, .29), [(0, .074), (.016, .072)], tint, sides=8)
        else:
            trace.box((0, 0, .29), (.17, .02, .17), tint, rotation=rotate(pi/4))
        trace.build("DropTrail" if wet else "RayTrail")
    # Gleiche Konturen wie die Zeichen in der Oberfläche.
    for name, points in {
        "Candle": [(-2,4), (-2,-1), (2,-1), (2,4), (-2,4), (0,4), (0,-1),
                   (-1,-2), (0,-4), (1,-2), (0,-1)],
        "Ladle": [(4,-4), (1,0), (-4,0), (-3,3), (0,3), (1,0)],
        "Tongs": [(-3,-4), (-3,-2), (3,4), (0,1), (-3,4), (3,-2), (3,-4)],
        "Chain": [(0,-4), (-2,-2), (0,1), (2,-2), (0,-4), (-2,-2), (0,1),
                  (0,-1), (-2,2), (0,4), (2,2), (0,-1)],
    }.items():
        tablet = Module()
        tablet.box((0, 0, 0), (.84, .85, .1), COPPER, "brass", bevel=.026)
        tablet.box((0, 0, .05), (.73, .74, .05), SLATE)
        line = [(x * .072, -y * .072, .091) for x, y in points]
        for a, b in zip(line, line[1:]):
            tablet.tube([a, b], .032, IVORY, "brass", 8)
        tablet.build(name)
    base = Module()
    base.box((0, 0, 0), (.82, .23, .65), SLATE, bevel=.036)
    base.build("Plinth")


if __name__ == "__main__":
    source()
    water()
    light()
    marks()
    export("riddles")
