class_name PlanVille
extends RefCounted
## Plan de la ville, tiré de la graine : rues, terrains à bâtir, remparts, champs et décor.
## Tout est en mètres autour du centre ; chez tous les joueurs le plan est le même.

const RAYON := 90.0         # terrain aplani pour une grande ville
const RAYON_VILLAGE := 54.0
const PAS := 0.5            # finesse du masque de sol

const ENDUITS := [Color(0.80, 0.70, 0.52), Color(0.84, 0.78, 0.66), Color(0.72, 0.60, 0.46), Color(0.70, 0.67, 0.60), Color(0.78, 0.58, 0.45), Color(0.62, 0.64, 0.55), Color(0.60, 0.65, 0.68), Color(0.85, 0.74, 0.60)]
const VOLETS := [Color(0.22, 0.34, 0.30), Color(0.28, 0.36, 0.45), Color(0.45, 0.20, 0.15), Color(0.42, 0.38, 0.28), Color(0.24, 0.26, 0.22)]
const TOITS := [Color(0.42, 0.20, 0.13), Color(0.47, 0.25, 0.16), Color(0.36, 0.19, 0.14), Color(0.20, 0.22, 0.25), Color(0.26, 0.26, 0.27)]

var id := "hauteroche"
var nom := "Hauteroche"
var faction := "libres"      # à qui elle appartient quand elle se gouverne seule
var modele := "ville"        # "ville" (remparts, 34 bâtiments) ou "village" (palissade, une quinzaine)
var dx := 74.0               # demi-longueur de l'enceinte (est-ouest)
var dz := 61.0               # demi-largeur (nord-sud)
var coin := 18.0             # coins coupés
var ouverture := 7.0         # largeur des portes de la ville
var enclos := Vector2(13.4, 7.6)       # blobs à vendre, au bord de la place
var rondes: Array[Vector2] = [Vector2(38, 34), Vector2(-38, 34), Vector2(-38, -34), Vector2(38, -34), Vector2(0, 28), Vector2(55, 0), Vector2(-55, 0), Vector2(12, 0)]
var groupes: Array[Vector2] = [Vector2(-10, -7), Vector2(-3, 8), Vector2(9.6, 4.6), Vector2(13, -4), Vector2(-14, -2), Vector2(2, -10), Vector2(30, 1), Vector2(-30, -1), Vector2(0, 21), Vector2(-3, -5)]
var postes := {"chantier": Vector2(39, 48), "bois": Vector2(36.5, 42.4), "epaves": [Vector2(61.2, 38.0), Vector2(-60.4, -38.6), Vector2(57.6, -38.2)]}
var centre := Vector3.ZERO
var terrains: Array[Dictionary] = []    # {type, x, z, rot, l, p, etages, graine, style, nom, logement}
var rues: Array[Rect2] = []
var cours: Array[Rect2] = []
var champs: Array[Rect2] = []
var enceinte := PackedVector2Array()
var portes: Array[Dictionary] = []      # {pos, rot}
var etals: Array[Dictionary] = []       # {pos, rot} dans la halle du marché
var halle := Rect2()
var decor: Array[Dictionary] = []       # {modele, x, z, rot, ech, solide}
var lampadaires: Array[Vector2] = []
var cimetiere := Rect2()
var _masque: Image
var _alea := RandomNumberGenerator.new()


func _init(graine: int, c: Vector3, genre := "ville") -> void:
	centre = c
	modele = genre
	_alea.seed = graine * 31 + 7
	if modele == "village":
		_tracer_village()
		return
	_tracer_rues()
	_tracer_enceinte()
	_placer_batiments()
	_placer_decor()


## Un village : une place, une rue, une douzaine de maisons et des champs, derrière une palissade.
func _tracer_village() -> void:
	dx = 45.0
	dz = 38.0
	coin = 12.0
	ouverture = 6.0
	enclos = Vector2(11.5, 7.6)
	rondes = [Vector2(38, 0), Vector2(-38, 0), Vector2(-10, -8), Vector2(10, -8), Vector2(0, 13)]
	groupes = [Vector2(-9, -6), Vector2(-2, 8), Vector2(9, -5), Vector2(-12, -2), Vector2(1, -8), Vector2(26, 0), Vector2(-26, 0)]
	postes = {"chantier": Vector2(12.5, -8.5), "bois": Vector2(-37.5, 17.0), "epaves": [Vector2(37.0, 17.0), Vector2(36.0, 17.6)]}
	rues = [Rect2(-dx - 14, -3.5, dx * 2 + 28, 7), Rect2(-15, -11, 30, 22), Rect2(-15, 11, 30, 5)]
	_tracer_enceinte()
	portes.pop_back()          # deux portes seulement
	_batir("mairie", 0, -18.0, 0)
	_batir("taverne", 23.0, -10.6, 0)
	_batir("infirmerie", -23.0, -9.8, 0)
	_batir("forge", 22.5, 9.8, PI)
	_batir("entrepot", -24.0, 10.4, PI)
	halle = Rect2(-13.0, 3.0, 8.6, 7.0)
	for i in 2:
		for c in [-1, 1]:
			etals.append({"pos": Vector2(halle.get_center().x + c * 2.5, halle.position.y + 1.8 + i * 3.3), "rot": -PI / 2 if c > 0 else PI / 2})
	_rangee(["petite_maison"], 30.5, 41.0, -3.5, true)
	_rangee(["petite_maison"], -41.0, -30.8, -3.5, true)
	_rangee(["petite_maison"], 30.5, 41.0, 3.5, false)
	_rangee(["petite_maison"], -42.0, -32.0, 3.5, false)
	_rangee(["maison", "petite_maison", "maison"], -16.0, 16.0, 15.0, false)
	_rangee(["maison"], 11.0, 24.0, -20.0, true)
	_rangee(["petite_maison"], -23.5, -11.5, -20.0, true)
	cimetiere = Rect2(-7, -35, 14, 9)
	champs = [Rect2(-34, 19.5, 16, 12), Rect2(18, 19.5, 16, 12)]
	for t in terrains:
		cours.append(_emprise(t).grow(2.0))
	for x in [-34.0, -20.0, 20.0, 34.0]:
		lampadaires.append(Vector2(x, -3.3 if absf(x) < 30.0 else 3.3))
	lampadaires.append_array([Vector2(-14, -10), Vector2(14, -10), Vector2(-14, 12)])
	for k in 4:
		var a := k * PI / 2 + PI / 4
		_objet("mobilier/banc", 4.0 + cos(a) * 4.8, sin(a) * 4.8, atan2(-cos(a), -sin(a)), 1.25)
	_objet("props/van", 38.0, 20.0, 0.4, 1.0)
	_objet("ressources/wood-log-stack", -37.5, 19.5, 0.2, 1.2)
	for essai in 26:
		var q := Vector2(_alea.randf_range(-dx + 6, dx - 6), _alea.randf_range(-dz + 4, dz - 4))
		if _libre(q, 1.1) and dedans(q, 3.0) and not rues.any(func(r: Rect2): return r.grow(0.8).has_point(q)):
			_objet(["ville/tonneau", "ville/caisses", "ressources/pallet-wood", "foret/bush-1-e", "foret/tree-1-a"][_alea.randi() % 5], q.x, q.y, _alea.randf() * TAU, 0.85)
	_cultiver()


func _tracer_rues() -> void:
	rues.append(Rect2(-dx - 14, -4.5, dx * 2 + 28, 9))           # grand-rue
	rues.append(Rect2(-4.5, 0, 9, dz + 14))                      # avenue du sud
	rues.append(Rect2(-19, -14, 38, 28))                         # place centrale
	for z in [-34.0, 34.0]:
		rues.append(Rect2(-dx + 6, z - 3, dx * 2 - 12, 6))
	for x in [-38.0, 38.0]:
		rues.append(Rect2(x - 3, -34, 6, 68))


func _tracer_enceinte() -> void:
	enceinte = PackedVector2Array([Vector2(-dx + coin, -dz), Vector2(dx - coin, -dz), Vector2(dx, -dz + coin), Vector2(dx, dz - coin),
		Vector2(dx - coin, dz), Vector2(-dx + coin, dz), Vector2(-dx, dz - coin), Vector2(-dx, -dz + coin)])
	portes = [{"pos": Vector2(dx, 0), "rot": PI / 2}, {"pos": Vector2(-dx, 0), "rot": -PI / 2}, {"pos": Vector2(0, dz), "rot": 0.0}]


func _placer_batiments() -> void:
	# Autour de la place
	_batir("mairie", 0, -21.5, 0)
	_batir("taverne", 26.5, -11.5, 0)
	_batir("infirmerie", -26.5, -10.8, 0)
	_batir("caserne", -26.5, 11.0, PI)
	_batir("boulangerie", 26.0, 11.0, PI)
	halle = Rect2(-15.5, 3.0, 9.5, 10.0)
	for i in 3:
		for c in [-1, 1]:
			etals.append({"pos": Vector2(halle.get_center().x + c * 2.7, halle.position.y + 1.9 + i * 3.1), "rot": -PI / 2 if c > 0 else PI / 2})
	# Grand-rue, puis les deux rues parallèles
	_rangee(["petite_maison", "forge", "petite_maison"], 41.5, 72, -4.5, true)
	_rangee(["immeuble", "maison"], -71, -42, -4.5, true)
	_rangee(["entrepot", "maison"], 42, 71, 4.5, false)
	_rangee(["petite_maison", "petite_maison", "petite_maison"], -71, -42, 4.5, false)
	_rangee(["ecole", "maison"], 5.5, 34.5, 31.0, true)
	_rangee(["maison", "maison"], -34.5, -5.5, 31.0, true)
	_rangee(["petite_maison", "maison"], 42, 70, 31.0, true)
	_rangee(["maison", "immeuble"], -70, -42, 31.0, true)
	_rangee(["maison", "maison"], 5.5, 34.5, 37.0, false)
	_rangee(["petite_maison", "maison"], -34.5, -5.5, 37.0, false)
	_rangee(["grange"], 42, 56, 37.0, false)
	_rangee(["maison", "maison", "petite_maison"], -34, 3, -37.0, true)
	_rangee(["chapelle"], 5, 20, -37.0, true)
	_rangee(["petite_maison"], 42, 54, -37.0, true)
	_rangee(["maison", "maison"], 41.5, 66, -31.0, false)
	_rangee(["petite_maison", "maison"], -66, -41.5, -31.0, false)
	_rangee(["petite_maison"], 11, 34.5, -31.0, false)
	_rangee(["maison"], -34.5, -11, -31.0, false)
	cimetiere = Rect2(21.5, -52, 15, 13)
	champs = [Rect2(-56, -56, 19, 17), Rect2(-56, 39.5, 19, 16.5), Rect2(-31, 48.5, 23, 9), Rect2(8, 48.5, 24, 9)]
	# Cours de terre derrière et entre les maisons
	for t in terrains:
		var d := _emprise(t)
		cours.append(d.grow(2.0))


## Aligne des bâtiments au bord d'une rue. nord = du côté nord de la rue, façade vers le sud.
func _rangee(types: Array, x0: float, x1: float, bord: float, nord: bool) -> void:
	var tailles := []
	var total := 0.0
	for t: String in types:
		var d: Dictionary = Batiment.PLANS[t]
		var taille := Vector2(snappedf(_alea.randf_range(d["l"][0], d["l"][1]), 0.1), snappedf(_alea.randf_range(d["p"][0], d["p"][1]), 0.1))
		if total + taille.x + 0.8 * types.size() > x1 - x0:
			taille.x = d["l"][0]
		tailles.append(taille)
		total += taille.x
	var jeu := (x1 - x0 - total) / types.size()
	var x := x0
	for i in types.size():
		var t: Vector2 = tailles[i]
		var recul := _alea.randf_range(0.7, 1.5)
		x += jeu / 2 + t.x / 2
		_batir(types[i], x, bord - recul - t.y / 2 if nord else bord + recul + t.y / 2, 0.0 if nord else PI, t)
		x += t.x / 2 + jeu / 2


func _batir(type: String, x: float, z: float, rot: float, taille := Vector2.ZERO) -> void:
	var d: Dictionary = Batiment.PLANS[type]
	if taille == Vector2.ZERO:
		taille = Vector2(d["l"][0], d["p"][0])
	var logement := type in ["maison", "petite_maison", "immeuble"]
	var g := _alea.randi()
	terrains.append({"type": type, "x": x, "z": z, "rot": rot, "l": taille.x, "p": taille.y, "etages": _alea.randi_range(d["etages"][0], d["etages"][1]),
		"graine": g, "style": _style(type, g), "nom": d["nom"], "logement": logement})


static func _style(type: String, g: int) -> Dictionary:
	var a := RandomNumberGenerator.new()
	a.seed = g
	var mur: Array
	var r := a.randf()
	if type in ["forge", "entrepot", "caserne"] or (r < 0.2 and type != "mairie"):
		mur = ["brique", Color(0.78, 0.70, 0.66)]
	elif type == "chapelle" or (r < 0.38 and type != "mairie"):
		mur = ["brique_blanche", Color(0.82, 0.77, 0.68)]
	else:
		mur = ["enduit", ENDUITS[a.randi() % ENDUITS.size()] if type != "mairie" else ENDUITS[1], snappedf(a.randf_range(0.2, 0.36), 0.04)]
	return {"graine": g, "mur": mur, "interieur": ["enduit", [Color(0.74, 0.69, 0.60), Color(0.68, 0.70, 0.64), Color(0.76, 0.66, 0.55)][a.randi() % 3]],
		"sol": ["carrelage", Color(0.72, 0.68, 0.62)] if type in ["infirmerie", "boulangerie", "mairie", "chapelle"] else (["beton_sol", Color(0.95, 0.90, 0.82)] if type in ["forge", "entrepot", "grange"] else ["parquet", Color(0.66, 0.62, 0.58)]),
		"pierre": ["beton", Color(0.62, 0.58, 0.51)], "bois": ["bois_peint", [Color(0.72, 0.69, 0.62), Color(0.38, 0.29, 0.20), Color(0.30, 0.36, 0.33)][a.randi() % 3]],
		"volets": VOLETS[a.randi() % VOLETS.size()] if type in ["maison", "petite_maison", "immeuble", "taverne", "boulangerie"] and a.randf() < 0.8 else null,
		"toit": ["tuiles", TOITS[a.randi() % 3] if type != "mairie" and type != "chapelle" else TOITS[3], snappedf(a.randf_range(0.2, 0.45), 0.05)],
		"pente": snappedf(a.randf_range(0.62, 0.85), 0.01), "croupe": 0.75 if type in ["mairie", "immeuble"] else 0.0,
		"cheminees": [] if type in ["grange", "chapelle", "entrepot"] else ([-0.32, 0.3] if type in ["immeuble", "taverne", "mairie"] else [0.3 if a.randf() < 0.5 else -0.3]),
		"enseigne": VOLETS[a.randi() % VOLETS.size()]}


func _emprise(t: Dictionary) -> Rect2:
	var l: float = t["l"]
	var p: float = t["p"]
	if absf(sin(t["rot"])) > 0.7:
		l = t["p"]
		p = t["l"]
	return Rect2(t["x"] - l / 2, t["z"] - p / 2, l, p)


func _libre(q: Vector2, marge: float) -> bool:
	for t in terrains:
		if _emprise(t).grow(marge).has_point(q):
			return false
	for c in champs + [cimetiere, halle]:
		if c.grow(marge).has_point(q):
			return false
	return true


func _placer_decor() -> void:
	for x in [-62.0, -48.0, -24.0, 24.0, 48.0, 62.0]:
		lampadaires.append_array([Vector2(x, -4.0), Vector2(x + 6, 4.0)])
	for z in [22.0, 45.0]:
		lampadaires.append_array([Vector2(-4.2, z), Vector2(4.2, z + 6)])
	for x in [-55.0, -20.0, 20.0, 55.0]:
		lampadaires.append_array([Vector2(x, -31.3), Vector2(x, 31.3)])
	for q in [Vector2(-17.5, -12.5), Vector2(17.5, -12.5), Vector2(17.5, 12.5), Vector2(-17.5, 1.0)]:
		lampadaires.append(q)
	# Bancs autour de la fontaine
	for k in 4:
		var a := k * PI / 2 + PI / 4
		_objet("mobilier/banc", 4.0 + cos(a) * 5.6, sin(a) * 5.6, atan2(-cos(a), -sin(a)), 1.25)
	for q in [Vector2(9.5, -12.2), Vector2(-9.5, -12.2), Vector2(17.4, 5.0), Vector2(17.4, -6.0)]:
		_objet("mobilier/bac_fleurs", q.x, q.y, 0.0 if absf(q.x) < 12 else PI / 2, 1.4)
	for q in [Vector2(7.5, 11.5), Vector2(12.8, -8.5)]:
		_objet("mobilier/table_terrasse", q.x, q.y, 0.4, 1.0)
	# Épaves et réserves oubliées le long des remparts
	_objet("props/sedan", 63.5, 40.0, 0.5, 1.0)
	_objet("props/van", -63.0, -40.0, 2.2, 1.0)
	_objet("props/truck", 60.0, -40.5, 0.9, 1.0)
	_objet("ressources/wood-log-stack", 37.0, 44.0, 0.2, 1.2)
	_objet("ressources/wood-planks-stack-large", 39.0, 46.0, 1.2, 1.2)
	_objet("ressources/fuel-b-barrels", -46.0, 1.0 + 20.0, 0.2, 1.0)
	for essai in 60:
		var q := Vector2(_alea.randf_range(-dx + 8, dx - 8), _alea.randf_range(-dz + 5, dz - 5))
		if not _libre(q, 1.1) or not dedans(q, 4.0) or rues.any(func(r: Rect2): return r.grow(0.8).has_point(q)):
			continue
		_objet(["ville/tonneau", "ville/caisses", "ressources/pallet-wood", "ville/tonneau", "ville/caisses", "foret/bush-1-e", "foret/bush-1-e", "foret/tree-1-a"][_alea.randi() % 8], q.x, q.y, _alea.randf() * TAU, 0.85)
	_cultiver()


## Cultures en rangs.
func _cultiver() -> void:
	for i in champs.size():
		var c := champs[i]
		var plante: String = ["nature/crops-wheat-stage-b", "nature/crops-corn-stage-c", "nature/crop-carrot", "nature/crop-pumpkin"][i]
		var pas := 0.9 if i < 2 else 1.1
		var z := c.position.y + 0.8
		while z < c.end.y - 0.4:
			var x := c.position.x + 0.7
			while x < c.end.x - 0.4:
				if fposmod(x - c.position.x, 6.0) > 1.3 and _alea.randf() > 0.06:
					decor.append({"modele": plante, "x": x, "z": z + _alea.randf_range(-0.1, 0.1), "rot": _alea.randf() * TAU, "ech": _alea.randf_range(0.75, 1.0), "solide": false})
				x += pas
			z += 1.1


func _objet(modele: String, x: float, z: float, rot: float, ech: float) -> void:
	decor.append({"modele": modele, "x": x, "z": z, "rot": rot, "ech": ech, "solide": true})


## Le point (en mètres autour du centre) est-il dans les remparts ?
func dedans(q: Vector2, marge := 0.0) -> bool:
	return absf(q.x) < dx - marge and absf(q.y) < dz - marge and absf(q.x) + absf(q.y) < dx + dz - coin - marge * 1.4


## Rien de sauvage ne pousse ici : dans les murs, contre les remparts et devant les portes.
func occupe(q: Vector2) -> bool:
	if dedans(q, -7.0):
		return true
	return rues.any(func(r: Rect2): return r.grow(4.0).has_point(q))


## Là où l'herbe ne perce pas : pavés, terre battue, champs et maisons.
func sans_herbe(q: Vector2) -> bool:
	if absf(q.x) > dx + 16.0 or absf(q.y) > dz + 16.0:
		return false
	if _masque == null:
		_masque = masque()
	return _masque.get_pixel(int((q.x + dx + 16.0) / PAS), int((q.y + dz + 16.0) / PAS)).v > 0.1


## Position du monde -> mètres autour du centre.
func local(p: Vector3) -> Vector2:
	return Vector2(p.x - centre.x, p.z - centre.z)


func monde(q: Vector2, y := 0.0) -> Vector3:
	return centre + Vector3(q.x, y, q.y)


## Repère d'un bâtiment dans le monde.
func repere(t: Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, t["rot"]), monde(Vector2(t["x"], t["z"])))


## Image du sol : rouge = pavés, vert = terre, bleu = potager.
func masque() -> Image:
	var larg := int((dx * 2 + 32) / PAS)
	var haut := int((dz * 2 + 32) / PAS)
	var img := Image.create(larg, haut, false, Image.FORMAT_RGB8)
	for c in cours + [cimetiere.grow(1.0)]:
		_remplir(img, c, Color(0, 1, 0))
	# Chemin de ronde le long des remparts
	for z in haut:
		for x in larg:
			var q := Vector2(x * PAS - dx - 16, z * PAS - dz - 16)
			if dedans(q, 0.4) and not dedans(q, 3.2):
				img.set_pixel(x, z, Color(0, 1, 0))
	for r in rues:
		_remplir(img, r, Color(1, 0, 0))
	_remplir(img, halle, Color(1, 0, 0))
	# Pas de porte jusqu'à la rue
	for t in terrains:
		var b := repere(t)
		var x := Batiment.creer(t).porte.x
		for k in 5:
			var q := local(b * Vector3(x, 0, t["p"] / 2 + k * 0.6))
			_remplir(img, Rect2(q - Vector2.ONE * 0.9, Vector2.ONE * 1.8), Color(1, 0, 0))
	for c in champs:
		_remplir(img, c, Color(0, 0, 1))
	return img


func _remplir(img: Image, r: Rect2, c: Color) -> void:
	img.fill_rect(Rect2i(Vector2i(((r.position + Vector2(dx + 16, dz + 16)) / PAS).round()), Vector2i((r.size / PAS).round())), c)
