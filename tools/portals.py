"""Beschläge, Maßwerk und Treppenläufer für die drei Treppentore."""

from math import cos, pi, sin, tau
from mathutils import Vector
from vault import BRASS, COPPER, GOLD, IRON, OAK, PALE, SIDES, STEEL, Module, disk, rotate

SLATE = "26313a"
VERDIGRIS = "37736f"


def rose(part, at):
    """Acht mandelförmige Scheiben mit eigenen Bleiruten vor dem Türblatt."""
    disk(part, at, .661, .055, SLATE, "iron")
    for radius, wire, tint in [(.65, .041, BRASS), (.586, .013, GOLD), (.15, .023, GOLD)]:
        part.loop(at + Vector((0, 0, .021)), radius, radius, wire, tint)
    for i in range(8):
        turn = rotate(i*pi/4, "Z")
        panel = []
        for j in range(11):
            t = j/10
            width = .009 + .094*sin(t*pi)
            panel.append([at + turn @ Vector((s*width, .132 + .437*t, z))
                          for s, z in [(-1, .011), (1, .011), (1, .031), (-1, .031)]])
        part.grid(panel, "5bb6aa" if i%2 else "8bcbd9", "eye")
        for edge in (2, 3):
            part.tube([row[edge] for row in panel], .014, BRASS, "brass")
        stud = at + rotate((i+.5)*pi/4, "Z") @ Vector((0, .489, .028))
        part.oval(stud, (.037, .037, .028), GOLD, "brass")
    disk(part, at + Vector((0, 0, .044)), .128, .05, "ffde91", "eye")


def winding_gear(part, at):
    disk(part, at, .627, .04, "242a2d", "iron")
    for i in range(12):
        turn = rotate(i*tau/12, "Z")
        part.box(at + turn @ Vector((0, .602, .04)), (.122, .16, .075), COPPER, "iron", turn)
        if i%2:
            part.beam(at, at + turn @ Vector((0, .57, .025)), .062, BRASS, .08, "brass")
        else:
            part.oval(at + turn @ Vector((0, .437, .021)), (.042, .042, .03), "8bf4e9", "eye")
    for r, width in [(.539, .046), (.19, .026)]:
        part.loop(at + Vector((0, 0, .081)), r, r, width, BRASS)
    disk(part, at + Vector((0, 0, .108)), .164, .11, VERDIGRIS)
    disk(part, at + Vector((0, 0, .121)), .098, .017, "9cddeb", "eye")


def leaves(part, depth):
    for side in SIDES:
        for i in range(5):
            x = side*(.108 + .192*i)
            tint = [("31434d", "263746"), (OAK, "61422f"), ("453d42", "53515a")][depth][i%2]
            part.box((x, 1.174, -.148), (.186, 2.344, .089), tint)
        for y in (.22, .76, 2.18):
            part.box((side*.526, y, -.074), (.828, .099, .069), IRON, "iron")
            for x in (.249, .641, .864):
                disk(part, (side*x, y, -.021), .023, .033, GOLD)
            part.box((side*.175, y, -.047), (.127, .127, .051), BRASS, "brass", rotate(pi/4, "Z"))
        part.box((side*.049, 1.146, -.096), (.041, 2.294, .064), COPPER, "brass")
        for i in range(3):
            part.box((side*(.21 + .261*i), .493, -.083), (.025, .37, .034), BRASS, "brass")
        part.loop((side*.388, .504, -.018), .087, .108, .018, BRASS)
        disk(part, (side*.388, .611, .004), .039, .124, GOLD)
    part.box((0, .998, -.131), (.016, 1.993, .033), "efbf73", "eye", bevel=0)
    if depth == 0:
        rose(part, Vector((0, 1.456, -.015)))
    elif depth == 1:
        winding_gear(part, Vector((0, 1.456, -.015)))
    else:
        # Der Schwingraum der Glocke vor dem letzten Tor bleibt frei.
        for i in range(-4, 5):
            part.box((i*.194, 1.448, -.094), (.041, 1.077, .012), "cd5927", "eye", bevel=0)
            for y in (.968, 1.956):
                part.box((i*.194, y, -.054), (.091, .091, .061), COPPER, "iron", rotate(pi/4, "Z"))


def jambs(part, depth):
    for side in SIDES:
        for edge in SIDES:
            x = side*1.245 + edge*.195
            part.profile((x, 0, .391), [(.47,.072), (.56,.083), (.61,.049), (2.12,.049),
                         (2.17,.085), (2.225,.083)], [PALE, OAK, STEEL][depth])
            for y in (.619, 2.121):
                part.profile((x, y, .391), [(-.024,.065), (.024,.065)], GOLD, "brass")
        for y in (.286, 2.292):
            part.box((side*1.245, y, .479), (.166, .166, .051), COPPER, "brass", rotate(pi/4, "Z"))
            disk(part, (side*1.245, y, .528), .053, .031, GOLD)
    if depth == 0:
        for r in (.909, 1.093):
            part.arc((0, 2.39, .475), r, .041, .039, 0, pi, BRASS, "brass",
                     rotate(-pi/2, "X"), .005)
        for i in range(-6, 7):
            angle = i*pi/14
            pos = Vector((sin(angle)*1.003, 2.39+cos(angle)*1.003, .483))
            part.box(pos, (.079, .079, .034), GOLD, "brass", rotate(pi/4-angle, "Z"), .004)
    else:
        for side in SIDES:
            for n in range(4):
                x = side * (.42 + n*.168)
                y = 3.064 if depth == 1 else 3.265 - n*.143
                disk(part, (x, y, .441), .046, .069, PALE)
    at = Vector((0, (3.594, 3.058, 3.306)[depth], .473))
    part.box(at, (.424, .424, .148), BRASS, "brass", rotate(pi/4, "Z"), .021)
    disk(part, at + Vector((0, 0, .101)), .169, .052, SLATE)
    disk(part, at + Vector((0, 0, .112)), .099, .019, ("7dd2dc", "9cebe1", "f7a256")[depth], "eye")


def carpets():
    # Ein Abschnitt pro Stufe. Die Länge passt sich in Godot der tatsächlichen Tiefe an.
    for depth, name in enumerate(("Procession", "Cleats", "Firewalk")):
        m = Module()
        tint = ("892339", "433934", "29252b")[depth]
        m.box((0, .003, 0), (1.516, .006, .338), tint, "cloth", bevel=0)
        m.box((0, -.052, .179), (1.516, .116, .012), tint, "cloth", bevel=0)
        for side in SIDES:
            for x, w in [(.544, .022), (.704, .042)]:
                m.box((side*x, .007, 0), (w, .002, .337), GOLD, "brass", bevel=0)
                m.box((side*x, -.052, .187), (w, .114, .006), BRASS, "brass", bevel=0)
            m.box((side*.62, .007, 0), (.074, .003, .074), GOLD, "brass", rotate(pi/4), 0)
            if depth == 0:
                for i in range(2):
                    m.box((side*(.243+i*.13), .007, 0), (.021, .002, .242), "d57f5b",
                          "cloth", rotate(.68*side), 0)
            elif depth == 1:
                for z in (-.086, .086):
                    m.box((side*.271, .007, z), (.421, .003, .05), STEEL, "iron", bevel=0)
            else:
                for i in range(4):
                    m.box((side*(.13+i*.11), .007, 0), (.034, .003, .14),
                          COPPER, "brass", rotate(-.54*side), 0)
        m.box((0, .008, 0), (.145, .004, .145), BRASS, "brass", rotate(pi/4), 0)
        m.box((0, .011, 0), (.104, .003, .104), tint, "cloth", rotate(pi/4), 0)
        m.build(name)
        top = Module()
        top.box((0, .003, 0), (1.516, .006, .959), tint, "cloth", bevel=0)
        for side in SIDES:
            for x, w in [(.544, .022), (.704, .042)]:
                top.box((side*x, .007, 0), (w, .002, .958), GOLD, "brass", bevel=0)
            for i in range(-1, 2):
                top.box((side*.62, .007, i*.32), (.074, .003, .074), GOLD, "brass", rotate(pi/4), 0)
        for r in (.135, .405):
            top.profile((0, 0, 0), [(.006, r), (.009, r), (.009, r-.023), (.006, r-.023)],
                        BRASS, "brass", caps=False)
        for i in range((8, 6, 12)[depth]):
            turn = rotate(i*tau/(8, 6, 12)[depth])
            top.box(turn @ Vector((0, .008, .254)), (.066, .004, .149), GOLD, "brass", turn, 0)
        top.build(name + "Top")
