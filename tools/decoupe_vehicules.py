#!/usr/bin/env python3
"""Sépare roues, guidon, pédalier, hélice et rotors des véhicules pour que le jeu puisse les faire tourner.

    python3 tools/decoupe_vehicules.py <dossier glb du paquet npm munim-maps-vehicles>

Écrit assets/models/vehicules/*.glb. À ne relancer que pour changer un modèle ou en ajouter un.
"""
import json
import struct
import sys
from pathlib import Path

import numpy as np

TYPES = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
TAILLES = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}

# Couleurs plus crues que les originaux, faits pour une carte : pneus noirs, vitres teintées (rouge, vert, bleu en linéaire)
COULEURS = {"tyre": (0.012, 0.012, 0.013), "trim": (0.018, 0.018, 0.02), "plastic": (0.022, 0.022, 0.024), "rubber": (0.015, 0.015, 0.016),
            "glass": (0.018, 0.026, 0.03), "leather": (0.05, 0.026, 0.015), "seat-base": (0.09, 0.055, 0.035), "engine-dark": (0.035, 0.035, 0.038),
            "blade": (0.03, 0.03, 0.033), "wood": (0.21, 0.12, 0.055), "frame": (0.03, 0.03, 0.035), "rim": (0.42, 0.43, 0.45), "chrome": (0.5, 0.51, 0.53),
            "headlight": (0.75, 0.73, 0.66), "white": (0.55, 0.55, 0.53), "plate": (0.55, 0.55, 0.5), "taillight": (0.35, 0.012, 0.012)}
RUGOSITE = {"glass": 0.12, "tyre": 0.95, "chrome": 0.35, "rim": 0.4, "paint": 0.42}


def deux_roues(rayon, y_ar, z_ar, y_av, z_av):
    return {"roue_ar": ((0, y_ar, z_ar), rayon, 0.13), "roue_av": ((0, y_av, z_av), rayon, 0.13)}


def quatre_roues(rayon, x, z):
    return {n: ((sx * x, rayon, sz * z), rayon, 0.2) for n, sx, sz in
            [("roue_avg", 1, 1), ("roue_avd", -1, 1), ("roue_arg", 1, -1), ("roue_ard", -1, -1)]}


# source, roues {nom: (centre, rayon, demi-largeur)}, autres pièces {nom: (pivot, règle(matière, centre, taille))}
PLANS = {
    "velo": ("bike-city", deux_roues(0.35, 0.35, -0.51, 0.35, 0.51), {
        "guidon": ((0, 0.62, 0.45), lambda m, c, t: c[2] > 0.36),
        "pedalier": ((0, 0.30, -0.05), lambda m, c, t: m in ("chrome", "trim") and abs(c[2] + 0.05) < 0.02 and t[2] < 0.3)}),
    "scooter": ("scooter-moped", deux_roues(0.235, 0.24, -0.63, 0.24, 0.68), {
        "guidon": ((0, 0.64, 0.60), lambda m, c, t: c[2] > 0.5 and c[1] > 0.95 or m == "engine-dark" and c[2] > 0.6)}),
    "moto": ("motorcycle-dirt", deux_roues(0.365, 0.34, -0.75, 0.36, 0.73), {
        "guidon": ((0, 0.80, 0.52), lambda m, c, t: c[2] > 0.25 and c[1] > 0.5 and m != "engine")}),
    "voiture": ("car-hatchback", quatre_roues(0.32, 0.76, 1.30), {}),
    "pickup": ("car-pickup", None, {}),
    "avion": ("plane-prop", {}, {
        "helice": ((0, 1.46, 4.06), lambda m, c, t: m in ("blade", "blade-tip") or m == "white" and c[2] > 4.0)}),
    "helico": ("heli-light", {}, {
        "rotor": ((0, 3.13, 3.05), lambda m, c, t: m == "blade" and c[2] > -3 or m == "engine-dark" and abs(c[2] - 3.05) < 0.1),
        "rotor_queue": ((0.17, 2.535, -4.45), lambda m, c, t: m in ("blade", "engine-dark") and c[2] < -4)}),
}


def lire(chemin):
    b = chemin.read_bytes()
    n = struct.unpack("<I", b[12:16])[0]
    j, donnees = json.loads(b[20:20 + n]), b[28 + n:]

    def tableau(i):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        k = TAILLES[a["type"]]
        debut = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        return np.frombuffer(donnees, TYPES[a["componentType"]], a["count"] * k, debut).reshape(-1, k)
    return j, tableau


def morceaux(points, triangles):
    """Numéro du morceau d'un seul tenant auquel appartient chaque triangle."""
    _, unis = np.unique(np.round(points, 4), axis=0, return_inverse=True)
    t = unis.ravel()[triangles]
    numero = np.arange(t.max() + 1)
    while True:
        mini = numero[t].min(1)
        neuf = numero.copy()
        for k in range(3):
            np.minimum.at(neuf, t[:, k], mini)
        neuf = neuf[neuf]
        if (neuf == numero).all():
            return numero[t[:, 0]]
        numero = neuf


def roues_du_modele(j, tableau):
    """Les quatre pneus d'une voiture disent eux-mêmes où ils sont."""
    for p in j["meshes"][0]["primitives"]:
        if j["materials"][p["material"]]["name"] == "tyre":
            pts = tableau(p["attributes"]["POSITION"])
            av = pts[(pts[:, 0] > 0) & (pts[:, 2] > 0)]
            c = (av.min(0) + av.max(0)) / 2
            return quatre_roues(float(c[1]), float(c[0]), float(c[2]))


def decouper(nom, source, sortie):
    fichier, roues, pieces = PLANS[nom]
    j, tableau = lire(source / (fichier + ".glb"))
    if roues is None:
        roues = roues_du_modele(j, tableau)
    pivots = {"corps": (0, 0, 0)} | {n: r[0] for n, r in roues.items()} | {n: p[0] for n, p in pieces.items()}
    parts = {n: [] for n in pivots}
    for p in j["meshes"][0]["primitives"]:
        matiere = j["materials"][p["material"]]["name"]
        pts = tableau(p["attributes"]["POSITION"]).astype("f4")
        nor = tableau(p["attributes"]["NORMAL"]).astype("f4")
        tri = tableau(p["indices"]).ravel().reshape(-1, 3).astype("i8")
        num = morceaux(pts, tri)
        ou = np.empty(len(tri), object)
        for k in np.unique(num):
            q = pts[tri[num == k].ravel()]
            a, b = q.min(0), q.max(0)
            c, t = (a + b) / 2, b - a
            part = "corps"
            for n, (centre, rayon, demi) in roues.items():
                loin = np.hypot(q[:, 1] - centre[1], q[:, 2] - centre[2]).max()
                if loin <= rayon + 0.02 and abs(c[0] - centre[0]) <= demi:
                    part = n
            if part == "corps":
                for n, (_, regle) in pieces.items():
                    if regle(matiere, c, t):
                        part = n
            ou[num == k] = part
        for n in parts:
            garde = tri[ou == n]
            if len(garde):
                utiles, neufs = np.unique(garde.ravel(), return_inverse=True)
                parts[n].append((p["material"], pts[utiles] - np.array(pivots[n], "f4"), nor[utiles], neufs.ravel().astype("<u4")))
    ecrire(sortie / (nom + ".glb"), j["materials"], parts, pivots)
    print(nom, {n: sum(len(x[3]) // 3 for x in l) for n, l in parts.items()})


def ecrire(chemin, matieres, parts, pivots):
    for m in matieres:
        base = m["name"]
        pbr = m.setdefault("pbrMetallicRoughness", {})
        if base in COULEURS:
            pbr["baseColorFactor"] = [*COULEURS[base], 1.0]
        pbr["roughnessFactor"] = RUGOSITE.get(base, max(pbr.get("roughnessFactor", 0.6), 0.5))
        m.pop("emissiveFactor", None)
        m.pop("extensions", None)
    g = {"asset": {"version": "2.0", "generator": "tools/decoupe_vehicules.py"}, "scene": 0, "scenes": [{"nodes": [0]}],
         "nodes": [], "meshes": [], "materials": matieres, "accessors": [], "bufferViews": []}
    donnees = bytearray()

    def ajouter(t, genre, composant, cible):
        brut = t.tobytes()
        g["bufferViews"].append({"buffer": 0, "byteOffset": len(donnees), "byteLength": len(brut), "target": cible})
        a = {"bufferView": len(g["bufferViews"]) - 1, "componentType": composant, "count": len(t), "type": genre}
        if genre == "VEC3" and cible == 34962:
            a["min"], a["max"] = [float(x) for x in t.min(0)], [float(x) for x in t.max(0)]
        g["accessors"].append(a)
        donnees.extend(brut + b"\0" * (-len(brut) % 4))
        return len(g["accessors"]) - 1

    for n, surfaces in parts.items():
        prims = [{"attributes": {"POSITION": ajouter(p.astype("<f4"), "VEC3", 5126, 34962), "NORMAL": ajouter(o.astype("<f4"), "VEC3", 5126, 34962)},
                  "indices": ajouter(i, "SCALAR", 5125, 34963), "material": m} for m, p, o, i in surfaces]
        g["meshes"].append({"name": n, "primitives": prims})
        g["nodes"].append({"name": n, "mesh": len(g["meshes"]) - 1, "translation": [float(x) for x in pivots[n]]})
    numeros = {n: i for i, n in enumerate(parts)}
    for n in parts:
        if n == "corps":
            continue
        parent = "guidon" if n == "roue_av" and "guidon" in parts else "corps"
        i = numeros[n]
        g["nodes"][i]["translation"] = [float(a - b) for a, b in zip(pivots[n], pivots[parent])]
        g["nodes"][numeros[parent]].setdefault("children", []).append(i)
    g["buffers"] = [{"byteLength": len(donnees)}]
    texte = json.dumps(g, separators=(",", ":")).encode()
    texte += b" " * (-len(texte) % 4)
    chemin.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(texte) + len(donnees)) + struct.pack("<I4s", len(texte), b"JSON") + texte
                       + struct.pack("<I4s", len(donnees), b"BIN\0") + donnees)


if __name__ == "__main__":
    ici = Path(__file__).resolve().parent.parent / "assets/models/vehicules"
    ici.mkdir(exist_ok=True)
    for v in PLANS:
        decouper(v, Path(sys.argv[1]), ici)
