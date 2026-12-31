"""Brunnen, Aufbauten und Sockelmotive. blender -b -t 4 -P tools/wells.py -- --preview"""

from math import cos, sin, pi, tau
from pathlib import Path
import sys
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import export
from vault import Module, rotate, STONE, PALE, DARK, BRASS, IRON, STEEL, OAK, SIDES, COPPER, GOLD


SALT, TEAL, EMBER = "cbefea", "669a9d", "ff802b"


def masonry():
    # Die Innenwände reichen bis unter den bewegten Wasserspiegel.
    shaft = Module()
    shaft.profile((0,0,0), [(0.96,0.985),(0.14,0.985),(0.14,1.12),(0.28,1.12)], DARK, caps=False)
    for i in range(3):
        course(shaft,0.37+i*0.19,1.14,0.27,0.184,0.5*(i%2),STONE)
    shaft.build("Shaft")
    rim = Module()
    rim.profile((0,0,0),[(0.812,1.37),(0.87,1.37),(0.87,1.01),(0.812,1.01)],TEAL,"brass",32,caps=False)
    course(rim,0.96,1.18,0.46,0.18,0.5,PALE)
    rim.build("Rim")
    base = Module()
    course(base,0.21,1.24,0.34,0.14,0,STONE)
    base.build("Foot")


def course(part, y, radius, width, height, offset, tint):
    for i in range(20):
        rows = []
        for h in (-height/2,height/2):
            rows.append([(sin(t)*r,y+h,cos(t)*r)
                         for r,t in [(radius+edge*width/2,tau*(i+offset+side*0.494)/20)
                                     for edge,side in [(-1,-1),(-1,1),(1,1),(1,-1)]]])
        part.grid(rows,tint if i%4 else STONE,"bone")


def memorial():
    m = Module()
    for side in SIDES:
        x = 0.69*side
        m.box((x,1.17,-0.83),(1.05,0.24,0.4),PALE,bevel=0.024)
        h = 1.73 if side < 0 else 1.16
        y = 1.29+h/2
        m.box((x,y,-0.83),(0.73,h,0.26),STONE,bevel=0.036)
        m.box((x,y,-0.69),(0.56,h-0.2,0.04),DARK)
        for i in range(4):
            m.box((x,y-0.21+i*0.104,-0.657),(0.34+0.12*sin(i*2),0.036,0.026),PALE)
        m.box((x,y+h/2,-0.83),(0.73,0.24,0.3),PALE,rotation=rotate(side*0.28,"Z"))
    for i in range(3):
        m.box((0,1.145+i*0.19,-0.838),(1.05-i*0.17,0.18,0.63),PALE,bevel=0.019)
    m.loop((0,3.26,-0.81),0.88,0.88,0.063,BRASS,sides=32)
    m.loop((0,3.26,-0.80),0.765,0.765,0.021,GOLD,sides=32)
    m.build("Memorial")
    post = Module()
    post.box((0,-0.31,0),(0.36,2.92,0.31),"e6d9bb",bevel=0.024)
    post.box((0,1.09,0),(0.49,0.17,0.37),PALE)
    post.build("Cross")
    arms = Module()
    arms.box((0,0,0),(2.46,0.34,0.3),"e6d9bb",bevel=0.023)
    for side in SIDES:
        arms.box((side*1.14,0,0),(0.18,0.48,0.35),PALE)
    for z,w,tint in [(0.17,0.41,BRASS),(0.23,0.24,IRON)]:
        arms.box((0,0,z),(w,w,0.09),tint,rotation=rotate(pi/4,"Z"))
    arms.build("Arms")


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
        h.tube([(side*0.64,3.16,0.06),(side*0.65,1.77,0.06)],0.028,PALE)
        h.tube([(side*0.65,1.77,0.06),(side*0.47,1.39,0.06)],0.043,STEEL,"iron")
    h.box((0,3.16,-0.59),(1.29,0.22,0.47),OAK)
    h.tube([(0,3.16,-0.8),(0,3.16,0.27)],0.124,STEEL,"iron",12)
    h.build("Timbers")
    h = Module()
    h.loop(axle,0.743,0.743,0.093,IRON,sides=28)
    h.loop((0,3.16,0.15),0.743,0.743,0.034,BRASS,sides=28)
    for i in range(4):
        h.box(axle,(0.085,1.45,0.093),OAK,rotation=rotate(pi*(i+0.21)/4,"Z"))
    h.box((0,3.16,0.23),(0.24,0.24,0.12),BRASS,rotation=rotate(pi/4,"Z"))
    for i in range(3):
        h.box((0,1.22+0.15*i,0.058),(0.68+0.18*i,0.14,0.6),OAK if i==1 else IRON)
    h.build("Hoist")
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
    rig.build("Rig")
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
    for i in range(4):
        flue.box((-0.162+i*0.108,0.37,0.209),(0.054,0.39,0.037),EMBER)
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
