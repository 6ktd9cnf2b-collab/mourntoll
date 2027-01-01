"""Steinsarg und Grabbeigaben. blender -b -t 4 -P tools/burial.py -- --preview"""

from math import pi
from pathlib import Path
import sys
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import export
from vault import Module, rotate, STONE, PALE, BRASS, IRON, OAK, SIDES, COPPER, GOLD


def coffin():
    m = Module()
    m.box((0, .405, 0), (1.42, .13, .70), "666258", bevel=.026)
    m.box((0, .49, 0), (1.27, .07, .58), "231f21")
    for s in SIDES:
        m.box((s*.615, .68, 0), (.11, .42, .47), STONE)
        m.box((s*.615, .875, 0), (.14, .07, .46), PALE)
        m.box((0, .68, s*.28), (1.34, .42, .11), STONE)
        m.box((0, .875, s*.28), (1.38, .07, .15), PALE)
        m.box((0, .52, s*.28), (1.39, .07, .15), "a49178")
        m.box((0,.692,s*.338),(.792,.274,.021),"405351",bevel=.004)
        for i in range(-2,3):
            m.loop((i*.148,.695,s*.355),.083,.112,.014,BRASS)
            m.box((i*.148,.695,s*.364),(.061,.101,.027),PALE,"bone",rotate(pi/4,"Z"),.006)
        for y in (.531,.876):
            m.box((0,y,s*.357),(1.376,.021,.022),GOLD,"brass")
        m.loop((s*.703,.665,0),.132,.112,.019,GOLD,rotate(pi/2))
        m.tube([(s*.64,.759,0),(s*.738,.759,0)],.046,COPPER,"brass")
        for end in SIDES:
            m.box((end*.45, .685, s*.343), (.085, .40, .044), COPPER, "brass")
            m.box((end*.45, .674, s*.373), (.108, .108, .034), GOLD,
                  "brass", rotate(pi/4, "Z"))
            m.oval((end*.45, .674, s*.392), (.032, .032, .014), IRON, "brass", 8, 4)
    turn = rotate(-.098)
    lid = Vector((0, .98, -.105))
    m.box(lid, (1.36, .14, .46), STONE, rotation=turn, bevel=.022)
    m.box(lid+Vector((0, .12, 0)), (1.22, .10, .36), PALE, rotation=turn)
    for s in SIDES:
        m.box(lid+turn @ Vector((s*.45, .055, 0)), (.084, .25, .48), BRASS, "brass", turn)
    m.build("Coffin", .1)


def urn():
    m = Module()
    origin = (0, 0, 0)
    m.profile(origin, [(0, .096), (.03, .096), (.049, .069), (.069, .069)], BRASS)
    m.profile(origin, [(.067, .072), (.15, .108), (.237, .128), (.297, .12),
                       (.343, .103), (.406, .058), (.439, .060)], "a56e53")
    m.profile(origin, [(.236, .13), (.252, .131), (.286, .126), (.297, .122)], GOLD, "brass")
    m.profile(origin, [(.432, .071), (.449, .083), (.473, .051), (.479, .016),
                       (.493, .014), (.503, .024), (.514, .014)], BRASS, "brass")
    for s in SIDES:
        m.tube([(s*r, y, 0) for r, y in [(.058, .424), (.121, .453), (.152, .427),
                 (.15, .375), (.106, .322)]], .016, GOLD, "brass")
    for y,r in ((.113,.095),(.325,.116),(.41,.069)):
        m.profile(origin,[(y-.009,r),(y,r+.006),(y+.009,r)],BRASS,"brass")
    m.build("Urn", .051)


def lectern():
    m = Module()
    m.box((0, .14, 0), (.8, .074, .087), OAK)
    m.box((0, .74, 0), (1.04, .088, .28), OAK)
    m.box((0, .795, 0), (.573, .019, .28), "653734")
    for s in SIDES:
        x = .39*s
        m.box((x, .35, 0), (.076, .70, .184), OAK)
        m.box((x, .067, 0), (.109, .134, .258), BRASS)
        m.beam((x, .437, 0), (.153*s, .698, 0), .052, "70432f", .079)
        m.box((x, .74, 0), (.114, .091, .29), COPPER)
        m.oval((x, .74, .145), (.023, .023, .009), GOLD, "brass", 8, 4)
        for i in range(3):
            m.box((s*.134, .816+i*.009, 0), (.27, .008, .26), PALE if i == 1 else "cfb78a",
                  bevel=.001)
        # Gebogene Seiten mit vertieftem Falz und matten Tintenstrichen.
        for i in range(5):
            turn = rotate(s*(.29-i*.125), "Z")
            pos = Vector((s*(.026+i*.052), .84+.004*i*(5-i), 0))
            m.box(pos, (.054, .009, .254), "e1cda1", rotation=turn, bevel=.001)
            for line in range(4):
                if i == 4 or (i == 3 and line == 3):
                    continue
                m.box(pos+turn @ Vector((s*.014, .005, line*.041-.073)),
                      (.05, .002, .008), IRON, rotation=turn, bevel=0)
    m.build("Lectern")
    m = Module()
    m.box((0, 0, 0), (.143, .003, .216), "d9c7a2", bevel=.001)
    for i in range(7):
        z = (i-3)*.03
        m.box((-.075, 0, z), (.012+i%3*.006, .003, .027), "d9c7a2", bevel=0)
        m.box((-.01, .002, z), (.095-i%4*.013, .001, .008), IRON, bevel=0)
    m.build("Leaf")


if __name__ == "__main__":
    coffin()
    urn()
    lectern()
    export("burial")
