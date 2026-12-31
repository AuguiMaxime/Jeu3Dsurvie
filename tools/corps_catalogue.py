"""Les corps du jeu : réglages lus par corps_realistes.py. Les places sont en décimètres sur le corps neutre
(x à gauche du personnage, y en haut : bouche 6.4, épaules 5.2, nombril 1.6, hanches 0.5, genoux -3.7, pieds -8 ; z devant)."""
import numpy as np

U = "expression/units/caucasian/"


def visage(ouvert=0.6, colere=0.6, **plus):
    c = {U + "mouth-open": ouvert, U + "mouth-upward-retraction": 0.5 * colere, U + "mouth-retraction": 0.4 * colere,
         U + "eyebrows-left-down": colere, U + "eyebrows-right-down": colere, U + "nose-left-elevation": colere * 0.7, U + "nose-right-elevation": colere * 0.7,
         "cheek/*cheek-volume-decr": 0.8, "cheek/*cheek-bones-incr": 0.6, "forehead/forehead-temple-decr": 0.6}
    c.update(plus)
    return c


ZOMBI = {"mort": 1.0, "teinte": "a3a590", "orbites": 1.0, "joues": 0.9, "nez": 0.0, "crasse": 0.8, "bouche": 1.0, "dents": 1.0, "dechire": 0.6,
         "veines": 0.7, "cernes": 0.95}


def z(**k):
    r = dict(ZOMBI); r.update(k); return r


E = 0.1055
P3 = lambda *a: np.array(a, float) * E


def bosse(P, N, centre, rayon, force, sens=None):
    """Gonfle le corps autour d'un point."""
    from corps_realistes import normales, FACES
    d = np.linalg.norm((N - centre) / rayon, axis=1)
    k = np.exp(-d ** 2)[:, None] * force
    return P + k * (normales(P, FACES) if sens is None else np.array(sens, float))


def neutre():
    from corps_realistes import NEUTRE
    return NEUTRE


def surface(P, n0, centre):
    """Le point du corps le plus proche d'une place du corps neutre, en mètres, et sa normale."""
    from corps_realistes import NEUTRE, FACES, PEAU
    v = np.unique(FACES[PEAU])
    i = v[np.argmin(np.linalg.norm(NEUTRE[v] - centre, axis=1))]
    return P[i], n0[i]


def boyaux(pc, P, n0, J):
    a, n = surface(P, n0, [0.15, 1.7, 1.2])
    al = np.random.default_rng(5)
    for k in range(4):
        x = (k - 1.5) * 0.022
        t = np.linspace(0, 1, 14); bas = 0.14 + 0.13 * al.random()
        pts = np.stack([a[0] + x + 0.018 * np.sin(t * 9 + k), a[1] + 0.03 - bas * np.sin(t * np.pi), a[2] - 0.012 + 0.030 * np.sin(t * np.pi) + 0.008 * np.cos(t * 11 + k)], 1)
        pts[:, 0] += t * (0.05 * (1 if k % 2 else -1))
        pc.tube(pts, [0.0125] * 14, "tuyau", "Abdomen", 7, 3)


def cotes_nues(pc, P, n0, J):
    for k in range(4):
        a, n = surface(P, n0, [0.45, 3.9 - k * 0.42, 1.1])
        b, m = surface(P, n0, [1.25, 3.7 - k * 0.42, 0.4])
        t = np.linspace(0, 1, 7)[:, None]
        pts = a * (1 - t) + b * t + (n + m) / 2 * (0.022 * np.sin(t * np.pi) - 0.004)
        pc.tube(pts, [0.0065] * 7, "os", "Torso", 6)


def moignon(pc, P, centre, os, vers, rayon):
    """Chair ouverte et os qui dépasse au bout d'un membre arraché."""
    from corps_realistes import NUM
    c = np.array(centre, float); v = np.array(vers, float); v /= np.linalg.norm(v)
    pc.boule(c - v * 0.01, [rayon * 1.0] * 3, "chair", os, 12, 7)
    pc.tube([c - v * 0.02, c + v * 0.05, c + v * 0.085, c + v * 0.10], [0.017, 0.015, 0.012, 0.003], "os", os, 8)
    al = np.random.default_rng(3)
    x = np.cross(v, [0.2, 0.3, 0.9]); x /= np.linalg.norm(x); y = np.cross(v, x)
    for k in range(8):
        a = k / 8 * 2 * np.pi; d = x * np.cos(a) + y * np.sin(a)
        l = 0.04 + 0.07 * al.random()
        pc.tube([c + d * rayon * 0.85 - v * 0.02, c + d * rayon * 0.95 + v * l * 0.5, c + d * rayon * (0.8 + 0.4 * al.random()) + v * l], [0.012, 0.009, 0.0], "chair", os, 5)


def anneau(P, os_mh, y):
    """Milieu et rayon d'une cuisse coupée à cette hauteur."""
    from corps_realistes import NEUTRE, W_MH, OS_MH
    m = (np.abs(NEUTRE[:, 1] - y) < 0.35) & (W_MH[:, [OS_MH.index(o) for o in os_mh]].sum(1) > 0.5)
    c = P[m].mean(0)
    return c, np.median(np.linalg.norm((P[m] - c)[:, [0, 2]], axis=1))


def jambes_arrachees(pc, P, n0, J):
    for c, s in ((".L", 1), (".R", -1)):
        m, r = anneau(P, ["upperleg01" + c, "upperleg02" + c, "lowerleg01" + c], -2.5 if s > 0 else -3.1)
        moignon(pc, P, m, "UpperLeg" + c, [0.02 * s, -1, 0], r * 0.92)
    for k in range(3):                       # ce qu'il traîne derrière lui
        t = np.linspace(0, 1, 16)
        pts = np.stack([0.03 * (k - 1) + 0.035 * np.sin(t * 7 + k * 2), J["Hips"][1] - 0.06 - t * (0.30 + 0.12 * k), 0.07 + 0.03 * np.cos(t * 9 + k)], 1)
        pc.tube(pts, [0.013] * 15 + [0.0], "tuyau", "Hips", 7, 4)


def bras_arrache(pc, P, n0, J):
    from corps_realistes import NEUTRE, W_MH, OS_MH
    a, b = J["LowerArm.L"], J["Wrist.L"]
    v = (b - a) / np.linalg.norm(b - a)
    moignon(pc, P, a + v * 0.075, "LowerArm.L", v, 0.036)


def sans_avant_bras(N):
    a, b = np.array([3.129, 3.493, 0.132]), np.array([4.312, 2.452, 1.757])
    v = (b - a) / np.linalg.norm(b - a)
    return ((N - a) @ v < 0.72) | (N[:, 0] < 2.5) | (N[:, 1] < 0)


def pustules(places, tailles=(0.012, 0.030), nombre=26, graine=4):
    def f(pc, P, n0, J):
        al = np.random.default_rng(graine)
        for k in range(nombre):
            c, etal, os = places[k % len(places)]
            q = np.array(c) + al.normal(0, 1, 3) * etal
            a, n = surface(P, n0, q)
            r = al.uniform(*tailles)
            pc.boule(a - n * r * 0.45, r, "pustule", os, 9, 6)
    return f


def eclats(places, nombre, long=(0.08, 0.22), graine=6, case="glace"):
    def f(pc, P, n0, J):
        al = np.random.default_rng(graine)
        for k in range(nombre):
            c, etal, os = places[k % len(places)]
            a, n = surface(P, n0, np.array(c) + al.normal(0, 1, 3) * etal)
            v = n + [0, 0.7, -0.15] + al.normal(0, 0.25, 3); v /= np.linalg.norm(v)
            l = al.uniform(*long)
            pc.tube([a - v * 0.02, a + v * l * 0.55, a + v * l], [l * 0.13, l * 0.09, 0.0], case, os, 5)
    return f


def algues(pc, P, n0, J):
    al = np.random.default_rng(8)
    for k in range(34):
        haut = k < 18
        a = al.uniform(0.7, 2 * np.pi - 0.7) if haut else al.uniform(0, 2 * np.pi)
        c = [np.sin(a) * 0.8, 8.0, 0.5 + np.cos(a) * 0.9] if haut else [al.choice([-1, 1]) * al.uniform(0.6, 1.7), 5.6, al.uniform(-0.5, 0.7)]
        p, n = surface(P, n0, c)
        l = al.uniform(0.14, 0.34) * (1 if haut else 1.3)
        cote = np.cross(n, [0, 1, 0]) + [1e-3, 0, 0]; cote /= np.linalg.norm(cote)
        t = np.linspace(0, 1, 5)
        dehors = n * [1, 0, 1]; dehors /= max(np.linalg.norm(dehors), 1e-3)
        pts = p + n * 0.006 + np.outer(np.sin(t * 1.8) * 0.045, dehors) - np.outer(t * l, [0, 1, 0]) + np.outer(np.sin(t * 5 + k) * 0.012, cote)
        pc.lame(pts, al.uniform(0.016, 0.034), "algue", "Head" if haut else "Chest", cote)


def plusieurs(*f):
    def g(*a):
        for x in f: x(*a)
    return g


def gros_ventre(P):
    N = neutre()
    P = bosse(P, N, [0, 1.6, 0.7], [1.7, 1.8, 1.5], 2.7, [0, -0.15, 1])
    P = bosse(P, N, [0, 1.7, 0.2], [2.2, 1.7, 1.6], 1.0)
    return P


def goitre(P):
    N = neutre()
    P = bosse(P, N, [0.0, 6.02, 0.75], [0.62, 0.42, 0.7], 0.62, [0, -0.45, 0.9])
    return bosse(P, N, [0.45, 5.95, 0.4], [0.35, 0.35, 0.4], 0.28)


def colosse(P):
    """Un bras énorme, une bosse dans le dos, la tête rentrée dans les épaules."""
    N = neutre()
    P = bosse(P, N, [-2.4, 4.4, 0.1], [0.9, 1.1, 0.9], 0.42)
    P = bosse(P, N, [-3.7, 3.0, 0.9], [0.9, 0.9, 0.9], 0.34)
    P = bosse(P, N, [0.7, 5.0, -0.9], [1.4, 0.9, 0.9], 0.85, [0.1, 0.55, -0.7])
    return bosse(P, N, [0, 5.9, 0.0], [0.9, 0.5, 0.9], 0.35)


def noueux(P):
    N = neutre()
    return bosse(P, N, [-0.8, 5.1, -0.8], [1.0, 0.7, 0.7], 0.4, [0, 0.5, -0.7])


def casque(visiere):
    def f(pc, P, n0, J):
        from corps_realistes import NEUTRE
        t = P[(NEUTRE[:, 1] > 7.5) & (NEUTRE[:, 1] < 8.6) & (np.abs(NEUTRE[:, 0]) < 1) & (np.abs(NEUTRE[:, 2]) < 2)]
        h = t[:, 1].max(); z = (t[:, 2].max() + t[:, 2].min()) / 2
        l, p = t[:, 0].max() + 0.016, (t[:, 2].max() - t[:, 2].min()) / 2 + 0.018
        c = np.array([0, h - 0.098, z])
        pc.dome(c, [l, 0.118, p], "metal", "Head")
        if visiere:                          # casque de chantier : une visière devant
            t = np.linspace(-1.1, 1.1, 9)
            pc.tube(np.stack([np.sin(t) * l * 0.95, 0 * t + c[1] + 0.012 + 0.006 * np.cos(t), c[2] + np.cos(t) * (p + 0.045) - 0.01], 1), [0.012] * 9, "metal", "Head", 6)
        else:                                # la jugulaire pend
            for s in (-1, 1):
                pc.tube([[s * l * 0.93, c[1] - 0.02, z + 0.02], [s * l * 0.86, c[1] - 0.09, z + 0.035], [s * l * 0.6, c[1] - 0.15, z + 0.06]], [0.005] * 3, "metal", "Head", 5)
    return f


GILET = lambda N: (N[:, 1] > 1.5) & (N[:, 1] < 5.05) & (np.abs(N[:, 0]) < 1.42 - 0.25 * (N[:, 1] > 4.6))
TIBIAS = lambda N: (N[:, 1] < -3.3) & (N[:, 1] > -6.6) & (N[:, 2] > 0.05)
EPAULES = lambda N: (np.abs(N[:, 0]) > 1.62) & (np.abs(N[:, 0]) < 2.55) & (N[:, 1] > 4.45)
JOUE = lambda s=1, k=1.0: (np.array([0.47 * s, 6.42, 1.20]), np.array([0.20, 0.13, 0.26]) * k)
CRI = {"chin/chin-jaw-drop-incr": 0.9, U + "mouth-depression": 0.5}

CORPS = {
    # ---------------------------------------------------------------- Rôdeurs : des gens d'avant
    "rodeur_1": z(graine=1, age="old", poids=-0.6, muscle=-0.4, peau="old_caucasian_male_bare", cibles=visage(0.7), habit="male_casualsuit03", chaussures="shoes02",
        cheveux="short04", chauve=0.45, couleurs={"habit": ["8c8573", "4d5058"], "cheveux": "3a342c"},
        plaies=[([0.9, 3.4, 1.0], 0.62, 0.30), ([-3.3, 3.2, 0.3], 0.42, 0.16)], pieces=cotes_nues, trous=[JOUE()]),
    "rodeur_2": z(graine=2, genre="female", poids=-0.5, muscle=-0.3, teinte="9c9a8c", marbre="8c6070", peau="middleage_caucasian_female_bare", cibles=visage(0.55, 0.4), habit="female_casualsuit01", chaussures="shoes03",
        cheveux="long01", chauve=0.30, couleurs={"habit": ["7a4640", "3f4650"], "cheveux": "2a1c14"},
        plaies=[([-0.55, 5.55, 0.6], 0.42, 0.18), ([1.1, -1.6, 1.0], 0.5, 0.16)]),
    "rodeur_3": z(graine=3, age="young", poids=0.0, peau="middleage_african_male_bare", race="african", teinte="7f7a6b", marbre="7a6076", pourri="66704a", cibles=visage(0.8, 0.8), habit="male_elegantsuit01",
        cheveux="", dechire=0.45, coupe=sans_avant_bras, pieces=bras_arrache, plaies=[([-0.6, 7.5, 1.3], 0.34, 0.12)], trous=[JOUE(-1)]),
    "rodeur_4": z(graine=4, poids=0.75, muscle=-0.2, peau="middleage_caucasian_male_bare", teinte="a5a08c", cibles=visage(0.5, 0.5, **{"stomach/stomach-pregnant-incr": 0.5}), habit="male_casualsuit04", chaussures="shoes05",
        cheveux="short01", chauve=0.4, couleurs={"habit": ["a39a83", "46546b"], "cheveux": "2b2018"}, plaies=[([0.1, 1.7, 1.5], 0.95, 0.45)], pieces=boyaux),
    "rodeur_5": z(graine=5, genre="female", age="old", race="asian", poids=-0.8, muscle=-0.7, peau="old_asian_female_bare", teinte="a09b84", cibles=visage(0.75, 0.3, **{"head/head-age-incr": 0.8}), habit="toigo_halter_dress_midi",
        cheveux="bob02", chauve=0.35, couleurs={"habit": "7d7468", "cheveux": "77736a"}, orbites=1.3, cotes=0.5, plaies=[([0.6, 5.2, 0.8], 0.4, 0.15), ([-2.6, 4.0, 0.2], 0.4, 0.14)]),
    "rodeur_6": z(graine=6, poids=-0.2, muscle=0.2, peau="young_caucasian_male2_bare", teinte="98a08c", cibles=visage(0.65, 0.9), habit="male_worksuit01", chaussures="shoes01", couleurs={"habit": ["8a7f6c", "5b6168"]},
        cheveux="short02", chauve=0.42, plaies=[([0.75, 7.3, 0.9], 0.42, 0.14), ([1.9, 4.9, 0.3], 0.5, 0.2)], trous=[JOUE(1, 1.1)]),
    # ---------------------------------------------------------------- Coureurs : secs, tendus, la gueule ouverte
    "coureur_1": z(graine=11, poids=-1.0, muscle=0.45, peau="young_caucasian_male_bare", teinte="b0a498", marbre="93686a", veines=1.0, cotes=1.0, cibles=visage(1.0, 1.0, **CRI), machoire=0.22, habit="male_casualsuit04", garder="bas",
        couleurs={"habit": "4a4238"}, dents=1.35, mains=1.0, bouche=1.35, orbites=1.2, longueurs={"LowerArm": 1.05, "Wrist": 1.12}, plaies=[([-0.9, 4.2, 1.0], 0.40, 0.14), ([0.4, 2.6, 1.0], 0.3, 0.1)]),
    "coureur_2": z(graine=12, genre="female", poids=-0.9, muscle=0.35, peau="young_asian_female_bare", race="asian", teinte="a89f96", marbre="8c666c", veines=1.0, cibles=visage(1.0, 1.0, **CRI), machoire=0.22, habit="female_sportsuit01",
        couleurs={"habit": ["5a5d62", "33363c"], "cheveux": "15110f"}, cheveux="ponytail01", chauve=0.38, dents=1.35, mains=1.0, bouche=1.3, orbites=1.2, longueurs={"Wrist": 1.12}, plaies=[([0.7, 3.0, 1.0], 0.38, 0.12)]),
    # ---------------------------------------------------------------- Rampant : plus de jambes
    "rampant": z(graine=21, poids=-0.9, muscle=0.0, peau="old_caucasian_male_bare", teinte="958f7e", cotes=0.9, cibles=visage(0.95, 0.9, **CRI), machoire=0.22, habit="male_casualsuit06", couleurs={"habit": ["5e564b", "3d3a36"]},
        coupe=lambda N: (N[:, 1] > np.where(N[:, 0] > 0, -2.5, -3.1)) | (np.abs(N[:, 0]) > 2.9), pieces=jambes_arrachees, mains=1.0, bouche=1.2, dents=1.2, crasse=1.0, dechire=0.8, longueurs={"Wrist": 1.08},
        plaies=[([-0.7, 4.0, -0.9], 0.55, 0.2)]),
    # ---------------------------------------------------------------- Hurleuse : la mâchoire décrochée, les yeux noirs
    "hurleur": z(graine=31, genre="female", poids=-1.0, muscle=-0.8, peau="middleage_caucasian_female_bare", teinte="c4c2b8", marbre="8f8296", pourriture=0.25, veines=1.0, veine="17151d", orbites=2.0, joues=0.8, cernes=1.0, voile_oeil="0c0a0b",
        cibles=visage(1.0, 0.2, **{"chin/chin-jaw-drop-incr": 1.0, U + "mouth-depression": 1.0, "chin/chin-height-incr": 1.0, "mouth/mouth-scale-vert-incr": 1.0, U + "eyebrows-left-inner-up": 1.0, U + "eyebrows-right-inner-up": 1.0, "neck/neck-scale-vert-incr": 0.6}),
        machoire=0.55, habit="toigo_strapless_ruffle_top_dress", couleurs={"habit": "9b968a", "cheveux": "0e0c0c"}, cheveux="long01", chauve=0.18, bouche=0.55, dents=1.1, dechire=0.55, longueurs={"LowerArm": 1.08, "Wrist": 1.22, "Head": 1.1}),
    # ---------------------------------------------------------------- Gonflé : prêt à éclater
    "gonfle": z(graine=41, poids=1.0, muscle=-0.5, peau="middleage_caucasian_male_bare", teinte="a3a06a", marbre="8d6a72", pourri="6f8038", pourriture=1.0, veines=1.0, orbites=0.6, joues=0.0, cibles=visage(0.45, 0.2, **{"head/head-fat-incr": 1.0, "cheek/*cheek-volume-decr": 0.0}),
        habit="male_casualsuit05", garder="bas", couleurs={"habit": "4c4839"}, sculpter=gros_ventre, bouche=0.8, plaies=[([0.9, 0.7, 1.4], 0.42, 0.10)],
        pieces=pustules([([0.4, 1.8, 1.6], [0.9, 0.9, 0.2], "Abdomen"), ([0, 3.9, 1.1], [0.9, 0.5, 0.2], "Chest"), ([0.3, 6.3, 0.9], [0.5, 0.5, 0.4], "Head"), ([0.2, 4.6, -0.9], [1.0, 0.6, 0.2], "Chest")], (0.008, 0.032), 70)),
    # ---------------------------------------------------------------- Cracheur : la gorge pleine d'acide
    "cracheur": z(graine=51, poids=-0.6, muscle=-0.2, peau="young_caucasian_male_bare", teinte="8f9c74", pourri="5f7a2c", pourriture=1.0, cibles=visage(1.0, 0.7, **CRI), machoire=0.22, habit="male_casualsuit02", chaussures="shoes04", couleurs={"habit": ["5a5c44", "3b3d33"]},
        sculpter=goitre, bouche=0.35, dents=1.2, veine="33401c", veines=1.0, taches=[(np.array([0, 6.1, 1.5]), 0.75, "7f9422"), (np.array([0.1, 5.0, 1.1]), 0.9, "6d7f22"), (np.array([0, 3.6, 1.2]), 0.6, "5e6d22")],
        pieces=pustules([([0.1, 5.75, 1.3], [0.45, 0.3, 0.2], "Neck")], (0.010, 0.022), 14)),
    # ---------------------------------------------------------------- Cuirassé : un homme des forces d'intervention
    "blinde": z(graine=61, poids=0.35, muscle=0.7, peau="middleage_caucasian_male_bare", teinte="969a88", cibles=visage(0.5, 1.0), habit="male_casualsuit06", chaussures="shoes01", couleurs={"habit": ["2b2f36", "24272c"]}, dechire=0.25, bouche=0.9,
        metal="2c3034", rouille=0.15, pieces=casque(False), coques=[(GILET, 0.50, "metal", 0.22), (TIBIAS, 0.30, "metal", 0.25), (EPAULES, 0.42, "metal", 0.4)], trous=[JOUE(-1)]),
    # ---------------------------------------------------------------- Gelé, noyé, desséché : ce que leur pays a fait d'eux
    "gele": z(graine=71, poids=-0.3, peau="middleage_caucasian_male_bare", teinte="8fa6b8", marbre="6c7fa0", pourri="5f7690", pourriture=0.6, veine="1d2a44", veines=1.0, cibles=visage(0.6, 0.6), habit="male_casualsuit05", chaussures="shoes01",
        couleurs={"habit": ["6d7580", "454c56"], "cheveux": "b9c4cc"}, cheveux="short01", chauve=0.35, voile=("9db2c0", 0.7), bouche=0.7, voile_oeil="bfe4ff", dechire=0.4, plaies=[([0.8, 3.4, 1.0], 0.5, 0.2)],
        pieces=eclats([([1.8, 5.3, -0.1], [0.4, 0.2, 0.3], "Shoulder.L"), ([-1.8, 5.3, -0.1], [0.4, 0.2, 0.3], "Shoulder.R"), ([0, 5.0, -0.9], [0.7, 0.6, 0.1], "Chest"), ([0, 6.1, 1.2], [0.4, 0.1, 0.1], "Head")], 26, (0.05, 0.17))),
    "noye": z(graine=81, poids=0.55, muscle=-0.4, peau="middleage_caucasian_male_bare", teinte="8ea394", marbre="5f7f86", pourri="4a6a4a", pourriture=1.0, veine="1a2e2c", veines=1.0, orbites=0.7, joues=0.2, cibles=visage(0.6, 0.2, **{"head/head-fat-incr": 0.8, "cheek/*cheek-volume-decr": 0.0}),
        habit="male_casualsuit01", couleurs={"habit": ["4a5148", "2f3632"]}, voile=("2f3d20", 0.8), bouche=0.35, crasse=1.0, voile_oeil="dfe6dc", pieces=algues, plaies=[([-0.6, 2.7, 1.1], 0.55, 0.25)], trous=[JOUE()]),
    "desseche": z(graine=91, age="old", poids=-1.0, muscle=-1.0, peau="old_caucasian_male_bare", teinte="8a6a48", marbre="6e4c3c", pourri="5c4630", pourriture=0.8, veines=0.4, cotes=1.5, orbites=2.0, joues=1.9, nez=0.9,
        cibles=visage(0.7, 1.0, **{"head/head-age-incr": 1.0, "mouth/mouth-upperlip-height-decr": 1.0, "mouth/mouth-lowerlip-height-decr": 1.0}), habit="male_casualsuit03", garder="bas", couleurs={"habit": "7d6a4c"}, voile=("8f7a56", 0.6), dechire=0.9, bouche=0.2,
        voile_oeil="2a1a10", dents=1.25, longueurs={"Wrist": 1.08}),
    # ---------------------------------------------------------------- Brute
    "brute": z(graine=101, poids=0.45, muscle=1.0, peau="middleage_caucasian_male_bare", teinte="8d8f88", marbre="85586a", veines=1.0, cibles=visage(0.6, 1.0, **{"head/head-scale-horiz-decr": 0.5, "torso/torso-vshape-incr": 0.8, "chin/chin-jaw-drop-incr": 0.6, "chin/chin-prominent-incr": 0.8}),
        habit="male_casualsuit05", garder="bas", couleurs={"habit": "38363a"}, sculpter=colosse, dents=1.5, mains=0.8, bouche=1.1, longueurs={"LowerArm": 1.06, "Wrist": 1.10},
        plaies=[([-1.0, 4.3, 1.1], 0.55, 0.14), ([0.9, 2.4, 1.1], 0.45, 0.12), ([-2.6, 4.2, 0.4], 0.5, 0.14)]),
    # ---------------------------------------------------------------- Boss des grottes
    "matriarche": z(graine=111, genre="female", poids=0.3, muscle=0.4, peau="old_caucasian_female_bare", teinte="a08fa0", marbre="7c5488", pourri="5c4a70", veine="2a1038", veines=1.0, orbites=1.6, joues=1.2, cibles=visage(0.95, 1.0, **CRI), machoire=0.22, habit="toigo_dress_with_tiered_skirt",
        couleurs={"habit": "4a2438", "cheveux": "6f696d"}, cheveux="long01", chauve=0.22, dents=1.9, mains=1.0, dechire=0.5, bouche=1.2, voile_oeil="d9a8e8", longueurs={"LowerArm": 1.1, "Wrist": 1.25}, trous=[JOUE(), JOUE(-1)]),
    "roi_gele": z(graine=112, poids=0.4, muscle=1.0, peau="old_caucasian_male_bare", teinte="86a2bc", marbre="5f78a4", pourri="5a7494", veine="14264c", veines=1.0, cibles=visage(0.7, 1.0), habit="male_casualsuit05", garder="bas", couleurs={"habit": "2c3a52"}, voile=("9cb6c8", 0.8),
        sculpter=noueux, dents=1.6, voile_oeil="a8dcff", bouche=0.6, plaies=[([0.9, 3.6, 1.1], 0.6, 0.2)],
        pieces=eclats([([1.8, 5.3, -0.1], [0.5, 0.2, 0.3], "Shoulder.L"), ([-1.8, 5.3, -0.1], [0.5, 0.2, 0.3], "Shoulder.R"), ([0, 4.6, -0.9], [0.8, 0.8, 0.1], "Chest"), ([3.4, 3.2, 0.4], [0.3, 0.3, 0.3], "LowerArm.L"), ([-3.4, 3.2, 0.4], [0.3, 0.3, 0.3], "LowerArm.R")], 46, (0.10, 0.28))),
    "ecorcheur": z(graine=113, poids=-0.1, muscle=1.0, peau="middleage_caucasian_male_bare", teinte="94594a", marbre="8c2a22", pourri="7c3a28", veine="300806", veines=1.0, orbites=1.5, joues=1.2, nez=0.9, ecorche=0.75, cibles=visage(0.8, 1.0, **CRI), machoire=0.22, habit="male_worksuit01", garder="bas",
        couleurs={"habit": "4a3222"}, dents=1.6, mains=1.0, bouche=1.4, voile_oeil="ffcf9a", trous=[JOUE(), JOUE(-1)]),
    "noyeur": z(graine=114, poids=1.0, muscle=0.4, peau="old_caucasian_male_bare", teinte="7f9474", marbre="4f7468", pourri="4c6a34", pourriture=1.0, veine="14261c", veines=1.0, orbites=0.8, cibles=visage(0.9, 0.5, **{"head/head-fat-incr": 1.0}), habit="male_casualsuit05", garder="bas",
        couleurs={"habit": "2c3426"}, voile=("34461f", 0.95), sculpter=gros_ventre, dents=1.6, crasse=1.0, voile_oeil="c8ffb0",
        pieces=plusieurs(algues, pustules([([0.4, 1.8, 1.6], [0.9, 0.9, 0.2], "Abdomen"), ([0.3, 4.6, -0.9], [1.0, 0.6, 0.2], "Chest")], (0.014, 0.036), 26))),
    "contremaitre": z(graine=115, poids=0.8, muscle=0.9, peau="middleage_caucasian_male_bare", teinte="8e8e86", cibles=visage(0.6, 1.0, **{"chin/chin-prominent-incr": 0.8}), habit="male_worksuit01", chaussures="shoes01", couleurs={"habit": ["8a5a1e", "9a6420"]}, dechire=0.45,
        dents=1.5, crasse=1.0, metal="a87a1c", rouille=0.45, sculpter=noueux, voile_oeil="ffe08a", plaies=[([0.9, 3.4, 1.1], 0.6, 0.25)], pieces=plusieurs(cotes_nues, casque(True))),
}
