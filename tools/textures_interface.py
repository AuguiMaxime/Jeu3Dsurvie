"""Fabrique les textures de l'interface (bois, cuir, parchemin, laiton) dans assets/interface.
Tout est calculé ici, aucune image extérieure.   python3 tools/textures_interface.py"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

DOSSIER = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "interface")
rng = np.random.default_rng(7)


def bruit(h, l, ch, cl):
	"""Bruit doux qui se répète sans couture : ch x cl cellules."""
	g = rng.random((ch, cl)).astype(np.float32)
	g = np.pad(g, 3, mode="wrap")
	eh, el = h / ch, l / cl
	im = Image.fromarray(g, "F").resize((round((cl + 6) * el), round((ch + 6) * eh)), Image.BICUBIC)
	y, x = round(3 * eh), round(3 * el)
	return np.asarray(im)[y:y + h, x:x + l]


def nuages(h, l, base):
	return sum(bruit(h, l, max(2, round(h / c)), max(2, round(l / c))) * p for c, p in ((base, .5), (base / 2.5, .3), (base / 6, .2)))


def bois(h, l, clair, fonce, planche=0):
	"""Veines horizontales ; « planche » : hauteur d'une planche."""
	v = bruit(h, l, max(2, h // 3), 3) * .45 + bruit(h, l, max(2, h // 9), 2) * .35 + bruit(h, l, h // 2, max(2, l // 24)) * .2
	v = np.clip((v - .5) * 1.9 + .5, 0, 1)
	c = np.array(fonce) + (np.array(clair) - np.array(fonce)) * v[..., None]
	if planche:
		y = np.arange(h) % planche
		ton = rng.uniform(.86, 1.1, h // planche + 1)[np.arange(h) // planche]
		ton = ton * np.where(y == 0, .35, np.where(y == 1, .7, np.where(y == 2, 1.15, 1)))
		c = c * ton[:, None, None]
	return c


def distance(h, l):
	y, x = np.mgrid[0:h, 0:l]
	return np.minimum(np.minimum(x, l - 1 - x), np.minimum(y, h - 1 - y)).astype(np.float32)


def coins(h, l, r):
	"""Opacité d'un rectangle aux coins arrondis."""
	m = Image.new("L", (l * 4, h * 4), 0)
	ImageDraw.Draw(m).rounded_rectangle((0, 0, l * 4 - 1, h * 4 - 1), r * 4, fill=255)
	return np.asarray(m.resize((l, h), Image.LANCZOS)).astype(np.float32)


def image(c, a=None):
	c = np.clip(c, 0, 255)
	if a is None:
		a = np.full(c.shape[:2], 255.)
	return Image.fromarray(np.dstack([c, np.clip(a, 0, 255)]).astype(np.uint8), "RGBA")


def clou(im, x, y, r, metal=(150, 122, 74)):
	k = 6
	n = int(r * 2 + 6)
	p = Image.new("RGBA", (n * k, n * k), (0, 0, 0, 0))
	d = ImageDraw.Draw(p)
	c = n * k / 2
	rond = lambda dx, dy, q, f: d.ellipse((c + dx * k - q * k, c + dy * k - q * k, c + dx * k + q * k, c + dy * k + q * k), fill=f)
	rond(.4, .9, r + .8, (0, 0, 0, 130))
	rond(0, 0, r, tuple(int(m * .45) for m in metal) + (255,))
	rond(-.1, -.2, r * .82, metal + (255,))
	rond(-r * .28, -r * .34, r * .34, tuple(min(255, int(m * 1.55)) for m in metal) + (255,))
	p = p.resize((n, n), Image.LANCZOS)
	im.alpha_composite(p, (round(x - n / 2), round(y - n / 2)))


def enregistrer(im, nom):
	im.save(os.path.join(DOSSIER, nom + ".png"))


CUIR_CLAIR, CUIR_FONCE = (47, 37, 28), (27, 21, 16)
BOIS_CLAIR, BOIS_FONCE = (128, 88, 52), (70, 45, 26)
SOMBRE_CLAIR, SOMBRE_FONCE = (74, 53, 35), (42, 29, 19)


def cadre():
	"""Grande fenêtre : cuir sombre dans un cadre de bois ferré. Marges de 44, milieu répétable de 360."""
	m, n = 44, 360
	t = n + 2 * m
	y, x = np.mgrid[0:t, 0:t]
	dans = lambda a: a[(y - m) % n, (x - m) % n]
	grain = nuages(n, n, 60) * .6 + bruit(n, n, n // 3, n // 3) * .4
	c = np.array(CUIR_FONCE) + (np.array(CUIR_CLAIR) - np.array(CUIR_FONCE)) * dans(np.clip((grain - .5) * 1.6 + .45, 0, 1))[..., None]
	d = distance(t, t)
	larg = 15
	c *= np.clip(.55 + (d - larg) / 26, .55, 1)[..., None]                 # ombre portée du cadre
	h, v = dans(np.dstack([bois(n, n, BOIS_CLAIR, BOIS_FONCE)])), dans(np.swapaxes(bois(n, n, BOIS_CLAIR, BOIS_FONCE), 0, 1))
	couche = np.minimum(y, t - 1 - y) < np.minimum(x, t - 1 - x)
	b = np.where(couche[..., None], h, v)
	b *= np.select([d < 1, d < 2.5, d < 4, d > larg - 1.5, d > larg - 3], [.3, 1.35, 1.12, .35, .75], 1.0)[..., None]
	b *= np.where(np.abs(np.minimum(y, t - 1 - y) - np.minimum(x, t - 1 - x)) < 1, .5, 1)[..., None]      # onglet des angles
	c = np.where((d < larg)[..., None], b, c)
	im = image(c, coins(t, t, 5))
	# Ferrures d'angle
	f = Image.new("L", (t * 3, t * 3), 0)
	e = ImageDraw.Draw(f)
	for sx in (0, 1):
		for sy in (0, 1):
			pts = [(0, 0), (40, 0), (34, 15), (15, 15), (15, 34), (0, 40)]
			e.polygon([(((t - p) if sx else p) * 3, ((t - q) if sy else q) * 3) for p, q in pts], fill=255)
	f = f.resize((t, t), Image.LANCZOS)
	fer = np.array((78, 72, 64)) * (.75 + .5 * dans(nuages(n, n, 14)))[..., None]
	fer *= np.where(d < 2, 1.45, 1)[..., None]
	ombre = Image.new("RGBA", (t, t), (0, 0, 0, 255))
	ombre.putalpha(f.filter(ImageFilter.GaussianBlur(1.6)).point(lambda q: int(q * .8)))
	im.alpha_composite(ombre)
	im.alpha_composite(image(fer, np.minimum(np.asarray(f), coins(t, t, 5))))
	for sx in (0, 1):
		for sy in (0, 1):
			for p, q in ((8, 8), (29, 8), (8, 29)):
				clou(im, t - 1 - p if sx else p, t - 1 - q if sy else q, 2.6, (138, 126, 108))
	enregistrer(im, "cadre")


def plaque():
	"""Petit panneau de planches, pour ce qui flotte à l'écran. Marges de 14, milieu répétable."""
	m, l, h = 14, 260, 64
	tl, th = l + 2 * m, h + 2 * m
	y, x = np.mgrid[0:th, 0:tl]
	c = bois(h, l, SOMBRE_CLAIR, SOMBRE_FONCE, 32)[(y - m) % h, (x - m) % l]
	d = distance(th, tl)
	c = c * np.select([d < 1, d < 2.2, d < 3.2], [.3, 1.6, 1.2], 1.0)[..., None]
	im = image(c, coins(th, tl, 5) * .93)
	for a in (7.5, tl - 8.5):
		for b in (7.5, th - 8.5):
			clou(im, a, b, 2.1)
	enregistrer(im, "plaque")


def bouton(nom, clair, fonce, bord, haut=1.35, opacite=1.0):
	l, h = 120, 44
	c = bois(h, l, clair, fonce)
	d = distance(h, l)
	y = np.arange(h)[:, None] * np.ones((1, l))
	c *= (1.08 - .22 * y / h)[..., None]
	c *= np.select([(d < 3.2) & (d >= 2) & (y < h / 2), (d < 3.2) & (d >= 2)], [haut, .75], 1.0)[..., None]
	c = np.where((d < 2)[..., None], np.array(bord), c)
	enregistrer(image(c, coins(h, l, 4) * opacite), nom)


def case(nom, fond, bord, eclat=0.0):
	n = 72
	c = np.array(fond) * (.75 + .5 * nuages(n, n, 18))[..., None]
	d = distance(n, n)
	y = np.arange(n)[:, None] * np.ones((1, n))
	c = c * np.clip(.5 + (d - 3) / 11 + eclat, .5, 1.15)[..., None] * (.88 + .25 * y / n)[..., None]
	c = np.where((d < 3)[..., None], np.array(bord) * np.where(d < 1, .55, np.where(d < 2, 1.25, .8))[..., None], c)
	enregistrer(image(c, coins(n, n, 5) * .95), nom)


def papier(nom, l, h, m, dechire=3.4, opaque=False):
	"""Parchemin aux bords déchirés. Milieu répétable."""
	tl, th = l + 2 * m, h + 2 * m
	y, x = np.mgrid[0:th, 0:tl]
	g = nuages(h, l, 70) * .65 + bruit(h, l, h // 2, l // 2) * .2 + bruit(h, l, h // 2, max(2, l // 14)) * .15
	g = g[(y - m) % h, (x - m) % l]
	c = np.array((168, 139, 94)) + (np.array((226, 204, 160)) - np.array((168, 139, 94))) * np.clip((g - .5) * 1.7 + .6, 0, 1)[..., None]
	if opaque:
		enregistrer(image(c), nom)
		return
	d = distance(th, tl)
	bx, by = bruit(4, l, 2, l // 9)[0][(x - m) % l], bruit(h, 4, h // 9, 2)[:, 0][(y - m) % h]
	fin = bruit(th, tl, th // 3, tl // 3)
	d = d - np.where(np.minimum(y, th - 1 - y) < np.minimum(x, tl - 1 - x), bx, by) * dechire - fin * 1.6
	c = c * np.clip(.5 + d / 13, .42, 1)[..., None]
	im = image(c, np.clip(d + .5, 0, 1) * 250)
	s = Image.new("RGBA", im.size, (0, 0, 0, 0))
	s.putalpha(Image.fromarray((np.clip(d + .5, 0, 1) * 130).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2)))
	s.alpha_composite(im)
	enregistrer(s, nom)


def jauges():
	l, h = 96, 16
	d = distance(h, l)
	c = np.array((20, 15, 11)) * np.ones((h, l, 1))
	c = np.where((d < 3)[..., None], np.array((122, 92, 52)) * np.select([d < 1, d < 2], [.35, 1.15], .55)[..., None], c)
	enregistrer(image(c, coins(h, l, 3)), "jauge")
	h = 12
	y = np.arange(h)[:, None] * np.ones((1, l))
	t = np.select([y < 1, y < 3], [200, 255], 225 - y * 8.5) * (.86 + .2 * bruit(h, l, 5, 12))
	enregistrer(image(np.repeat(t[..., None], 3, 2)), "jauge_pleine")


def medaillon():
	"""Anneau de laiton usé ; le milieu, vide, laisse voir le niveau dessiné dessous."""
	n = 128
	k = (n - 1) / 2
	y, x = np.mgrid[0:n, 0:n] - k
	r = np.hypot(x, y)
	lum = (-x - y) / np.maximum(r, 1) / 1.42
	bande = np.clip((r - 49) / 12, 0, 1)
	pente = np.cos(bande * np.pi)          # l'intérieur de l'anneau prend la lumière à l'inverse
	c = np.array((132, 101, 56)) * (.82 + .5 * lum * -pente + .3 * (nuages(n, n, 16) - .5) * 2)[..., None]
	c = np.where(((r > 61) | (r < 49.6))[..., None], np.array((24, 17, 11)), c)
	a = np.clip(63 - r, 0, 1) * np.clip(r - 47.5, 0, 1) * 255
	ombre = np.clip((r - 34) / 14, 0, 1) * (r <= 48.5) * 120        # creux
	im = image(np.zeros((n, n, 3)), ombre)
	im.alpha_composite(image(c, a))
	for q in range(4):
		clou(im, k + 55 * np.cos(np.pi / 4 + q * np.pi / 2), k + 55 * np.sin(np.pi / 4 + q * np.pi / 2), 3.2, (150, 122, 74))
	enregistrer(im, "medaillon")


def ruban():
	"""Règle de la boussole : cuir tendu entre deux embouts de laiton."""
	l, h = 460, 34
	c = np.array((52, 37, 25)) * (.7 + .6 * nuages(h, l, 14))[..., None]
	d = distance(h, l)
	y, x = np.mgrid[0:h, 0:l]
	bords = np.minimum(y, h - 1 - y)
	c *= np.select([bords < 1, bords < 3], [.4, 1.3], 1.0)[..., None]
	c = np.where(((bords == 5) & (x % 9 < 5))[..., None], np.array((165, 130, 82)), c)      # couture
	bout = np.minimum(x, l - 1 - x)
	lait = np.array((132, 101, 56)) * (1.3 - .9 * np.abs(y / h - .32) + .25 * (nuages(h, l, 10) - .5))[..., None]
	c = np.where((bout < 20)[..., None], lait * np.select([d < 1, bout > 18], [.35, .45], 1.0)[..., None], c)
	im = image(c, coins(h, l, 5) * .95)
	for a in (10, l - 11):
		clou(im, a, h / 2 - .5, 3.2, (170, 140, 90))
	enregistrer(im, "ruban")


def touche():
	n = 32
	d = distance(n, n)
	y = np.arange(n)[:, None] * np.ones((1, n))
	c = np.array((205, 168, 104)) * (1.1 - .3 * y / n + .2 * (nuages(n, n, 8) - .5))[..., None]
	c *= np.select([d < 1, (d < 2.5) & (y < n / 2), (y > n - 5)], [.35, 1.2, .62], 1.0)[..., None]
	enregistrer(image(c, coins(n, n, 5)), "touche")


os.makedirs(DOSSIER, exist_ok=True)
cadre()
plaque()
bouton("bouton", (92, 65, 41), (58, 39, 24), (30, 20, 13))
bouton("bouton_survol", (122, 87, 53), (80, 54, 32), (190, 146, 78))
bouton("bouton_presse", (158, 104, 48), (112, 68, 28), (226, 178, 96), .8)
bouton("bouton_eteint", (54, 44, 34), (38, 30, 23), (26, 20, 15), 1.1, .75)
case("case", (50, 38, 28), (104, 80, 50))
case("case_survol", (68, 51, 36), (188, 146, 82), .1)
case("case_choisie", (118, 78, 36), (228, 180, 98), .15)
papier("papier", 300, 150, 18)
papier("papier_carte", 512, 512, 0, opaque=True)
jauges()
medaillon()
ruban()
touche()
