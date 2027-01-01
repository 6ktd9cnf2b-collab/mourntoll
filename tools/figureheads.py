"""Geschnitzte Galionsfiguren der beiden Fähren. Der Ursprung liegt mittschiffs."""

from vault import Module, GOLD, BRASS, SIDES


def stag():
    wood = Module()
    wood.tube([(-2.116, 0.53, 0), (-2.32, 0.787, 0), (-2.39, 1.17, 0),
               (-2.54, 1.382, 0)], [0.092, 0.162, 0.191, 0.136], "34766a", "leather", 10)
    for i, tint in enumerate(("b0723e", "eda855", "5fa789", "3e8776")):
        x, y = -2.296 - 0.038*i, 0.84 + 0.108*i
        wood.tube([(x, y, 0), (x-0.18, y-0.052, 0), (x-0.301, y-0.213, 0)],
                  [0.139, 0.113, 0.008], tint, "bone", 7)
    wood.oval((-2.607, 1.394, 0.029), (0.25, 0.234, 0.214), "bc7d43", "leather")
    wood.tube([(-2.636, 1.416, 0.042), (-2.812, 1.342, 0.096), (-2.976, 1.237, 0.14)],
              [0.181, 0.15, 0.098], "f2cc87", "bone")
    wood.oval((-2.99, 1.257, 0.144), (0.084, 0.065, 0.096), "182633", "eye", 8, 5)
    for s in SIDES:
        wood.tube([(-2.492, 1.447, s*0.095), (-2.351, 1.538, s*0.173), (-2.203, 1.61, s*0.28)],
                  [0.044, 0.096, 0.004], "e4af63", "bone", 7)
        wood.oval((-2.714, 1.436, s*0.201+0.05), (0.064, 0.074, 0.044), "193237", "eye", 8, 5)
        wood.oval((-2.728, 1.454, s*0.24+0.05), (0.031,)*3, "afffe2", "eye", 7, 4)
        # Die beiden Stangen fächern sich auch in der Aufsicht auf.
        def branch(dx, dy):
            return (-2.598 + dx*s, 1.533+dy, (0.104+0.38*dy)*s)
        wood.tube([branch(0, 0), branch(0.119, 0.234), branch(0.328, 0.295),
                   branch(0.433, 0.435), branch(0.421, 0.583)],
                  [0.059, 0.051, 0.044, 0.029, 0.004], GOLD, "brass", 7)
        for i in range(2):
            x, y = 0.119 + i*0.209, 0.234 + i*0.061
            wood.tube([branch(x, y), branch(x-0.06, y+0.128), branch(x-0.052, y+0.24+0.073*i)],
                      [0.041, 0.029, 0.003], GOLD, "brass", 7)
    wood.build("StagProw", occlusion=0.25)


def owl():
    wood = Module()
    x = 2.532
    wood.tube([(2.12, 0.512, 0), (2.31, 0.703, 0), (x, 0.873, 0)],
              [0.079, 0.178, 0.16], "965537", "leather")
    wood.oval((x, 1.07, 0), (0.254, 0.39, 0.215), "88bcd4", "bone")
    wood.oval((x, 1.45, 0), (0.348, 0.289, 0.244), "466185", "leather")
    for s in SIDES:
        for i, tint in enumerate(("384764", "516e95", "7197bc", "8bb7cf")):
            y = 1.063 + i*0.087
            wood.tube([(x+s*0.16, y, 0), (x+s*(0.298+i*0.023), y, 0.048),
                       (x+s*(0.378+i*0.062), y-0.215+i*0.11, 0.084)],
                      [0.097, 0.097, 0.006], tint, "bone", 7)
        wood.tube([(x+s*0.169, 1.55, 0), (x+s*0.251, 1.658, 0), (x+s*0.348, 1.886, 0)],
                  [0.134, 0.102, 0.002], "719ec9", "bone")
        for i in range(3):
            wood.tube([(x, 0.875+i*0.121, 0.17+i*0.021),
                       (x+s*0.164, 0.966+i*0.121, 0.154)], 0.021, BRASS, "brass", 6)
        eye = x+s*0.152
        wood.oval((eye, 1.467, 0.185), (0.163, 0.173, 0.085), "e1e6d9", "bone")
        wood.oval((eye, 1.467, 0.25), (0.106, 0.107, 0.054), "ffc13d", "eye")
        wood.oval((eye, 1.476, 0.298), (0.045, 0.064, 0.031), "142245", "eye", 8, 5)
        wood.tube([(x, 1.506, 0.272), (eye, 1.627, 0.242), (x+s*0.36, 1.678, 0.146)],
                  [0.034, 0.049, 0.003], GOLD, "brass", 7)
    wood.tube([(x, 1.48, 0.25), (x, 1.402, 0.314), (x, 1.263, 0.29)],
              [0.054, 0.072, 0.003], GOLD, "brass", 7)
    wood.build("OwlProw", occlusion=0.23)
