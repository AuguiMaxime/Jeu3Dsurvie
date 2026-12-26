#!/usr/bin/env python3
"""Donne le squelette et les animations du loup de Quaternius à des modèles d'animaux qui n'en ont pas.

    python3 -I tools/greffe_animaux.py <files/converted du dépôt oosawak/cc0-monsters> <public/glb/animals_pack du dépôt trebeljahr/quaternius-showcase>

Écrit assets/models/animaux/{tigre,puma,panthere,ours,ours_blanc,sanglier}.glb, et reprend du pack animé de Quaternius
{renard,cheval,cheval_blanc,ane,vache,taureau,alpaga}.glb. À ne relancer que pour changer un modèle.
Le corps est rapproché de celui du loup par des repères (museau, épaules, pattes...) placés à la main : les os vont
à l'endroit correspondant du nouveau corps, et chaque sommet suit les mêmes os que l'endroit correspondant du loup.
Demande numpy, scipy, trimesh, networkx et pillow.
"""
import io
import json
import struct
import sys
from pathlib import Path

import numpy as np
import trimesh
from PIL import Image, ImageDraw
from scipy.interpolate import RBFInterpolator
from scipy.spatial import cKDTree

ANIMAUX = Path(__file__).resolve().parent.parent / "assets/models/animaux"
TYPES = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
TAILLES = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
IMAGES_PAR_SECONDE = 24

# Repères (x à gauche, y en haut, z devant). Ceux dont x n'est pas nul existent des deux côtés.
LOUP = {"museau": (0, .27, 1.0), "menton": (0, .18, .93), "crane": (0, .38, .80), "gorge": (0, .05, .66), "nuque": (0, .33, .57),
        "poitrail": (0, -.03, .50), "dos": (0, .30, .15), "ventre": (0, -.02, .10), "croupe": (0, .33, -.08), "fesses": (0, .13, -.32),
        "queue": (0, .24, -.35), "queue2": (0, .20, -.66), "queue3": (0, .28, -1.0), "flanc": (.14, .15, .15),
        "epaule": (.118, .046, .4175), "coude": (.118, -.08, .36), "genou": (.118, -.25, .41), "poignet": (.118, -.40, .455),
        "talon": (.118, -.483, .44), "doigts": (.118, -.46, .56),
        "hanche": (.123, .155, -.14), "cuisse": (.123, 0, -.055), "jarret": (.123, -.185, -.37), "cheville": (.123, -.405, -.29),
        "talon2": (.123, -.483, -.29), "doigts2": (.123, -.46, -.19)}
FELIN = {"museau": (0, 2.1, 2.9), "menton": (0, 1.8, 2.7), "crane": (0, 3.1, 2.15), "gorge": (0, 2.05, 2.0), "nuque": (0, 3.05, 1.5),
         "poitrail": (0, 1.5, 1.15), "dos": (0, 3.08, -.4), "ventre": (0, 1.2, -.4), "croupe": (0, 3.22, -1.6), "fesses": (0, 2.3, -2.75),
         "queue": (0, 2.75, -2.85), "queue2": (0, 1.6, -3.3), "queue3": (0, .52, -4.2), "flanc": (.55, 2.3, -.4),
         "epaule": (.42, 2.0, .65), "coude": (.40, 1.4, .15), "genou": (.38, 1.0, .45), "poignet": (.30, .32, .45),
         "talon": (.30, 0, .55), "doigts": (.31, .12, .95),
         "hanche": (.38, 2.45, -2.05), "cuisse": (.40, 1.7, -1.6), "jarret": (.33, .72, -2.65), "cheville": (.32, .28, -2.25),
         "talon2": (.32, 0, -2.1), "doigts2": (.33, .12, -1.78)}
OURS = {"museau": (0, .90, 2.36), "menton": (0, .80, 2.15), "crane": (0, 1.48, 1.85), "gorge": (0, .78, 1.6), "nuque": (0, 1.88, 1.25),
        "poitrail": (0, .92, 1.15), "dos": (0, 2.08, .25), "ventre": (0, .69, .2), "croupe": (0, 2.22, -.6), "fesses": (0, 1.3, -1.5),
        "queue": (0, 1.65, -1.45), "flanc": (.57, 1.4, .2),
        "epaule": (.52, 1.4, .80), "coude": (.52, 1.0, .45), "genou": (.50, .68, .80), "poignet": (.48, .25, .72),
        "talon": (.48, 0, .52), "doigts": (.48, .08, 1.18),
        "hanche": (.52, 1.40, -1.0), "cuisse": (.52, .95, -.70), "jarret": (.50, .55, -1.12), "cheville": (.48, .22, -1.05),
        "talon2": (.48, 0, -1.2), "doigts2": (.48, .08, -.58)}
COCHON = {"museau": (0, .03, 1.86), "menton": (0, -.20, 1.6), "crane": (0, .45, 1.15), "gorge": (0, -.45, 1.2), "nuque": (0, .52, .75),
          "poitrail": (0, -.65, .75), "dos": (0, .70, -.2), "ventre": (0, -.88, -.2), "croupe": (0, .62, -.85), "fesses": (0, -.1, -1.47),
          "queue": (0, .15, -1.42), "flanc": (.50, -.05, -.2),
          "epaule": (.30, -.50, .65), "coude": (.28, -.80, .45), "genou": (.27, -1.05, .62), "poignet": (.27, -1.33, .62),
          "talon": (.27, -1.47, .62), "doigts": (.27, -1.43, .78),
          "hanche": (.35, -.30, -1.05), "cuisse": (.30, -.65, -.85), "jarret": (.27, -1.0, -1.25), "cheville": (.27, -1.33, -1.17),
          "talon2": (.27, -1.47, -1.15), "doigts2": (.27, -1.43, -1.0)}

# Os que l'animation du loup mène à part (cinématique inverse) : ici, ils prolongent la patte
SUITE = {"IKFrontLeg.L": "FrontLowerLeg.L", "IKFrontLeg.R": "FrontLowerLeg.R", "IKBackLeg.L": "BackLowerLeg.L", "IKBackLeg.R": "BackLowerLeg.R"}


# --- Lecture ---
def lire(chemin):
    b = Path(chemin).read_bytes()
    n = struct.unpack("<I", b[12:16])[0]
    return json.loads(b[20:20 + n]), b[28 + n:]


def valeurs(g, bin_, i):
    a = g["accessors"][i]
    v = g["bufferViews"][a["bufferView"]]
    k = TAILLES[a["type"]]
    t = np.dtype(TYPES[a["componentType"]])
    debut = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    pas = v.get("byteStride", 0) or t.itemsize * k
    return np.stack([np.frombuffer(bin_, t, k, debut + j * pas) for j in range(a["count"])])


def rotation(q):
    x, y, z, w = np.moveaxis(np.asarray(q, float), -1, 0)
    return np.stack([np.stack([1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], -1),
                     np.stack([2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], -1),
                     np.stack([2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)], -1)], -2)


def quaternion(m):
    u, _, v = np.linalg.svd(m)
    q = trimesh.transformations.quaternion_from_matrix(u @ v)
    return np.array([q[1], q[2], q[3], q[0]])


def noeud(n):
    m = np.eye(4)
    m[:3, :3] = rotation(n.get("rotation", [0, 0, 0, 1])) * np.array(n.get("scale", [1, 1, 1]))
    m[:3, 3] = n.get("translation", [0, 0, 0])
    return m


def maille(chemin):
    """Sommets et triangles d'un modèle, chaque triangle avec le rang de sa matière."""
    g, bin_ = lire(chemin)
    parents = {c: i for i, n in enumerate(g["nodes"]) for c in n.get("children", [])}
    s, f, mat = [], [], []
    for i, n in enumerate(g["nodes"]):
        if "mesh" not in n:
            continue
        m = noeud(n)
        while i in parents:
            i = parents[i]
            m = noeud(g["nodes"][i]) @ m
        for p in g["meshes"][n["mesh"]]["primitives"]:
            v = valeurs(g, bin_, p["attributes"]["POSITION"]) @ m[:3, :3].T + m[:3, 3]
            t = valeurs(g, bin_, p["indices"]).reshape(-1, 3).astype(int)
            f.append(t + sum(map(len, s)))
            s.append(v)
            mat += [p.get("material", 0)] * len(t)
    return np.vstack(s), np.vstack(f), np.array(mat)


# --- Loup : squelette et animations ---
class Loup:
    def __init__(self):
        self.g, bin_ = lire(ANIMAUX / "wolf.glb")
        n = self.g["nodes"]
        peau = self.g["skins"][0]
        self.os = peau["joints"]
        self.noms = [n[j]["name"] for j in self.os]
        parents = {c: i for i, x in enumerate(n) for c in x.get("children", [])}
        self.parent = [self.os.index(parents[j]) if parents[j] in self.os else -1 for j in self.os]
        inverse = valeurs(self.g, bin_, peau["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
        self.repos = np.linalg.inv(inverse)
        self.repos[:, :3, :3] = [m / np.cbrt(np.linalg.det(m)) for m in self.repos[:, :3, :3]]
        p = self.g["meshes"][0]["primitives"]
        self.sommets = np.vstack([valeurs(self.g, bin_, x["attributes"]["POSITION"]) for x in p])
        rangs = np.vstack([valeurs(self.g, bin_, x["attributes"]["JOINTS_0"]) for x in p]).astype(int)
        poids = np.vstack([valeurs(self.g, bin_, x["attributes"]["WEIGHTS_0"]) for x in p])
        self.poids = np.zeros((len(self.sommets), len(self.os)))
        for k in range(4):
            self.poids[np.arange(len(rangs)), rangs[:, k]] += poids[:, k]
        self.ordre = sorted(range(len(self.os)), key=self._profondeur)
        # Le maillage a été recentré et agrandi : les mouvements sont ramenés à son échelle
        b = noeud(n[self.os[0]]) @ inverse[0]
        taille = np.cbrt(np.linalg.det(b[:3, :3]))
        self.clips = {}
        for a in self.g["animations"]:
            fin = max(valeurs(self.g, bin_, s["input"]).max() for s in a["samplers"])
            t = np.linspace(0, fin, max(int(round(fin * IMAGES_PAR_SECONDE)), 1) + 1)
            local = {j: [np.tile(n[j].get("translation", [0, 0, 0]), (len(t), 1)), np.tile(n[j].get("rotation", [0, 0, 0, 1]), (len(t), 1))] for j in self.os}
            for c in a["channels"]:
                quoi = {"translation": 0, "rotation": 1}.get(c["target"]["path"])
                if quoi is None or c["target"]["node"] not in local:
                    continue
                s = a["samplers"][c["sampler"]]
                cles, v = valeurs(self.g, bin_, s["input"])[:, 0], valeurs(self.g, bin_, s["output"]).astype(float)
                if quoi == 1:
                    for k in range(1, len(v)):
                        if v[k] @ v[k - 1] < 0:
                            v[k] = -v[k]
                r = np.stack([np.interp(t, cles, v[:, k]) for k in range(v.shape[1])], 1)
                local[c["target"]["node"]][quoi] = r / np.linalg.norm(r, axis=1, keepdims=True) if quoi else r
            monde = np.zeros((len(t), len(self.os), 4, 4))
            for k in self.ordre:
                m = np.tile(np.eye(4), (len(t), 1, 1))
                m[:, :3, 3], m[:, :3, :3] = local[self.os[k]][0], rotation(local[self.os[k]][1])
                monde[:, k] = m if self.parent[k] < 0 else monde[:, self.parent[k]] @ m
            monde[..., :3, 3] = (monde[..., :3, 3] - b[:3, 3]) / taille
            self.clips[a["name"]] = (t, monde)

    def _profondeur(self, k):
        # Une patte vient après l'os qu'elle prolonge
        if self.noms[k] in SUITE:
            return self._profondeur(self.noms.index(SUITE[self.noms[k]])) + 1
        return 0 if self.parent[k] < 0 else self._profondeur(self.parent[k]) + 1


# L'armature du loup a son haut en z et sa tête en -y
def vers_os(p):
    p = np.asarray(p, float)
    return np.stack([p[..., 0], -p[..., 2], p[..., 1]], -1)


def reperes(a, b):
    de, vers = [], []
    for k in b:
        for cote in ([1, -1] if b[k][0] else [1]):
            de.append(np.array(a[k]) * [cote, 1, 1])
            vers.append(np.array(b[k]) * [cote, 1, 1])
    return np.array(de), np.array(vers)


def plus_bas(monde, repos, sommets, poids):
    """Hauteur du point le plus bas du corps à chaque image."""
    s = np.c_[sommets, np.ones(len(sommets))]
    m = monde @ np.linalg.inv(repos)
    return np.stack([np.einsum("vj,jk,vk->v", poids, x[:, 2, :], s).min() for x in m])


def greffer(loup, s, points, queue=True):
    """Os du loup déplacés dans le corps « s », poids de chaque sommet et mouvements."""
    a, b = reperes(LOUP, points)
    k_taille = (points["epaule"][1] - points["talon"][1]) / (LOUP["epaule"][1] - LOUP["talon"][1])
    vers_loup = RBFInterpolator(b, a, kernel="linear", degree=1)
    du_loup = RBFInterpolator(a, b, kernel="linear", degree=1)
    # Poids : moyenne des sommets du loup les plus proches
    arbre = cKDTree(loup.sommets)
    d, i = arbre.query(vers_os(vers_loup(s)), 6)
    p = 1.0 / (d + 0.012) ** 2
    poids = np.einsum("vk,vkj->vj", p / p.sum(1, keepdims=True), loup.poids[i])
    noms = loup.noms
    if not queue:
        for k, n in enumerate(noms):
            if n.startswith("Tail"):
                poids[:, noms.index("Back")] += poids[:, k]
                poids[:, k] = 0
    # Une patte ne suit pas celle d'en face
    for k, n in enumerate(noms):
        if n.endswith((".L", ".R")):
            poids[(s[:, 0] * (1 if n.endswith(".L") else -1)) < -0.02 * np.ptp(s[:, 0]), k] = 0
    garder = np.sort(poids, 1)[:, -4][:, None]
    poids[poids < garder] = 0
    poids /= poids.sum(1, keepdims=True)
    # Os
    repos = loup.repos.copy()
    o = repos[:, :3, 3]
    repos[:, :3, 3] = vers_os(du_loup(np.stack([o[:, 0], o[:, 2], -o[:, 1]], -1)))
    corps = vers_os(s)
    clips = {}
    sol, sol_loup = corps[:, 2].min(), loup.sommets[:, 2].min()
    for nom, (t, m) in loup.clips.items():
        n = np.zeros_like(m)
        n[..., 3, 3] = 1
        tourne = m[:, :, :3, :3] @ loup.repos[:, :3, :3].transpose(0, 2, 1)
        for k in loup.ordre:
            n[:, k, :3, :3] = tourne[:, k] @ repos[k, :3, :3]
            pere = noms.index(SUITE[noms[k]]) if noms[k] in SUITE else loup.parent[k]
            if pere < 0:
                n[:, k, :3, 3] = repos[k, :3, 3] + k_taille * (m[:, k, :3, 3] - loup.repos[k, :3, 3])
                continue
            reste = m[:, k, :3, 3] - m[:, pere, :3, 3] - np.einsum("tij,j->ti", tourne[:, pere], loup.repos[k, :3, 3] - loup.repos[pere, :3, 3])
            n[:, k, :3, 3] = n[:, pere, :3, 3] + np.einsum("tij,j->ti", tourne[:, pere], repos[k, :3, 3] - repos[pere, :3, 3]) + k_taille * reste
        # Aussi près du sol que le loup au même instant
        ecart = (plus_bas(m, loup.repos, loup.sommets, loup.poids) - sol_loup) * k_taille - (plus_bas(n, repos, corps, poids) - sol)
        n[:, :, 2, 3] += ecart[:, None]
        clips[nom] = (t, n)
    return repos, poids, clips


# --- Écriture ---
class Glb:
    def __init__(self):
        self.bin = bytearray()
        self.g = {"asset": {"version": "2.0", "generator": "greffe_animaux.py"}, "scene": 0, "accessors": [], "bufferViews": []}

    def bloc(self, donnees):
        while len(self.bin) % 4:
            self.bin += b"\0"
        self.g["bufferViews"].append({"buffer": 0, "byteOffset": len(self.bin), "byteLength": len(donnees)})
        self.bin += donnees
        return len(self.g["bufferViews"]) - 1

    def acc(self, a, genre, code=5126, bornes=False):
        a = np.ascontiguousarray(a, TYPES[code])
        x = {"bufferView": self.bloc(a.tobytes()), "componentType": code, "count": len(a), "type": genre}
        if bornes:
            x["min"], x["max"] = np.atleast_1d(a.min(0)).tolist(), np.atleast_1d(a.max(0)).tolist()
        self.g["accessors"].append(x)
        return len(self.g["accessors"]) - 1

    def ecrire(self, chemin):
        while len(self.bin) % 4:
            self.bin += b"\0"
        self.g["buffers"] = [{"byteLength": len(self.bin)}]
        j = json.dumps(self.g, separators=(",", ":")).encode()
        j += b" " * (-len(j) % 4)
        Path(chemin).write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(j) + len(self.bin)) + struct.pack("<I4s", len(j), b"JSON") + j
                                 + struct.pack("<I4s", len(self.bin), b"BIN\0") + bytes(self.bin))


def exporter(loup, nom, s, f, matiere, matieres, points, queue=True, image=None, cadre=None):
    s = s * (2.0 / np.ptp(s[:, 2]))        # deux unités de long, comme les autres animaux
    e = 2.0 / PORTEES[id(points)]
    # Pattes au sol, corps au-dessus de l'origine
    decale = np.array([0, -s[:, 1].min(), .1 - e * (points["epaule"][2] + points["hanche"][2]) / 2])
    s = s + decale
    points = {k: tuple(np.array(v) * e + decale) for k, v in points.items()}
    if cadre:
        cadre = [cadre[0] * e + decale[2], cadre[1] * e + decale[2], cadre[2] * e + decale[1], cadre[3] * e + decale[1]]
    repos, poids, clips = greffer(loup, s, points, queue)
    w = Glb()
    n_os = len(loup.os)
    noeuds = [{"name": nom.capitalize(), "children": [1, 2 + n_os]}, {"name": "AnimalArmature", "rotation": [-0.70710678, 0, 0, 0.70710678], "children": []}]
    for k in range(n_os):
        m = repos[k] if loup.parent[k] < 0 else np.linalg.inv(repos[loup.parent[k]]) @ repos[k]
        noeuds.append({"name": loup.noms[k], "translation": m[:3, 3].tolist(), "rotation": quaternion(m[:3, :3]).tolist()})
    for k in range(n_os):
        noeuds[1 if loup.parent[k] < 0 else 2 + loup.parent[k]].setdefault("children", []).append(2 + k)
    noeuds.append({"name": nom, "mesh": 0, "skin": 0})
    # Facettes nettes, comme les modèles de Quaternius
    primitives = []
    for i, (n, couleur) in enumerate(matieres):
        t = f[matiere == i]
        if not len(t):
            continue
        p = s[t].reshape(-1, 3)
        nor = np.cross(s[t[:, 1]] - s[t[:, 0]], s[t[:, 2]] - s[t[:, 0]])
        nor /= np.maximum(np.linalg.norm(nor, axis=1, keepdims=True), 1e-9)
        q = poids[t].reshape(-1, n_os)
        rangs = np.argsort(-q, 1)[:, :4]
        v = np.take_along_axis(q, rangs, 1)
        rangs[v == 0] = 0
        att = {"POSITION": w.acc(vers_os(p), "VEC3", bornes=True), "NORMAL": w.acc(vers_os(np.repeat(nor, 3, 0)), "VEC3"),
               "JOINTS_0": w.acc(rangs, "VEC4", 5121), "WEIGHTS_0": w.acc(v / v.sum(1, keepdims=True), "VEC4")}
        if couleur is None:
            att["TEXCOORD_0"] = w.acc(np.stack([(p[:, 2] - cadre[0]) / (cadre[1] - cadre[0]), 1 - (p[:, 1] - cadre[2]) / (cadre[3] - cadre[2])], 1), "VEC2")
        primitives.append({"attributes": att, "indices": w.acc(np.arange(len(p)), "SCALAR", 5123), "material": len(primitives)})
        pbr = {"metallicFactor": 0, "roughnessFactor": 0.85 if n != "Yeux" else 0.3}
        pbr.update({"baseColorTexture": {"index": 0}} if couleur is None else {"baseColorFactor": [*couleur, 1]})
        w.g.setdefault("materials", []).append({"name": n, "pbrMetallicRoughness": pbr})
    if image:
        t = io.BytesIO()
        image.save(t, "PNG")
        w.g["images"] = [{"name": nom, "mimeType": "image/png", "bufferView": w.bloc(t.getvalue())}]
        w.g["samplers"] = [{"magFilter": 9729, "minFilter": 9987, "wrapS": 33071, "wrapT": 33071}]
        w.g["textures"] = [{"source": 0, "sampler": 0}]
    w.g["meshes"] = [{"name": nom, "primitives": primitives}]
    w.g["skins"] = [{"joints": list(range(2, 2 + n_os)), "skeleton": 1, "inverseBindMatrices": w.acc(np.linalg.inv(repos).transpose(0, 2, 1).reshape(-1, 16), "MAT4")}]
    w.g["nodes"], w.g["scenes"] = noeuds, [{"nodes": [0]}]
    w.g["animations"] = []
    for clip, (t, m) in clips.items():
        temps = w.acc(t[:, None], "SCALAR", bornes=True)
        a = {"name": clip, "samplers": [], "channels": []}
        for k in range(n_os):
            if loup.noms[k].startswith("Pole"):
                continue
            local = m[:, k] if loup.parent[k] < 0 else np.linalg.inv(m[:, loup.parent[k]]) @ m[:, k]
            q = np.array([quaternion(x) for x in local[:, :3, :3]])
            for j in range(1, len(q)):
                if q[j] @ q[j - 1] < 0:
                    q[j] = -q[j]
            for quoi, val, genre in [("rotation", q, "VEC4"), ("translation", local[:, :3, 3], "VEC3")]:
                fige = quoi == "translation" and np.ptp(val, 0).max() < 1e-4
                a["samplers"].append({"input": w.acc(t[:1, None], "SCALAR", bornes=True) if fige else temps, "output": w.acc(val[:1] if fige else val, genre)})
                a["channels"].append({"sampler": len(a["samplers"]) - 1, "target": {"node": 2 + k, "path": quoi}})
        w.g["animations"].append(a)
    w.ecrire(ANIMAUX / (nom + ".glb"))
    print(nom, len(f), "triangles,", (ANIMAUX / (nom + ".glb")).stat().st_size // 1000, "ko")


# --- Retouches ---
def lineaire(h):
    c = np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255
    return tuple(np.round(np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4), 4).tolist())


def boule(centre, rayon):
    m = trimesh.creation.icosphere(subdivisions=1, radius=1.0)
    return m.vertices * rayon + centre, m.faces


def corne(points, rayons, cotes=5):
    """Cône courbe le long de points : défense, croc."""
    s, f = [], []
    points = np.array(points, float)
    for i, p in enumerate(points):
        axe = points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]
        axe /= np.linalg.norm(axe)
        u = np.cross(axe, [0.3, 0.2, 1.0])
        u /= np.linalg.norm(u)
        v = np.cross(axe, u)
        s += [p + rayons[i] * (np.cos(a) * u + np.sin(a) * v) for a in np.arange(cotes) * 2 * np.pi / cotes]
    for i in range(len(points) - 1):
        for k in range(cotes):
            a, b = i * cotes + k, i * cotes + (k + 1) % cotes
            f += [[a, b, a + cotes], [b, b + cotes, a + cotes]]
    return np.array(s), np.array(f)


def ajouter(corps, morceau, rang):
    s, f, m = corps
    return np.vstack([s, morceau[0]]), np.vstack([f, np.asarray(morceau[1]) + len(s)]), np.r_[m, [rang] * len(morceau[1])]


def paire(corps, morceau, rang):
    s, f = np.asarray(morceau[0]), np.asarray(morceau[1])
    return ajouter(ajouter(corps, (s, f), rang), (s * [-1, 1, 1], f[:, ::-1]), rang)


def lisser(s, f):
    m = trimesh.Trimesh(s, f, process=True).subdivide_loop(1)
    return np.array(m.vertices), np.array(m.faces)


# Pelages dessinés de profil, sur les coordonnées du modèle (z devant, y en haut)
CADRE = (-4.35, 3.05, -0.1, 3.4)


def pelage(fond, ventre, dessin, noir_queue=True):
    larg, haut = 1024, 484
    im = Image.new("RGB", (larg, haut), fond)
    d = ImageDraw.Draw(im)

    def p(z, y):
        return ((z - CADRE[0]) / (CADRE[1] - CADRE[0]) * larg, (1 - (y - CADRE[2]) / (CADRE[3] - CADRE[2])) * haut)

    # Menton clair
    d.polygon([p(*x) for x in [(2.3, 2.08), (2.6, 2.3), (3.05, 2.2), (3.05, 1.5), (2.3, 1.5)]], fill=ventre)
    dessin(d, p)
    if noir_queue:
        d.polygon([p(*x) for x in [(-4.35, .9), (-3.9, .9), (-3.85, .2), (-4.35, .2)]], fill=NOIR)
    d.polygon([p(*x) for x in [(2.80, 2.18), (3.05, 2.18), (3.05, 1.99), (2.80, 2.02)]], fill=(92, 52, 48))
    return im


NOIR = (26, 21, 19)


def rayures(d, p):
    alea = np.random.default_rng(4)

    def bande(z, haut, bas, large, penche):
        n = 7
        y = np.linspace(haut, bas, n)
        x = z + penche * np.linspace(0, 1, n) ** 1.5 + alea.normal(0, .015, n)
        e = large * np.sin(np.linspace(.35, np.pi, n)) + .006
        d.polygon([p(a - b, c) for a, b, c in zip(x, e, y)] + [p(a + b, c) for a, b, c in zip(x[::-1], e[::-1], y[::-1])], fill=NOIR)

    for i, z in enumerate(np.arange(-2.55, 1.6, .27)):
        bande(z + alea.normal(0, .02), 3.35, 1.75 + alea.uniform(-.05, .45), .052, alea.uniform(-.12, .06))
        if i % 2:
            bande(z + .13, 2.5, 1.55 + alea.uniform(0, .3), .036, alea.uniform(-.1, .1))
    for y in (2.25, 1.95, 1.65, 1.35, 1.05):         # cuisses et pattes
        for z0, z1 in ((-2.85, -2.05), (.1, .5)):
            d.polygon([p(z0, y + .05), p(z1, y - .02), p(z0, y - .05)], fill=NOIR)
    for y in np.arange(.75, 2.6, .27):                # anneaux de la queue
        d.polygon([p(-3.7, y + .05), p(-3.02, y + .13), p(-3.02, y + .03), p(-3.7, y - .06)], fill=NOIR)
    for z, y in ((2.05, 2.95), (2.22, 2.97), (2.38, 2.92)):      # front et joues
        d.line([p(z, y + .2), p(z + .05, y - .15)], fill=NOIR, width=7)
    for y in (2.55, 2.38, 2.2):
        d.line([p(2.0, y), p(2.28, y - .05)], fill=NOIR, width=6)


def rien(_d, _p):
    pass


def taches(d, p):
    alea = np.random.default_rng(8)
    for z in np.arange(-3.0, 2.3, .23):
        for y in np.arange(.6, 3.3, .23):
            a, b, r = z + alea.normal(0, .045), y + alea.normal(0, .045), alea.uniform(.055, .085)
            if y < 1.5 or z > 1.6:
                r *= .55
            x0, y0 = p(a - r, b + r)
            x1, y1 = p(a + r, b - r)
            d.ellipse([x0, y0, x1, y1], fill=(12, 11, 13))


PORTEES = {}
QUATERNIUS = {"Fox": "renard", "Horse": "cheval", "Horse_White": "cheval_blanc", "Donkey": "ane", "Cow": "vache", "Bull": "taureau", "Alpaca": "alpaga"}


def reprendre(source, nom):
    """Le jeu attend les mouvements sans le nom de l'armature devant."""
    g, bin_ = lire(source)
    for a in g["animations"]:
        a["name"] = a["name"].split("|")[-1]
    w = Glb()
    w.g, w.bin = g, bytearray(bin_)
    w.ecrire(ANIMAUX / (nom + ".glb"))


def main(source):
    loup = Loup()
    # Félins : le tigre n'a que sa moitié gauche
    s, f, _ = maille(source / "tiger/tiger.glb")
    s[np.abs(s[:, 0]) < 2e-3, 0] = 0
    # Sans les cartes de moustaches et de poils, faites pour une texture transparente
    corps = max(trimesh.Trimesh(s, f, process=True).split(only_watertight=False), key=lambda m: len(m.faces))
    s, f = np.array(corps.vertices), np.array(corps.faces)
    s, f = lisser(np.vstack([s, s * [-1, 1, 1]]), np.vstack([f, f[:, ::-1] + len(s)]))
    # Dessous du corps, sans les pattes
    c, nor = s[f].mean(1), np.cross(s[f[:, 1]] - s[f[:, 0]], s[f[:, 2]] - s[f[:, 0]])
    nor /= np.maximum(np.linalg.norm(nor, axis=1, keepdims=True), 1e-9)
    dessous = np.where((nor[:, 1] < -.35) & (c[:, 1] > 1.15) & (c[:, 1] < 2.3) & (c[:, 2] > -1.7) & (c[:, 2] < 2.3) & (np.abs(c[:, 0]) < .36), 2, 0)
    oeil = boule(np.array([.30, 2.62, 2.47]), np.array([.05, .06, .07]))
    for nom, fond, ventre, dessin, iris in [("tigre", (206, 112, 38), (236, 224, 204), rayures, "e8b030"), ("puma", (176, 126, 82), (226, 208, 184), rien, "c8a040"),
                                             ("panthere", (30, 28, 33), (38, 35, 40), taches, "d8c020")]:
        v = s.copy()
        if nom != "tigre":          # plus fins, la tête plus petite
            v[:, 0] *= .88
        corps = paire((v, f, dessous), (oeil[0] * [1 if nom == "tigre" else .88, 1, 1], oeil[1]), 1)
        PORTEES[id(FELIN)] = np.ptp(corps[0][:, 2])
        exporter(loup, nom, *corps, [("Pelage", None), ("Yeux", lineaire(iris)), ("Ventre", tuple((np.array(lineaire("%02x%02x%02x" % ventre)))))], FELIN, image=pelage(fond, ventre, dessin, nom == "tigre"), cadre=CADRE)
    # Ours : le modèle regarde vers l'arrière
    s, f, _ = maille(source / "white-bear-low-poly/bear.glb")
    s = s * [-1, 1, -1]
    s, f = lisser(s, f)
    PORTEES[id(OURS)] = np.ptp(s[:, 2])
    c = s[f].mean(1)
    for nom, pelages in [("ours", ("4a2f1d", "8a6a48", "1c1512")), ("ours_blanc", ("ddd8ca", "efece2", "26221f"))]:
        m = np.zeros(len(f), int)
        m[(c[:, 2] > 2.0) & (c[:, 1] < 1.2)] = 1
        m[(c[:, 2] > 2.27) & (c[:, 1] > .86)] = 2
        corps = paire((s, f, m), boule(np.array([.20, 1.22, 2.02]), np.array([.045, .045, .045])), 3)
        exporter(loup, nom, *corps, [("Pelage", lineaire(pelages[0])), ("Museau", lineaire(pelages[1])), ("Truffe", lineaire(pelages[2])), ("Yeux", lineaire("0c0908"))], OURS, queue=False)
    # Sanglier : un cochon au garrot plus haut, à l'arrière-train plus étroit, avec crinière et défenses
    s, f, m = maille(source / "low-poly-3d-pig/pig.glb")
    g = np.exp(-((s[:, 2] - .45) / .55) ** 2)
    haut = np.clip(s[:, 1] + .2, 0, 1)
    s[:, 1] += .30 * g * haut
    s[:, 0] *= 1 - .22 * np.clip(-s[:, 2] - .3, 0, 1)
    s[:, 1] -= .16 * np.clip(-s[:, 2] - .5, 0, 1) * haut
    c = s[f].mean(1)
    m = np.where(m == 1, 1, m)
    m[(m == 0) & (c[:, 1] < -.95)] = 2                                  # bas des pattes sombre
    m[(m == 0) & (c[:, 2] > 1.35)] = 3
    corps = (s, f, m)
    crete = []
    for i, z in enumerate(np.linspace(1.12, -.75, 12)):                    # touffes de crinière
        y = np.interp(z, [-.9, -.2, .43, .75, 1.2], [.52, .70, .88, .72, .46])
        crete.append(corne([(0, y - .10, z), (0, y + .09 + .05 * np.sin(i * 1.7), z - .10), (0, y + .17 + .06 * np.sin(i * 1.7), z - .24)], [.10, .06, .008], 4))
    for t in crete:
        corps = ajouter(corps, t, 4)
    corps = paire(corps, corne([(.16, -.12, 1.52), (.25, -.08, 1.58), (.28, .06, 1.62), (.25, .17, 1.60)], [.045, .04, .028, .005]), 5)
    corps = paire(corps, boule(np.array([.25, .24, 1.27]), np.array([.035, .035, .035])), 6)
    PORTEES[id(COCHON)] = np.ptp(corps[0][:, 2])
    exporter(loup, "sanglier", *corps, [("Pelage", lineaire("4b3a2c")), ("Groin", lineaire("6e5348")), ("Pattes", lineaire("241c17")), ("Tete", lineaire("3d2f25")),
                                          ("Criniere", lineaire("1f1814")), ("Defenses", lineaire("e6dcc0")), ("Yeux", lineaire("0c0908"))], COCHON, queue=False)


if __name__ == "__main__":
    main(Path(sys.argv[1]))
    for original, nouveau in QUATERNIUS.items():
        reprendre(Path(sys.argv[2]) / (original + ".glb"), nouveau)
