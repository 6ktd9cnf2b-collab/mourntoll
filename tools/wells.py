"""Brunnen, Aufbauten und Sockelmotive. blender -b -t 4 -P tools/wells.py -- --preview"""

from math import cos, sin, pi, tau
from pathlib import Path
import sys
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import export
from vault import Module, disk, rotate, STONE, PALE, DARK, BRASS, IRON, STEEL, OAK, SIDES, COPPER, GOLD


SALT, TEAL, EMBER = "cbefea", "669a9d", "ff802b"
SLATE, BASALT = "877f76", "403d3a"


def masonry():
    # Die Innenwände reichen bis unter den bewegten Wasserspiegel.
    shaft = Module()
    shaft.profile((0,0,0), [(0.96,0.985),(0.14,0.985),(0.14,1.12),(0.28,1.12)], DARK, caps=False)
    for i in range(3):
        course(shaft,0.37+i*0.19,1.14,0.27,0.184,0.5*(i%2),STONE)
    for i in range(8):
        frame = rotate(i*pi/4)
        shaft.arc((0, .56, 0), 1.283, .056, .569, i*pi/4, .124, BRASS, "brass", bevel=.009)
        shaft.box(frame @ Vector((0, .56, 1.309)), (.112, .493, .014), BASALT,
                  "iron", frame, bevel=0)
        for y in (.364, .748):
            shaft.box(frame @ Vector((0, y, 1.309)), (.091, .091, .032), GOLD,
                      "brass", frame @ rotate(pi/4, "Z"))
    shaft.build("Shaft", occlusion=.21)
    rim = Module()
    rim.profile((0,0,0),[(0.812,1.37),(0.87,1.37),(0.87,1.01),(0.812,1.01)],BRASS,"brass",32,caps=False)
    course(rim,0.96,1.18,0.46,0.18,0.5,PALE)
    for i in range(20):
        angle = tau*(i+.5)/20
        frame = rotate(angle)
        for radius in (1.024, 1.322):
            rim.arc((0, 1.051, 0), radius, .022, .007, angle, .297, BRASS, "brass")
        # Die Fassung endet vor jeder Fuge. Der untere Stein bleibt sichtbar.
        center = frame @ Vector((0, 1.052, 1.171))
        turn = frame @ rotate(pi/4)
        rim.box(center, (.139, .009, .139), "435357", "iron", turn, 0)
        rim.box(center + Vector((0, .006, 0)), (.084, .008, .084),
                GOLD if i%2 else TEAL, "brass", turn, 0)
    rim.build("Rim", occlusion=.19)
    base = Module()
    course(base,0.21,1.24,0.34,0.14,0,STONE)
    base.profile((0, 0, 0), [(.153, 1.41), (.169, 1.427), (.188, 1.427), (.197, 1.409)],
                 BRASS, "brass", caps=False)
    for i in range(4):
        turn = rotate(pi/4+i*pi/2)
        at = turn @ Vector((0, .158, 1.695))
        base.box(at, (.257, .028, .257), IRON, "iron", turn)
        base.box(at + Vector((0, .021, 0)), (.16, .025, .16), BRASS, "brass", turn)
    base.build("Foot")


def course(part, y, radius, width, height, offset, tint):
    for i in range(20):
        part.arc((0, y, 0), radius, width, height, tau*(i+offset)/20,
                 tau*0.988/20, tint if i%4 else STONE, bevel=0.014)


def bell_relief(part, x):
    # Der Guss ist auf der Rückseite abgeflacht und steckt in der Tafel.
    # Kante, Bauch und Schulter teilen sich die elf Facetten des Halbprofils.
    levels = [(1.794, .178), (1.829, .178), (1.875, .138), (2.088, .111),
              (2.117, .096), (2.137, .055), (2.151, .022)]
    angles = [i*pi/11 for i in range(12)]
    part.grid([[(x+r*cos(a), y, -.678+(.026+r*.33)*sin(a)) for a in angles]
               for y, r in levels], BRASS, "brass")
    for y, r in [(1.807, .184), (1.879, .142), (2.085, .117)]:
        part.tube([(x+r*cos(a), y, -.678+(.028+r*.33)*sin(a)) for a in angles],
                  .012, GOLD, "brass", 4)
    part.loop((x, 2.199, -.652), .044, .058, .012, GOLD)
    disk(part, (x, 1.785, -.615), .044, .063, GOLD)
    part.box((x, 1.982, -.611), (.053, .053, .024), GOLD, "brass", rotate(pi/4, "Z"), 0)


def memorial():
    m = Module()
    for side in SIDES:
        x = 0.69*side
        m.box((x,1.17,-0.83),(1.05,0.24,0.4),SLATE,bevel=0.024)
        h = 1.35 if side < 0 else 1.32
        y = 1.29+h/2
        m.box((x,y,-0.83),(0.73,h,0.26),SLATE,bevel=0.036)
        m.box((x,y,-0.69),(0.56,h-0.2,0.04),"26242a")
        for edge in SIDES:
            m.box((x+edge*.281, y, -.669), (.023, h-.16, .037), GOLD, "brass")
            m.box((x, y+edge*(h/2-.095), -.663), (.54, .026, .035), GOLD, "brass")
            for i in range(2):
                m.box((x+edge*.161, 1.55+i*.055, -.668), (.096+i*.045, .014, .016), SLATE, bevel=0)
        bell_relief(m, x)
        lozenge(m, (x, 1.58, -.662))
        m.box((x,y+h/2,-0.83),(0.73,0.24,0.3),SLATE,rotation=rotate(side*0.12,"Z"))
    for i in range(3):
        m.box((0,1.145+i*0.19,-0.838),(1.05-i*0.17,0.18,0.63),SLATE,bevel=0.019)
    m.loop((0,3.26,-0.81),0.88,0.88,0.041,BRASS,sides=32)
    m.loop((0,3.26,-0.80),0.789,0.789,0.018,GOLD,sides=32)
    for i in range(32):
        turn = rotate(i*pi/16, "Z")
        at = Vector((0, 3.26, -.8)) + turn @ Vector((0, .933, 0))
        m.box(at, (.044, .344 if i%4 == 0 else .19, .053), GOLD, "brass", turn)
        if i%4 == 2:
            m.box(at + .079*turn.col[1], (.105, .105, .077), GOLD, "brass",
                  turn @ rotate(pi/4, "Z"))
    m.build("Memorial", occlusion=.28)
    post = Module()
    post.box((0,-0.31,0),(0.36,2.92,0.31),SLATE,bevel=0.024)
    post.box((0,1.09,0),(0.49,0.17,0.37),"9d9285",bevel=.028)
    for y, h in [(-.871, 1.268), (.654, .755)]:
        for side in SIDES:
            post.box((side*.136, y, .154), (.019, h, .021), BRASS, "brass", bevel=0)
        post.box((0, y, .156), (.032, h, .024), GOLD, "brass", bevel=0)
        lozenge(post, (0, y, .166))
    for y in (-1.213, -.531, .416):
        post.box((0, y, .169), (.068, .068, .021), BRASS, "brass", rotate(pi/4, "Z"), 0)
    post.build("Cross")
    arms = Module()
    # Der Balken endet im Beschlag. Außen liegt nur dessen Stirnfläche.
    arms.box((0,0,0),(2.26,0.34,0.3),SLATE,bevel=0.023)
    for side in SIDES:
        arms.box((side*1.14,0,0),(0.18,0.48,0.35),"9d9285",bevel=.018)
        arms.box((side*.667, 0, .155), (.798, .032, .032), GOLD, "brass")
        lozenge(arms, (side*.818, 0, .168))
        for edge in SIDES:
            y = .123*edge
            arms.box((side*.68, y, .152), (.73, .022, .021), BRASS, "brass")
        lozenge(arms, (side*1.14, 0, .179))
    for z,w,tint in [(0.17,0.41,BRASS),(0.23,0.24,IRON)]:
        arms.box((0,0,z),(w,w,0.09),tint,"brass" if tint == BRASS else "iron",rotate(pi/4,"Z"))
    # Die vier Facetten des blauen Steins bleiben auch von schräg oben sichtbar.
    arms.box((0, 0, .282), (.187, .187, .044), GOLD, "brass", rotate(pi/4, "Z"))
    arms.grid([[(r, 0, z), (0, -r, z), (-r, 0, z), (0, r, z)]
               for z, r in [(.292, .104), (.313, .104), (.349, .065)]], "449ebd", "eye")
    arms.build("Arms")


def lozenge(part, center):
    turn = rotate(pi/4, "Z")
    part.box(center, (.119, .119, .032), GOLD, "brass", turn, .004)
    part.box(Vector(center) + Vector((0, 0, .01)), (.072, .072, .018), BASALT, "iron", turn, 0)


def hoist():
    h = Module()
    axle = (0,3.16,0.06)
    for side in SIDES:
        turn = rotate(side*0.34,"Z")
        p = Vector((0.66*side,2.18,-0.59))
        h.box(p,(0.28,2.5,0.37),OAK,rotation=turn,bevel=0.019)
        for distance in (-0.99,-0.81,0.42,0.55):
            band = p + turn.col[1]*distance
            h.box(band,(0.32,0.089,0.42),IRON,rotation=turn)
            h.tube([band,band+Vector((0,0,0.231))],0.035,BRASS,"brass",6)
        h.tube([(side*.839, 1.77, .06), (side*.493, 1.393, .06)], .041, STEEL, "iron")
        for i in range(3):
            h.box((side*.839, 1.784+i*.049, .06), (.079, .032, .077), COPPER, "brass")
    h.box((0,3.16,-0.59),(1.29,0.22,0.47),OAK)
    h.tube([(0,3.16,-0.8),(0,3.16,0.27)],0.124,STEEL,"iron",12)
    h.build("Timbers")
    h = Module()
    # Das Seil gehört zur schmalen Scheibe über dem breiteren Holzgerüst.
    rope = [(.839*cos(i*pi/40), 3.16+.839*sin(i*pi/40), .06) for i in range(41)]
    h.tube([(.839, 1.77, .06)] + rope + [(-.839, 1.77, .06)], .031, "d1aa79", "leather")
    h.loop(axle,0.743,0.743,0.093,IRON,sides=28)
    h.loop((0,3.16,0.15),0.743,0.743,0.034,BRASS,sides=28)
    for i in range(4):
        h.box(axle,(0.085,1.45,0.093),OAK,rotation=rotate(pi*(i+0.21)/4,"Z"))
    for i in range(8):
        turn = rotate(pi*(i+.21)/4, "Z")
        at = Vector(axle) + turn @ Vector((0, .619, .047))
        h.box(at, (.132, .182, .095), COPPER, "iron", turn)
        disk(h, at + Vector((0, 0, .065)), .039, .026, GOLD)
    for r, z, tint in [(.197, .168, COPPER), (.147, .226, BRASS), (.089, .286, IRON)]:
        disk(h, (0, 3.16, z), r, .121, tint)
    disk(h, (0, 3.16, .298), .054, .021, SALT, "eye")
    for i in range(3):
        h.box((0,1.22+0.15*i,0.058),(0.68+0.18*i,0.14,0.6),OAK if i==1 else IRON)
    for x in (-.376, -.189, 0, .189, .376):
        h.box((x, 1.391, .367), (.175, .252, .039), "8d5d3c" if x else OAK)
    for y in (1.292, 1.485):
        h.box((0, y, .388), (.974, .05, .047), COPPER, "iron")
        for x in (-.383, 0, .383):
            disk(h, (x, y, .424), .018, .026, GOLD)
    h.build("Hoist", occlusion=.27)
    s = Module()
    s.box((0,0.5,0),(1,1,1),"ffffff",bevel=0.043)
    s.box((0,0.99,0),(1.016,0.059,1.016),SALT)
    s.box((0,0.27,0.7),(1,0.54,0.65),TEAL)
    s.build("SaltShelf")


def casting():
    rig = Module()
    rig.box((0,3.04,-0.48),(2.42,0.25,0.32),STEEL)
    for y in (2.91,3.17):
        rig.box((0,y,-0.48),(2.52,0.064,0.35),COPPER)
    for i in range(5):
        rig.loop((0,2.9-i*0.112,-0.32),0.055,0.089,0.023,BRASS,rotate(i*pi/2),10)
    for side in SIDES:
        rig.beam((side*.91, 2.45, -.46), (side*.44, 3.045, -.46), .091, COPPER, kind="iron")
        for i in range(4):
            disk(rig, (side*(.27+i*.21), 3.04, -.302), .036, .053, BRASS)
    disk(rig, (0, 3.08, -.22), .244, .15, BRASS)
    disk(rig, (0, 3.08, -.191), .197, .045, "181c26", "iron")
    for i in range(-4, 5):
        turn = rotate(i*.459, "Z")
        at = Vector((0, 3.08, -.178)) + turn @ Vector((0, .149, 0))
        rig.box(at, (.018, .052, .017), EMBER if i < -2 else GOLD, "brass", turn, 0)
    rig.beam((0, 3.08, -.157), (.115, 3.131, -.157), .029, "ff8b38", kind="eye")
    disk(rig, (0, 3.08, -.132), .041, .081, BRASS)
    rig.build("Rig", occlusion=.22)
    mould = Module()
    mould.box((0,0,0),(0.46,0.19,0.46),COPPER)
    for i in range(6):
        r = 0.31+0.012*i*i
        at = Vector((0,-i*0.182,0))
        mould.profile(at,[(-0.09,r-0.096),(-0.09,r),(0.09,r),(0.09,r-0.096)],
                      COPPER if i%5==0 else STEEL,"iron",16,caps=False)
        mould.box(at+Vector((0.076*sin(i*1.6),0,r+0.012)),(0.047,0.244,0.019),
                  EMBER,rotation=rotate(0.59*cos(i*1.6),"Z"))
    mould.profile((0,0,0),[(-1.01,0.53),(-0.941,0.51)],EMBER,"iron")
    mould.build("Mould")
    flue = Module()
    flue.profile((0,0,0),[(0,0.235),(0.77,0.248),(0.925,0.282),(1,0.265),(1,0.18),
                          (0.881,0.18)],IRON,"iron",8)
    for i in range(14):
        angle = tau*i/14
        flue.arc((0, .373, 0), .244, .018, .373, angle, .171, EMBER)
        flue.arc((0, .788, 0), .261, .037, .232, angle, .093, STEEL, "iron")
    flue.profile((0, 0, 0), [(.87, .165), (.89, .179)], EMBER)
    for y in (0.07,0.15,0.61,0.92,1):
        flue.profile((0,0,0),[(y-0.024,0.285),(y+0.024,0.285),(y+0.024,0.218),(y-0.024,0.218)],
                     STEEL if y>0.9 else COPPER,"iron",8,caps=False)
    flue.build("Flue")


if __name__ == "__main__":
    masonry()
    memorial()
    hoist()
    casting()
    export("wells")
