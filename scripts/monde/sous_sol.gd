class_name SousSol
extends RefCounted
## Une carte souterraine à part : grotte géante ou ville souterraine, livrée vide, à garnir dans l'éditeur.
## Elle est rangée loin à l'est du monde, posée sur sa propre grille : hauteur du sol et espace libre au-dessus.
## Ne jamais changer la forme d'un plan existant : Max a posé des choses dedans. En ajouter un autre en fin de liste.

const PLANS := {
	"alpha": {"nom": "Grotte Alpha", "carte": "carte_alpha", "taille": 480.0, "pas": 2.0, "graine": 101, "salles": 9, "teinte": Color(0.95, 0.92, 0.88), "brillant": 0.2},
	"beta": {"nom": "Grotte Bêta", "carte": "carte_beta", "taille": 480.0, "pas": 2.0, "graine": 202, "salles": 10, "teinte": Color(0.80, 1.02, 1.30), "brillant": 0.9},
	"gamma": {"nom": "Grotte Gamma", "carte": "carte_gamma", "taille": 528.0, "pas": 2.0, "graine": 303, "salles": 12, "teinte": Color(1.30, 0.92, 0.66), "brillant": 0.05},
	"delta": {"nom": "Grotte Delta", "carte": "carte_delta", "taille": 528.0, "pas": 2.0, "graine": 404, "salles": 12, "teinte": Color(0.74, 0.88, 0.58), "brillant": 0.6},
	"epsilon": {"nom": "Grotte Epsilon", "carte": "carte_epsilon", "taille": 576.0, "pas": 2.0, "graine": 505, "salles": 14, "teinte": Color(1.10, 0.68, 0.64), "brillant": 0.4},
	"ville": {"nom": "Ville souterraine", "carte": "carte_ville", "taille": 720.0, "pas": 4.0, "graine": 606, "salles": 0, "teinte": Color(0.82, 0.86, 0.95), "brillant": 0.1},
}
const BASE := 40.0           # altitude du sol : bien au-dessus de la mer
const ECART := 900.0         # entre deux cartes souterraines
const LOIN := 1200.0         # entre le bord du monde et la première
const BLOC := 24             # cases par morceau affiché
const ROC := 1.6             # en dessous de cet espace libre, c'est de la roche pleine

var id := ""
var nom := ""
var carte := ""              # objet qui l'ouvre
var taille := 0.0
var demi := 0.0
var pas := 2.0
var n := 0                   # points par côté
var centre := Vector3.ZERO
var sol := PackedFloat32Array()
var vide := PackedFloat32Array()     # 0 = roche
var modifie := false                 # retouché dans l'éditeur
var pret := false
var peint: Peinture                  # sols peints dans l'éditeur
var coeurs := []                     # centre de chaque salle d'origine
var _b := FastNoiseLite.new()


## Toutes les cartes souterraines d'un monde, avec ce que l'éditeur y a creusé.
static func toutes(bord: float, retouches: Retouches) -> Array[SousSol]:
	var r: Array[SousSol] = []
	for i: String in PLANS:
		var s := SousSol.new()
		var p: Dictionary = PLANS[i]
		s.id = i
		s.nom = p["nom"]
		s.carte = p["carte"]
		s.taille = p["taille"]
		s.demi = s.taille / 2.0
		s.pas = p["pas"]
		s.n = int(s.taille / s.pas) + 1
		s.centre = Vector3(bord + LOIN + r.size() * ECART, BASE, 0)
		s.peint = Peinture.new(Vector2(s.centre.x - s.demi, s.centre.z - s.demi), s.taille)
		s.peint.importer(retouches.sols.get(i, {}) if retouches else {})
		var f: Dictionary = retouches.sous_sols.get(i, {}) if retouches else {}
		if f.has("sol") and f["sol"].size() == s.n * s.n and f["vide"].size() == s.n * s.n:
			s.sol = f["sol"].duplicate()
			s.vide = f["vide"].duplicate()
			s.modifie = true
			s.pret = true
		r.append(s)
	return r


func contient(p: Vector3) -> bool:
	return absf(p.x - centre.x) <= demi and absf(p.z - centre.z) <= demi


## Là où l'on arrive, au sud ; la porte de sortie est juste derrière.
func arrivee() -> Vector3:
	var p := centre + Vector3(0, 0, demi - 34.0)
	p.y = hauteur(p.x, p.z)
	return p


func porte() -> Vector3:
	var p := centre + Vector3(0, 0, demi - 25.0)
	p.y = hauteur(p.x, p.z)
	return p


func hauteur(x: float, z: float) -> float:
	return BASE if sol.is_empty() else _lire(sol, x, z)


## Hauteur libre entre le sol et la voûte.
func espace(x: float, z: float) -> float:
	return 0.0 if vide.is_empty() else _lire(vide, x, z)


func _lire(t: PackedFloat32Array, x: float, z: float) -> float:
	var fx := clampf((x - centre.x + demi) / pas, 0.0, n - 1.001)
	var fz := clampf((z - centre.z + demi) / pas, 0.0, n - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	fx -= ix
	fz -= iz
	var i := iz * n + ix
	if fx + fz <= 1.0:
		return t[i] + (t[i + 1] - t[i]) * fx + (t[i + n] - t[i]) * fz
	return t[i + n + 1] + (t[i + n] - t[i + n + 1]) * (1.0 - fx) + (t[i + 1] - t[i + n + 1]) * (1.0 - fz)


# ============================================================ Forme de départ

func preparer() -> void:
	if pret:
		return
	pret = true
	var p: Dictionary = PLANS[id]
	var a := RandomNumberGenerator.new()
	a.seed = p["graine"]
	_b.seed = p["graine"]
	_b.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_b.frequency = 0.02
	_b.fractal_octaves = 3
	sol.resize(n * n)
	sol.fill(BASE)
	vide.resize(n * n)
	vide.fill(0.0)
	var entree := Vector2(0, demi - 34.0)
	if p["salles"] == 0:
		_salle(Vector2(0, -20), demi - 42.0, 62.0, 0.03)
		_tunnel(entree, Vector2(0, demi - 110.0), 12.0, 12.0)
		_salle(entree, 20.0, 13.0)
		return
	# Des salles tirées au hasard, assez loin les unes des autres ; la dernière est la plus grande
	var salles := [[entree, 19.0, 9.0, 0.0]]
	var essai := 0
	while salles.size() <= p["salles"] and essai < 4000:
		essai += 1
		var grande: bool = salles.size() == 1
		var r := 62.0 if grande else a.randf_range(23.0, 44.0)
		var c := Vector2(a.randf_range(-1, 1), a.randf_range(-1, 1)) * (demi - r - 16.0)
		if grande:
			c = Vector2(a.randf_range(-0.3, 0.3) * demi, -demi + r + 20.0)
		if salles.all(func(s): return c.distance_to(s[0]) > r + s[1] + 7.0):
			salles.append([c, r, 34.0 if grande else r * a.randf_range(0.42, 0.62), a.randf_range(-6.0, 5.0)])
	# Chaque salle rejoint la plus proche déjà reliée ; quelques passages en plus font des boucles
	var reliees := [salles[0]]
	var reste := salles.slice(1)
	var liens := []
	while not reste.is_empty():
		var mieux := [INF, null, null]
		for x: Array in reliees:
			for y: Array in reste:
				var d: float = x[0].distance_to(y[0])
				if d < mieux[0]:
					mieux = [d, x, y]
		liens.append([mieux[1], mieux[2]])
		reliees.append(mieux[2])
		reste.erase(mieux[2])
	for x: Array in salles:
		var voisines := salles.filter(func(y): return y != x and not [x, y] in liens and not [y, x] in liens)
		voisines.sort_custom(func(u, v): return u[0].distance_to(x[0]) < v[0].distance_to(x[0]))
		if a.randf() < 0.4 and not voisines.is_empty():
			liens.append([x, voisines[0]])
	for l: Array in liens:
		var m: Vector2 = (l[0][0] + l[1][0]) / 2.0 + Vector2.from_angle(a.randf() * TAU) * a.randf_range(3.0, 12.0)
		var r := a.randf_range(7.0, 11.0)
		_tunnel(l[0][0], m, r, r * 1.05)
		_tunnel(m, l[1][0], r, r * 1.05)
	for s: Array in salles:
		_salle(s[0], s[1], s[2])
	# Le sol monte et descend doucement d'une salle à l'autre
	for iz in n:
		for ix in n:
			var i := iz * n + ix
			var q := Vector2(ix * pas - demi, iz * pas - demi)
			var h := 0.0
			var poids := 0.0
			for s: Array in salles:
				var w := 1.0 / pow(maxf(q.distance_to(s[0]) - s[1] * 0.7, 4.0), 2.0)
				h += s[3] * w
				poids += w
			var calme := smoothstep(8.0, 24.0, q.distance_to(entree))
			sol[i] = BASE + (h / poids + _b.get_noise_2d(q.x * 1.6, q.y * 1.6) * 1.1) * calme
			if vide[i] > 0.0:
				vide[i] = maxf(vide[i] + _b.get_noise_2d(q.x * 3.0 + 500.0, q.y * 3.0) * vide[i] * 0.35, ROC + 0.8)
	coeurs = salles.map(func(s): return s[0])
	# Les poches de vide que rien ne relie à l'entrée redeviennent de la roche
	var file := [roundi((entree.y + demi) / pas) * n + roundi((entree.x + demi) / pas)]
	var vus := {file[0]: true}
	while not file.is_empty():
		var i: int = file.pop_back()
		for v: int in [i - 1, i + 1, i - n, i + n]:
			if vide[v] > 0.0 and not vus.has(v):
				vus[v] = true
				file.append(v)
	for i in vide.size():
		if vide[i] > 0.0 and not vus.has(i):
			vide[i] = 0.0


## Bosselle les contours pour qu'aucune paroi ne soit droite.
func _tordre(q: Vector2, force: float) -> Vector2:
	return q + Vector2(_b.get_noise_2d(q.x * 1.8, q.y * 1.8), _b.get_noise_2d(q.x * 1.8 + 300.0, q.y * 1.8)) * force


func _salle(c: Vector2, r: float, h: float, force := 0.28) -> void:
	_tamponner(Rect2(c, Vector2.ZERO).grow(r * 1.35), func(q: Vector2) -> float:
		var d := _tordre(q, r * force).distance_to(c) / r
		return h * (1.0 - pow(d, 4.0)) if d < 1.0 else 0.0)


func _tunnel(u: Vector2, v: Vector2, r: float, h: float) -> void:
	_tamponner(Rect2(u, Vector2.ZERO).expand(v).grow(r * 2.0), func(q: Vector2) -> float:
		var t := _tordre(q, 4.0)
		var d := t.distance_to(Geometry2D.get_closest_point_to_segment(t, u, v)) / r
		return h * (1.0 - pow(d, 4.0)) if d < 1.0 else 0.0)


func _tamponner(z: Rect2, f: Callable) -> void:
	for iz in range(maxi(ceili((z.position.y + demi) / pas), 2), mini(int((z.end.y + demi) / pas), n - 3) + 1):
		for ix in range(maxi(ceili((z.position.x + demi) / pas), 2), mini(int((z.end.x + demi) / pas), n - 3) + 1):
			var h: float = f.call(Vector2(ix * pas - demi, iz * pas - demi))
			if h > ROC and h > vide[iz * n + ix]:
				vide[iz * n + ix] = h


# ============================================================ Maillage

func morceaux() -> int:
	return ceili((n - 1) / float(BLOC))


## [sol, voûte] d'un morceau : tableaux [sommets, normales, couleurs, indices], par rapport au centre. Rien si tout est plein.
func tailler(bx: int, bz: int) -> Array:
	var x0 := bx * BLOC
	var z0 := bz * BLOC
	var l := BLOC + 3            # un point de plus autour, pour que les morceaux se raccordent sans couture
	var ouvert := false
	for iz in range(z0, mini(z0 + BLOC, n - 1) + 1):
		for ix in range(x0, mini(x0 + BLOC, n - 1) + 1):
			ouvert = ouvert or vide[iz * n + ix] > 0.0
	if not ouvert:
		return []
	var pts := [PackedVector3Array(), PackedVector3Array()]
	var nor := [PackedVector3Array(), PackedVector3Array()]
	var cou := PackedColorArray()
	for k in 2:
		pts[k].resize(l * l)
		nor[k].resize(l * l)
	cou.resize(l * l)
	cou.fill(Color(1, 0, 0))
	var creux := PackedByteArray()
	creux.resize(l * l)
	for jz in l:
		for jx in l:
			var ix := clampi(x0 + jx - 1, 0, n - 1)
			var iz := clampi(z0 + jz - 1, 0, n - 1)
			var i := iz * n + ix
			var v := vide[i]
			var haut := 0.0
			var bord := false
			for dz in range(maxi(iz - 1, 0), mini(iz + 1, n - 1) + 1):
				for dx in range(maxi(ix - 1, 0), mini(ix + 1, n - 1) + 1):
					var w := vide[dz * n + dx]
					haut = maxf(haut, w)
					bord = bord or w <= 0.0
			var x := ix * pas - demi
			var z := iz * pas - demi
			if bord:                 # les parois ne suivent pas la grille
				x += _b.get_noise_2d(x * 23.0, z * 23.0) * pas * 0.55
				z += _b.get_noise_2d(x * 23.0 + 900.0, z * 23.0) * pas * 0.55
			var bas := sol[i] - centre.y
			var k := jz * l + jx
			if v > 0.0:
				creux[k] = 1
				pts[0][k] = Vector3(x, bas, z)
				pts[1][k] = Vector3(x, bas + v, z)
			else:                    # le sol et la voûte se rejoignent dans la roche
				var p := Vector3(x, bas + maxf(haut * 0.62, 1.2), z)
				pts[0][k] = p
				pts[1][k] = p
	var ind := [PackedInt32Array(), PackedInt32Array()]
	for jz in l - 1:
		for jx in l - 1:
			var a := jz * l + jx
			var b := a + 1
			var c := a + l
			var d := c + 1
			if creux[a] + creux[b] + creux[c] + creux[d] == 0:
				continue
			var dedans := jx >= 1 and jz >= 1 and jx <= BLOC and jz <= BLOC and x0 + jx <= n - 1 and z0 + jz <= n - 1
			for k in 2:
				var t := [a, b, c, b, d, c] if k == 0 else [a, c, b, b, c, d]
				for q in [0, 3]:
					var nn: Vector3 = (pts[k][t[q + 2]] - pts[k][t[q]]).cross(pts[k][t[q + 1]] - pts[k][t[q]])
					for s in 3:
						nor[k][t[q + s]] += nn
				if dedans:
					ind[k].append_array(t)
	for k in 2:
		for i in l * l:
			nor[k][i] = nor[k][i].normalized() if nor[k][i] != Vector3.ZERO else Vector3.UP
	return [[pts[0], nor[0], cou, ind[0]], [pts[1], nor[1], cou, ind[1]]]
