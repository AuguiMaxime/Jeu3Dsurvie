"""Lecture des données MakeHuman (CC0) du paquet npm « ara3d-data » 1.4.0 : corps de base, morphologies, habits, peaux.
Indiquer leur dossier dans la variable ARA3D_DATA (.../package/assets)."""
import gzip, json, os, struct
import numpy as np

RACINE = os.environ.get("ARA3D_DATA", "/tmp/dl/ara3d-data/package/assets") + "/"
TYPES = {"Uint32Array": "<u4", "Uint16Array": "<u2", "Uint8Array": "u1", "Float32Array": "<f4", "Int16Array": "<i2"}


def paquet(nom):
    b = gzip.decompress(open(RACINE + nom, "rb").read())
    n = struct.unpack("<I", b[4:8])[0]
    j = json.loads(b[8:8 + n])
    debut = (8 + n + 3) // 4 * 4
    return j["meta"], {a["name"]: np.frombuffer(b, TYPES[a["type"]], a["length"], debut + a["offset"]) for a in j["arrays"]}


META, BASE = paquet("base.pack")
_mc, _cibles = paquet("targets.pack")
CIBLES = _mc["targets"]
CATALOGUE = json.load(open(RACINE + "catalog.json"))


def cible(nom):
    """Une morphologie : numéros des sommets et déplacements, dans l'unité de MakeHuman (10 cm)."""
    t, n, e = CIBLES[nom]
    f = slice(t, t + n)
    d = [np.cumsum(_cibles[c + "lo"][f].astype(np.int64) | (_cibles[c + "hi"][f].astype(np.int64) << 8)).astype(np.uint16).astype(np.int16) for c in "xyz"]
    i = np.cumsum(_cibles["idx"][f].astype(np.int64)) % 65536
    return i, np.stack(d, 1) * e


if __name__ == "__main__":
    p = BASE["positions"].reshape(-1, 3)
    print(p.min(0), p.max(0), np.unique(BASE["regions"], return_counts=True))
    for c in ("universal-male-young-averagemuscle-averageweight",):
        for k in CIBLES:
            if c in k: print(k, cible(k)[0][:9], cible(k)[1][:3], CIBLES[k])
    g = {}
    for k in CIBLES: g.setdefault(k.split("/")[0], []).append(k.split("/", 1)[1])
    for k, v in g.items(): print(k, len(v), v if k in ("head", "mouth", "expression", "macrodetails", "cheek", "eyes", "neck", "chin", "stomach", "torso") or "expr" in k else v[:12])
    print([(b["name"], b["parent"]) for b in META["bones"]])
    for d in ("outfits", "hair", "bodies", "shoes", "teeth"):
        for o in CATALOGUE[d]:
            m, a = paquet(o["file"])
            print(d, o["id"], m["vertexCount"], (a["faceSizes"] - 2).sum(), len(a.get("deleteVerts", [])))
