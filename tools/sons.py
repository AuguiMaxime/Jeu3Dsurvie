"""Fabrique les bruits du jeu dans assets/sons.
Matière : enregistrements CC0 du paquet npm game-sound-effects 0.2.6 (Kenney, OpenGameArt, Freesound).
Les moteurs à piston, l'arc et la chaîne du vélo sont calculés ici.
Usage : python3 tools/sons.py <package/public/sounds> <dossier de sortie> [début de nom...]    (demande numpy et ffmpeg)
Avec des débuts de nom, seuls ces sons-là sont réécrits.
"""
import os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
import numpy as np

SRC, OUT = sys.argv[1], sys.argv[2]
HZ = 44100
hasard = np.random.default_rng(7)
O, F, I, R, S, U = "opengameart/", "freesound/", "impact-sounds/", "rpg-audio/", "sci-fi-sounds/", "ui-audio/"
sorties = {}
_lus = {}


def lire(nom):
    if nom not in _lus:
        brut = subprocess.run(["ffmpeg", "-v", "error", "-i", f"{SRC}/{nom}.mp3", "-ac", "1", "-ar", str(HZ), "-f", "f32le", "-"], capture_output=True, check=True).stdout
        _lus[nom] = np.frombuffer(brut, np.float32).astype(float)
    return _lus[nom].copy()


def ton(x, k):
    """k > 1 : plus aigu et plus court."""
    if k > 1.0:
        x = filtre(x, 0, 20000 / k)
    return np.interp(np.arange(0, len(x) - 1, k), np.arange(len(x)), x)


def filtre(x, bas=0, haut=22000, pente=2):
    n = len(x)
    x = np.pad(x, (0, HZ // 4))        # sans cela, le début déborde sur la fin
    f = np.fft.rfftfreq(len(x), 1 / HZ)
    g = 1 / np.sqrt(1 + (f / haut) ** (2 * pente))
    if bas:
        g *= 1 / np.sqrt(1 + (bas / np.maximum(f, 1e-3)) ** (2 * pente))
    return np.fft.irfft(np.fft.rfft(x) * g, len(x))[:n]


def coupe(x, a=0.0, b=None, sortie=0.05, entree=0.002):
    x = x[int(a * HZ):None if b is None else int(b * HZ)].copy()
    n, m = min(int(sortie * HZ), len(x)), min(int(entree * HZ), len(x))
    x[:m] *= np.linspace(0, 1, m)
    x[len(x) - n:] *= np.linspace(1, 0, n) ** 1.5
    return x


def debuts(x, seuil=0.3, ecart=0.12):
    """Un même enregistrement contient souvent plusieurs coups : où commence chacun."""
    pas = int(0.005 * HZ)
    e = np.abs(x[:len(x) // pas * pas]).reshape(-1, pas).max(1)
    trouves, calme = [], -1.0
    for i, v in enumerate(e):
        t = i * 0.005
        if v > seuil * e.max() and t - calme > ecart and (i == 0 or v > 2.5 * e[max(0, i - 4):i].min()):
            trouves.append(max(t - 0.004, 0.0))
            calme = t
    return trouves


def coups(nom, duree, seuil=0.3, ecart=0.12):
    x = lire(nom)
    d = debuts(x, seuil, ecart)
    return [coupe(x, a, min(a + duree, b - 0.01), min(duree * 0.6, 0.4)) for a, b in zip(d, d[1:] + [len(x) / HZ]) if min(duree, b - a) > 0.06]


def melange(*couches):
    """(son, gain, retard en secondes)"""
    n = max(len(x) + int(t * HZ) for x, _, t in couches)
    y = np.zeros(n)
    for x, g, t in couches:
        i = int(t * HZ)
        y[i:i + len(x)] += x / max(np.abs(x).max(), 1e-9) * g
    return y


def sature(x, k):
    return np.tanh(x / np.abs(x).max() * k)


def reverb(x, duree, dose, haut=3000):
    n = int(duree * HZ)
    queue = filtre(hasard.normal(size=n), 120, haut) * np.exp(-np.linspace(0, 6, n))
    m = len(x) + n
    y = np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(queue, m), m)
    return melange((np.pad(x, (0, n)), 1.0, 0), (y, dose, 0))


def boucle(x, fondu=0.25):
    n = int(fondu * HZ)
    k = np.sqrt(np.linspace(0, 1, n))
    y = x[:-n].copy()
    y[:n] = y[:n] * k + x[-n:] * k[::-1]
    return y


def garder(nom, x, crete=0.89):
    """Une ou plusieurs variantes."""
    liste = x if isinstance(x, list) else [x]
    for i, v in enumerate(liste):
        sorties[nom if len(liste) == 1 else f"{nom}_{i + 1}"] = v / np.abs(v).max() * crete


def suite(prefixe, *numeros):
    return [lire(prefixe + str(n)) for n in numeros]


# ------------------------------------------------------------------ Pas
def pas(nom, haut=22000, k=1.0, duree=0.3):
    return [filtre(coupe(ton(lire(f"{I}footstep_{nom}_00{i}"), k), 0, duree, 0.08), 60, haut) for i in range(5)]

herbe = pas("grass")
garder("pas", herbe)
garder("pas_neige", pas("snow", duree=0.42))
garder("pas_dur", pas("concrete"))
garder("pas_bois", [melange((x, 1, 0), (y, 0.35, 0)) for x, y in zip(pas("wood"), pas("concrete"))])
garder("pas_sable", pas("snow", haut=2600, k=1.2, duree=0.3))
garder("pas_boue", [melange((x, 1, 0), (filtre(ton(lire(f"{O}squish-{i + 1}"), 0.9), 0, 3500), 0.4, 0.03)) for i, x in enumerate(herbe)])
garder("pas_eau", [coupe(ton(c, k), 0, 0.45, 0.25) for k in (0.95, 1.15) for c in [lire(O + "splash-2"), lire(O + "splash-3")]])
traine = filtre(ton(lire(R + "cloth1"), 0.7), 200, 2500)
garder("pas_zombie", [melange((ton(x, 0.78), 1, 0), (coupe(traine, 0.05 * i, 0.05 * i + 0.3, 0.2, 0.05), 0.22, 0.08)) for i, x in enumerate(herbe)])

# ------------------------------------------------------------------ Coups
souffle = [lire(O + "whoosh-2"), lire(O + "whoosh-5")]
vent = np.random.default_rng(11)

def fendre(duree, aigu):
    """L'air fendu par un bras ou une arme : du souffle seul, sans aucune note."""
    t = np.arange(int(duree * HZ)) / HZ / duree
    y = 0
    for bas, haut, quand, large, g in ((250, 700, 0.5, 0.2, 1.0), (700, 1800, 0.55, 0.13, 0.8), (1800, 4500, 0.58, 0.09, 0.45)):
        bande = filtre(vent.normal(size=len(t)), bas * aigu, haut * aigu)
        y = y + bande / bande.std() * np.exp(-((t - quand) / large) ** 2) * g
    return y * np.sin(np.pi * t) ** 0.5

garder("frappe", [fendre(d, k) for d, k in ((0.26, 0.9), (0.24, 1.05), (0.22, 1.2), (0.28, 0.8))])
poing = suite(I + "impactPunch_heavy_00", 0, 1, 2, 3, 4)
chair = suite(O + "squish-", 1, 2, 3, 4, 5)

def cogner(p, k):
    """Un coup sec et sourd : le poing, un claquement très court, rien de mouillé (Max, 31/12)."""
    p = coupe(ton(p, k), debuts(p, 0.4)[0] / k, None, 0.05, 0.001)
    p = p[:int(0.24 * HZ)] * np.exp(-np.arange(len(p[:int(0.24 * HZ)])) / HZ / 0.07)
    t = np.arange(int(0.05 * HZ)) / HZ
    claque = filtre(vent.normal(size=len(t)), 500, 3500) * np.exp(-t / 0.008)
    return sature(melange((p, 1, 0), (claque, 0.4, 0)), 1.6)

garder("impact_chair", [cogner(p, k) for p, k in zip(poing + poing[:3], (1.0, 0.94, 1.06, 0.9, 1.0, 0.84, 1.12, 0.88))])
garder("assomme", melange((ton(poing[2], 0.8), 1, 0), (ton(lire(I + "impactSoft_heavy_001"), 0.6), 0.9, 0.42), (traine, 0.2, 0.3)))
garder("coup_bois", [coupe(lire(f"{O}wood_chop-{i}"), 0, 0.3) for i in (2, 3, 4, 5)])
garder("coup_pierre", suite(I + "impactMining_00", 0, 1, 2, 3, 4))
craque = [lire(O + "twig_snap-1"), lire(O + "twig_snap-2")]
sol = suite(O + "ground_slam-", 1, 2, 4)
garder("arbre_tombe", melange((ton(craque[0], 0.5), 0.6, 0), (ton(craque[1], 0.55), 0.7, 0.35), (ton(lire(R + "creak3"), 0.6), 0.35, 0.2), (ton(lire(O + "leaves-1"), 0.7), 0.4, 0.9), (ton(sol[0], 0.55), 1, 1.35), (ton(craque[1], 0.7), 0.4, 1.4)))
garder("roche_cassee", [melange((ton(lire(f"{I}impactMining_00{i}"), 0.7), 1, 0), (ton(sol[i], 0.8), 0.6, 0.03), (lire(f"{I}impactMining_00{i + 2}"), 0.4, 0.14)) for i in (0, 1)])

# ------------------------------------------------------------------ Armes à feu : un seul tir à la fois
T1, T2, T3, T4 = (coups(f"{O}gunshot-{i}", 1.2) for i in (1, 2, 3, 4))
grave = lire(S + "lowFrequency_explosion_000")
sourd = ton(grave, 1.3)
sourd *= np.exp(-np.arange(len(sourd)) / HZ / 0.07)     # le poids du coup, sans masquer le claquement

def arme(tirs, k, duree, basses, echo, pousse=1.6):
    y = []
    for x in tirs[:3]:
        x = coupe(ton(x, k), 0, duree, duree * 0.7, 0.0005)
        x = sature(melange((x, 1, 0), (coupe(sourd, 0, 0.35, 0.3), basses * 0.7, 0.004)), pousse)
        y.append(coupe(reverb(x, duree * 1.6, echo), 0, duree * 2.0, duree))
    return y

garder("tir_pistolet", arme(T3, 1.12, 0.45, 0.25, 0.18))
garder("tir_revolver", arme(T3, 0.86, 0.65, 0.45, 0.25, 2.2))
garder("tir_mitraillette", arme(T4, 1.2, 0.25, 0.2, 0.14))
garder("tir_fusil_assaut", arme(T4, 0.95, 0.35, 0.4, 0.2, 2.0))
garder("tir_carabine", arme(T1, 1.0, 0.7, 0.4, 0.3, 2.0))
garder("tir_fusil_precision", arme(T1, 0.8, 1.0, 0.6, 0.42, 2.6))
garder("tir_mitrailleuse", arme(T2, 0.95, 0.32, 0.55, 0.2, 2.4))
pompe = lire(O + "reload-1")
garder("tir_fusil", [melange((x, 1, 0), (pompe, 0.28, 0.42)) for x in arme(T2, 0.78, 0.7, 0.7, 0.3, 2.6)])
garder("tir_fusil_double", arme(T2, 0.72, 0.8, 0.8, 0.32, 2.8))
garder("tir_canon_scie", arme(T1, 0.72, 0.7, 0.9, 0.3, 3.2))
garder("fusil", arme(T4, 0.85, 0.6, 0.5, 0.25, 2.0))
garder("silencieux", [melange((coupe(filtre(ton(x, 1.3), 150, 1800), 0, 0.14, 0.1, 0.0005), 1, 0), (lire(R + "metalClick"), 0.3, 0.03)) for x in T3[:3]])
garder("tir_lance_grenades", melange((ton(poing[1], 0.7), 1, 0), (coupe(filtre(T3[0], 60, 900), 0, 0.25, 0.2), 0.8, 0)))
jet = coupe(lire(O + "spray-2"), 0.05, 1.8, 1.2)
garder("tir_lance_roquettes", melange((filtre(ton(jet, 0.6), 80, 4500), 1, 0.02), (ton(T2[0], 0.7), 0.8, 0)))
garder("vide", lire(R + "metalClick"))
garder("recharger", melange((lire(O + "reload-1"), 0.8, 0), (lire(O + "reload-4"), 1, 0.65)))
garder("recharger_revolver", melange((lire(O + "reload-3"), 0.7, 0), (coupe(lire(O + "wrench-2"), 0, 0.9, 0.2), 0.35, 0.25), (lire(O + "reload-3"), 1, 1.2)))
garder("recharger_fusil", melange((lire(O + "reload-4"), 0.7, 0), (lire(O + "reload-4"), 0.7, 0.55), (pompe, 1, 1.1)))
boum = [lire(f"{S}explosionCrunch_00{i}") for i in (0, 2, 4)]
garder("explosion", [coupe(reverb(sature(melange((ton(b, 0.7), 1, 0), (ton(grave, 0.8), 1, 0), (ton(T1[0], 0.55), 0.8, 0)), 2.2), 2.2, 0.4, 1500), 0, 3.0, 2.0) for b in boum])


def corde(f, duree, grave_=1.0):
    """Corde d'arc qui claque."""
    t = np.arange(int(duree * HZ)) / HZ
    y = sum(np.sin(2 * np.pi * f * n * t * (1 + 0.04 * np.exp(-t * 40))) * np.exp(-t * (14 + 9 * n)) / n for n in range(1, 7))
    y += filtre(hasard.normal(size=len(t)), 300, 3000) * np.exp(-t * 70) * 1.5
    return y * grave_

garder("arc", [melange((corde(f, 0.3), 1, 0), (ton(souffle[1], 1.3), 0.6, 0.02)) for f in (118, 126, 134)])
garder("tir_arc_long", [melange((corde(f, 0.35), 1, 0), (ton(souffle[1], 1.1), 0.7, 0.02)) for f in (88, 95)])
garder("tir_arbalete", [melange((corde(f, 0.22), 0.8, 0), (lire(O + "wood_chop-5"), 1, 0)) for f in (150, 162)])
garder("fleche_plantee", [ton(lire(f"{I}impactWood_medium_00{i}"), 1.25) for i in (0, 2, 4)])
garder("lancer", [ton(x, 0.9) for x in souffle])
garder("rebond", [lire(f"{I}impactMetal_light_00{i}") for i in (0, 2, 4)])

# ------------------------------------------------------------------ Moteurs
def moteur(hz, cylindres, tuyaux, souffle_, inegal, cylindree, duree=4.0):
    """Une boucle exacte : chaque explosion est une bouffée qui résonne dans l'échappement.
    hz : explosions par seconde quand le jeu lit le son à sa vitesse normale."""
    cycles = round(duree * hz / cylindres)
    n = int(cycles * cylindres / hz * HZ)
    force = 1 + hasard.normal(size=cylindres) * inegal
    decale = hasard.normal(size=cylindres) * inegal * 0.12
    impulsions = np.zeros(n)
    m = cycles * cylindres
    for i in range(m):
        p = int((i + decale[i % cylindres] + hasard.normal() * 0.012) * n / m) % n
        impulsions[p] += force[i % cylindres] * (1 + hasard.normal() * 0.07)
    t = np.arange(int(0.18 * HZ)) / HZ
    bouffee = hasard.normal(size=len(t)) * np.exp(-t * 160) * 0.35
    for f, amorti, g in tuyaux:
        bouffee += g * np.sin(2 * np.pi * f * t) * np.exp(-t * amorti)
    tour = lambda a, b: np.fft.irfft(np.fft.rfft(a, n) * np.fft.rfft(b, n), n)
    y = tour(impulsions, bouffee)
    y = np.tanh(y / np.abs(y).max() * cylindree)
    pouls = tour(impulsions, np.exp(-t * hz * 1.5))
    bruit = np.fft.irfft(np.fft.rfft(hasard.normal(size=n)) * (lambda f: np.exp(-((np.log(np.maximum(f, 1) / 900)) ** 2) / 1.4))(np.fft.rfftfreq(n, 1 / HZ)), n)
    y = y / y.std() + bruit / bruit.std() * pouls / pouls.max() * souffle_
    return y - y.mean()

garder("moteur_voiture", moteur(62, 4, [(82, 26, 1.0), (165, 38, 0.6), (330, 60, 0.3), (740, 110, 0.12)], 0.32, 0.10, 1.5), 0.6)
garder("moteur_pickup", moteur(66, 8, [(58, 20, 1.0), (118, 30, 0.8), (240, 50, 0.35), (520, 90, 0.12)], 0.35, 0.22, 2.2), 0.65)
garder("moteur_moto", moteur(48, 2, [(98, 34, 1.0), (215, 48, 0.8), (430, 70, 0.5), (1150, 130, 0.22)], 0.4, 0.2, 2.6), 0.6)
garder("moteur_scooter", moteur(72, 1, [(190, 70, 1.0), (410, 90, 0.8), (860, 130, 0.5), (1900, 220, 0.25)], 0.45, 0.1, 1.8), 0.5)
garder("moteur_avion", boucle(lire(O + "airplane-1"), 1.5), 0.7)
helico = lire(O + "helicopter-2")
d = debuts(helico, 0.45, 0.06)
helico = filtre(helico, 0, 9000)
garder("moteur_helico", boucle(np.tile(coupe(helico, d[0], d[-1], 0.004, 0.004), 2), 0.004), 0.7)
garder("tronconneuse", coupe(np.tile(ton(moteur(72, 1, [(240, 80, 1.0), (620, 110, 0.9), (1500, 180, 0.6), (2700, 260, 0.3)], 0.6, 0.08, 2.4), 1.7), 2), 0, 2.2, 0.5, 0.05))
velo = np.zeros(int(1.5 * HZ))
clic = coupe(filtre(lire(R + "metalClick"), 1500), 0, 0.03, 0.02)
for i in range(18):
    p = int(i * len(velo) / 18)
    velo[p:p + len(clic)] += clic * hasard.uniform(0.6, 1.0)
garder("moteur_velo", velo, 0.35)
garder("demarreur", coupe(lire(O + "car_start-1"), 0, 2.2, 1.0))
garder("portiere", melange((lire(R + "metalLatch"), 0.4, 0), (ton(lire(I + "impactPlate_heavy_002"), 0.8), 0.5, 0.28), (ton(lire(R + "doorClose_2"), 0.85), 1, 0.2)))
garder("enfourcher", lire(R + "handleSmallLeather"))
garder("klaxon", lire(O + "car_horn-1"))
garder("sonnette", lire(O + "bicycle_bell-1"))
garder("choc_vehicule", [lire(O + "car_crash-1"), lire(O + "car_crash-2")])
garder("derapage", [lire(F + "tire_skid-2"), lire(F + "tire_skid-3")])
garder("essence", lire(O + "pour-2"))
garder("siphon", coupe(lire(O + "bubbles-1"), 0, 2.0, 0.5))
garder("reparer", coupe(lire(O + "wrench-2"), 0, 2.5, 0.3))

# ------------------------------------------------------------------ Zombies
Z = {i: lire(f"{O}zombie-{i}") for i in range(1, 6)}
G = {i: lire(f"{O}roar-{i}") for i in range(1, 6)}

def gorge(x, k, sous=0.5):
    """La même voix, doublée une octave plus bas."""
    x = ton(x, k)
    return filtre(melange((x, 1, 0), (coupe(ton(x, 0.55), 0, len(x) / HZ * 1.15, 0.5), sous, 0.02)), 70, 6000)

garder("zombie_rale", [gorge(Z[1], 0.7), gorge(Z[2], 0.62), gorge(Z[4], 0.55), gorge(Z[3], 0.6), gorge(Z[5], 0.58), gorge(lire(F + "burp-4"), 0.6, 0.3), gorge(Z[2], 0.8)])
garder("zombie_repere", [gorge(Z[1], 0.95), gorge(Z[2], 0.9), melange((gorge(Z[3], 0.8), 1, 0), (gorge(G[1], 1.1), 0.6, 0.15))])
garder("zombie_attaque", [gorge(Z[3], 0.95, 0.4), gorge(Z[4], 0.9, 0.4), gorge(Z[5], 0.9, 0.4), gorge(G[5], 1.1, 0.3)])
chute = ton(lire(I + "impactSoft_heavy_002"), 0.65)
garder("zombie_mort", [melange((coupe(gorge(x, k), 0, None, 0.5), 1, 0), (chute, 0.8, 0.55)) for x, k in ((Z[2], 0.7), (Z[1], 0.62), (Z[5], 0.5))])
meute = [gorge(Z[1 + i % 5], 0.55 + 0.09 * (i * 3 % 5)) for i in range(11)]
garder("horde", coupe(reverb(filtre(melange(*[(x, 0.5 + 0.5 * (i % 3 == 0), i * 0.27) for i, x in enumerate(meute)]), 90, 3200), 2.0, 0.6, 1800), 0, 5.5, 2.0))
cri = lire(O + "scream-1")
garder("zombie_hurlement", coupe(reverb(melange((filtre(ton(cri, 0.72), 0, 5000), 1, 0), (gorge(G[3], 1.1), 0.7, 0), (ton(cri, 0.69), 0.5, 0.03)), 1.5, 0.35), 0, 3.5, 1.2))
garder("zombie_acide", [melange((ton(c, 0.65), 1, 0), (coupe(lire(O + "hiss-1"), 0, None, 0.5), 0.35, 0.08)) for c in chair[:3]])

# ------------------------------------------------------------------ Le reste, au passage
garder("ramasser", suite(R + "cloth", 1, 2, 3, 4))
garder("joueur_blesse", [lire(F + "gasp-1"), lire(F + "gasp-2")])
for qui in ("joueur", "soldat", "bandit", "voyageur"):
    garder(qui + "_mort", melange((ton(lire(F + "gasp-2"), 0.75), 0.6, 0), (chute, 1, 0.45)))
garder("animal_mort", melange((chute, 1, 0.1), (traine, 0.3, 0)))
garder("construction", [coupe(lire(f"{O}hammer-{i}"), 0, 0.8, 0.2) for i in (1, 2, 3)])
garder("destruction", [melange((ton(lire(f"{I}impactWood_heavy_00{i}"), 0.75), 1, 0), (ton(craque[1], 0.7), 0.6, 0.05), (lire(f"{I}impactPlank_medium_00{i}"), 0.5, 0.2)) for i in (0, 1, 2)])
garder("porte", [lire(R + "doorOpen_1"), lire(R + "doorOpen_2")])
garder("coffre", melange((lire(R + "metalLatch"), 0.5, 0), (ton(lire(R + "creak2"), 0.9), 1, 0.1)))
garder("cage", lire(F + "gate-1"))
garder("pluie", boucle(lire(O + "rain-2"), 1.0), 0.5)
garder("fabriquer", [coupe(lire(O + "sawing-1"), 0, 1.4, 0.2), coupe(lire(O + "hammer-4"), 0, 1.0, 0.2)])
garder("manger", suite(O + "eat-", 1, 2, 3, 4))
garder("boire", suite(O + "drink-", 2, 4, 5))
garder("eau", [lire(O + "splash-2"), lire(O + "splash-3")])
garder("feu", coupe(filtre(lire(O + "campfire-1"), 60), 0, 2.0, 0.8, 0.1))
garder("brasier", melange((filtre(ton(jet, 0.45), 60, 1500), 1, 0), (coupe(ton(lire(I + "impactGlass_heavy_000"), 1.0), 0), 0.7, 0), (coupe(lire(O + "campfire-1"), 1, 4, 1.5), 0.5, 0.2)))
garder("alarme", [melange(*[(lire(f"{I}impactTin_medium_00{(i + j) % 5}"), 1 - 0.12 * i, i * 0.11) for i in range(5)]) for j in (0, 2)])
sonne = lire(O + "alarm-1")
garder("leurre", coupe(np.tile(sonne, 3), 0, 2.0, 0.05))
garder("piege_machoires", melange((lire(I + "impactMetal_heavy_001"), 1, 0), (lire(R + "metalLatch"), 0.6, 0.04)))
garder("piege_balancier", melange((ton(souffle[0], 0.4), 1, 0), (lire(I + "impactWood_heavy_003"), 0.9, 0.3)))
garder("piege_declic", lire(R + "metalClick"))
garder("piege_tendu", coupe(lire(O + "wrench-2"), 0, 1.2, 0.2))
garder("vente", [lire(R + "handleCoins"), lire(R + "handleCoins2")])
garder("achat", [lire(R + "handleCoins2"), lire(R + "handleCoins")])
garder("clic", lire(U + "click3"))
garder("cloche", melange((lire(O + "bell-1"), 1, 0), (lire(O + "bell-1"), 1, 0.9), (lire(O + "bell-1"), 1, 1.8)))
garder("arene", melange((ton(lire(O + "clang-1"), 0.6), 1, 0), (coupe(lire(O + "crowd-1"), 0, 5, 2.5, 0.8), 0.6, 0.3)))
chiens = suite(O + "dog-", 1, 2, 3, 4)
garder("chien_attaque", chiens)
garder("chien_alerte", gorge(G[4], 1.5, 0.2))
garder("loup_attaque", [ton(x, 0.78) for x in chiens])
garder("renard_attaque", [ton(x, 1.45) for x in chiens[:2]])
garder("sanglier_attaque", [lire(F + "pig-2"), ton(lire(F + "pig-3"), 0.8)])
for bete, k in (("ours", 0.85), ("ours_blanc", 0.75), ("tigre", 1.0), ("panthere", 1.15), ("puma", 1.25)):
    garder(bete + "_attaque", [ton(G[4], k), ton(G[5], k)])
garder("vache_attaque", lire(O + "cow-1"))
garder("taureau_attaque", ton(lire(O + "cow-1"), 0.75))
garder("cheval_attaque", lire(O + "horse-1"))
garder("ane_attaque", ton(lire(O + "horse-1"), 0.8))


def ecrire(cas):
    nom, x = cas
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(HZ), "-ac", "1", "-i", "-", "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "4", f"{OUT}/{nom}.ogg"], input=x.astype(np.float32).tobytes(), check=True)

os.makedirs(OUT, exist_ok=True)
if sys.argv[3:]:
    sorties = {n: x for n, x in sorties.items() if n.startswith(tuple(sys.argv[3:]))}
with ThreadPoolExecutor(4) as e:
    list(e.map(ecrire, sorties.items()))
print(len(sorties), "sons ;", sum(os.path.getsize(f"{OUT}/{n}.ogg") for n in sorties) // 1024, "Ko")
print("tirs trouvés :", [len(t) for t in (T1, T2, T3, T4)], "battements du rotor :", len(d))
