"""Köpfe der Gewölbewesen, jeweils im lokalen Halsgelenk."""

from math import cos, sin, tau

from characters import rgb
from faces import _Head, _point, _tone, revenant

BONE = "d5c6a9"
GOLD = "b1804e"
MOSS = "736f5c"


def skull(m):
    # Die bestehende knöcherne Front nach hinten zum freien Schädel schließen.
    revenant(m)
    for i, tint in enumerate(m.colors):
        if m.is_bone(i):
            m.tone(i, _tone(tint, 1.54))
    m.oval((0, .185, .018), (.123, .135, .134), BONE, "bone", 28, 16)
    m.oval((0, .095, -.05), (.077, .081, .064), "2e201a", "dark")
    for s in (-1, 1):
        m.oval((s*.049, .15, -.113), (.048, .04, .022), "130f0d", "dark")
        m.tube([(s*.094, .145, .01), (s*.085, .062, -.007), (s*.056, .031, -.054),
                (s*.03, .028, -.111)], [.021, .016, .018, .013], BONE, "bone")
        m.tube([(s*.105, .135, -.013), (s*.116, .121, -.054), (s*.084, .115, -.103)],
               [.019, .012, .021], BONE, "bone")
        for i in range(4):
            m.oval((s*.066, .062, -.089+i*.013), (.007, .01, .006), BONE, "bone", 7, 5)


def helm(m, horns):
    rings = []
    for y, r in [(.174, .149), (.204, .151), (.24, .134), (.281, .112), (.324, .077),
                 (.352, .023), (.38 if horns else .481, .002)]:
        ring = []
        for i in range(32):
            a = tau*i/32
            ridge = 1+.067*cos(a*8)
            ring.append((r*ridge*sin(a), y+.026*cos(a), -1.11*r*ridge*cos(a)))
        rings.append(ring)
    m.grid(rings, "45434b", "iron")
    for ring in rings[:2]:
        m.tube(ring+[ring[0]], .007, GOLD, "brass", 6)
    for j in range(0, 32, 4):
        m.tube([r[j] for r in rings], .005, "988566", "brass", 5)
    for s in (-1, 1):
        if horns:
            m.tube([(s*.11, .219, 0), (s*.19, .228, .006), (s*.26, .264, -.02),
                    (s*.29, .342, -.052), (s*.276, .46, -.099)],
                   [.057, .055, .043, .027, .001], BONE, "bone", 10)
            m.tube([(s*.13, .222, 0), (s*.182, .23, .003)], .064, GOLD, "brass", 12)
        else:
            m.tube([(s*.132, .212, -.045), (s*.133, .143, -.072), (s*.103, .066, -.109)],
                   [.033, .04, .008], "554449", "iron", 6, .35)


def ears(m, side, skin, span):
    # Der eingerollte Rand um die dunklere Ohrmuschel zieht sich spitz nach hinten.
    rows = []
    for t in (0, .19, .42, .65, .82, .95, 1):
        width = .058 * (1.05 - t**1.4)
        x = side * (.059 + t*span)
        y = .126 + .118*t**1.7
        z = -.009 + .102*t
        rows.append([(x, y + width*a, z + width*b) for a, b in
                     [(-1, 0), (-.68, -.23), (-.32, .03), (.48, .1), (.77, -.41),
                      (.97, -.32), (1, -.1), (.45, .35), (-.46, .32)]])
    first = m.grid(rows, skin, flip=side < 0)
    for i in range(len(rows)):
        for j in (2, 3):
            m.tone(first + i*9 + j, _tone(skin, .56))


def gnome(m):
    head = _Head(m, "Elder")
    head.skin, head.hair = rgb("9d6d49"), rgb("736251")
    head.nose = 1.5
    head.skull()
    head.beard()
    for side in (-1, 1):
        head.eye(side)
        head.brow(side)
        ears(m, side, head.skin, .118)
        for i in range(6):
            shade = _tone(head.hair, .65 + .25*sin(i*3.1))
            x = side*(.011 + i*.009)
            m.tube([(x, .087, -.09), (x, .02, -.109), (x*1.14, -.04, -.121),
                    (x*.35, -.115+.015*i, -.166)], [.015, .019, .012, .001], shade, "hair", 7)
        m.tube([(side*.01, .164, -.103), (side*.042, .181, -.1), (side*.09, .189, -.061)],
               [.006, .014, .001], head.hair, "hair")
    m.tube([(0, .129, -.12), (0, .108, -.149), (0, .077, -.148)],
           [.018, .021, .003], "935632", sides=12)
    # Geknickte Lederkappe mit Kupfernaht, Schläfenklappen und gezacktem Stirnband.
    rows = []
    for y, r, lean in [(.177, .086, 0), (.19, .108, 0), (.207, .115, 0), (.225, .105, 0),
                       (.239, .099, .012), (.256, .105, .019), (.299, .081, .02),
                       (.322, .072, .029), (.352, .058, .042), (.39, .041, .082),
                       (.412, .026, .135), (.406, .014, .195), (.374, .004, .246)]:
        row = []
        for j in range(32):
            a = tau*j/32
            radius = r*(1 + .03*cos(7*a + 18*y))
            row.append((radius*sin(a) - .29*lean, y + .24*radius*cos(a), lean - radius*1.22*cos(a)))
        rows.append(row)
    start = m.grid(rows, "731d17", "cloth")
    for i, row in enumerate(rows):
        for j in range(32):
            if i < 4:
                m.tone(start+i*32+j, "453227" if i in (0, 3) else "65442f")
    for row in [rows[1], rows[3]]:
        m.tube(row+[row[0]], .003, GOLD, "brass", 5)
    for j in range(0, 32, 2):
        m.oval(rows[2][j], (.004, .005, .004), GOLD, "brass", 6, 4)
    for j in range(-4, 5):
        x, y, z = rows[3][j]
        m.tube([(x, y, z), (x, y+.055+.014*cos(2*j), z+.009)],
               [.016, .001], "726158", "iron", 5)
    for s in (-1, 1):
        m.tube([(s*.081, .214, -.057), (s*.09, .168, -.049),
                (s*.075, .096, -.052), (s*.08, .023, -.063)],
               [.026, .019, .022, .028], "42271e", "leather", 8)
        m.tube([(s*.031, .098, -.094), (s*.032, .073, -.122), (s*.021, .046, -.143)],
               [.008, .009, .0005], BONE, "bone")


def vampire(m):
    head = _Head(m, "Smith")
    head.skin, head.hair = rgb("d3cbd3"), rgb("1b1821")
    head.jaw, head.nose = .82, .88
    head.skull()
    head.coiffure()
    head.locks()
    head.mouth()
    for s in (-1, 1):
        ears(m, s, head.skin, .057)
        # Spitz zulaufender Haaransatz und zurückgekämmte Strähnen.
        for j in range(9):
            x = j*.006
            m.tube([(s*x, .181+x*.81, -.101+x*.53), (s*(.026+x), .247, -.086+x),
                    (s*(.041+.6*x), .289, .014), (s*(.035+.44*x), .257, .122),
                    (s*.08, .11-x, .147)], [.001, .018, .017, .013, .001],
                   _tone(head.hair, 1.2 + .38*sin(7*j)), "hair")
        m.tube([_point(s*x, y, d) for x, y, d in [(8, 159, 104), (32, 166, 104), (68, 188, 63)]],
               [.005, .008, .001], "27192b", "hair")
        m.oval((s*.033, .152, -.094), (.021, .009, .008), "441327", "dark")
        m.tube([(s*.016, .083, -.106), (s*.017, .073, -.111), (s*.015, .048, -.116)],
               [.007, .006, .0005], "fff0cc", "bone")
    m.oval((0, .076, -.104), (.025, .009, .005), "500f1b", "dark")


def troll(m):
    # Tief liegender Schädel, kräftiger Unterkiefer und vorspringende Hauer.
    m.oval((0, .115, -.01), (.176, .198, .168), MOSS, sides=32, rings=20)
    m.oval((0, .028, -.112), (.166, .108, .125), "6a6150", sides=26, rings=16)
    m.oval((0, .052, -.174), (.137, .055, .077), "371e1e", sides=22)
    m.oval((0, .008, -.168), (.143, .067, .089), "816c5d", sides=24)
    m.oval((0, .101, -.184), (.083, .042, .073), MOSS, sides=22)
    m.tube([(0, .207, -.153), (0, .148, -.175), (0, .11, -.214)],
           [.028, .04, .047], MOSS, sides=15)
    for s in (-1, 1):
        m.oval((s*.043, .092, -.24), (.018, .01, .009), "343121", "dark")
        m.oval((s*.082, .156, -.146), (.049, .028, .022), "29311f", "dark")
        m.tube([(s*.014, .175, -.178), (s*.087, .201, -.16), (s*.16, .197, -.073)],
               [.028, .043, .019], "7e785e", sides=14)
        m.oval((s*.128, .108, -.122), (.058, .036, .061), MOSS)
        m.tube([(s*.111, .012, -.223), (s*.127, .05, -.249), (s*.139, .115, -.27),
                (s*.128, .154, -.269)], [.032, .027, .013, .001], BONE, "bone", 12)
        m.tube([(s*.14, .108, 0), (s*.226, .157, .044), (s*.307, .233, .104)],
               [.064, .052, .002], MOSS, flat=.46)
        m.tube([(s*.166, .116, -.03), (s*.209, .141, -.002), (s*.28, .213, .072)],
               [.033, .018, .001], "4b5737")
        m.tube([(s*(.209+.032*sin(tau*i/16)), .068+.044*cos(tau*i/16), .027)
                for i in range(17)], .009, GOLD, "brass")
        for j in range(6):
            x = s*(.012+j*.016)
            m.tube([(x, .044, -.247+j*.004), (x*1.1, .073+.009*sin(j*4), -.251+j*.004)],
                   [.01, .001], BONE, "bone", 7)
        for j in range(4):
            m.tube([(s*.09, .135, -.158-j*.007), (s*.141, .122-j*.008, -.18+j*.005),
                    (s*.171, .102-j*.005, -.14)], [.003, .005, .001], "514337", sides=5)
    m.tube([(.033*sin(tau*i/20), .062+.036*cos(tau*i/20), -.267)
            for i in range(21)], .008, GOLD, "brass")
    for j in range(-4, 5):
        h = .287 - .005*j*j
        m.tube([(.034*j, h-.025, -.06), (.036*j, h+.036, -.017), (.043*j, h+.088, .09)],
               [.036, .029, .001], "474d39", "hair", 7)
