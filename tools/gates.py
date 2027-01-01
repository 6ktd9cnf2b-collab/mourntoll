"""Treppen, Tore und Wegzeichen. blender -b -t 4 -P tools/gates.py -- --preview"""

from math import cos, sin, pi
from pathlib import Path
import sys
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import export
from portals import carpets, jambs, leaves
from vault import Module, rotate, STONE, PALE, BRASS, IRON, STEEL, OAK, SIDES, COPPER, GOLD


def stairs():
    tread = Module()
    tread.box((0,0,0),(0.99,0.08,0.31),"ffffff",bevel=0.012)
    tread.box((0,-0.01,0.155),(1,0.034,0.014),BRASS,"brass",bevel=0.004)
    for x in (-0.39,0.39):
        tread.tube([(x,-0.01,0.153),(x,-0.01,0.168)],0.01,PALE,"iron",6)
    tread.build("Tread")
    threshold = Module()
    threshold.box((0,0.004,0.02),(1.95,0.012,0.1),BRASS,bevel=0.002)
    for s in SIDES:
        threshold.box((0.8*s,0.004,0.58),(0.045,0.01,1.85),BRASS,bevel=0.001)
        for i in range(5):
            threshold.box((0.8*s,0.008,0.11+i*0.3),(0.069,0.006,0.069),GOLD,
                          rotation=rotate(pi/4),bevel=0)
    threshold.build("Threshold")


def gate(depth, name):
    g = Module()
    leaves(g, depth)
    jambs(g, depth)
    for i in range(-8,9):
        x = i * 0.12
        h = 2.39 + [(1.08-x*x)**0.5, 0.33, min(0.81,1.26-abs(x))][depth]
        g.box((x,h/2,-0.27),(0.12,h,0.19),"080b11",bevel=0)
        if depth != 0 and i%2 == 0:
            length = h - 2.44 + 0.07*cos(i*1.4)
            g.box((x,h-length/2,-0.046),(0.069,length,0.09),IRON,"iron")
            g.profile((x,h-length,-0.046),[(-0.15,0.009),(0,0.068),(0.064,0.048)],BRASS,"brass",6)
    if depth == 0:
        g.box((0,2.38,-.095),(2.14,.094,.216),IRON,"iron")
        g.box((0,2.38,.014),(1.96,.027,.018),BRASS,"brass",bevel=0)
    else:
        g.box((0,2.38,-0.006),(2.14,0.094,0.062),STEEL,"iron")
    if depth == 1:
        for i in range(3):
            g.box((0,2.83+i*0.238,0),(3.28-0.19*i,0.231,0.8),[OAK,"70492c","66402a"][i],bevel=0.023)
    if depth == 2:
        g.box((0,3.3,0),(1.49,0.46,0.83),IRON,"iron",bevel=0.022)
    for s in SIDES:
        x = s*1.245
        if depth == 0:
            for i in range(6):
                g.box((x,0.2+i*0.4,0),(0.53,0.39,0.8),"65646b" if i%2 else "787576",bevel=0.027)
        else:
            g.box((x,1.35,0),(0.53,2.7,0.8),OAK if depth==1 else IRON,bevel=0.026)
        if depth == 1:
            g.beam((1.2*s,2.04,0.31),(0.46*s,2.8,0.31),0.23,OAK,0.18)
            for i in range(3):
                g.box(((0.89+i*0.102)*s,3.05,0),(0.084,0.75,0.84),IRON if i==1 else BRASS)
        if depth == 2:
            frame = rotate(s*pi/4,"Z")
            center = Vector((0.95*s,2.85,0))
            g.box(center,(0.58,1.48,0.82),IRON,"iron",frame)
            for i in range(5):
                p = center + frame.col[1]*(0.26*i-0.52)
                g.box(p,(0.63,0.107,0.87),COPPER,"iron",frame)
                g.tube([p,p+Vector((0,0,0.47))],0.042,PALE,"brass",6)
            for i in range(7):
                g.box((x+s*0.27,0.74+i*0.18,0),(0.04,0.06,0.57),"ff802b")
        for y in (0.12,0.41,2.29):
            if depth == 0:
                # Nur die Kanten der dunklen Kapitelle sind vergoldet.
                g.box((x,y,0),(0.66,0.14,0.93),IRON,"iron")
                for edge in SIDES:
                    g.box((x,y+edge*.056,0),(.67,.021,.94),BRASS,"brass",bevel=0)
            else:
                g.box((x,y,0),(0.67,0.14,0.94),BRASS,"brass")
        if depth != 0:
            for i in range(11):
                g.loop((x,2.24-i*0.143,0.48),0.052,0.095,0.015,BRASS,rotate(i*pi/2),8)
    g.build(name)


def hatch():
    trap = Module()
    trap.box((0,-0.071,0),(1.3,0.022,1.54),"100c11",bevel=0)
    for s in SIDES:
        trap.box((0,-0.024,s*0.77),(1.46,0.083,0.048),IRON)
        for edge in SIDES:
            hinge = 0.48*edge
            trap.tube([(s*0.649,0,hinge-0.112),(s*0.649,0,hinge+0.112)],0.076,BRASS,"brass")
    trap.build("Trap")
    for title, count, tint in [("StoneLeaf",2,STONE),("OakLeaf",4,OAK),("IronLeaf",4,STEEL)]:
        leaf = Module()
        width = 0.642/count
        for i in range(count):
            thick = 0.095 if title == "IronLeaf" else width-0.011
            leaf.box(((i+0.5)*width,0,0),(thick,0.095,1.54-i*0.026),tint)
        for s in SIDES:
            leaf.box((0.317,0.046,s*0.48),(0.62,0.047,0.112),IRON,"iron")
            for x in (0.14,0.51):
                leaf.tube([(x,0.066,s*0.48),(x,0.081,s*0.48)],0.024,BRASS,"brass",6)
        leaf.tube([(0.466,0.035,-0.16),(0.466,0.114,-0.14),
                   (0.466,0.114,0.14),(0.466,0.035,0.16)],0.025,BRASS,"brass")
        leaf.build(title)


def markings():
    coal, honey, light, ash = "fc7a39", "ffdb83", "b7efff", "231a1b"
    shoe = Module()
    shoe.oval((0,0.028,-0.067),(0.127,0.016,0.173),ash,"dark",12,5)
    shoe.box((0,0.03,0.157),(0.17,0.03,0.119),ash)
    shoe.box((0,0.05,0.16),(0.15,0.015,0.11),coal)
    for i in range(3):
        for s in SIDES:
            shoe.box((0.044*s,0.05,-0.06*i),(0.088,0.012,0.038),coal,
                     rotation=rotate(s*0.27),bevel=0.002)
    shoe.build("Boot")
    crossed = Module()
    for s in SIDES:
        rot = rotate(s*0.65)
        crossed.box((0,0.04,0),(0.17,0.03,1.65),ash,rotation=rot)
        crossed.box((0,0.06,0),(0.067,0.02,1.64),honey,rotation=rot)
        crossed.box(rot @ Vector((0,0.06,0.48)),(0.44,0.02,0.08),coal,rotation=rot)
    crossed.build("Crossed")
    seam = Module()
    points = [(0,0.04,-1.65)] + [(sin(i*5.2)*0.19,0.04,-1.38+i*0.27) for i in range(12)]
    for a,b in zip(points,points[1:]):
        a,b = Vector(a),Vector(b)
        slope = (b-a).normalized()
        across = Vector((-slope.z,0,slope.x))
        for y,width,tint in [(0,0.09,ash),(0.023,0.036,light)]:
            seam.grid([[p+Vector((0,y+h,0))+across*w for w,h in
                       [(-width,-0.009),(width,-0.009),(width,0.009),(-width,0.009)]]
                       for p in (a-slope*0.034,b+slope*0.034)],tint,"eye")
    for i in range(8):
        rot = rotate(i*pi/4)
        seam.box(rot @ Vector((0,0.05,0.75)),(0.34,0.025,0.087),honey,rotation=rot)
    seam.build("Seam")
    star = Module()
    for i in range(24):
        rot = rotate(i*pi/12)
        star.box(rot @ Vector((0,0.03,1.35)),(0.33,0.035,0.1),honey,rotation=rot)
        if i%3 == 0:
            star.box(rot @ Vector((0,0.03,0.88)),(0.08,0.03,0.66),light,rotation=rot)
            star.box(rot @ Vector((0,0.03,1.65)),(0.17,0.03,0.17),honey,rotation=rot @ rotate(pi/4))
    star.build("Star")


if __name__ == "__main__":
    stairs()
    carpets()
    for i, name in enumerate(("Vestibule","PitGate","BlastGate")):
        gate(i,name)
    hatch()
    markings()
    export("gates")
