class_name Generateur
extends RefCounted
## Fabrique la carte à partir d'une graine : la même graine donne toujours la même île.
## Rien d'autre que la graine n'a besoin d'être envoyé aux joueurs qui rejoignent.

const PAS := 2.0                # une hauteur tous les 2 m

var taille := 1024.0            # largeur de la carte en mètres
var points := 513               # nombre de hauteurs par côté
var demi := 512.0

var graine := 0
var hauteurs := PackedFloat32Array()
var lieux: Array[Dictionary] = []     # village, camp, ruines
var decors: Array[Dictionary] = []    # modèles fixes {modele, pos, rot, ech, solide}
var caisses: Array[Dictionary] = []   # butin {pos, rot, table}
var cages: Array[Vector3] = []
var depart := Vector3.ZERO
var ville: PlanVille                    # la grande ville, ajoutée après tout le reste
var villes: Array[PlanVille] = []       # toutes les villes et tous les villages vivants
var batiments: Array[Dictionary] = []   # maisons isolées où l'on peut entrer {t, pos, rot, etat}
var grottes: Array[Dictionary] = []
var presences: Array[Dictionary] = []        # créatures posées dans l'éditeur {type, nombre, pos, rot, source}, voir Presences
var vehicules_poses: Array[Dictionary] = []  # véhicules posés dans l'éditeur {type, etat, pos, rot, source}
var entrees: Array[Dictionary] = []          # portes des cartes souterraines {niveau, pos, rot, source}, voir SousSols
var sous_sols: Array[SousSol] = []           # leurs plans, loin à l'est du monde
var routes: Array[PackedVector3Array] = []
var retouches: Retouches                # ce que l'éditeur de carte a changé, ou null
var eviter: Array = []                  # points où elle ne doit pas se poser (bases d'une ancienne partie)
var fondees: Array = []                 # fiches des villes fondées par les joueurs {id, nom, faction, centre, quart, graine}
var enclos := Vector3.ZERO              # où attendent les blobs à vendre
var bagnes: Array = []                 # camps d'esclaves {id, nom, faction, pos, rot} (voir Bagnes)
var bourgs: Array = []                 # villes et arènes ajoutées après coup {id, pos, rot} (voir Bourgs)
var refuge := {}                        # qui se tient où au refuge (voir Refuge)

# Ressources naturelles, en tableaux parallèles (l'indice sert d'identifiant)
var nat_type := PackedStringArray()
var nat_modele := PackedStringArray()
var nat_pos := PackedVector3Array()
var nat_rot := PackedFloat32Array()
var nat_ech := PackedFloat32Array()

var _foret := FastNoiseLite.new()
var _alea := RandomNumberGenerator.new()

const ARBRES := ["foret/tree-4-a", "foret/tree-5-a", "foret/tree-5-c", "foret/tree-5-e", "foret/tree-4-b", "foret/tree-1-a", "foret/tree-1-b", "foret/tree-7-a"]
const MORTS := ["foret/tree-bare-1-a", "foret/tree-bare-2-a", "foret/tree-bare-1-c"]


func generer(g: int) -> void:
	graine = g
	_alea.seed = g
	_generer_relief()
	_choisir_lieux()
	for l in lieux:
		_aplanir(l["pos"], l["rayon"])
	for l in lieux:
		l["pos"].y = hauteur(l["pos"].x, l["pos"].z)
	for l in lieux:
		match l["type"]:
			"village": _village(l)
			"camp": _camp(l)
			"ruine": _ruine(l)
	_semer()
	_fonder_ville()


func _bruit(decalage: int, frequence: float, octaves: int) -> FastNoiseLite:
	var b := FastNoiseLite.new()
	b.seed = graine + decalage
	b.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	b.frequency = frequence
	b.fractal_octaves = octaves
	return b


func _generer_relief() -> void:
	var collines := _bruit(1, 0.0035, 4)
	var montagnes := _bruit(2, 0.0045, 4)
	montagnes.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	var zone := _bruit(3, 0.0022, 2)
	var cote := _bruit(4, 0.006, 3)
	_foret = _bruit(5, 0.008, 3)
	hauteurs.resize(points * points)
	var i := 0
	for iz in points:
		var z := iz * PAS - demi
		for ix in points:
			var x := ix * PAS - demi
			var h := 7.0 + collines.get_noise_2d(x, z) * 17.0
			var zm := smoothstep(0.05, 0.45, zone.get_noise_2d(x, z))
			if zm > 0.0:
				h += zm * (montagnes.get_noise_2d(x, z) * 0.5 + 0.5) * 48.0
			# L'île descend vers la mer sur les bords
			var d := sqrt(x * x + z * z) / demi + cote.get_noise_2d(x, z) * 0.10
			h = lerpf(h, -14.0, smoothstep(0.78, 0.98, d))
			hauteurs[i] = h
			i += 1


## Hauteur exacte du sol, avec le même découpage en triangles que le maillage.
func hauteur(x: float, z: float) -> float:
	if x < -demi - Arenes.LOIN:
		return Arenes.SOL
	if x > demi + 100.0:
		var s := sous_sol_en(x, z)
		if s:
			return s.hauteur(x, z)
	var fx := clampf((x + demi) / PAS, 0.0, points - 1.001)
	var fz := clampf((z + demi) / PAS, 0.0, points - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	fx -= ix
	fz -= iz
	var i := iz * points + ix
	var h10 := hauteurs[i + 1]
	var h01 := hauteurs[i + points]
	if fx + fz <= 1.0:
		var h00 := hauteurs[i]
		return h00 + (h10 - h00) * fx + (h01 - h00) * fz
	var h11 := hauteurs[i + points + 1]
	return h11 + (h01 - h11) * (1.0 - fx) + (h10 - h11) * (1.0 - fz)


func sous_sol_en(x: float, z: float) -> SousSol:
	if x > demi + 100.0:
		for s in sous_sols:
			if s.contient(Vector3(x, 0, z)):
				return s
	return null


func normale(x: float, z: float) -> Vector3:
	return Vector3(hauteur(x - 1, z) - hauteur(x + 1, z), 2.0, hauteur(x, z - 1) - hauteur(x, z + 1)).normalized()


## Part de chaque milieu en un point : x = neige, y = désert, z = marais, w = ville morte ; le reste est de la forêt.
func milieux(_x: float, _z: float) -> Vector4:
	return Vector4.ZERO


func milieu_en(x: float, z: float) -> String:
	var m := milieux(x, z)
	var i := m.max_axis_index()
	return ["neige", "desert", "marais", "ruine"][i] if m[i] > 0.5 else "foret"


## 1 au milieu d'une route, 0 ailleurs.
func route_en(_x: float, _z: float) -> float:
	return 0.0


## Faction dont c'est le territoire, "" si personne.
func faction_en(_p: Vector3) -> String:
	return ""


## Le lieu le plus proche parmi ces types.
func lieu_proche(p: Vector3, types: Array) -> Dictionary:
	var r := {}
	var mieux := INF
	for l in lieux:
		if l["type"] in types:
			var d := Vector2(l["pos"].x - p.x, l["pos"].z - p.z).length()
			if d < mieux:
				mieux = d
				r = l
	return r


## Le décor d'une carte change-t-il l'herbe ici ?
func sans_herbe(x: float, z: float) -> bool:
	for v in villes:
		if v.sans_herbe(Vector2(x - v.centre.x, z - v.centre.z)):
			return true
	return false


func _choisir_lieux() -> void:
	# Le village d'abord, puis le camp assez loin, puis les ruines.
	var village := _chercher_plat(34.0, 330.0, [], 0.0)
	lieux.append({"type": "village", "id": "refuge", "nom": "Refuge des Cendres", "faction": "libres", "pos": village, "rayon": 34.0})
	var camp := _chercher_plat(34.0, 370.0, [village], 260.0)
	lieux.append({"type": "camp", "nom": "Camp des Affamés", "pos": camp, "rayon": 34.0})
	var noms := ["Ferme abandonnée", "Hameau éventré", "Relais routier", "Lotissement mort"]
	for i in noms.size():
		var pris := []
		for l in lieux:
			pris.append(l["pos"])
		var p := _chercher_plat(20.0, 400.0, pris, 130.0)
		lieux.append({"type": "ruine", "nom": noms[i], "pos": p, "rayon": 20.0})


func _chercher_plat(rayon: float, portee: float, eviter: Array, distance: float) -> Vector3:
	var meilleur := Vector3.ZERO
	var note_min := INF
	for essai in 400:
		var a := _alea.randf() * TAU
		var r := sqrt(_alea.randf()) * portee
		var x := cos(a) * r
		var z := sin(a) * r
		var c := hauteur(x, z)
		var note := 0.0
		if c < 3.0 or c > 24.0:
			note += 60.0
		for k in 12:
			var b := k * TAU / 12
			var h := hauteur(x + cos(b) * rayon, z + sin(b) * rayon)
			note += absf(h - c)
			if h < 1.0:
				note += 15.0
		for e: Vector3 in eviter:
			var d := Vector2(x - e.x, z - e.z).length()
			if d < distance:
				note += 100.0 + (distance - d)
		if note < note_min:
			note_min = note
			meilleur = Vector3(x, c, z)
	return meilleur


func _aplanir(p: Vector3, rayon: float) -> void:
	var cible := maxf(p.y, 2.5)
	var bord := rayon * 1.9
	var x0 := maxi(int((p.x - bord + demi) / PAS), 0)
	var x1 := mini(int((p.x + bord + demi) / PAS) + 1, points - 1)
	var z0 := maxi(int((p.z - bord + demi) / PAS), 0)
	var z1 := mini(int((p.z + bord + demi) / PAS) + 1, points - 1)
	for iz in range(z0, z1 + 1):
		for ix in range(x0, x1 + 1):
			var d := Vector2(ix * PAS - demi - p.x, iz * PAS - demi - p.z).length()
			var f := 1.0 - smoothstep(rayon, bord, d)
			hauteurs[iz * points + ix] = lerpf(hauteurs[iz * points + ix], cible, f)


## La ville arrive en dernier : l'île et ses ressources gardent les mêmes numéros que dans les anciennes parties.
func _fonder_ville() -> void:
	_alea.seed = graine * 17 + 3
	var c := _site_ville()
	var r := PlanVille.RAYON
	var bord := r + 48.0
	var avant := hauteurs.duplicate()
	for iz in range(maxi(int((c.z - bord + demi) / PAS), 0), mini(int((c.z + bord + demi) / PAS) + 2, points)):
		for ix in range(maxi(int((c.x - bord + demi) / PAS), 0), mini(int((c.x + bord + demi) / PAS) + 2, points)):
			var x := ix * PAS - demi
			var z := iz * PAS - demi
			var f := 1.0 - smoothstep(r, bord, Vector2(x - c.x, z - c.z).length())
			for l in lieux:
				f *= smoothstep(l["rayon"], l["rayon"] * 1.6, Vector2(x - l["pos"].x, z - l["pos"].z).length())
			for e: Vector3 in eviter:
				f *= smoothstep(16.0, 34.0, Vector2(x - e.x, z - e.z).length())
			hauteurs[iz * points + ix] = lerpf(hauteurs[iz * points + ix], c.y, f)
	ville = PlanVille.new(graine, c)
	villes.append(ville)
	# Les ressources suivent le nouveau sol ; celles qui gênent la ville sont retirées sans changer les numéros
	var neuf := hauteurs
	for i in nat_pos.size():
		var p := nat_pos[i]
		var q := Vector2(p.x - c.x, p.z - c.z)
		if q.length() > bord + 3.0:
			continue
		if ville.occupe(q):
			nat_type[i] = ""
			nat_pos[i].y = -1000.0
			continue
		hauteurs = avant
		var ancien := hauteur(p.x, p.z)
		hauteurs = neuf
		nat_pos[i].y += hauteur(p.x, p.z) - ancien
	lieux.append({"type": "ville", "id": ville.id, "nom": ville.nom, "faction": ville.faction, "pos": c, "rayon": r})


# --- Villes fondées par les joueurs ---

const PLAT_FONDEE := 52.0
const BORD_FONDEE := 86.0

## Hauteur moyenne du terrain où l'on veut fonder une ville.
func _niveau(p: Vector3) -> float:
	var somme := hauteur(p.x, p.z)
	for k in 24:
		var q := Vector2.from_angle(k * TAU / 12) * (22.0 if k < 12 else 44.0)
		somme += hauteur(p.x + q.x, p.z + q.y)
	return maxf(somme / 25.0, 1.6)


## Ce qui empêche de fonder une ville ici, ou "".
func empeche_fonder(p: Vector3) -> String:
	if absf(p.x) > demi - 130.0 or absf(p.z) > demi - 130.0:
		return "C'est trop près du bout du monde."
	for l in lieux:
		var d := Vector2(l["pos"].x - p.x, l["pos"].z - p.z).length()
		if d < l["rayon"] + 74.0:
			return "Trop près d'ici : %s. Éloigne-toi encore de %d m." % [l["nom"], ceili(l["rayon"] + 74.0 - d)]
	var bas := INF
	var haut := -INF
	for k in 36:
		var q: Vector2 = Vector2.from_angle(k * TAU / 12) * [16.0, 32.0, 50.0][k / 12]
		var h := hauteur(p.x + q.x, p.z + q.y)
		bas = minf(bas, h)
		haut = maxf(haut, h)
	if bas < 0.4:
		return "Il y a trop d'eau ici."
	if haut - bas > 22.0:
		return "Le terrain est trop pentu : cherche un endroit plus plat."
	for l: Array in [batiments]:
		for b: Dictionary in l:
			if Vector2(b["pos"].x - p.x, b["pos"].z - p.z).length() < PLAT_FONDEE + 12.0:
				return "Une vieille maison occupe déjà ce terrain."
	return ""


## Aplanit le terrain, retire ce qui pousse et inscrit la ville. Même fiche, même résultat chez tout le monde.
func fonder(f: Dictionary) -> PlanVille:
	var c: Vector3 = f["centre"]
	var plan := PlanVille.new(f["graine"], c, "fondee", f["quart"])
	plan.id = f["id"]
	plan.nom = f["nom"]
	plan.faction = f["faction"]
	var avant := hauteurs
	var neuf := hauteurs.duplicate()
	for iz in range(maxi(int((c.z - BORD_FONDEE + demi) / PAS), 0), mini(int((c.z + BORD_FONDEE + demi) / PAS) + 2, points)):
		for ix in range(maxi(int((c.x - BORD_FONDEE + demi) / PAS), 0), mini(int((c.x + BORD_FONDEE + demi) / PAS) + 2, points)):
			var x := ix * PAS - demi
			var z := iz * PAS - demi
			var g := 1.0 - smoothstep(PLAT_FONDEE, BORD_FONDEE, Vector2(x - c.x, z - c.z).length())
			if g <= 0.0:
				continue
			for l in lieux:
				g *= smoothstep(l["rayon"] * 1.05, l["rayon"] * 1.05 + 20.0, Vector2(x - l["pos"].x, z - l["pos"].z).length())
			var i := iz * points + ix
			neuf[i] = lerpf(avant[i], c.y, g)
	hauteurs = neuf
	var ecart := func(p: Vector3) -> float:
		hauteurs = avant
		var h := hauteur(p.x, p.z)
		hauteurs = neuf
		return hauteur(p.x, p.z) - h
	for i in nat_pos.size():
		var p := nat_pos[i]
		if absf(p.x - c.x) > BORD_FONDEE + 2.0 or absf(p.z - c.z) > BORD_FONDEE + 2.0 or nat_type[i] == "":
			continue
		if plan.occupe(Vector2(p.x - c.x, p.z - c.z)):
			nat_type[i] = ""
			nat_pos[i].y = -1000.0
		elif nat_type[i] != "nenuphar":
			nat_pos[i].y += ecart.call(p)
	for l: Array in [decors, batiments, caisses]:
		for k in range(l.size() - 1, -1, -1):
			var p: Vector3 = l[k]["pos"]
			if absf(p.x - c.x) > BORD_FONDEE or absf(p.z - c.z) > BORD_FONDEE:
				continue
			if is_same(l, decors) and plan.occupe(Vector2(p.x - c.x, p.z - c.z)):
				l[k]["retire"] = true
				l.remove_at(k)
			else:
				l[k]["pos"].y += ecart.call(p)
	villes.append(plan)
	fondees.append(f)
	lieux.append({"type": "ville", "id": plan.id, "nom": plan.nom, "faction": plan.faction, "pos": c, "rayon": PlanVille.RAYON_FONDEE, "fondee": true})
	return plan


## Le grand terrain le plus plat, loin des autres lieux et des bases des joueurs.
func _site_ville() -> Vector3:
	var meilleur := Vector3.ZERO
	var note_min := INF
	for essai in 900:
		var a := _alea.randf() * TAU
		var d := sqrt(_alea.randf()) * 330.0
		var x := cos(a) * d
		var z := sin(a) * d
		var somme := hauteur(x, z)
		var hs := [somme]
		var note := 0.0
		for k in 24:
			var b := k * TAU / 12
			var r := 50.0 if k < 12 else 95.0
			var h := hauteur(x + cos(b) * r, z + sin(b) * r)
			hs.append(h)
			somme += h
			if h < 1.5:
				note += 12.0
		var moyenne := somme / hs.size()
		for h: float in hs:
			note += absf(h - moyenne)
		note += maxf(3.5 - moyenne, 0.0) * 40.0
		for l in lieux:
			note += maxf(100.0 + l["rayon"] * 1.7 - Vector2(x - l["pos"].x, z - l["pos"].z).length(), 0.0) * 8.0
		for e: Vector3 in eviter:
			note += maxf(135.0 - Vector2(x - e.x, z - e.z).length(), 0.0) * 12.0
		if note < note_min:
			note_min = note
			meilleur = Vector3(x, maxf(moyenne, 3.5), z)
	return meilleur


func _poser(modele: String, centre: Vector3, decalage: Vector2, rot: float, ech: float, solide := true, dy := 0.0) -> void:
	var x := centre.x + decalage.x
	var z := centre.z + decalage.y
	decors.append({"modele": modele, "pos": Vector3(x, hauteur(x, z) + dy, z), "rot": rot, "ech": ech, "solide": solide})


func _caisse(centre: Vector3, decalage: Vector2, table: String) -> void:
	var x := centre.x + decalage.x
	var z := centre.z + decalage.y
	caisses.append({"pos": Vector3(x, hauteur(x, z), z), "rot": _alea.randf() * TAU, "table": table})


func _village(l: Dictionary) -> void:
	var c: Vector3 = l["pos"]
	var maisons := ["maisons/building-type-a", "maisons/building-type-c", "maisons/building-type-g", "maisons/building-type-h", "maisons/building-type-m"]
	for i in maisons.size():
		var a := i * TAU / maisons.size() + 0.35
		_poser(maisons[i], c, Vector2(cos(a), sin(a)) * 21.0, -a - PI / 2, 1.0)
	_poser("nature/tent-detailed-open", c, Vector2(9, 3), -2.0, 1.0)
	_poser("nature/tent-small-open", c, Vector2(-9, 5), 1.7, 1.0)
	_poser("nature/campfire-stones", c, Vector2.ZERO, 0.0, 1.0, false)
	_poser("nature/log", c, Vector2(0, 2.6), PI / 2, 1.0)
	_poser("nature/log", c, Vector2(2.4, -1.4), 0.6, 1.0)
	_poser("decor/table-medium", c, Vector2(-5, -6), 0.4, 1.0)
	_poser("decor/crates-stacked", c, Vector2(-7.5, -7), 0.9, 1.0)
	_poser("decor/barrel-large", c, Vector2(7, -6), 0.0, 1.0)
	_poser("nature/crops-corn-stage-d", c, Vector2(12, -3), 0.0, 1.0, false)
	_poser("nature/crop-pumpkin", c, Vector2(13, -4), 0.0, 1.0, false)
	_poser("nature/crop-carrot", c, Vector2(12.5, -5.2), 0.0, 1.0, false)
	_poser("nature/sign", c, Vector2(3, 28), PI, 1.0, false)
	_poser("#etal", c, Vector2(1, -12), 0.0, 1.0)
	_poser("#enclos_blobs", c, Vector2(7.5, -11.5), 0.0, 1.0)
	enclos = c + Vector3(7.5, 0, -11.5)
	_caisse(c, Vector2(-6, -9), "ruine")
	depart = c + Vector3(5, 0, 6)
	depart.y = hauteur(depart.x, depart.z)


func _camp(l: Dictionary) -> void:
	var c: Vector3 = l["pos"]
	# Enceinte de pieux avec deux ouvertures
	var n := 52
	for i in n:
		var a := i * TAU / n
		if absf(angle_difference(a, 0.0)) < 0.24 or absf(angle_difference(a, 2.6)) < 0.18:
			continue
		if _alea.randf() < 0.05:
			continue
		var q := c + Vector3(cos(a), 0, sin(a)) * 27.0
		decors.append({"modele": "#palissade", "pos": Vector3(q.x, hauteur(q.x, q.z), q.z), "rot": -a - PI / 2 + _alea.randf_range(-0.08, 0.08), "ech": 1.0, "solide": true})
	_poser("nature/tent-detailed-closed", c, Vector2(-12, 9), 0.6, 1.3)
	_poser("nature/tent-detailed-open", c, Vector2(-15, -4), 1.6, 1.3)
	_poser("nature/tent-small-open", c, Vector2(6, 16), 3.4, 1.4)
	_poser("props/truck", c, Vector2(13, -13), 0.8, 1.0)
	_poser("props/police_car", c, Vector2(16, 9), 2.2, 1.0)
	_poser("nature/campfire-stones", c, Vector2(-1, 1), 0.0, 1.6, false)
	_poser("nature/log-stack-large", c, Vector2(4, -17), 0.2, 1.0)
	_poser("decor/barrel-large", c, Vector2(-7, -13), 0.0, 1.0)
	_poser("decor/barrel-large", c, Vector2(-8.4, -13.5), 0.0, 1.0)
	_poser("decor/crates-stacked", c, Vector2(-11, -11), 0.5, 1.0)
	_caisse(c, Vector2(-14, 4), "camp")
	_caisse(c, Vector2(10, 14), "camp")
	_caisse(c, Vector2(-6, -16), "camp")
	_caisse(c, Vector2(-3, -6), "chef")
	for d: Vector2 in [Vector2(9, -4), Vector2(9, 2)]:
		cages.append(Vector3(c.x + d.x, hauteur(c.x + d.x, c.z + d.y), c.z + d.y))


func _ruine(l: Dictionary) -> void:
	var c: Vector3 = l["pos"]
	var types := ["b", "d", "f", "k", "n", "s"]
	var n := _alea.randi_range(2, 3)
	var base := _alea.randf() * TAU
	for i in n:
		var a := base + i * TAU / n
		_poser("maisons/building-type-" + types[_alea.randi() % types.size()], c, Vector2(cos(a), sin(a)) * 12.5, -a - PI / 2 + _alea.randf_range(-0.2, 0.2), 1.0, true, -0.25)
	_poser(["props/sedan", "props/van", "props/truck"][_alea.randi() % 3], c, Vector2(2, 1), _alea.randf() * TAU, 1.0)
	_poser("decor/barrel-large", c, Vector2(-4, 4), 0.0, 1.0)
	for i in _alea.randi_range(2, 4):
		_caisse(c, Vector2.from_angle(_alea.randf() * TAU) * _alea.randf_range(4.0, 7.0), "ruine")


func _libre(x: float, z: float, marge := 0.0) -> bool:
	for l in lieux:
		var p: Vector3 = l["pos"]
		var r: float = l["rayon"] + marge
		if (x - p.x) * (x - p.x) + (z - p.z) * (z - p.z) < r * r:
			return false
	return true


func _ajouter(type: String, modele: String, x: float, z: float, ech: float, enfonce := 0.0) -> void:
	nat_type.append(type)
	nat_modele.append(modele)
	nat_pos.append(Vector3(x, hauteur(x, z) - enfonce, z))
	nat_rot.append(_alea.randf() * TAU)
	nat_ech.append(ech)


func _semer() -> void:
	# Arbres : une grille irrégulière, plus dense au cœur des forêts
	var c := 5.5
	var n := int(taille / c)
	for iz in n:
		for ix in n:
			var x := (ix + _alea.randf_range(0.1, 0.9)) * c - demi
			var z := (iz + _alea.randf_range(0.1, 0.9)) * c - demi
			var tirage := _alea.randf()
			var h := hauteur(x, z)
			if h < 1.6 or h > 40.0:
				continue
			var f := _foret.get_noise_2d(x, z)
			var chance := smoothstep(-0.25, 0.4, f) * 0.62 + 0.05
			if h > 28.0:
				chance *= 0.4
			if tirage > chance or normale(x, z).y < 0.8 or not _libre(x, z, 2.0):
				continue
			if _alea.randf() < 0.05:
				_ajouter("arbre_mort", MORTS[_alea.randi() % MORTS.size()], x, z, _alea.randf_range(0.9, 1.4), 0.1)
			else:
				# Sapins en hauteur et au nord, feuillus ailleurs
				var sapin := f + h * 0.012 + _alea.randf_range(-0.35, 0.35) > 0.1
				var m: String = ARBRES[_alea.randi() % 5] if sapin else ARBRES[5 + _alea.randi() % 3]
				_ajouter("arbre", m, x, z, _alea.randf_range(0.85, 1.45), 0.1)
	_parsemer("rocher", ["foret/rock-3-a", "foret/rock-3-b", "foret/rock-3-c", "foret/rock-3-d"], 420, 1.4, 45.0, Vector2(0.8, 1.3), 0.25)
	_parsemer("filon_fer", ["ressources/iron-nugget-large"], 130, 9.0, 55.0, Vector2(0.9, 1.3), 0.15)
	_parsemer("branche", ["nature/branches"], 1500, 1.4, 30.0, Vector2(0.8, 1.2), 0.0)
	_parsemer("caillou", ["ressources/stone-chunks-small"], 1100, 0.6, 45.0, Vector2(0.8, 1.2), 0.0)
	_parsemer("herbe", ["foret/grass-2-c-singlesided"], 1500, 1.4, 26.0, Vector2(0.9, 1.3), 0.0)
	_parsemer("buisson", ["foret/bush-1-e"], 600, 1.8, 26.0, Vector2(0.8, 1.2), 0.05)
	_parsemer("champignon", ["nature/mushroom-tan-group"], 350, 1.6, 26.0, Vector2(0.9, 1.4), 0.0)
	_parsemer("fleur", ["nature/flower-purple-a"], 350, 1.8, 22.0, Vector2(0.9, 1.3), 0.0)


func _parsemer(type: String, modeles: Array, nb: int, h_min: float, h_max: float, ech: Vector2, enfonce: float) -> void:
	var poses := 0
	for essai in nb * 6:
		if poses >= nb:
			return
		var x := _alea.randf_range(-demi, demi)
		var z := _alea.randf_range(-demi, demi)
		var h := hauteur(x, z)
		if h < h_min or h > h_max or normale(x, z).y < 0.75 or not _libre(x, z, -6.0):
			continue
		_ajouter(type, modeles[_alea.randi() % modeles.size()], x, z, _alea.randf_range(ech.x, ech.y), enfonce)
		poses += 1
