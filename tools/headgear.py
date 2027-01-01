"""Kopfbedeckungen und Faltenwurf in den lokalen Koordinaten der Gelenke."""

from math import cos, sin, tau, pi, exp, sqrt

IRON = "40434a"
BRASS = "a5804c"
EDGE = "c1aa78"


def _collar(mesh, width, lift, profile):
    """Der Kragen hängt in der Mitte durch und läuft zu den Schultern hin aus."""
    rows = []
    for y, z, _ in profile:
        row = []
        for i in range(-16, 17):
            u = i / 16
            row.append((width * u, y + lift * u*u + 0.005 * sin(6*u), z * (1 - 0.87 * u*u)))
        rows.append(row)
    first = mesh.grid(rows, profile[0][2], "cloth", closed=False)
    for j, row in enumerate(rows):
        for i in range(len(row)):
            mesh.tone(first + j * len(row) + i, profile[j][2])


def hood(mesh):
    # Die innere Lage steht am Saum ab und wirft Schatten auf die Schläfen.
    def fold(a, t, lining=0):
        c, s = cos(a), sin(a)
        swell = 1.0 - 0.044 * sin(7 * a + 3 * t) + 0.025 * sin(14 * a - 2 * t)
        radius = sqrt(1 - 0.999 * max(0, t) ** 3) * swell - lining
        x = (0.117 + 0.019 * sin(t * pi) + 0.034 * max(0, -c)) * s * radius
        y = 0.135 + c * 0.175 * radius + 0.018 * t
        z = -0.084 + 0.275 * t - (0.069 * c + 0.018 * sin(5 * a)) * (1 - t)
        return x, y, z

    n = 64
    rows = [[fold(i * tau / n, t, inner) for i in range(n)]
            for t, inner in [(0.23, 0.16), (0.04, 0.074), (0, 0.048), (-0.009, 0.027)]
            + [(j / 20, 0) for j in range(21)]]
    first = mesh.grid(rows, "a89b81", "cloth", caps=False)
    for row in range(len(rows)):
        for i in range(n):
            angle = tau * i / n
            f = 0.93 + 0.10 * cos(7 * angle + row * 0.15) - 0.20 * max(0, -cos(angle))
            dye = (0.986 * f, 0.916 * f, 0.796 * f)
            mesh.tone(first + row * n + i, "382c23" if row <= 2 else dye)
    last = first + (len(rows) - 1) * n
    mesh.faces.append(tuple(reversed(range(last, last + n))))
    for t, r, color in [(0.001, 0.0045, "573e24"), (0.014, 0.0028, EDGE), (0.047, 0.002, BRASS)]:
        mesh.tube([fold(i * tau / n, t, -0.007) for i in range(n + 1)], r, color, "brass", 5)
    for i in range(54):
        mesh.tube([fold(tau * (i + t) / 54, 0.03, -0.009) for t in (0, 0.54)],
                  0.0013, "d7c38e", "cloth", 4)
    # Zwei umgeschlagene Falten am Nacken. Beim Helmwechsel weichen sie mit der Kapuze.
    _collar(mesh, 0.148, 0.044, [
        (0.047, 0.069, "967758"), (0.004, 0.203, "f8eaca"), (-0.008, 0.208, "fff4dd"),
        (-0.026, 0.157, "81694e"), (-0.064, 0.225, "f3e5c7"),
        (-0.079, 0.222, "d5bc9a"), (-0.093, 0.101, "7a6148"),
    ])


def cap(mesh):
    # Die Krempe fällt im Nacken ab und lässt die Augenpartie frei.
    def ring(a, r, h):
        return r * sin(a), h + 0.28 * r * cos(a), -1.19 * r * cos(a)

    def shell(profile, dye, kind):
        mesh.grid([[ring(i * tau / 48, r, h) for i in range(48)] for r, h in profile], dye, kind)

    shell([(0.129, 0.16), (0.157, 0.158), (0.123, 0.181), (0.119, 0.196),
           (0.11, 0.234), (0.095, 0.254), (0.069, 0.277), (0.041, 0.289),
           (0.012, 0.294)], "696970", "iron")
    shell([(0.154, 0.155), (0.159, 0.157), (0.158, 0.161), (0.147, 0.165)], BRASS, "brass")
    shell([(0.123, 0.18), (0.127, 0.183), (0.121, 0.197), (0.117, 0.202)], "4b3127", "leather")
    for i in range(20):
        mesh.oval(ring(i * tau / 20, 0.124, 0.19), (0.0045,) * 3, EDGE, "brass", 8, 6)
    for i in range(4):
        a = i * tau / 4
        mesh.tube([ring(a, r, h) for r, h in [(0.126, 0.182), (0.114, 0.23),
                   (0.096, 0.257), (0.067, 0.278), (0.038, 0.29), (0, 0.294)]],
                  0.006, BRASS, "brass", 7)
    mesh.oval((0, 0.294, 0), (0.022, 0.012, 0.022), EDGE, "brass")
    mesh.tube([(0, 0.11, -0.143), (0, 0.125, -0.141), (0, 0.177, -0.14),
               (0, 0.218, -0.15)], [0.004, 0.009, 0.009, 0.019], IRON, "iron", 6)


def death_mask(mesh):
    from faces import revenant

    # Gleiche Gussform wie bei den Wachen, hier in patinierter Bronze.
    revenant(mesh)
    for i, (red, green, blue) in enumerate(mesh.colors):
        if mesh.is_bone(i):
            mesh.tone(i, (red * 0.91, green * 0.64, blue * 0.53))
            mesh.finish(i, "brass")
    mesh.oval((0, 0.146, 0.002), (0.136, 0.15, 0.13), "1c1414", "dark", 36, 24)
    for side in (-1, 1):
        for j in range(9):
            def spike(t):
                return (side * (0.115 + 0.1 * t + 0.016 * sin(t * pi)),
                        0.184 + 0.15 * t ** 1.4, -0.025 + 0.041 * t)
            t = j / 9
            r = 0.046 * (1 - t)
            mesh.tube([spike(t + k / 9) for k in (0, 0.23, 1.1)],
                      [r * 0.95, r, r * 0.78 if j < 8 else 0.001],
                      BRASS if j < 2 else "b5a586", "brass" if j < 2 else "leather", 12)


def helmet(mesh, role):
    # Der Kamm läuft in einen Nasenschutz zwischen den Sehschlitzen aus.
    royal = role == "Sovereign"
    warden = role == "Warden"
    metal = "37313a" if royal else "4a505b" if warden else "767a82"
    trim = "9c6037" if royal else BRASS
    n = 64

    def point(a, y, r):
        front = max(0, cos(a))
        peak = 0.026 * front ** 16
        visor = max(0, 1 - abs(y - 0.11) / 0.105)
        flutes = 1 + (0.024 if warden else 0.012) * cos(12 * a)
        return (sin(a) * r * flutes, y - peak * 0.46,
                -cos(a) * r * 1.103 * flutes - peak * (0.8 + visor))

    def band(profile, color, kind="iron"):
        mesh.grid([[point(i * tau / n, h, r) for i in range(n)] for h, r in profile], color, kind)

    # Laibung im Schatten des Visiers, Kinnstück und gewölbte Kalotte.
    band([(0.015, 0.096), (0.143, 0.131), (0.225, 0.129)], "171518", "dark")
    base = 0.159 if warden else 0.122
    band([(0.001, base - 0.01), (0.008, base), (0.023, base), (0.075, 0.134),
          (0.116, 0.139), (0.129, 0.152), (0.134, 0.149)], metal)
    band([(0.007, base), (0.009, base + 0.005), (0.02, base + 0.005), (0.023, base)], trim, "brass")
    band([(0.124, 0.151), (0.13, 0.155), (0.135, 0.15)], "958674")
    crown = [(0.164, 0.155), (0.17, 0.16), (0.181, 0.158), (0.189, 0.151),
             (0.214, 0.146), (0.249, 0.13), (0.279, 0.107),
             (0.302, 0.073), (0.317, 0.045), (0.323, 0.01)]
    band(crown, metal)
    band([(0.168, 0.161), (0.173, 0.164), (0.181, 0.161), (0.185, 0.153)], trim, "brass")
    for i in range(12):
        a = i * tau / 12
        if warden or i % 3 == 0:
            mesh.tube([point(a, h, r + 0.002) for h, r in crown[2:]],
                      [0.006, 0.008, 0.007, 0.006, 0.005, 0.005, 0.004, 0.003], trim, "brass", 7)
        for j in range(2):
            mesh.oval(point(a + 0.262 * j, 0.193, 0.15), (0.0055,) * 3, EDGE, "brass", 7, 5)
    for side in (-1, 1):
        for i in range(5):
            a = side * (0.26 + 0.145 * i)
            mesh.tube([point(a + side * t * 0.056, 0.058 + 0.052 * t, 0.143 + (0.01 if warden else 0))
                       for t in (0, 0.5, 1)], [0.003, 0.008, 0.005], "100e0d", "dark", 8)
        mesh.oval((0.139 * side, 0.149, 0.005), (0.019, 0.063, 0.074), metal, "iron")
        mesh.oval((0.156 * side, 0.164, -0.009), (0.011, 0.027, 0.027), trim, "brass")
    mesh.tube([point(0, y, r) for y, r in [(0.061, 0.143), (0.132, 0.15), (0.176, 0.16),
              (0.228, 0.138), (0.291, 0.092), (0.323, 0.012)]],
              [0.006, 0.014, 0.019, 0.015, 0.009, 0.005], EDGE, "brass", 5)
    if warden:
        mesh.tube([(0, h, 0) for h in (0.318, 0.332, 0.361, 0.387, 0.398)],
                  [0.057, 0.052, 0.026, 0.043, 0.011], trim, "brass", 16)
    if royal:
        coronet(mesh)


def coronet(mesh):
    for side in (-1, 1):
        def horn(t):
            return side * (0.13 + 0.54 * sin(t * 1.97)), 0.216 + 0.445 * t ** 2.7, 0.18 * t
        for i in range(24):
            t = i / 24
            r = 0.112 * (1 - t) ** 0.79
            points = [horn(t + f / 24) for f in (0, 0.22, 0.75, 1.15)]
            mesh.tube(points, [r * 0.96, r, r * 0.98, 0.001 if i == 23 else r * 0.84],
                      BRASS if i in (0, 2, 5, 8) else "473430" if i < 13 else "b29a76",
                      "brass" if i < 13 else "leather", 14)
    for j in range(10):
        a = j * tau / 10
        height = 0.42 if j % 2 else 0.527
        mesh.tube([(r * sin(a), y, -r * cos(a)) for r, y in
                   [(0.149, 0.187), (0.161, 0.23), (0.181, 0.296), (0.189, height - 0.04),
                    (0.177, height)]], [0.027, 0.052, 0.033, 0.012, 0.001], BRASS, "brass", 5)
        mesh.oval((0.204 * sin(a), 0.245, -0.204 * cos(a)), (0.017, 0.032, 0.017),
                  "83221c", "eye", 6, 5)


def _embroidery(mesh, cloth, half_steps):
    """Glockenzüge und Borte folgen denselben Falten wie der petrolblaue Wollstoff."""
    def braid(points, radius=0.0075, color="f2bf69"):
        thread = [(x, y, z + 0.004) for x, y, z in (cloth(u, t) for u, t in points)]
        mesh.tube(thread, radius, color, "brass", 5)

    # Bügel, Krone, Flanken und ausgestellter Schlagring.
    braid([(0, 0.38), (-0.102, 0.43), (0, 0.46), (0.102, 0.43), (0, 0.38)])
    for side in (-1, 1):
        braid([(side*u, t) for u, t in [(0.26, 0.472), (0.24, 0.503), (0.245, 0.55),
                                         (0.27, 0.59), (0.324, 0.634), (0.405, 0.676),
                                         (0.47, 0.708)]])
    for span, depth, arc in [(0.26, 0.46, 0.012), (0.24, 0.493, 0.01),
                             (0.405, 0.676, 0.0), (0.47, 0.726, -0.018)]:
        braid([(span*i/12, depth + arc*(i/12)**2) for i in range(-12, 13)])
    braid([(0, 0.721), (0, 0.768)])
    mesh.oval(cloth(0, 0.772), (0.019, 0.019, 0.016), "f6c973", "brass", 8, 5)
    # Die Saumbänder mit derselben Schrittweite wie das Tuch abtasten.
    for t, thickness in [(23/26, 0.004), (0.946, 0.011)]:
        braid([(i/half_steps, t) for i in range(1-half_steps, half_steps)], thickness, "dca653")
    for side in (-1, 1):
        braid([(side*0.945, j/26) for j in range(1, 26)], 0.004, "c8934e")


def mantle(mesh, role):
    # Enge Falten an der Schulter, tiefere Schatten zum ausgefransten Saum hin.
    base = {"Pilgrim": (0.105, 0.297, 0.35), "Warden": (0.385, 0.147, 0.095),
            "Sovereign": (0.305, 0.07, 0.078)}[role]
    def cloth(u, t):
        wave = sin(15 * u + 1.3 * t + sin(t * 6 + u)) + 0.287 * sin(32 * u + 4 * t)
        wear = abs(sin(68 * u) * sin(13 * u)) - 1.8 * exp(-((u - 0.62) * 28) ** 2)
        if role == "Pilgrim":
            # Unter dem Wappen spannt die Stickerei den Stoff. Am Rand liegen tiefe Falten.
            wave *= 1 - 0.88 * exp(-((u / 0.61) ** 4))
            wear *= 0.25
        x = u * (0.211 + (0.159 if role == "Pilgrim" else 0.185) * t ** 0.65)
        y = 0.015 - t * (1.125 - u * u * 0.13 + t ** 7 * (0.055 * wear - 0.041 * wave))
        z = 0.074 + 0.247 * t - (0.122 + 0.076 * t) * u ** 2 + wave * (0.017 + t * 0.026)
        return x, y, z

    n = 95
    rows = [[cloth(2 * i / (n - 1) - 1, j / 26) for i in range(n)] for j in range(27)]
    for inside in (False, True):
        layer = [[(x, y, z - 0.007 * inside) for x, y, z in row] for row in rows]
        first = mesh.grid(layer, "302727", "cloth", closed=False, flip=inside)
        for j, row in enumerate(layer):
            for i, (x, y, z) in enumerate(row):
                u, t = i * 2 / (n - 1) - 1, j / 26
                light = 0.91 + 0.26 * sin(15 * u + t * 1.3 + sin(t * 6 + u))
                shade = light * (1 - 0.32 * t ** 3) * (0.56 if inside else 1)
                dye = tuple(c * shade for c in base)
                if i in (1, 3, n - 2, n - 4) or j == 25:
                    dye = (0.52 * shade, 0.388 * shade, 0.198 * shade)
                mesh.tone(first + j * n + i, dye)
    # Gestickte doppelte Arkade unterhalb der Kapuze.
    for side in (-1, 1):
        for offset in (0, 0.018):
            line = [cloth(side * (0.03 + j / 60), 0.42 - j / 142 - offset) for j in range(30)]
            mesh.tube([(x, y, z + 0.002) for x, y, z in line], 0.003, BRASS, "cloth", 5)
    if role == "Pilgrim":
        _collar(mesh, 0.202, 0.083, [
            (0.007, 0.04, "143441"), (-0.018, 0.099, "2c6372"),
            (-0.05, 0.088, "0c2332"), (-0.116, 0.149, "205564"),
            (-0.123, 0.15, "497879"), (-0.136, 0.086, "0a2732"),
        ])
        _embroidery(mesh, cloth, n // 2)
    # Beim Antritt hebt sich zuerst der lose Saum. Die Stickerei verformt
    # sich mit dem Stoff und die Aufhängung bleibt an der Schulter.
    billow = mesh.shapes["Billow"] = {}
    for i, (x, y, z) in enumerate(mesh.vertices):
        free = max(0, -y - 0.09) ** 2
        wave = sin(11 * x + 7 * y)
        billow[i] = (x + 0.05 * free * wave, y + 0.117 * free,
                     z + (0.25 + 0.049 * wave) * free)
