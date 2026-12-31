"""Fabrique les corps réalistes (zombies et humains) à partir de MakeHuman (CC0), sur le squelette d'« adventurer ».
Chaque corps devient un seul maillage : un .bin (sommets, os) et ses textures, que tools/corps_realistes.tscn
transforme ensuite en ressources Godot.
  ARA3D_DATA=... python3 tools/corps_realistes.py <dossier de travail> [noms]
Repère : mètres, y en haut, z devant. Les peintures se placent sur le corps neutre de MakeHuman, en décimètres."""
import json, os, struct, sys, zlib
import numpy as np
from PIL import Image, ImageFilter
from makehuman import META, BASE, CIBLES, CATALOGUE, RACINE, cible, paquet

ICI = os.path.dirname(os.path.abspath(__file__))
E = 0.1055                     # décimètres de MakeHuman -> mètres du squelette
MAIN = 1.16                    # les mains du jeu sont un peu grandes : les prises des armes en dépendent
T = int(os.environ.get("TAILLE", 2048))      # taille des textures (1024 pour un essai rapide)
NEUTRE = BASE["positions"].reshape(-1, 3).astype(float)
FACES = BASE["faceVerts"].reshape(-1, 4).astype(int)
FUV = BASE["faceUVs"].reshape(-1, 4).astype(int)
UV = BASE["uvs"].reshape(-1, 2).astype(float)
PEAU = BASE["regions"][FACES].max(1) != 255
OS_MH = [b["name"] for b in META["bones"]]
W_MH = np.zeros((len(NEUTRE), len(OS_MH)), np.float32)
_o = BASE["wOff"]
for _v in range(len(NEUTRE)):
    for _k in range(_o[_v], _o[_v + 1]):
        W_MH[_v, BASE["wBone"][_k]] += BASE["wVal"][_k]


# ============================================================ Le squelette du jeu

def _squelette():
    b = open(os.path.join(ICI, "../assets/models/personnages/adventurer.glb"), "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    j, d = json.loads(b[20:20 + n]), b[28 + n:]
    def lire(a, t, c):
        a = j["accessors"][a]; v = j["bufferViews"][a["bufferView"]]
        return np.frombuffer(d, t, a["count"] * c, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, c)
    corps = next(x for x in j["nodes"] if x["name"] == "Adventurer_Body")
    peau = j["skins"][corps["skin"]]
    M = np.linalg.inv(lire(peau["inverseBindMatrices"], "<f4", 16).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float))
    e = 100 / np.linalg.norm(M[0, :3, 0])
    C = np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0]])
    rep = {}
    for k, i in enumerate(peau["joints"]):
        rep[j["nodes"][i]["name"]] = (C @ M[k, :3, :3] * e / 100, C @ M[k, :3, 3] * e)
    return rep


JEU = _squelette()              # os -> (rotation, position) dans la pose en T
DOIGTS = {"Thumb": 1, "Index": 2, "Middle": 3, "Ring": 4, "Pinky": 5}


def _os_du_jeu():
    """Os de MakeHuman -> os du jeu ; la colonne est répartie à part."""
    r = {}
    for n in OS_MH:
        c = n[-2:] if n[-2:] in (".L", ".R") else ""
        b = n[:-2] if c else n
        if b in ("root", "pelvis", "breast") or b.startswith("spine"): r[n] = "colonne"
        elif b.startswith("neck"): r[n] = "Neck"
        elif b in ("clavicle", "shoulder01"): r[n] = "Shoulder" + c
        elif b.startswith("upperarm"): r[n] = "UpperArm" + c
        elif b.startswith("lowerarm"): r[n] = "LowerArm" + c
        elif b == "wrist": r[n] = "Wrist" + c
        elif b.startswith("metacarpal"): r[n] = ["Index", "Middle", "Ring", "Pinky"][int(b[-1]) - 1] + "1" + c
        elif b.startswith("finger"):
            d, k = int(b[6]), int(b[8])
            r[n] = [x for x in DOIGTS if DOIGTS[x] == d][0] + str(k if d == 1 else k + 1) + c
        elif b.startswith("upperleg"): r[n] = "UpperLeg" + c
        elif b.startswith("lowerleg"): r[n] = "LowerLeg" + c
        elif b.startswith("foot") or b.startswith("toe"): r[n] = "Foot" + c
        else: r[n] = "Head"
    return r


VERS = _os_du_jeu()
OS = [n for n in JEU if not n.startswith(("PT", "Root"))]
NUM = {n: i for i, n in enumerate(OS)}
COLONNE = ["Hips", "Abdomen", "Torso", "Chest"]


def _tourner(a, b):
    """Plus petite rotation qui amène a sur b."""
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    v, c = np.cross(a, b), a @ b
    K = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + K + K @ K / (1 + c)


def _repere(y, x):
    y = y / np.linalg.norm(y); x = x - y * (x @ y); x /= np.linalg.norm(x)
    return np.stack([x, y, np.cross(x, y)], 1)


def poser_squelette(P):
    """Place les os du jeu dans ce corps. Renvoie les attaches (matrices inverses), les longueurs à corriger, les poids."""
    J = {k: P[v].mean(0) * E for k, v in META["joints"].items()}
    t = lambda n: J[n + "____head"]
    hanche, cou = t("upperleg01.L")[1], t("neck01")[1]
    zh, zc = JEU["UpperLeg.L"][1][1], JEU["Neck"][1][1]
    axe = np.array([t(n) for n in ("spine05", "spine04", "spine03", "spine02", "spine01", "neck01")])
    pos, rot, long = {}, {}, {}
    f = {}
    for n in ["Body"] + COLONNE:
        y = hanche + (JEU[n][1][1] - zh) / (zc - zh) * (cou - hanche)
        f[n] = y
        pos[n] = np.array([0, y, np.interp(y, axe[:, 1], axe[:, 2])]); rot[n] = JEU[n][0] * (cou - hanche) / (zc - zh)
    pos["Neck"], pos["Head"] = t("neck01"), t("head")
    rot["Neck"] = JEU["Neck"][0]; rot["Head"] = JEU["Head"][0]
    long["Head"] = np.linalg.norm(pos["Head"] - pos["Neck"]) / np.linalg.norm(JEU["Head"][1] - JEU["Neck"][1])
    for c, s in ((".L", 1), (".R", -1)):
        g = lambda n: JEU[n + c][1]
        pos["Shoulder" + c] = t("clavicle" + c); rot["Shoulder" + c] = JEU["Shoulder" + c][0]
        epaule = t("upperarm01" + c) - np.array([0.012 * s, 0, 0])
        coude, poignet = t("lowerarm01" + c), t("wrist" + c)
        jointures = [t("finger%d-1" % k + c) for k in (2, 3, 4, 5)]
        R1 = _tourner(g("LowerArm") - g("UpperArm"), coude - epaule)
        a = _repere(g("Middle2") - g("Wrist"), g("Pinky2") - g("Index2"))
        b = _repere(jointures[1] - poignet, jointures[3] - jointures[0])
        R3 = b @ a.T
        R2 = _tourner(R1 @ (g("Wrist") - g("LowerArm")), poignet - coude) @ R1
        # l'avant-bras prend la moitié de la rotation du poignet
        y = (poignet - coude) / np.linalg.norm(poignet - coude)
        x2, x3 = R2 @ np.array([0, 0, 1.0]), R3 @ np.array([0, 0, 1.0])
        x2, x3 = x2 - y * (x2 @ y), x3 - y * (x3 @ y)
        m = x2 / np.linalg.norm(x2) + x3 / np.linalg.norm(x3)
        R2 = _repere(y, m) @ _repere(y, x2).T @ R2
        for n, p, R in (("UpperArm", epaule, R1), ("LowerArm", coude, R2), ("Wrist", poignet, R3)):
            pos[n + c] = p; rot[n + c] = R @ JEU[n + c][0]
        rot["Wrist" + c] = rot["Wrist" + c] * 1.0
        long["LowerArm" + c] = np.linalg.norm(coude - epaule) / np.linalg.norm(g("LowerArm") - g("UpperArm"))
        long["Wrist" + c] = np.linalg.norm(poignet - coude) / np.linalg.norm(g("Wrist") - g("LowerArm"))
        for d, k in DOIGTS.items():
            pts = [poignet + (t("finger%d-1" % k + c) - poignet) * (0.0 if d == "Thumb" else 0.3)] if d != "Thumb" else []
            pts += [t("finger%d-%d" % (k, i) + c) for i in (1, 2, 3)] + [J["finger%d-3%s____tail" % (k, c)]]
            n_os = 3 if d == "Thumb" else 4
            R = R3; avant = "Wrist" + c
            for i in range(n_os):
                n = d + str(i + 1)
                if i < n_os - 1: gd = g(d + str(i + 2)) - g(n)
                else: gd = g(n) - g(d + str(i))
                R = _tourner(R @ gd, pts[i + 1] - pts[i]) @ R
                pos[n + c] = pts[i]; rot[n + c] = R @ JEU[n + c][0]
                long[n + c] = MAIN * np.linalg.norm(pts[i] - pos[avant]) / np.linalg.norm(JEU[n + c][1] - JEU[avant][1])
                avant = n + c
        # Jambes : le tibia du jeu est long, on place son genou un peu au-dessus du vrai
        h, ge, ch = t("upperleg01" + c), t("lowerleg01" + c), t("foot" + c)
        ge = ge + (h - ge) * 0.05
        for n, p, q, gp, gq in (("UpperLeg", h, ge, g("UpperLeg"), g("LowerLeg")), ("LowerLeg", ge, ch, g("LowerLeg"), g("Foot"))):
            u = (q - p) / np.linalg.norm(q - p)
            k = np.linalg.norm(q - p) / np.linalg.norm(gq - gp)
            S = np.eye(3) + np.outer(u, u) * (k - 1)
            pos[n + c] = p; rot[n + c] = S @ _tourner(gq - gp, q - p) @ JEU[n + c][0]
        o = t("toe1-1" + c) + t("toe5-1" + c) - 2 * ch; o[1] = 0
        pos["Foot" + c] = ch; rot["Foot" + c] = _tourner(np.array([0, 0, 1.0]), o) @ JEU["Foot" + c][0]
    attaches = np.zeros((len(OS), 4, 4))
    for n in OS:
        M = np.eye(4); k = 1 / MAIN if n.startswith(("Wrist", "Thumb", "Index", "Middle", "Ring", "Pinky")) else 1.0
        M[:3, :3] = rot[n] * 100 * k; M[:3, 3] = pos[n]
        attaches[NUM[n]] = np.linalg.inv(M)
    # Poids
    W = np.zeros((len(P), len(OS)), np.float32)
    col = np.zeros(len(P), np.float32)
    for i, n in enumerate(OS_MH):
        if VERS[n] == "colonne": col += W_MH[:, i]
        else: W[:, NUM[VERS[n]]] += W_MH[:, i]
    ys = [f[n] for n in COLONNE] + [cou]
    y = P[:, 1] * E
    for i, n in enumerate(COLONNE):
        a = 1.0 if i == 0 else np.clip((y - ys[i]) / 0.07 + 0.5, 0, 1)
        b = 0.0 if i == len(COLONNE) - 1 else np.clip((y - ys[i + 1]) / 0.07 + 0.5, 0, 1)
        W[:, NUM[n]] += col * (a - b if i else 1 - b)
    return attaches, long, W, pos


# ============================================================ La silhouette

def morphologie(genre="male", age="young", muscle=0.0, poids=0.0, race="caucasian", cibles={}, **_):
    """muscle et poids : de -1 à 1. cibles : {nom: force}, « * » en tête pour les deux côtés du visage ou du corps."""
    P = NEUTRE.copy()
    def ajouter(n, k):
        if n in CIBLES and k:
            i, d = cible(n); P[i] += d * k
    ajouter("macrodetails/%s-%s-%s" % (race, genre, age), 1.0)
    def coins(v, bas, haut):
        return {("average" + haut[3:]): 1 - abs(v), (haut if v > 0 else bas): abs(v)}
    for m, km in coins(muscle, "minmuscle", "maxmuscle").items():
        for w, kw in coins(poids, "minweight", "maxweight").items():
            ajouter("macrodetails/universal-%s-%s-%s-%s" % (genre, age, m, w), km * kw)
            if genre == "female":
                ajouter("breast/female-%s-%s-%s-averagecup-averagefirmness" % (age, m, w), km * kw)
    for n, k in cibles.items():
        for c in (("l-", "r-") if "*" in n else ("",)):
            for x in ({"l-": ("l-", "left"), "r-": ("r-", "right"), "": ("", "")}[c]):
                ajouter(n.replace("*", x), k)
                if c == "": break
    return P


def _sous(os):
    enfants = [b["name"] for b in META["bones"] if b["parent"] == os]
    return [os] + [x for e in enfants for x in _sous(e)]


MACHOIRE = W_MH[:, [OS_MH.index(n) for n in _sous("jaw")]].sum(1)


def decrocher(P, angle):
    """Ouvre la mâchoire bien plus que ne le permet une vraie."""
    c = P[META["joints"]["jaw____head"]].mean(0)
    a = MACHOIRE * angle
    y, z = P[:, 1] - c[1], P[:, 2] - c[2]
    P = P.copy()
    P[:, 1] = c[1] + y * np.cos(a) - z * np.sin(a); P[:, 2] = c[2] + y * np.sin(a) + z * np.cos(a)
    return P


def lisser(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


OEIL = {s: NEUTRE[META["joints"]["eye.%s____head" % c]].mean(0) for s, c in ((1, "L"), (-1, "R"))}


def creuser(P, orbites=0.0, joues=0.0, cotes=0.0, plaies=(), nez=0.0):
    """Sculpte ce que MakeHuman ne sait pas faire : orbites enfoncées, côtes, nez rongé, plaies en creux."""
    P = P.copy()
    n = normales(P, FACES)
    N = NEUTRE
    tete = N[:, 1] > 6.2
    for s, o in OEIL.items():
        d = np.linalg.norm((N - (o + [0.02 * s, 0.02, 0.35])) * [0.85, 1.15, 0.7], axis=1)
        P[:, 2] -= tete * orbites * 0.17 * np.exp(-(d / 0.27) ** 2)
        d = np.linalg.norm((N - [0.52 * s, 6.72, 0.95]) * [1, 0.8, 0.8], axis=1)
        P -= (tete * min(joues, 1.1) * 0.13 * np.exp(-(d / 0.26) ** 2))[:, None] * np.array([0.85 * s, 0, 0.5])
    if nez:
        d = np.linalg.norm((N - [0, 6.95, 1.75]) * [1, 1, 0.8], axis=1)
        P[:, 2] -= nez * 0.34 * np.exp(-(d / 0.2) ** 2)
    if cotes:
        P -= (cotes * 0.055 * _cotes(N))[:, None] * n
    for c, r, prof in plaies:
        d = np.linalg.norm(N - c, axis=1) / r
        P -= (prof * lisser(-d, -1.05, -0.45))[:, None] * n
    return P


def _cotes(N):
    """1 entre deux côtes, 0 dessus."""
    x, y, z = np.abs(N[:, 0]), N[:, 1], N[:, 2]
    zone = lisser(y, 2.1, 2.7) * (1 - lisser(y, 4.4, 4.9)) * (1 - lisser(x, 1.35, 1.6)) * lisser(x + (z < 0) * 0.4, 0.12, 0.35)
    return zone * (0.5 + 0.5 * np.sin((y + x * 0.55 * np.sign(z)) * 15.0))


def normales(P, F):
    n = np.cross(P[F[:, 2]] - P[F[:, 0]], P[F[:, 3]] - P[F[:, 1]])
    r = np.zeros_like(P)
    for k in range(4): np.add.at(r, F[:, k], n)
    return r / np.maximum(np.linalg.norm(r, axis=1, keepdims=True), 1e-9)


_paquets = {}
def ajuster(fichier, P):
    """Un habit, des yeux ou des cheveux de MakeHuman, posés sur ce corps. Renvoie sommets, poids sur la base, faces, uv."""
    if fichier not in _paquets: _paquets[fichier] = paquet(fichier)
    m, a = _paquets[fichier]
    ref = a["refs"].reshape(-1, 3).astype(int); w = a["weights"].reshape(-1, 3); o = a["offsets"].reshape(-1, 3)
    ech = np.array([abs(P[s[0]][k] - P[s[1]][k]) / s[2] if s else 1.0 for k, s in enumerate(m["scale"])])
    S = (P[ref] * w[..., None]).sum(1) + o * ech
    t = a["faceSizes"].astype(int); fv, fu = a["faceVerts"].astype(int), a["faceUVs"].astype(int)
    deb = np.concatenate([[0], np.cumsum(t)[:-1]])
    F, U = [], []
    for d, n in zip(deb, t):
        q = list(range(d, d + n)) + ([d + n - 1] if n == 3 else [])
        F.append(fv[q[:4]]); U.append(fu[q[:4]])
    return S, (ref, w), np.array(F), np.array(U), a["uvs"].reshape(-1, 2).astype(float), a["deleteVerts"].astype(int), m


# ============================================================ Peindre sur le corps

_TABLE = np.random.default_rng(7).random(1 << 16).astype(np.float32)
_MELE = np.random.default_rng(8).permutation(1 << 16).astype(np.int32)


def bruit(p, f, g=0, octaves=1):
    """Bruit continu dans l'espace, de 0 à 1."""
    p = p.astype(np.float32); r, a, s = 0.0, 1.0, 0.0
    for k in range(octaves):
        q = p * np.float32(f) + np.float32(1000); i = np.floor(q).astype(np.int32); t = q - i; t = t * t * (3 - 2 * t)
        x0, x1 = _MELE[(i[:, 0] + (g + k) * 131) & 65535], _MELE[(i[:, 0] + 1 + (g + k) * 131) & 65535]
        v = 0.0
        for cy in (0, 1):
            ty = t[:, 1] if cy else 1 - t[:, 1]
            y0, y1 = _MELE[(x0 + i[:, 1] + cy) & 65535], _MELE[(x1 + i[:, 1] + cy) & 65535]
            for cz in (0, 1):
                tz = t[:, 2] if cz else 1 - t[:, 2]
                z = i[:, 2] + cz
                v = v + ty * tz * (_TABLE[(y0 + z) & 65535] * (1 - t[:, 0]) + _TABLE[(y1 + z) & 65535] * t[:, 0])
        r = r + v * a; s += a; a *= 0.5; f = f * 2.03
    return r / s


def etaler(P, F, U, uv, taille):
    """Pour chaque pixel de la texture, l'endroit du corps qu'il recouvre. Renvoie les pixels couverts, leur place et leur normale."""
    n = normales(P, F)
    img = np.zeros((taille, taille, 6), np.float32); vu = np.zeros((taille, taille), bool)
    q = uv[U] * [taille, -taille] + [0, taille] - 0.5
    A = np.concatenate([P, n], 1)[F]
    for f in range(len(F)):
        for t in ((0, 1, 2), (0, 2, 3)):
            a, b, c = q[f, t[0]], q[f, t[1]], q[f, t[2]]
            det = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
            if abs(det) < 1e-9: continue
            x0, y0 = np.floor(np.minimum(np.minimum(a, b), c)).astype(int) - 1; x1, y1 = np.ceil(np.maximum(np.maximum(a, b), c)).astype(int) + 2
            x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, taille), min(y1, taille)
            if x1 <= x0 or y1 <= y0: continue
            Y, X = np.mgrid[y0:y1, x0:x1]
            v = ((X - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (Y - a[1])) / det
            w = ((b[0] - a[0]) * (Y - a[1]) - (X - a[0]) * (b[1] - a[1])) / det
            marge = 1.2 / max(np.sqrt(abs(det)), 1.0)
            d = (v >= -marge) & (w >= -marge) & (v + w <= 1 + marge)
            if not d.any(): continue
            k = np.stack([1 - v - w, v, w], -1)[d] @ A[f][list(t)]
            img[y0:y1, x0:x1][d] = k; vu[y0:y1, x0:x1][d] = True
    return vu, img[vu][:, :3].astype(float), img[vu][:, 3:].astype(float)


_cache = {}
def etalage(cle, *a):
    f = "/tmp/etalage_%s_%d.npz" % (cle.replace("/", "_"), a[-1])      # long à calculer, gardé d'un corps à l'autre
    if cle not in _cache:
        if not os.path.exists(f):
            v, p, n = etaler(*a); np.savez(f + ".%d.npz" % os.getpid(), v=v, p=p, n=n); os.replace(f + ".%d.npz" % os.getpid(), f)
        z = np.load(f); _cache[cle] = (z["v"], z["p"], z["n"])
    return _cache[cle]


def image(nom, taille=None):
    im = Image.open(RACINE + "textures/" + nom)
    im = im.convert("RGBA") if im.mode in ("RGBA", "LA", "P") else im.convert("RGB")
    if taille and im.size != (taille, taille): im = im.resize((taille, taille), Image.LANCZOS)
    return np.asarray(im).astype(np.float32) / 255


def couleur(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255.0


def meler(c, d, k):
    k = np.clip(k, 0, 1)[:, None]
    return c * (1 - k) + d * k


SANG, CROUTE, CHAIR, OS_C, SALE = couleur("380504"), couleur("180404"), couleur("4c100c"), couleur("9c8a6a"), couleur("241d16")


def coulures(p, c, r, longueur, g=0):
    """Sang qui descend d'un point le long du corps debout."""
    d = c[1] - p[:, 1]
    cote = np.hypot(p[:, 0] - c[0], (p[:, 2] - c[2]) * 0.6) / r
    filet = bruit(p * [1, 0.07, 1], 9, g, 2)
    bas = longueur * (0.35 + 1.1 * bruit(p * [1, 0, 1], 7, g + 5))
    return lisser(d, -0.1, 0.05) * (1 - lisser(d, bas * 0.75, bas)) * (1 - lisser(cote, 0.7, 1.15)) * lisser(filet, 0.40, 0.55)


def peindre_peau(o, plaies):
    """Couleur et relief de la peau. o : réglages du corps."""
    vu, p, n = etalage("peau", NEUTRE, FACES[PEAU], FUV[PEAU], UV, T)
    photo = image("skin_" + o["peau"] + ".jpg", T)
    c = photo[vu]; g = o.get("graine", 1)
    h = np.zeros(len(p))
    lum = c @ [0.3, 0.55, 0.15]
    detail = lum / np.maximum(np.asarray(Image.fromarray((np.clip(photo @ [0.3, 0.55, 0.15], 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(40)))[vu] / 255.0, 0.05)
    h += (detail - 1) * 1.2
    if o.get("mort", 0):
        k = o["mort"]; tete = p[:, 1] > 6.0
        teinte = couleur(o["teinte"])
        gris = np.clip(lum / np.median(lum) * 0.82, 0, 1.1)[:, None] ** 1.6 * teinte
        c = c * (1 - 0.88 * k) + gris * 0.88 * k
        # Marbrures : le sang a stagné, la peau verdit par plaques
        m1, m2 = bruit(p, 1.3, g, 4), bruit(p, 2.6, g + 9, 4)
        c = meler(c, c * couleur(o.get("marbre", "8a6d80")) * 1.25, k * lisser(m1, 0.48, 0.68) * 0.85)
        c = meler(c, c * couleur(o.get("pourri", "6d7a40")) * 1.15, k * lisser(m2, 0.55, 0.72) * o.get("pourriture", 0.7))
        c *= (0.62 + 0.62 * bruit(p, 5, g + 3, 5))[:, None]
        # Veines noires
        q = p + (np.stack([bruit(p, 2.5, g + 20 + a, 2) for a in range(3)], 1) - 0.5) * 0.7
        v = np.abs(bruit(q, 2.6, g + 31, 2) - 0.5)
        fin = np.abs(bruit(q, 6.0, g + 37, 2) - 0.5)
        zone = np.clip(0.35 + lisser(p[:, 1], 5.0, 6.2) * 0.65 + lisser(np.abs(p[:, 0]), 1.8, 3.0) * 0.5, 0, 1) * o.get("veines", 0.7)
        v = np.maximum(1 - lisser(v, 0.004, 0.030), 0.6 * (1 - lisser(fin, 0.004, 0.024))) * lisser(bruit(p, 1.8, g + 44), 0.35, 0.6)
        c = meler(c, couleur(o.get("veine", "23202c")), v * zone * 0.75); h += v * zone * 0.35
        # Orbites noires, joues et tempes creuses, lèvres mortes
        for s, e in OEIL.items():
            d = np.linalg.norm((p - (e + [0.02 * s, -0.03, 0.4])) * [0.9, 1.0, 0.7], axis=1) + (bruit(p, 6, g, 2) - 0.5) * 0.10
            c = meler(c, couleur("140a0c"), (1 - lisser(d, 0.10, 0.44)) * o.get("cernes", 0.95))
            d = np.linalg.norm((p - [0.56 * s, 6.72, 0.95]) * [1, 0.75, 0.7], axis=1)
            c = meler(c, c * 0.38, (1 - lisser(d, 0.08, 0.40)) * 0.75)
            d = np.linalg.norm((p - [0.72 * s, 7.45, 0.75]) * [1, 0.8, 0.6], axis=1)
            c = meler(c, c * 0.5, (1 - lisser(d, 0.08, 0.35)) * 0.6)
        # Côtes, os du bassin et clavicules
        r = _cotes(p) * o.get("cotes", 0.0)
        c = meler(c, c * 0.42, r * 0.8); h -= r * 1.2
        # Ongles et bouts des doigts noircis
        c = meler(c, couleur("120d0c"), lisser(np.abs(p[:, 0]), 4.55, 4.92) * 0.85 * (p[:, 1] < 3))
        c = meler(c, SALE, lisser(-p[:, 1], 7.0, 8.4) * 0.55)
    if o.get("ecorche"):                          # la peau manque par grandes plaques : on voit le muscle
        k = lisser(bruit(p, 0.9, g + 45, 4), 0.62 - 0.30 * o["ecorche"], 0.65 - 0.30 * o["ecorche"])
        f = bruit(p * [1, 0.14, 1], 18, g + 46, 3)
        c = meler(c, meler(CHAIR * (0.35 + 1.1 * f)[:, None], couleur("a99a7c"), lisser(f, 0.68, 0.78) * 0.7), k); h -= k * (1.0 - f)
    # Crasse
    s = o.get("crasse", 0.0)
    if s:
        c = meler(c, SALE, lisser(bruit(p, 2.2, g + 50, 5), 0.50, 0.75) * s)
    # Bouche et menton en sang
    b = o.get("bouche", 0.0)
    if b:
        d = np.linalg.norm((p - [0, 6.42, 1.45]) * [0.75, 1.0, 0.7], axis=1) + (bruit(p, 7, g + 60, 3) - 0.5) * 0.28
        k = 1 - lisser(d, 0.24 * b + 0.08, 0.40 * b + 0.12)
        k = np.maximum(k, coulures(p, np.array([0, 6.45, 1.5]), 0.36, 1.6 * b, g + 3) * (p[:, 2] > 0.2))
        k = np.maximum(k, coulures(p, np.array([0, 5.6, 1.0]), 0.75, 3.0 * b, g + 4) * (p[:, 2] > 0.2) * 0.9)
        t = bruit(p, 9, g + 61, 3)
        c = meler(c, SANG * (0.25 + 1.0 * t)[:, None], k * 0.94); h += k * (t - 0.5) * 0.5
    mains = o.get("mains", 0.0)
    if mains:
        k = lisser(np.abs(p[:, 0]) + (bruit(p, 3, g + 70, 4) - 0.5) * 1.6, 4.0, 4.5) * mains
        c = meler(c, SANG * (0.35 + 0.9 * bruit(p, 8, g + 71, 3))[:, None], k * 0.92)
    a = np.ones(len(p))
    # Brûlures ou acide
    for ce, r, coul in o.get("taches", ()):
        d = np.linalg.norm(p - ce, axis=1) / r + (bruit(p, 4, g + 80, 4) - 0.5) * 0.9
        c = meler(c, couleur(coul) * (0.5 + bruit(p, 10, g + 81, 3))[:, None], (1 - lisser(d, 0.6, 1.0)) * 0.85)
    for ce, r, prof in plaies:
        ce = np.array(ce)
        d = np.linalg.norm(p - ce, axis=1) / r + (bruit(p, 2.2 / r, g + 90, 4) - 0.5) * 0.75
        autour = 1 - lisser(d, 0.9, 1.9)
        c = meler(c, CROUTE * 1.2, autour * 0.62)
        c = meler(c, SANG * (0.5 + 0.8 * bruit(p, 8, g + 92, 2))[:, None], coulures(p, ce, r * 0.9, r * 4.5, g + 93) * 0.92)
        fibres = bruit(p * [1, 0.25, 1], 24, g + 94, 3)
        viande = CHAIR[None] * (0.25 + 1.35 * fibres)[:, None]
        viande = meler(viande, couleur("a08a4e"), lisser(bruit(p, 12, g + 95, 2), 0.66, 0.78) * 0.6)
        viande = meler(viande, OS_C * (0.6 + 0.5 * fibres)[:, None], (1 - lisser(d, 0.12, 0.30)) * (0.9 if prof > 0.2 else 0.0))
        dedans = 1 - lisser(d, 0.80, 0.90)
        c = meler(c, viande, dedans)
        c = meler(c, couleur("0e0303"), np.exp(-((d - 0.88) / 0.10) ** 2) * 0.9)
        h -= dedans * (1.5 - fibres)
    for ce, r in o.get("trous", ()):              # la joue arrachée : on voit les dents au travers
        d = np.linalg.norm((p - ce) / r, axis=1) + (bruit(p, 9, g + 99, 3) - 0.5) * 0.7
        c = meler(c, couleur("3d0a08") * (0.4 + bruit(p, 14, g, 2))[:, None], 1 - lisser(d, 1.1, 1.7))
        c = meler(c, couleur("100202"), 1 - lisser(d, 1.0, 1.2))
        a = np.where(d < 1.0, 0.0, a)
    voile = o.get("voile")
    if voile:                                     # givre, vase, poussière : par le dessus
        k = lisser(n[:, 1] * 0.45 + bruit(p, 3.2, g + 110, 5), 0.50, 0.80) * voile[1]
        c = meler(c, couleur(voile[0]) * (0.75 + 0.5 * bruit(p, 20, g + 111, 2))[:, None], k)
    ton = np.array(o.get("ton", [1, 1, 1]))
    return _finir(vu, c * ton, a, h, photo)


def _finir(vu, c, a, h, fond=None):
    im = np.zeros((T, T, 4), np.float32); im[..., 3] = 1
    im[vu, :3] = np.clip(c, 0, 1); im[vu, 3] = a
    H = np.zeros((T, T), np.float32); H[vu] = h
    # Hors du corps, on prolonge les bords pour que les coutures ne se voient pas de loin
    m = vu.copy()
    for pas in (2, 4, 8, 16):
        flou = np.stack([np.asarray(Image.fromarray(im[..., k] * m).resize((T // pas, T // pas), Image.BOX).resize((T, T), Image.BILINEAR)) for k in range(3)], -1)
        poids = np.asarray(Image.fromarray(m.astype(np.float32)).resize((T // pas, T // pas), Image.BOX).resize((T, T), Image.BILINEAR))
        nv = ~m & (poids > 0.02)
        im[nv, :3] = flou[nv] / poids[nv][:, None]; m |= nv
    im[~m, :3] = np.clip(c, 0, 1).mean(0)
    return im, relief(H, vu)


def relief(H, vu, force=2.2):
    H = np.asarray(Image.fromarray(H.astype(np.float32)).filter(ImageFilter.BoxBlur(1))) if False else H
    dx = np.zeros_like(H); dy = np.zeros_like(H)
    dx[:, 1:-1] = (H[:, 2:] - H[:, :-2]) * (vu[:, 2:] & vu[:, :-2]); dy[1:-1] = (H[2:] - H[:-2]) * (vu[2:] & vu[:-2])
    n = np.stack([-dx * force, dy * force, np.ones_like(H)], -1)
    return n / np.linalg.norm(n, axis=-1, keepdims=True) * 0.5 + 0.5


# L'atlas des habits : où va chaque morceau (x, y, côté, en pixels)
CASES = {"habit": (0, 0, 1360), "chaussures": (1360, 0, 688), "cheveux": (1360, 688, 688),
         "chair": (0, 1360, 340), "os": (344, 1360, 340), "dents": (688, 1360, 340), "oeil": (1032, 1360, 320),
         "metal": (0, 1704, 340), "tuyau": (344, 1704, 340), "algue": (688, 1704, 340), "pustule": (1032, 1704, 320), "glace": (1360, 1380, 340)}


CASES = {k: tuple(v * T // 2048 for v in c) for k, c in CASES.items()}


def dans_case(uv, case):
    x, y, c = CASES[case]
    m = 3.0
    u = np.clip(uv, 0, 1)
    return np.stack([1 + (x + m + u[:, 0] * (c - 2 * m)) / T, (y + m + (1 - u[:, 1]) * (c - 2 * m)) / T], 1)


def trous_habit(p, o):
    """Déchirures : valeur > 0 là où le tissu manque."""
    g = o.get("graine", 1); k = o.get("dechire", 0.0)
    if not k: return np.full(len(p), -1.0)
    d = bruit(p * [1, 0.6, 1], 1.15, g + 200, 2) + 0.16 * (bruit(p, 9, g + 201, 3) - 0.5)
    r = d - (0.83 - 0.22 * k)
    # Bas de manche, de pantalon et de chemise en lambeaux
    ourlet = np.maximum(lisser(-p[:, 1], 5.2, 7.0), lisser(np.abs(p[:, 0]), 2.4, 3.8))
    r = np.maximum(r, ourlet * 0.30 * k + 0.55 * (bruit(p * [2.2, 0.35, 2.2], 2.2, g + 202, 3) - 0.62) - 0.05)
    for c, ray, _ in o.get("plaies", ()):
        d = np.linalg.norm(p - np.array(c), axis=1) / ray + (bruit(p, 3, g + 203, 3) - 0.5) * 0.9
        r = np.maximum(r, (1.25 - d) * 0.3)
    return r


def peindre_habit(atlas, norm, o, item, case):
    """Un habit de MakeHuman : couleur, crasse, sang, trous."""
    x0, y0, c0 = CASES[case]
    mat = item["material"]
    S, _, F, U, uv, _, _ = ajuster(item["file"], NEUTRE)
    vu, p, n = etalage(item["file"] + case, S, F, U, uv, c0)
    g = o.get("graine", 1)
    teinte = o.get("couleurs", {}).get(case)
    im = image(mat["solid"] if teinte and "solid" in mat else mat["diffuse"], c0)
    c = im[..., :3][vu]; a = im[..., 3][vu] if im.shape[2] == 4 else np.ones(len(p))
    if teinte:
        haut, bas = (teinte if isinstance(teinte, (list, tuple)) else (teinte, teinte))
        y = lisser(p[:, 1], 0.9, 1.0)[:, None]
        c = np.clip(c * (0.95 if o.get("mort") else 1.2), 0, 1) * (couleur(haut) * y + couleur(bas) * (1 - y))
    s = o.get("crasse", 0.0)
    if s:
        sale = np.clip(lisser(bruit(p, 1.6, g + 210, 5), 0.42, 0.72) + lisser(-p[:, 1], 4.0, 8.0) * 0.6, 0, 1)
        c = c * (1 - 0.35 * s) + (c @ [0.3, 0.55, 0.15])[:, None] * 0.35 * s
        c = meler(c, c * 0.30 + SALE * 0.45, sale * s)
        c *= (0.78 + 0.4 * bruit(p, 11, g + 212, 4))[:, None]
    b = o.get("bouche", 0.0)
    if b and case == "habit":
        d = np.linalg.norm((p - [0, 5.0, 1.0]) * [0.9, 0.62, 0.5], axis=1) + (bruit(p, 2.4, g + 220, 4) - 0.5) * 1.1
        k = np.maximum(1 - lisser(d, 0.55 * b, 1.05 * b), coulures(p, np.array([0, 5.0, 1.0]), 1.0, 3.4 * b, g + 221)) * (p[:, 2] > 0)
        t = bruit(p, 6, g + 222, 3)
        c = meler(c, SANG * (0.35 + 0.8 * t)[:, None], k * 0.92)
        k = lisser(bruit(p, 1.1, g + 223, 5), 0.60, 0.70)
        c = meler(c, CROUTE * (0.7 + t)[:, None], k * 0.85 * b)
    for ce, r, prof in o.get("plaies", ()):
        ce = np.array(ce)
        d = np.linalg.norm(p - ce, axis=1) / r + (bruit(p, 2, g + 230, 4) - 0.5) * 1.3
        c = meler(c, SANG * (0.35 + 0.8 * bruit(p, 7, g + 231, 2))[:, None], (1 - lisser(d, 1.5, 2.4)) * 0.93)
        c = meler(c, SANG * 0.6, coulures(p, ce, r * 1.2, r * 6, g + 232) * 0.9)
    if o.get("voile"):
        v = o["voile"]
        k = lisser(n[:, 1] * 0.45 + bruit(p, 2.6, g + 240, 5), 0.52, 0.80) * v[1]
        c = meler(c, couleur(v[0]) * (0.75 + 0.5 * bruit(p, 16, g + 241, 2))[:, None], k)
    if case == "habit":
        t = trous_habit(p, o)
        c = meler(c, c * 0.30, lisser(t, -0.045, 0.0))
        a = np.where(t > 0, 0.0, a)
    bloc = np.zeros((c0, c0, 4), np.float32)
    bloc[..., :3] = c.mean(0); bloc[..., 3] = 1
    bloc[vu, :3] = np.clip(c, 0, 1); bloc[vu, 3] = a
    atlas[y0:y0 + c0, x0:x0 + c0] = bloc
    if "normal" in mat: norm[y0:y0 + c0, x0:x0 + c0] = image(mat["normal"], c0)[..., :3]


def matieres(atlas, norm, o):
    """Les petites cases : chair, os, dents, œil, métal, boyaux, algues, pustules, glace."""
    g = o.get("graine", 1)
    Y, X = np.mgrid[0:340, 0:340] / 340.0
    p = np.stack([X, Y, X * 0], -1).reshape(-1, 3)
    def mettre(case, c, a=None, h=None):
        x, y, t = CASES[case]
        b = np.ones((340, 340, 4), np.float32); b[..., :3] = np.clip(c, 0, 1).reshape(340, 340, 3)
        if a is not None: b[..., 3] = a.reshape(340, 340)
        petit = lambda i: np.stack([np.asarray(Image.fromarray(i[..., k]).resize((t, t), Image.BILINEAR)) for k in range(i.shape[2])], -1)
        atlas[y:y + t, x:x + t] = petit(b)
        if h is not None: norm[y:y + t, x:x + t] = petit(relief(h.reshape(340, 340), np.ones((340, 340), bool), 3).astype(np.float32))
    f = bruit(p * [1, 0.2, 1], 34, 1, 3); t = bruit(p, 9, 2, 4)
    mettre("chair", CHAIR * (0.25 + 1.2 * f)[:, None] * (0.6 + 0.7 * t)[:, None], h=f * 2)
    c = meler(OS_C * (0.65 + 0.5 * t)[:, None], CROUTE, lisser(bruit(p, 6, 5, 4), 0.5, 0.68) * 0.85)
    mettre("os", c, h=t)
    d = meler(couleur("8f7c52") * (0.75 + 0.4 * f)[:, None], couleur("3a2412"), lisser(bruit(p, 7, 6, 3), 0.45, 0.7) * 0.8)
    d = meler(d, couleur("4a0d0a"), lisser(p[:, 1], 0.55, 0.85) * 0.9)          # la gencive, en bas de la case
    mettre("dents", d)
    metal = couleur(o.get("metal", "3b3f42")) * (0.65 + 0.6 * bruit(p * [1, 0.1, 1], 60, 7, 2))[:, None]
    metal = meler(metal, couleur("4a2a16"), lisser(bruit(p, 5, 8, 5), 0.48, 0.66) * o.get("rouille", 0.8))
    metal = meler(metal, SANG * 0.7, lisser(bruit(p, 3, 9, 5), 0.58, 0.66) * 0.9)
    mettre("metal", metal, h=t)
    mettre("tuyau", meler(couleur("8a4a42") * (0.6 + 0.7 * t)[:, None], SANG, lisser(bruit(p, 8, 10, 3), 0.42, 0.62)), h=t * 2)
    brins = lisser(bruit(p * [1, 0.06, 1], 26, 11, 2), 0.40, 0.5) * (p[:, 1] < 0.55 + 0.45 * bruit(p * [1, 0, 1], 30, 12))
    mettre("algue", couleur("26331a") * (0.4 + 1.1 * f)[:, None], (brins > 0.25) * 1.0)
    r = np.hypot(X - .5, Y - .5).reshape(-1) * 2
    mettre("pustule", meler(couleur("a39a5c") * (0.75 + 0.35 * t)[:, None], couleur("4a1f18"), lisser(r + 0.3 * (t - 0.5), 0.25, 0.75)))
    mettre("glace", couleur("9fc3d8") * (0.7 + 0.45 * t)[:, None], h=t * 2)
    # L'œil : photo de MakeHuman, voilée de blanc et injectée de sang
    x, y, t = CASES["oeil"]
    oe = image("eyes_" + o.get("oeil", "brown") + ".png", t)
    b = np.ones((t, t, 4), np.float32); b[..., :3] = oe[..., :3]
    if o.get("mort", 0):
        q = np.stack(list(np.mgrid[0:t, 0:t] / t) + [np.zeros((t, t))], -1).reshape(-1, 3)
        l = (oe[..., :3] @ np.array([0.3, 0.55, 0.15], np.float32)).reshape(-1)
        c = meler((0.35 + 0.65 * l)[:, None] * couleur(o.get("voile_oeil", "cfd2c4")), couleur("6e120c"), lisser(1 - np.abs(bruit(q, 9, 13, 3) - 0.5) * 2, 0.86, 0.97) * 0.75)
        b[..., :3] = c.reshape(t, t, 3)
    atlas[y:y + t, x:x + t] = b


# ============================================================ Pièces faites main

class Pieces:
    """Accumule des morceaux rigides ou tubulaires, en mètres, attachés à un os."""
    def __init__(s): s.p, s.n, s.uv, s.os, s.tri = [], [], [], [], []

    def _ajouter(s, p, n, uv, tri, os, case):
        d = sum(len(x) for x in s.p)
        s.p.append(p); s.n.append(n); s.uv.append(dans_case(uv, case)); s.tri.append(np.array(tri) + d)
        s.os += [NUM[os]] * len(p) if isinstance(os, str) else list(os)

    def tube(s, pts, rayons, case, os, cotes=7, rep=1.0):
        """Tube le long de points, fermé en pointe si le rayon finit à 0."""
        pts = np.array(pts, float); k = len(pts); P, N, U, Tr = [], [], [], []
        ref = np.array([0.31, 0.2, 0.93])
        for i in range(k):
            d = pts[min(i + 1, k - 1)] - pts[max(i - 1, 0)]; d /= np.linalg.norm(d)
            a = np.cross(d, ref); a /= np.linalg.norm(a); b = np.cross(d, a)
            for j in range(cotes + 1):
                t = j / cotes * 2 * np.pi; v = a * np.cos(t) + b * np.sin(t)
                P.append(pts[i] + v * rayons[i]); N.append(v); U.append([j / cotes, (i / (k - 1) * rep) % 1.0001])
        for i in range(k - 1):
            for j in range(cotes):
                q = i * (cotes + 1) + j
                Tr += [[q, q + 1, q + cotes + 1], [q + 1, q + cotes + 2, q + cotes + 1]]
        s._ajouter(np.array(P), np.array(N), np.array(U), _orienter(np.array(P), np.array(N), Tr), os, case)

    def boule(s, c, r, case, os, nu=10, nv=6, axe=None):
        P, N, U, Tr = [], [], [], []
        r = np.ones(3) * r
        for i in range(nv + 1):
            for j in range(nu + 1):
                a, b = i / nv * np.pi, j / nu * 2 * np.pi
                v = np.array([np.sin(a) * np.cos(b), np.cos(a), np.sin(a) * np.sin(b)])
                P.append(c + v * r); N.append(v / r / np.linalg.norm(v / r))
                U.append([0.5 + 0.5 * v[0] * np.sin(a / 2), 0.5 + 0.5 * v[2] * np.sin(a / 2)] if case == "pustule" else [j / nu, i / nv])
        for i in range(nv):
            for j in range(nu):
                q = i * (nu + 1) + j
                Tr += [[q, q + 1, q + nu + 1], [q + 1, q + nu + 2, q + nu + 1]]
        s._ajouter(np.array(P), np.array(N), np.array(U), _orienter(np.array(P), np.array(N), Tr), os, case)

    def dome(s, c, r, case, os, bas=0.62, nu=18, nv=8):
        """Coque de casque : le haut d'une boule, un peu plus basse sur la nuque, avec son rebord."""
        P, N, U, Tr, bord = [], [], [], [], []
        r = np.array(r)
        for i in range(nv + 1):
            for j in range(nu + 1):
                b = j / nu * 2 * np.pi; a = i / nv * np.pi * (bas - 0.10 * np.sin(b))
                v = np.array([np.sin(a) * np.cos(b), np.cos(a), np.sin(a) * np.sin(b)])
                P.append(c + v * r); N.append(v / r / np.linalg.norm(v / r)); U.append([0.5 + 0.48 * v[0], 0.5 + 0.48 * v[2]])
                if i == nv: bord.append(c + v * r * 1.01)
        for i in range(nv):
            for j in range(nu):
                q = i * (nu + 1) + j
                Tr += [[q, q + 1, q + nu + 1], [q + 1, q + nu + 2, q + nu + 1]]
        s._ajouter(np.array(P), np.array(N), np.array(U), _orienter(np.array(P), np.array(N), Tr), os, case)
        s.tube(bord, [0.007] * len(bord), case, os, 6)

    def dent(s, base, vers, dehors, large, epais, haut, os, pointe):
        """Un bloc effilé : quatre coins à la gencive, quatre au bout."""
        x = np.cross(vers, dehors); x /= np.linalg.norm(x)
        P, N, U, Tr = [], [], [], []
        b = [base + x * large * i + dehors * epais * j for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        h = [base + vers * haut + x * large * i * pointe + dehors * epais * j * 0.45 for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        for i in range(4):
            j = (i + 1) % 4
            q = [b[i], b[j], h[j], h[i]]; n = np.cross(q[1] - q[0], q[3] - q[0]); n /= np.linalg.norm(n)
            if n @ (sum(q) / 4 - (base + vers * haut / 2)) < 0: n = -n
            d = len(P); P += q; N += [n] * 4; U += [[0.1, 0.1], [0.9, 0.1], [0.8, 0.95], [0.2, 0.95]]; Tr += [[d, d + 1, d + 2], [d, d + 2, d + 3]]
        d = len(P); P += h; N += [vers] * 4; U += [[0.4, 0.9]] * 4; Tr += [[d, d + 1, d + 2], [d, d + 2, d + 3]]
        s._ajouter(np.array(P), np.array(N), np.array(U), _orienter(np.array(P), np.array(N), Tr), os, "dents")

    def lame(s, pts, large, case, os, cote):
        """Ruban plat à deux faces : algues, lambeaux."""
        P, N, U, Tr = [], [], [], []
        pts = np.array(pts, float); cote = np.array(cote, float)
        for i, q in enumerate(pts):
            for k in (-1, 1):
                P.append(q + cote * large * k); N.append(np.cross(cote, [0, 1, 0])); U.append([(k + 1) / 2, 1 - i / (len(pts) - 1)])
        for i in range(len(pts) - 1): Tr += [[2 * i, 2 * i + 1, 2 * i + 2], [2 * i + 1, 2 * i + 3, 2 * i + 2]]
        s._ajouter(np.array(P), np.array(N), np.array(U), Tr + [t[::-1] for t in Tr], os, case)


def _orienter(P, N, Tr):
    """Godot : les faces visibles tournent dans le sens des aiguilles d'une montre."""
    Tr = np.array(Tr)
    n = np.cross(P[Tr[:, 1]] - P[Tr[:, 0]], P[Tr[:, 2]] - P[Tr[:, 0]])
    m = (n * N[Tr].sum(1)).sum(1) > 0
    Tr[m] = Tr[m][:, ::-1]
    return Tr


# ============================================================ Tout assembler

def article(genre, ident):
    return next(x for x in CATALOGUE[genre] if x["id"] == ident)


def fabriquer(nom, o, sortie):
    plaies = [(np.array(c, float), r, p) for c, r, p in o.get("plaies", ())]
    P = decrocher(morphologie(**o), o.get("machoire", 0.0))
    P = creuser(P, o.get("orbites", 0), o.get("joues", 0), o.get("cotes", 0), plaies, o.get("nez", 0))
    if "sculpter" in o: P = o["sculpter"](P)
    attaches, longueurs, W, J = poser_squelette(P)
    for k, v in o.get("longueurs", {}).items():
        for c in ((".L", ".R") if k + ".L" in longueurs else ("",)): longueurs[k + c] = longueurs.get(k + c, 1.0) * v
    sommets = []       # (P, N, uv, W, triangles)
    def ajouter(P_, F, uvs, W_, n=None):
        """F, uvs : quatre coins par face. Fusionne les coins identiques."""
        n = normales(P_, F) if n is None else n
        cle = np.concatenate([F.reshape(-1, 1), np.round(uvs.reshape(-1, 2) * 65536).astype(np.int64)], 1)
        u, prem, inv = np.unique(cle, axis=0, return_index=True, return_inverse=True)
        i = F.reshape(-1)[prem]; inv = inv.reshape(-1, 4)
        t = np.concatenate([inv[:, [0, 2, 1]], inv[:, [0, 3, 2]]])
        t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]
        sommets.append((P_[i] * E, n[i], uvs.reshape(-1, 2)[prem], W_[i], t))
    garde = PEAU.copy(); PC = P.copy()
    n0 = normales(P, FACES)
    coupe = o.get("coupe")                        # membres arrachés : (fonction qui dit ce qui reste)
    if coupe: garde &= coupe(NEUTRE)[FACES].all(1)
    # Habits
    pieces = []
    if o.get("habit"): pieces.append((article("outfits", o["habit"]), "habit"))
    if o.get("chaussures"): pieces.append((article("shoes", o["chaussures"]), "chaussures"))
    cache = np.zeros(len(P), bool)
    for item, case in pieces:
        S, (ref, w), F, U, uv, sup, _ = ajuster(item["file"], P)
        S0 = ajuster(item["file"], NEUTRE)[0]
        if o.get("garder") and case == "habit":   # ne garder que le haut ou le bas d'un ensemble
            ok = (S0[:, 1] > 0.75) if o["garder"] == "haut" else _bas_seul(S0, F)
            F, U = F[ok[F].all(1)], U[ok[F].all(1)]
            sup = sup[(NEUTRE[sup, 1] < 1.0) & (np.abs(NEUTRE[sup, 0]) < 2.4)] if o["garder"] == "bas" else sup[NEUTRE[sup, 1] > 0.75]
        if coupe:
            ok = coupe(S0); F, U = F[ok[F].any(1)], U[ok[F].any(1)]
        t = trous_habit(S0, o) if case == "habit" else np.full(len(S), -1.0)
        if case == "habit":                       # faces entièrement dans un trou : inutiles
            ok = ~(t[F] > 0.12).all(1); F, U = F[ok], U[ok]
        s = np.zeros(len(P), bool); s[sup[sup < len(P)]] = True
        visible = trous_habit(NEUTRE, o) > -0.07 if case == "habit" else np.zeros(len(P), bool)
        cache |= s & ~visible
        PC[s] -= n0[s] * 0.07                     # la peau sous le tissu se retire un peu
        wp = np.einsum("ij,ijk->ik", w, W[ref])
        ajouter(S, F, dans_case(uv[U].reshape(-1, 2), case).reshape(-1, 4, 2), wp)
    garde &= ~cache[FACES].all(1)
    fu = UV[FUV]; fu = np.stack([fu[..., 0], 1 - fu[..., 1]], -1)
    ajouter(PC, FACES[garde], fu[garde], W, n0)
    # Yeux
    S, (ref, w), F, U, uv, _, _ = ajuster("proxies/eyes_low-poly.pack", P)
    S = S - [0, 0, 0.03 * o.get("orbites", 0)]
    ajouter(S, F, dans_case(uv[U].reshape(-1, 2), "oeil").reshape(-1, 4, 2), np.einsum("ij,ijk->ik", w, W[ref]))
    atlas = np.zeros((T, T, 4), np.float32); atlas[..., 3] = 1
    norm = np.zeros((T, T, 3), np.float32); norm[...] = [0.5, 0.5, 1]
    if o.get("cheveux"):
        item = article("hair", o["cheveux"])
        S, (ref, w), F, U, uv, _, _ = ajuster(item["file"], P)
        ajouter(S, F, dans_case(uv[U].reshape(-1, 2), "cheveux").reshape(-1, 4, 2), np.einsum("ij,ijk->ik", w, W[ref]))
        x, y, c = CASES["cheveux"]
        im = image(item["material"]["diffuse"], c)
        q = np.stack(list(np.mgrid[0:c, 0:c] / c) + [np.zeros((c, c))], -1).reshape(-1, 3)
        rare = bruit(q * [1.0, 3.5, 1], 9, 300, 3).reshape(c, c)
        l = im[..., :3] @ np.array([0.3, 0.55, 0.15], np.float32)
        l = l / max(l[im[..., 3] > 0.5].mean(), 0.02)
        im[..., :3] = (np.clip(0.25 + 0.75 * l, 0, 1.8)[..., None] * couleur(o.get("couleurs", {}).get("cheveux", "1a1512")))
        im[..., 3] *= rare > o.get("chauve", 0.0)
        atlas[y:y + c, x:x + c] = np.clip(im, 0, 1)
    matieres(atlas, norm, o)
    for item, case in pieces: peindre_habit(atlas, norm, o, item, case)
    for masque, ep, case, mailles in o.get("coques", ()):      # plaques et casque : le corps lui-même, un peu plus large
        F = FACES[PEAU]; F = F[masque(NEUTRE)[F].all(1)]
        lisse = n0.copy()
        for _ in range(6):
            m = np.zeros_like(lisse); np.add.at(m, F.reshape(-1), np.repeat(lisse[F].mean(1), 4, 0)); lisse = m / np.maximum(np.linalg.norm(m, axis=1, keepdims=True), 1e-9)
        S = P + lisse * ep
        u = np.stack([NEUTRE[:, 0] * mailles + 0.5, NEUTRE[:, 1] * mailles], 1)[F]
        u = u - np.floor(u.min(1, keepdims=True)); u = np.where(u > 1, 2 - u, u)
        ajouter(S, F, dans_case(u.reshape(-1, 2), case).reshape(-1, 4, 2), W)
    pc = Pieces()
    if o.get("trous"): pc.boule((P[FACES[PEAU]].mean(1)[np.argmin(np.linalg.norm(NEUTRE[FACES[PEAU]].mean(1) - [0, 6.45, 1.45], axis=1))] + [0, -0.05, -0.75]) * E, [0.026, 0.030, 0.045], "chair", "Head")
    dentition(pc, P, o)
    if "pieces" in o: o["pieces"](pc, P * E, n0, J)
    if pc.p:
        w = np.zeros((len(pc.os), len(OS)), np.float32); w[np.arange(len(pc.os)), pc.os] = 1
        sommets.append((np.concatenate(pc.p), np.concatenate(pc.n), np.concatenate(pc.uv), w, np.concatenate(pc.tri)))
    peau, npeau = peindre_peau(o, plaies)
    # Écriture
    d = 0; tri = []
    for s in sommets: tri.append(s[4] + d); d += len(s[0])
    pos, nor, uvs, w = (np.concatenate([s[k] for s in sommets]) for k in range(4))
    q = np.argsort(-w, 1)[:, :4]; pw = np.take_along_axis(w, q, 1); pw /= pw.sum(1, keepdims=True)
    tri = np.concatenate(tri)
    os.makedirs(sortie, exist_ok=True)
    with open("%s/%s.bin" % (sortie, nom), "wb") as f:
        f.write(struct.pack("<II", len(pos), tri.size))
        for a, t in ((pos, "<f4"), (nor, "<f4"), (uvs, "<f4"), (q, "<i4"), (pw, "<f4"), (tri, "<i4")): f.write(a.astype(t).tobytes())
    json.dump({"os": OS, "attaches": attaches[:, :3].reshape(len(OS), 12).tolist(), "longueurs": {k: round(float(v), 4) for k, v in longueurs.items()}},
              open("%s/%s.json" % (sortie, nom), "w"))
    def img(a, n, t, **k): 
        if a.shape[2] == 4 and a[..., 3].min() > 0.5: a = a[..., :3]      # sans trou, l'image pèse moitié moins en mémoire
        i = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
        (i if t == T else i.resize((t, t), Image.LANCZOS)).save("%s/%s_%s.webp" % (sortie, nom, n), quality=82, **k)
    img(peau, "peau", T); img(atlas, "habits", T); img(npeau, "peau_n", 1024); img(norm, "habits_n", 1024)
    print(nom, len(pos), "sommets", len(tri), "triangles, hauteur %.2f" % (pos[:, 1].max() - pos[:, 1].min()), flush=True)


def _bas_seul(S0, F):
    """Les sommets du pantalon : les morceaux reliés qui descendent sous le genou ou la cuisse."""
    p = np.arange(len(S0))
    for _ in range(200):
        a = p.copy()
        m = a[F].min(1)
        for k in range(4): np.minimum.at(a, F[:, k], m)
        a = a[a]
        if (a == p).all(): break
        p = a
    r = np.zeros(len(S0), bool)
    for c in np.unique(p):
        s = p == c
        r[s] = S0[s, 1].min() < -1.5
    return r


def dentition(pc, P, o):
    """Deux rangées de dents abîmées ; celles du bas suivent la mâchoire."""
    if not o.get("dents", 0): return
    al = np.random.default_rng(o.get("graine", 1))
    S, _, F, _, _, _, m = ajuster("proxies/teeth_teeth_base.pack", P)
    S0 = ajuster("proxies/teeth_teeth_base.pack", morphologie(**{**o, "cibles": {k: v for k, v in o.get("cibles", {}).items() if "mouth-open" not in k and "jaw-drop" not in k}}))[0]
    y0 = np.median(S0[:, 1])
    for haut in (True, False):
        z = S[(S0[:, 1] > y0) == haut] * E
        c = z.mean(0); larg = np.percentile(np.abs(z[:, 0]), 92); av = np.percentile(z[:, 2], 97); ar = np.percentile(z[:, 2], 10)
        yb = np.percentile(z[:, 1], 35 if haut else 65)
        k = 12
        for i in range(k):
            if al.random() < o.get("dents_tombees", 0.12): continue
            a = (i + 0.5) / k * np.pi
            b = np.array([-np.cos(a) * larg * 0.9, yb, ar + np.sin(a) ** 0.8 * (av - ar) - 0.0045])
            deh = np.array([-np.cos(a) * (av - ar), 0, np.sin(a) * larg]); deh /= np.linalg.norm(deh)
            v = np.array([al.normal(0, 0.12), -1.0 if haut else 1.0, al.normal(0, 0.10)]); v /= np.linalg.norm(v)
            pc.dent(b - v * 0.006, v, deh, 0.0036, 0.0028, (0.010 + 0.005 * al.random()) * o["dents"], "Head", al.uniform(0.15, 0.85) if o["dents"] > 1 else al.uniform(0.6, 1.0))


if __name__ == "__main__":
    from corps_catalogue import CORPS
    voulus = sys.argv[2:] or list(CORPS)
    for n in voulus: fabriquer(n, CORPS[n], sys.argv[1])
