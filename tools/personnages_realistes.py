"""Fabrique les morceaux des survivants (têtes, mains, vêtements, cheveux, barbes) à partir de MakeHuman (CC0), avec
les outils de corps_realistes.py. Trois silhouettes : h (homme), f (femme), m (homme mûr) ; chaque morceau existe pour les trois.
  ARA3D_DATA=... python3 tools/personnages_realistes.py <dossier de travail>
puis godot --headless --path . res://tools/personnages_realistes.tscn -- <dossier de travail>
Les textures sont grises, de moyenne 0,5 : le jeu les multiplie par la couleur choisie, puis par deux."""
import json, os, struct, sys
import numpy as np
from PIL import Image, ImageFilter
import corps_realistes as C
from corps_realistes import (E, NEUTRE, FACES, FUV, UV, PEAU, OS, NUM, CATALOGUE, morphologie, poser_squelette, ajuster, normales,
                             article, image, bruit, lisser, etalage, _bas_seul)

FORMES = {
    "h": dict(genre="male", muscle=0.35, poids=-0.05, cibles={}),
    "f": dict(genre="female", muscle=0.1, poids=-0.1, cibles={}),
    "m": dict(genre="male", muscle=0.1, poids=0.2, cibles={}, vieux=0.55),
}
PHOTOS = {"h": "skin_young_caucasian_male_bare.jpg", "f": "skin_young_caucasian_female_bare.jpg", "m": "skin_old_caucasian_male_bare.jpg"}
HAUTS = {"h": ["male_casualsuit04", "male_casualsuit03", "male_casualsuit05"], "f": ["female_casualsuit01", "male_casualsuit03", "male_casualsuit05"]}
HAUTS["m"] = HAUTS["h"]
BAS = {"h": "male_casualsuit04", "f": "female_casualsuit01", "m": "male_casualsuit04"}
CHAUSSURES = ["shoes02", "shoes03"]
COIFFES = {"meches": "short02", "arriere": "short04", "carre": "bob02", "queue": "ponytail01", "chignon": "rehmanpolanski_hair_bun_brown", "crete": "short01"}


def silhouette(f):
    o = dict(FORMES[f]); v = o.pop("vieux", 0)
    P = morphologie(**o)
    return P * (1 - v) + morphologie(**{**o, "age": "old"}) * v if v else P


def ecrire(d, nom, P, F, uvs, W, n=None):
    n = normales(P, F) if n is None else n
    cle = np.concatenate([F.reshape(-1, 1), np.round(uvs.reshape(-1, 2) * 65536).astype(np.int64)], 1)
    _, prem, inv = np.unique(cle, axis=0, return_index=True, return_inverse=True)
    i = F.reshape(-1)[prem]; inv = inv.reshape(-1, 4)
    t = np.concatenate([inv[:, [0, 2, 1]], inv[:, [0, 3, 2]]])
    t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]
    w = W[i]; q = np.argsort(-w, 1)[:, :4]; pw = np.take_along_axis(w, q, 1); pw = pw / pw.sum(1, keepdims=True)
    with open("%s/%s.bin" % (d, nom), "wb") as f:
        f.write(struct.pack("<II", len(i), t.size))
        for a, k in ((P[i] * E, "<f4"), (n[i], "<f4"), (uvs.reshape(-1, 2)[prem], "<f4"), (q, "<i4"), (pw, "<f4"), (t, "<i4")): f.write(a.astype(k).tobytes())
    print(nom, len(i), "sommets", len(t), "triangles", flush=True)


def poser(item, P, W):
    S, (ref, w), F, U, uv, sup, _ = ajuster(item, P)
    u = uv[U]; u = np.stack([u[..., 0], 1 - u[..., 1]], -1)
    return S, F, u, np.einsum("ij,ijk->ik", w, W[ref]), sup[sup < len(P)]


def tete_ronde(n, F, tours=8):
    """Normales très lissées : une capuche ou une barbe ne suit pas chaque pli de l'oreille."""
    for _ in range(tours):
        m = np.zeros_like(n); np.add.at(m, F.reshape(-1), np.repeat(n[F].mean(1), 4, 0))
        n = np.where(np.abs(m).sum(1, keepdims=True) > 0, m / np.maximum(np.linalg.norm(m, axis=1, keepdims=True), 1e-9), n)
    return n


def barbe(p, sorte):
    """1 là où pousse la barbe, sur le visage neutre."""
    x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
    devant = lisser(z, 0.35, 0.6)
    levres = np.sqrt((x / 0.27) ** 2 + ((y - 6.66) / 0.095) ** 2)
    hors = lisser(levres, 0.95, 1.25)
    moustache = (1 - lisser(x, 0.24, 0.33)) * lisser(y, 6.63, 6.71) * (1 - lisser(y, 6.78 - x * 0.18, 6.84 - x * 0.18)) * (z > 1.2)
    menton = (1 - lisser(x, 0.22, 0.32)) * (1 - lisser(y, 6.53, 6.60)) * lisser(y, 6.10, 6.2) * lisser(z, 1.0, 1.2)
    ligne = np.interp(x, [0.0, 0.25, 0.42, 0.62, 0.74, 0.85], [6.60, 6.66, 6.70, 6.85, 7.15, 7.2])      # de la bouche aux pattes
    joues = (1 - lisser(y, ligne - 0.06, ligne + 0.05)) * devant * lisser(y, 6.02, 6.18)
    m = {"moustache": moustache, "bouc": np.maximum(menton, moustache * (y < 6.9)), "courte": np.maximum(joues, moustache),
         "fournie": np.maximum(joues, moustache)}[sorte]
    return m * hors


def gris(im, vu=None, garder=0.0):
    """Ramène une photo à une moyenne de 0,5 (en lumière réelle), en gardant une part de ses couleurs."""
    lin = np.clip(im[..., :3], 0, 1) ** 2.2
    l = (lin @ np.array([0.25, 0.6, 0.15]))[..., None]
    moy = (lin[vu] if vu is not None else lin.reshape(-1, 3)).mean(0)
    r = l / (moy @ [0.25, 0.6, 0.15]) * (1 - garder) + lin / moy * garder
    return np.clip(r * 0.5, 0, 1) ** (1 / 2.2)


def relief(h, force):
    dx = np.roll(h, 1, 1) - np.roll(h, -1, 1); dy = np.roll(h, -1, 0) - np.roll(h, 1, 0)
    n = np.stack([dx * force, dy * force, np.ones_like(h)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return n * 0.5 + 0.5


def sauver(d, nom, a, t=None):
    i = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
    (i if t in (None, i.size[0]) else i.resize((t, t), Image.LANCZOS)).save("%s/%s.webp" % (d, nom), quality=85)


def flou(a, r):
    return np.asarray(Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r))).astype(np.float32) / 255


def textures(d):
    al = np.random.default_rng(3)
    for f, photo in PHOTOS.items():
        im = image(photo)
        visage = np.zeros(im.shape[:2], bool); visage[880:1170, 1650:1850] = True
        g = gris(im, visage, 0.65 if f == "f" else 0.9) * (0.90 if f == "f" else 1.0)          # la photo de la femme est plus claire
        l = im @ np.array([0.3, 0.55, 0.15], np.float32)
        haut = l - flou(l, 6)
        grain = al.random((1024, 1024)).astype(np.float32)
        h = np.asarray(Image.fromarray(haut).resize((1024, 1024), Image.LANCZOS)) + (flou(grain, 1.0) - 0.5) * 0.06
        sauver(d, "peau_" + f, g); sauver(d, "peau_%s_n" % f, relief(h, 5.0 if f == "m" else 4.0))
    for item in sorted({x for l in HAUTS.values() for x in l}):
        mat = article("outfits", item)["material"]
        im = image(mat["solid"], 1024); nm = image(mat["normal"], 1024)[..., :3]
        S, _, F, U, uv, _, _ = ajuster(article("outfits", item)["file"], NEUTRE)
        vu, p, n = etalage(item + "_perso", S, F, U, uv, 1024)
        c = im[..., :3][vu]
        if item.endswith(("suit04", "female_casualsuit01")):       # le dessin sur la poitrine
            k = (1 - lisser(np.linalg.norm(p[:, :2] - [0, 4.0], axis=1), 1.25, 1.5)) * (p[:, 2] > 0.3)
            uni = c[(p[:, 1] > 1.6) & (p[:, 2] < 0)].mean(0)
            c = c * (1 - k[:, None]) + uni * k[:, None]
            m = nm[vu]; m = m * (1 - k[:, None]) + np.array([0.5, 0.5, 1.0]) * k[:, None]; nm[vu] = m
        use = bruit(p, 1.3, 40, 5); fil = bruit(p, 26, 41, 3)
        plis = bruit(p * [1.0, 2.2, 1.0], 1.9, 43, 3)
        c = c * (0.90 + 0.10 * lisser(use, 0.30, 0.62) + 0.16 * (fil - 0.5) + 0.16 * (plis - 0.5))[:, None]
        sale = lisser(bruit(p, 2.3, 42, 5) + lisser(-p[:, 1], 4.5, 8.0) * 0.25, 0.60, 0.75)
        c = np.clip(c, 0, 1) ** 1.6 * (1 - 0.16 * sale)[:, None]          # plus de contraste : on voit les coutures et l'usure
        t = np.zeros((1024, 1024, 3), np.float32); t[vu] = c
        t[~vu] = c.mean(0)
        sauver(d, item, gris(t, vu)); sauver(d, item + "_n", nm)
    for s in CHAUSSURES:
        im = image(article("shoes", s)["material"]["diffuse"], 512)
        sauver(d, s, gris(im)); l = im[..., :3].mean(-1); sauver(d, s + "_n", relief(l - flou(l, 4), 5.0))
    for s in set(COIFFES.values()):
        im = image(article("hair", s)["material"]["diffuse"], 1024)
        g = gris(im, im[..., 3] > 0.5)
        sauver(d, s, np.concatenate([g, im[..., 3:]], -1))
    im = image(article("eyebrows", "eyebrow001")["material"]["diffuse"], 256)
    sauver(d, "sourcils", np.concatenate([np.full((256, 256, 3), 0.73, np.float32), np.clip(im[..., 3:] * 1.5, 0, 1)], -1))
    oeil = image("eyes_brown.png", 512)[..., :3]; l = oeil.mean(-1, keepdims=True)
    sauver(d, "yeux", np.clip((l + (oeil - l) * 0.55) * [1.05, 1.0, 0.92], 0, 1))
    # Barbes : peintes sur la peau, poil par poil
    vu, p, n = etalage("peau_nue", NEUTRE, FACES[PEAU], FUV[PEAU], UV, 2048)
    poil = bruit(p * [1, 0.30, 1], 52, 60, 2); meche = bruit(p * [1, 0.35, 1], 14, 61, 3)
    for s in ("moustache", "bouc", "courte", "fournie"):
        m = barbe(p, s)
        a = m * (1.25 if s != "courte" else 0.95) - (1 - poil) * (0.75 if s != "courte" else 0.95) + (0.12 if s != "courte" else 0.10)
        t = np.zeros((2048, 2048, 4), np.float32); t[..., :3] = 0.7
        t[vu, :3] = (0.45 + 0.55 * (0.5 * poil + 0.5 * meche))[:, None]; t[vu, 3] = np.clip(0.5 + a * 1.6, 0, 1) * (m > 0.03)
        sauver(d, "barbe_" + s, t[600:1400, 1248:2048], 512)


def forme(f, d):
    P = silhouette(f); attaches, longueurs, W, J = poser_squelette(P)
    n0 = normales(P, FACES)
    json.dump({"os": OS, "attaches": attaches[:, :3].reshape(len(OS), 12).tolist(), "longueurs": {k: round(float(v), 4) for k, v in longueurs.items()}},
              open("%s/%s.json" % (d, f), "w"))
    fu = UV[FUV]; fu = np.stack([fu[..., 0], 1 - fu[..., 1]], -1)
    N = NEUTRE; Fp = PEAU
    main = W[:, [NUM[n] for n in OS if n.startswith(("Wrist", "Thumb", "Index", "Middle", "Ring", "Pinky"))]].sum(1)
    est_tete = (N[FACES][:, :, 1].min(1) > 5.55) & (np.abs(N[FACES][:, :, 0]).max(1) < 1.4) & Fp
    est_main = (main[FACES].min(1) > 0.5) & Fp
    ecrire(d, f + "_tete", P, FACES[est_tete], fu[est_tete], W, n0)
    ecrire(d, f + "_mains", P, FACES[est_main], fu[est_main], W, n0)
    for k, item in enumerate(HAUTS[f]):
        S, F, u, w, sup = poser(article("outfits", item)["file"], P, W)
        bas = _bas_seul(ajuster(article("outfits", item)["file"], NEUTRE)[0], F)
        ok = (~bas)[F].all(1)
        ecrire(d, "%s_haut_%d" % (f, k), S, F[ok], u[ok], w)
        cache = np.zeros(len(P), bool); cache[sup] = True
        r = Fp & ~cache[FACES].all(1) & ~est_tete & ~est_main & (N[FACES][:, :, 1].min(1) > 1.2)
        PC = P - n0 * (cache * 0.10)[:, None]
        ecrire(d, "%s_corps_%d" % (f, k), PC, FACES[r], fu[r], W, n0)
    item = article("outfits", BAS[f])["file"]
    S, F, u, w, _ = poser(item, P, W)
    S0 = ajuster(item, NEUTRE)[0]; bas = _bas_seul(S0, F)
    F, u = F[bas[F].all(1)], u[bas[F].all(1)]
    n = normales(S, F)
    ecrire(d, f + "_bas_0", S, F, u, w)
    y = S0[:, 1]
    # Bouffant : ample à la cuisse, serré dans la botte
    ampleur = 0.24 * lisser(y, -5.2, -3.6) * (1 - lisser(y, -0.4, 0.9)) * (0.75 + 0.5 * bruit(S0 * [1, 2.0, 1], 1.6, 77, 3))
    S1 = S + n * ampleur[:, None]
    serre = 1 - lisser(y, -5.4, -4.6)
    S1 = S1 - n * (serre * 0.03)[:, None]
    ecrire(d, f + "_bas_1", S1, F, u, w)
    for k, s in enumerate(CHAUSSURES):
        S, F, u, w, _ = poser(article("shoes", s)["file"], P, W)
        tige = lisser(ajuster(article("shoes", s)["file"], NEUTRE)[0][:, 1], -7.25, -6.95)       # le haut reste sous le pantalon
        ecrire(d, "%s_pieds_%d" % (f, k), S - normales(S, F) * (tige * 0.09)[:, None], F, u, w)
    S, F, u, w, _ = poser("proxies/eyes_low-poly.pack", P, W); ecrire(d, f + "_yeux", S, F, u, w)
    S, F, u, w, _ = poser(article("eyebrows", "eyebrow001")["file"], P, W); ecrire(d, f + "_sourcils", S, F, u, w)
    for nom, s in COIFFES.items():
        S, F, u, w, _ = poser(article("hair", s)["file"], P, W)
        if nom == "crete":
            S0 = ajuster(article("hair", s)["file"], NEUTRE)[0]
            x = np.abs(S0[:, 0]); ok = (x[F] < 0.42).all(1); F, u = F[ok], u[ok]
            haut = (1 - lisser(x, 0.10, 0.34)) * lisser(S0[:, 1], 6.9, 7.7)
            n = len(S); couches = 7                            # des mèches de plus en plus hautes
            S = np.concatenate([S * [1 - 0.05 * k, 1, 1] + np.array([0, 0.085 * k, 0]) * haut[:, None] for k in range(couches)])
            F = np.concatenate([F + n * k for k in range(couches)]); u = np.concatenate([u] * couches); w = np.concatenate([w] * couches)
        ecrire(d, "%s_cheveux_%s" % (f, nom), S, F, u, w)
    Fv = FACES[est_tete]
    # Capuche : une coque ovale, ouverte devant, qui descend dans le cou
    t = P[(N[:, 1] > 6.9) & (np.arange(len(N)) < len(N)) & (np.bincount(FACES[PEAU].reshape(-1), minlength=len(N)) > 0)]
    lo, hi = t.min(0), t.max(0); c = np.array([0, hi[1] - 1.12, (lo[2] + hi[2]) / 2 - 0.12]); r = np.array([hi[0] + 0.07, 1.24, (hi[2] - lo[2]) / 2 + 0.16])
    A, B = np.meshgrid(np.linspace(0, 2 * np.pi, 37), np.linspace(np.radians(58), np.pi, 15))
    v = np.stack([np.sin(B) * np.sin(A), np.sin(B) * np.cos(A), np.cos(B)], -1).reshape(-1, 3)
    S = c + v * r * np.stack([np.ones(len(v)), np.where(v[:, 1] < 0, 1.32, 1.0), np.ones(len(v))], 1)
    S[:, 1] += 0.05 * np.maximum(v[:, 2], 0)
    bord = B.reshape(-1) < np.radians(58.1); S[bord] += [0, 0, -0.05]; S[bord] = c + (S[bord] - c) * [0.93, 0.95, 1]      # l'ourlet rentre un peu
    i = np.arange(15 * 37).reshape(15, 37); F = np.stack([i[:-1, :-1], i[1:, :-1], i[1:, 1:], i[:-1, 1:]], -1).reshape(-1, 4)
    uv = np.stack([0.06 + 0.10 * (1 + np.sin(A.reshape(-1))), 0.10 + 0.22 * (B.reshape(-1) / np.pi)], 1)
    n = normales(S, F)
    if (n * v).sum() < 0: F = F[:, ::-1]; n = -n
    proche = np.argmin(((S[:, None] - P[None, np.unique(FACES[est_tete])]) ** 2).sum(-1), 1)
    ecrire(d, f + "_capuche", S, F, uv[F], W[np.unique(FACES[est_tete])[proche]], n)
    fb = np.stack([(fu[..., 0] * 2048 - 1248) / 800, (fu[..., 1] * 2048 - 600) / 800], -1)
    lisse = tete_ronde(n0.copy(), Fv, 3)
    for s, ep in (("moustache", 0.035), ("bouc", 0.05), ("courte", 0.012), ("fournie", 0.13)):
        m = barbe(N, s); r = est_tete & (m[FACES].max(1) > 0.02) & (fb.min((1, 2)) > 0) & (fb.max((1, 2)) < 1)
        S = P + lisse * (0.008 + ep * np.sqrt(m))[:, None]
        if s in ("fournie", "bouc"): S = S - np.array([0, 1.0, 0]) * (m * (1 - lisser(N[:, 1], 6.2, 6.5)) * 0.12)[:, None]
        ecrire(d, "%s_barbe_%s" % (f, s), S, FACES[r], fb[r], W)
    t = P[N[:, 1] > 7.0]; v = (attaches[NUM["Head"]] @ np.concatenate([t * E, np.ones((len(t), 1))], 1).T)[:3].T * 100
    print(f, "tete repere os", v.min(0).round(3), v.max(0).round(3), "hauteur", ((P[:, 1].max() - P[:, 1].min()) * E).round(2))


if __name__ == "__main__":
    d = sys.argv[1]; os.makedirs(d, exist_ok=True)
    quoi = sys.argv[2:] or ["textures"] + list(FORMES)
    for q in quoi: textures(d) if q == "textures" else forme(q, d)
