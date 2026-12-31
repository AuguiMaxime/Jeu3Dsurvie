class_name GenerateurMonde
extends Generateur
## Le grand monde : 4 × 4 km, cinq milieux, quatre territoires, des routes, des villages, une ville morte et des grottes.
## Tout vient de la graine, plus les retouches faites dans l'éditeur.

const PAS_SOL := 8.0         # finesse de la carte des milieux
const BLOC := 64.0           # carré de semis
const MILIEUX := ["foret", "neige", "desert", "marais", "ruine"]
const ANCRES := [Vector2(-720, 260), Vector2(-60, -1230), Vector2(1130, 640), Vector2(-230, 1270), Vector2(1010, -560)]
const FACTIONS := {"foret": "libres", "neige": "givre", "desert": "sables", "marais": "vase"}
const VILLES := [["hauteroche", "Hauteroche", "foret"], ["blanchecombe", "Blanchecombe", "neige"], ["ocreval", "Ocreval", "desert"], ["noiretang", "Noirétang", "marais"]]
const VILLAGES := [["libres_1", "Clairbois", "foret"], ["libres_2", "Le Gué-aux-Loups", "foret"], ["givre_1", "Cimefroide", "neige"], ["givre_2", "Les Congères", "neige"],
	["sables_1", "Puits-Sec", "desert"], ["sables_2", "Dune-Rouge", "desert"], ["vase_1", "Les Pilotis", "marais"], ["vase_2", "Brumeval", "marais"]]
const GROTTES := [["grotte_foret", "La Gueule-Noire", "foret", "matriarche"], ["grotte_neige", "Le Tombeau de Glace", "neige", "roi_gele"], ["grotte_desert", "Le Gouffre Ardent", "desert", "ecorcheur"],
	["grotte_marais", "La Fosse aux Noyés", "marais", "noyeur"], ["grotte_ruine", "Le Métro Oublié", "ruine", "contremaitre"]]
const CAMPS := [["camp", "Camp des Affamés", "foret"], ["camp_2", "La Boucherie", "foret"], ["camp_3", "Camp du Gel", "neige"], ["camp_4", "Le Charnier", "desert"], ["camp_5", "Camp des Écorcheurs", "desert"],
	["camp_6", "Camp des Noyés", "marais"], ["camp_7", "La Meute", "ruine"], ["camp_8", "La Fosse aux Os", "neige"]]
const AERODROMES := [["aerodrome_1", "Aérodrome des Cendres", "foret"], ["aerodrome_2", "Terrain des Sables", "desert"]]
const PISTE := 78.0          # demi-longueur
const HAMEAUX := ["Ferme abandonnée", "Hameau éventré", "Relais routier", "Lotissement mort", "La Croix-Vide", "Les Volets-Clos", "Scierie morte", "Bergerie muette", "Poste-frontière", "Domaine Vasseur", "Les Quatre-Vents",
	"Colonie brisée", "Motel du Bout", "Station fantôme", "La Combe-aux-Morts", "Les Granges brûlées", "Haras oublié", "Camping des Ormes", "Le Dernier Arrêt", "Verger perdu", "Refuge effondré", "Les Baraques", "Cour des Corbeaux", "Moulin-Bas"]

const SAPINS := ["foret/tree-4-a", "foret/tree-5-a", "foret/tree-5-c", "foret/tree-5-e", "foret/tree-4-b"]
const FEUILLUS := ["foret/tree-1-a", "foret/tree-1-b", "foret/tree-7-a"]

var version := 4                    # 2 : parties commencées avant les aérodromes, 3 : avant le remplissage (il s'y ajoute après coup)
var remplir := true                 # faux dans l'éditeur, pour une carte dessinée avant le remplissage
var menagees: Array = []            # x, z, rayon : bases et affaires des joueurs, où une ancienne partie ne reçoit rien de neuf
var occupes: Array = []             # x, z, rayon : ce qu'une partie commencée a bâti ou laissé, pour y poser les nouvelles villes ailleurs
var nb_avant := {}                  # nombre de lieux, décors, caisses et maisons avant le remplissage
var peint: Peinture            # sols peints dans l'éditeur, ou null
var cote_sol := 513
var sol := PackedByteArray()        # neige, désert, marais, ville morte par point, de 0 à 255
var masque_route := PackedByteArray()
var tours: Array[Dictionary] = []   # carcasses d'immeubles de la ville morte
var base: PackedFloat32Array        # relief d'avant les retouches (pour l'éditeur)
var base_sol: PackedByteArray
var base_route: PackedByteArray


func _init() -> void:
	taille = 4096.0
	points = 2049
	demi = 2048.0


## Lance f(i) sur tous les cœurs du processeur et rend les résultats dans l'ordre.
func _repartir(nb: int, f: Callable) -> Array:
	var r := []
	r.resize(nb)
	var tache := WorkerThreadPool.add_group_task(func(i: int): r[i] = f.call(i), nb, -1, true)
	WorkerThreadPool.wait_for_group_task_completion(tache)
	return r


func generer(g: int) -> void:
	graine = g
	_alea.seed = g
	_etendre_milieux()
	_generer_relief()
	_choisir_lieux()
	_tracer_routes()
	_metropole(lieu_id("valmorte"))
	if version >= 3:
		for i in AERODROMES.size():
			_aerodrome(i)
	for l in lieux:
		l["pos"].y = hauteur(l["pos"].x, l["pos"].z)
		_garnir(l)
	_bord_de_route()
	_semer()
	if version >= 4:
		_remplir()
		Bourgs.batir(self, occupes)       # avant les retouches : pour l'éditeur, c'est le relief d'origine
	base = hauteurs
	base_sol = sol
	base_route = masque_route
	if retouches:
		_retoucher()
	if version < 4 and remplir:
		_remplir()
		Bourgs.batir(self, occupes)
	# À la fin : les caisses déjà numérotées dans les parties commencées gardent leur numéro
	for b in batiments + tours:
		equiper(b)


func _remplir() -> void:
	nb_avant = {"lieux": lieux.size(), "decors": decors.size(), "caisses": caisses.size(), "batiments": batiments.size()}
	Remplissage.new(self).faire()


func lieu_id(id: String) -> Dictionary:
	for l in lieux:
		if l.get("id", "") == id:
			return l
	return {}


func _garnir(l: Dictionary) -> void:
	_alea.seed = hash([graine, l["id"]])
	match l["type"]:
		"camp": _camp(l)
		"ruine": _hameau(l)
		"village":
			if l["id"] == "refuge":
				_refuge(l)
		"grotte": _grotte(l)


# ============================================================ Milieux

func _etendre_milieux() -> void:
	var derive := _bruit(11, 0.0016, 3)
	var ancres := []
	for i in 5:
		ancres.append((ANCRES[i] as Vector2) + Vector2(_alea.randf_range(-90, 90), _alea.randf_range(-90, 90)))
	var lignes := _repartir(cote_sol, func(iz: int) -> PackedByteArray:
		var l := PackedByteArray()
		l.resize(cote_sol * 4)
		var z := iz * PAS_SOL - demi
		for ix in cote_sol:
			var x := ix * PAS_SOL - demi
			var q := Vector2(x + derive.get_noise_2d(x, z) * 330.0, z + derive.get_noise_2d(x + 5000.0, z) * 330.0)
			var d0 := q.distance_to(ancres[0]) - 160.0       # la forêt est la plus grande
			var d1 := q.distance_to(ancres[1])
			var d2 := q.distance_to(ancres[2])
			var d3 := q.distance_to(ancres[3])
			var d4 := q.distance_to(ancres[4]) + 90.0
			var m := minf(minf(minf(d0, d1), minf(d2, d3)), d4)
			var w0 := exp((m - d0) / 46.0)
			var w1 := exp((m - d1) / 46.0)
			var w2 := exp((m - d2) / 46.0)
			var w3 := exp((m - d3) / 46.0)
			var w4 := exp((m - d4) / 46.0)
			var s := 255.0 / (w0 + w1 + w2 + w3 + w4)
			var i := ix * 4
			l[i] = int(w1 * s)
			l[i + 1] = int(w2 * s)
			l[i + 2] = int(w3 * s)
			l[i + 3] = int(w4 * s)
		return l)
	sol = PackedByteArray()
	for l: PackedByteArray in lignes:
		sol.append_array(l)


func milieux(x: float, z: float) -> Vector4:
	var fx := clampf((x + demi) / PAS_SOL, 0.0, cote_sol - 1.001)
	var fz := clampf((z + demi) / PAS_SOL, 0.0, cote_sol - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	fx -= ix
	fz -= iz
	var i := (iz * cote_sol + ix) * 4
	var j := i + cote_sol * 4
	var a := Vector4(sol[i], sol[i + 1], sol[i + 2], sol[i + 3]).lerp(Vector4(sol[i + 4], sol[i + 5], sol[i + 6], sol[i + 7]), fx)
	var b := Vector4(sol[j], sol[j + 1], sol[j + 2], sol[j + 3]).lerp(Vector4(sol[j + 4], sol[j + 5], sol[j + 6], sol[j + 7]), fx)
	return a.lerp(b, fz) / 255.0


func faction_en(p: Vector3) -> String:
	if absf(p.x) > demi or absf(p.z) > demi or hauteur(p.x, p.z) < -2.5:
		return ""
	return FACTIONS.get(milieu_en(p.x, p.z), "")


func route_en(x: float, z: float) -> float:
	if masque_route.is_empty() or absf(x) >= demi or absf(z) >= demi:
		return 0.0
	return masque_route[roundi((z + demi) / PAS) * points + roundi((x + demi) / PAS)] / 255.0


func sans_herbe(x: float, z: float) -> bool:
	if route_en(x, z) > 0.25 or (peint and peint.en(x, z) > 1) or super(x, z):
		return true
	for b in bourgs:                 # le sable et les murs des arènes
		if b.has("pos") and (b["id"] as String).begins_with("arene") and Vector2(x - b["pos"].x, z - b["pos"].z).length() < (31.0 if b["id"] == "arene" else 20.5):
			return true
	for g in grottes:
		if Vector2(x - g["pos"].x, z - g["pos"].z).length() < PlanGrotte.RAYON:
			return true
	if batiments.size() + tours.size() != _nb_bati:
		_ranger_bati()
	for b in _bati.get(Vector2i(floori(x / 16.0), floori(z / 16.0)), []):
		var q: Vector2 = Vector2(x - b["pos"].x, z - b["pos"].z).rotated(b["rot"])
		var t := Vector2(Tour.L, Tour.P) if b.has("etages") else Vector2(b["t"]["l"], b["t"]["p"])
		if absf(q.x) < t.x / 2 + 0.2 and absf(q.y) < t.y / 2 + 0.2:
			return true
	for d in _pieces_en(x, z):
		if not d["modele"] in Labo.TOITS and d["pos"].y - hauteur(x, z) < 1.0 and _sur_dalle(d, x, z):
			return true
	return false


## Sols et toits posés à la main, rangés par cases de 4 m : pas d'herbe à travers les uns, à l'abri sous les autres.
var _dalles := {}
var _nb_dalles := -1             # à remettre à -1 quand on en pose une

func _pieces_en(x: float, z: float) -> Array:
	if _nb_dalles != decors.size():
		_nb_dalles = decors.size()
		_dalles = {}
		for d in decors:
			if d.has("source") and (d["modele"] in ["#l_sol", "#l_toit", "#l_plafond"] or Catalogue.a(d["modele"], "d") or Catalogue.a(d["modele"], "D")):
				var r: float = (4.0 if Catalogue.a(d["modele"], "D") else 2.0) * d["ech"] * 1.42
				for iz in range(floori((d["pos"].z - r) / 4.0), floori((d["pos"].z + r) / 4.0) + 1):
					for ix in range(floori((d["pos"].x - r) / 4.0), floori((d["pos"].x + r) / 4.0) + 1):
						_dalles.get_or_add(Vector2i(ix, iz), []).append(d)
	return _dalles.get(Vector2i(floori(x / 4.0), floori(z / 4.0)), [])


func _sur_dalle(d: Dictionary, x: float, z: float) -> bool:
	var q := Vector2(x - d["pos"].x, z - d["pos"].z).rotated(d["rot"])
	var demi_cote: float = (4.0 if Catalogue.a(d["modele"], "D") else 2.0) * d["ech"] + 0.15
	return absf(q.x) < demi_cote and absf(q.y) < demi_cote


func sous_un_toit(p: Vector3) -> bool:
	return _pieces_en(p.x, p.z).any(func(d): return d["modele"] in Labo.TOITS and d["pos"].y > p.y and d["pos"].y < p.y + 7.0 and _sur_dalle(d, p.x, p.z))


var _bati := {}                  # case de 16 m -> bâtiments qui la touchent : l'herbe n'y pousse pas à travers le plancher
var _nb_bati := 0

func _ranger_bati() -> void:
	_nb_bati = batiments.size() + tours.size()
	var cases := {}
	for b in batiments + tours:
		for iz in range(floori((b["pos"].z - 13.0) / 16.0), floori((b["pos"].z + 13.0) / 16.0) + 1):
			for ix in range(floori((b["pos"].x - 13.0) / 16.0), floori((b["pos"].x + 13.0) / 16.0) + 1):
				cases.get_or_add(Vector2i(ix, iz), []).append(b)
	_bati = cases


# ============================================================ Relief

func _generer_relief() -> void:
	var collines := _bruit(1, 0.0022, 5)
	var cretes := _bruit(2, 0.0030, 5)
	cretes.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	var zone := _bruit(3, 0.0017, 2)
	var cote := _bruit(4, 0.0024, 4)
	var dunes := _bruit(6, 0.0085, 2)
	dunes.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	var mares := _bruit(7, 0.016, 3)
	_foret = _bruit(5, 0.006, 3)
	var bandes := _repartir(points, func(iz: int) -> PackedFloat32Array:
		var l := PackedFloat32Array()
		l.resize(points)
		var z := iz * PAS - demi
		var bz := mini(iz >> 2, cote_sol - 2)
		var tz := (iz - bz * 4) / 4.0
		var rang := bz * cote_sol * 4
		var suivant := rang + cote_sol * 4
		var poids := PackedFloat32Array()
		poids.resize(cote_sol * 4)
		for k in cote_sol * 4:
			poids[k] = lerpf(sol[rang + k], sol[suivant + k], tz) / 255.0
		for ix in points:
			var x := ix * PAS - demi
			var d := sqrt(x * x + z * z) / demi
			if d < 1.06:
				d += cote.get_noise_2d(x, z) * 0.13
			var mer := smoothstep(0.80, 0.95, d)
			if mer >= 1.0:
				l[ix] = -16.0
				continue
			var bx := mini(ix >> 2, cote_sol - 2)
			var tx := (ix - bx * 4) / 4.0
			var k := bx * 4
			var wn := lerpf(poids[k], poids[k + 4], tx)
			var wd := lerpf(poids[k + 1], poids[k + 5], tx)
			var wm := lerpf(poids[k + 2], poids[k + 6], tx)
			var wr := lerpf(poids[k + 3], poids[k + 7], tx)
			var wf := maxf(1.0 - wn - wd - wm - wr, 0.0)
			var c := collines.get_noise_2d(x, z)
			var h := 0.0
			var zo := zone.get_noise_2d(x, z)
			if wf > 0.01:
				var f := 11.0 + c * 26.0 + smoothstep(0.1, 0.55, zo) * (cretes.get_noise_2d(x, z) * 0.5 + 0.5) * 42.0
				f = lerpf(f, -5.0, smoothstep(-0.34, -0.5, zo))       # lacs
				h += f * wf
			if wn > 0.01:
				var haut := smoothstep(-0.25, 0.45, zo + c * 0.4)
				h += (24.0 + c * 26.0 + haut * (cretes.get_noise_2d(x, z) * 0.5 + 0.5) * 120.0) * wn
			if wd > 0.01:
				var plateau := smoothstep(0.17, 0.23, zone.get_noise_2d(x * 1.7 + 900.0, z * 1.7))
				h += (11.0 + c * 9.0 + (dunes.get_noise_2d(x * 0.7, z * 1.5) * 0.5 + 0.5) * 7.5 * (1.0 - plateau) + plateau * (24.0 + c * 6.0)) * wd
			if wm > 0.01:
				h += (1.25 + mares.get_noise_2d(x, z) * 3.6 + c * 1.5) * wm
			if wr > 0.01:
				h += (10.0 + c * 9.0) * wr
			l[ix] = lerpf(h, -16.0, mer)
		return l)
	hauteurs = PackedFloat32Array()
	for l: PackedFloat32Array in bandes:
		hauteurs.append_array(l)


## Aplanit autour d'un point : plat jusqu'à r, puis fondu dans le relief jusqu'à bord.
func _niveler(p: Vector3, r: float, bord: float) -> void:
	for iz in range(maxi(int((p.z - bord + demi) / PAS), 0), mini(int((p.z + bord + demi) / PAS) + 2, points)):
		for ix in range(maxi(int((p.x - bord + demi) / PAS), 0), mini(int((p.x + bord + demi) / PAS) + 2, points)):
			var d := Vector2(ix * PAS - demi - p.x, iz * PAS - demi - p.z).length()
			if d < bord:
				var i := iz * points + ix
				hauteurs[i] = lerpf(p.y, hauteurs[i], smoothstep(r, bord, d))


# ============================================================ Lieux

func _choisir_lieux() -> void:
	for i in VILLES.size():
		var v: Array = VILLES[i]
		var k := MILIEUX.find(v[2])
		var c := _site(ANCRES[k] + (Vector2(330, -180) if i == 0 else Vector2.ZERO), 330.0, 95.0, 300.0, k)
		_inscrire("ville", v[0], v[1], c, PlanVille.RAYON, FACTIONS[v[2]])
		var plan := PlanVille.new(graine + i, lieux[-1]["pos"])
		_nommer(plan, v[0], v[1], FACTIONS[v[2]])
		villes.append(plan)
	ville = villes[0]
	# Le village de départ, à une dizaine de minutes de marche de Hauteroche
	_inscrire("village", "refuge", "Refuge des Cendres", _site(Vector2(lieux[0]["origine"].x, lieux[0]["origine"].z) + Vector2(-420, 170), 230.0, 45.0, 330.0, 0), 44.0, "libres")
	_inscrire("metropole", "valmorte", "Valmorte", _site(ANCRES[4], 260.0, 170.0, 330.0, 4), 185.0, "")
	for i in VILLAGES.size():
		var v: Array = VILLAGES[i]
		var k := MILIEUX.find(v[2])
		_inscrire("village", v[0], v[1], _site(ANCRES[k], 720.0, 52.0, 330.0, k), PlanVille.RAYON_VILLAGE, FACTIONS[v[2]])
		var plan := PlanVille.new(graine + 20 + i, lieux[-1]["pos"], "village")
		_nommer(plan, v[0], v[1], FACTIONS[v[2]])
		villes.append(plan)
	var refuge: Vector3 = lieu_id("refuge")["origine"]
	for i in CAMPS.size():
		var v: Array = CAMPS[i]
		var k := MILIEUX.find(v[2])
		var c := _site(Vector2(refuge.x, refuge.z), 380.0, 38.0, 230.0, k) if i == 0 else _site(ANCRES[k], 760.0, 38.0, 230.0, k)
		_inscrire("camp", v[0], v[1], c, 34.0, "")
	for v: Array in GROTTES:
		var k := MILIEUX.find(v[2])
		_inscrire("grotte", v[0], v[1], _site(ANCRES[k], 760.0, 60.0, 210.0, k), PlanGrotte.RAYON, "", {"boss": v[3], "milieu": v[2]})
	for i in HAMEAUX.size():
		_inscrire("ruine", "hameau_%d" % i, HAMEAUX[i], _site(Vector2.ZERO, 1650.0, 30.0, 165.0, -1), 30.0, "")


func _nommer(plan: PlanVille, id: String, nom: String, faction: String) -> void:
	plan.set("id", id)
	plan.set("nom", nom)
	plan.set("faction", faction)


func _inscrire(type: String, id: String, nom: String, c: Vector3, rayon: float, faction: String, autres := {}) -> void:
	var origine := c
	if retouches and retouches.deplaces.has(id):
		var v: Vector2 = retouches.deplaces[id]
		c = Vector3(v.x, maxf(hauteur(v.x, v.y), 3.0), v.y)
	_niveler(c, rayon * 1.05, rayon + (110.0 if type == "ville" or type == "metropole" else 62.0))
	var l := {"type": type, "id": id, "nom": nom, "pos": c, "rayon": rayon, "faction": faction, "origine": origine}
	l.merge(autres)
	lieux.append(l)


## Le meilleur terrain : plat, au sec, dans le bon milieu et loin des autres lieux.
func _site(autour: Vector2, portee: float, rayon: float, distance: float, milieu: int) -> Vector3:
	var meilleur := Vector3.ZERO
	var note_min := INF
	for essai in 220:
		var a := _alea.randf() * TAU
		var r := sqrt(_alea.randf()) * portee
		var x := autour.x + cos(a) * r
		var z := autour.y + sin(a) * r
		if sqrt(x * x + z * z) > demi * 0.80:
			continue
		var m := milieux(x, z)
		var part := 1.0 if milieu < 0 else (1.0 - m.x - m.y - m.z - m.w if milieu == 0 else m[milieu - 1])
		var note := (1.0 - part) * 90.0
		var somme := hauteur(x, z)
		var hs := [somme]
		for k in 16:
			var b := k * TAU / 8
			var h := hauteur(x + cos(b) * rayon * (1.0 if k < 8 else 0.5), z + sin(b) * rayon * (1.0 if k < 8 else 0.5))
			hs.append(h)
			somme += h
			if h < 0.6:
				note += 5.0
		var moyenne := somme / hs.size()
		for h: float in hs:
			note += absf(h - moyenne) * 0.8
		for l in lieux:
			note += maxf(distance + l["rayon"] + rayon - Vector2(x - l["origine"].x, z - l["origine"].z).length(), 0.0) * 1.2
		if note < note_min:
			note_min = note
			meilleur = Vector3(x, maxf(moyenne, 2.2), z)
	return meilleur


# ============================================================ Routes

const MAILLE := 24.0
## Relie les lieux habités par des routes qui évitent l'eau et les pentes.
func _tracer_routes() -> void:
	masque_route.resize(points * points)
	var g := AStarGrid2D.new()
	var n := int(taille / MAILLE)
	g.region = Rect2i(0, 0, n, n)
	g.cell_size = Vector2.ONE * MAILLE
	g.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	g.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	g.update()
	for iz in n:
		for ix in n:
			var x := (ix + 0.5) * MAILLE - demi
			var z := (iz + 0.5) * MAILLE - demi
			var h := hauteur(x, z)
			var pente := absf(hauteur(x + 14, z) - hauteur(x - 14, z)) + absf(hauteur(x, z + 14) - hauteur(x, z - 14))
			var c := 1.0 + pente * 0.45 + (9.0 if h < 0.8 else 0.0) + (40.0 if h < -3.0 else 0.0)
			for l in lieux:
				var d := Vector2(x - l["pos"].x, z - l["pos"].z).length()
				if d < l["rayon"] * 1.15:
					c += 60.0 if l["type"] in ["grotte", "camp"] else 14.0
			g.set_point_weight_scale(Vector2i(ix, iz), c)
	var gens := lieux.filter(func(l): return l["type"] in ["ville", "village", "metropole"])
	var fait := [gens[0]]
	var liens := []
	while fait.size() < gens.size():         # arbre le plus court
		var mieux := INF
		var paire := []
		for a in fait:
			for b in gens:
				if not b in fait and a["pos"].distance_to(b["pos"]) < mieux:
					mieux = a["pos"].distance_to(b["pos"])
					paire = [a, b]
		liens.append(paire)
		fait.append(paire[1])
	# Quelques boucles entre les grandes villes, puis les hameaux proches d'une route
	for p: Array in [["hauteroche", "blanchecombe"], ["ocreval", "noiretang"], ["valmorte", "ocreval"], ["valmorte", "blanchecombe"]]:
		var paire := [lieu_id(p[0]), lieu_id(p[1])]
		if not liens.any(func(l): return l[0] in paire and l[1] in paire):
			liens.append(paire)
	var h := lieux.filter(func(l): return l["type"] == "ruine")
	for i in h.size():
		if i % 2 == 0:
			var proche: Dictionary = gens[0]
			for b in gens:
				if b["pos"].distance_to(h[i]["pos"]) < proche["pos"].distance_to(h[i]["pos"]):
					proche = b
			liens.append([h[i], proche])
	for l: Array in liens:
		var a := _porte_vers(l[0], l[1]["pos"])
		var b := _porte_vers(l[1], l[0]["pos"])
		var ca := Vector2i(((a + Vector2(demi, demi)) / MAILLE).floor())
		var cb := Vector2i(((b + Vector2(demi, demi)) / MAILLE).floor())
		var chemin := g.get_id_path(ca, cb, true)
		if chemin.size() < 2:
			continue
		for c in chemin:            # les routes suivantes réutilisent celle-ci
			g.set_point_weight_scale(c, minf(g.get_point_weight_scale(c), 0.35))
		var pts := PackedVector2Array([a])
		for i in range(1, chemin.size() - 1):
			pts.append((Vector2(chemin[i]) + Vector2(0.5, 0.5)) * MAILLE - Vector2(demi, demi))
		pts.append(b)
		for k in 2:
			pts = _arrondir(pts)
		_poser_route(pts)


## Point où la route atteint un lieu : une porte de la ville, ou le bord du village.
func _porte_vers(l: Dictionary, vers: Vector3) -> Vector2:
	var c := Vector2(l["pos"].x, l["pos"].z)
	var d := (Vector2(vers.x, vers.z) - c).normalized()
	for v in villes:
		if v.centre.distance_to(l["pos"]) < 5.0:
			var mieux := Vector2.ZERO
			for p in v.portes:
				var q: Vector2 = p["pos"]
				if mieux == Vector2.ZERO or q.normalized().dot(d) > mieux.normalized().dot(d):
					mieux = q
			return c + mieux + mieux.normalized() * 13.0
	return c + d * (l["rayon"] * (0.92 if l["type"] == "metropole" else 0.5))


func _arrondir(p: PackedVector2Array) -> PackedVector2Array:
	var r := PackedVector2Array([p[0]])
	for i in p.size() - 1:
		r.append(p[i].lerp(p[i + 1], 0.25))
		r.append(p[i].lerp(p[i + 1], 0.75))
	r.append(p[-1])
	return r


## Taille la route dans le relief et la marque au sol.
func _poser_route(pts: PackedVector2Array, demi_largeur := 3.6) -> void:
	var axe := PackedVector2Array()
	for i in pts.size() - 1:
		var n := maxi(int(pts[i].distance_to(pts[i + 1]) / 3.0), 1)
		for k in n:
			axe.append(pts[i].lerp(pts[i + 1], float(k) / n))
	axe.append(pts[-1])
	var hs := PackedFloat32Array()
	for q in axe:
		hs.append(maxf(hauteur(q.x, q.y), 0.9))
	# Profil en long adouci
	for passe in 3:
		var cumul := PackedFloat32Array([0.0])
		for v in hs:
			cumul.append(cumul[-1] + v)
		var doux := hs.duplicate()
		for i in hs.size():
			var r := mini(mini(i, hs.size() - 1 - i), 9)
			doux[i] = (cumul[i + r + 1] - cumul[i - r]) / (2 * r + 1)
		hs = doux
	var trace := PackedVector3Array()
	var proche := {}         # case -> [distance, hauteur]
	var portee := 13.0
	for i in axe.size():
		var q := axe[i]
		trace.append(Vector3(q.x, hs[i], q.y))
		for iz in range(int((q.y - portee + demi) / PAS), int((q.y + portee + demi) / PAS) + 2):
			for ix in range(int((q.x - portee + demi) / PAS), int((q.x + portee + demi) / PAS) + 2):
				var d := Vector2(ix * PAS - demi, iz * PAS - demi).distance_squared_to(q)
				if d > portee * portee or ix < 0 or iz < 0 or ix >= points or iz >= points:
					continue
				var c := iz * points + ix
				var v = proche.get(c)
				if v == null or d < v.x:
					proche[c] = Vector2(d, hs[i])
	for c: int in proche:
		var v: Vector2 = proche[c]
		var d := sqrt(v.x)
		var deja := masque_route[c] / 255.0
		hauteurs[c] = lerpf(hauteurs[c], v.y, (1.0 - smoothstep(demi_largeur + 1.0, portee, d)) * (1.0 - deja * 0.6))
		masque_route[c] = maxi(masque_route[c], int(255.0 * (1.0 - smoothstep(demi_largeur - 1.2, demi_largeur + 1.4, d))))
	routes.append(trace)


## Épaves et panneaux le long des routes.
func _bord_de_route() -> void:
	_alea.seed = graine * 3 + 11
	for r in routes:
		var suivant := _alea.randf_range(60, 160)
		var fait := 0.0
		for i in range(1, r.size() - 6):
			fait += r[i].distance_to(r[i - 1])
			if fait < suivant:
				continue
			suivant = fait + _alea.randf_range(90, 260)
			var dir := (r[i] - r[i - 1]).normalized()
			var cote := dir.cross(Vector3.UP) * (1.0 if _alea.randf() < 0.5 else -1.0)
			var p := r[i] + cote * _alea.randf_range(1.0, 5.5)
			if not _libre(p.x, p.z, 8.0):
				continue
			var ou := Vector2(p.x, p.z)
			var modele: String = ["props/sedan", "props/van", "props/truck", "rue/car-hatchback", "rue/car-stationwagon", "rue/car-taxi"][_alea.randi() % 6]
			_poser(modele, Vector3.ZERO, ou, atan2(dir.x, dir.z) + _alea.randf_range(-0.6, 0.6), 1.0)
			if _alea.randf() < 0.35:
				_caisse(p + cote * 3.0, Vector2.ZERO, "ruine")


# ============================================================ Contenu des lieux

func _maison(type: String, p: Vector3, rot: float, etat := "abandonnee", variantes := 5) -> Dictionary:
	var plan: Dictionary = Batiment.PLANS[type]
	var g := _alea.randi() % variantes + 1000 * Batiment.PLANS.keys().find(type)
	# Peu de variantes : les maillages identiques sont partagés
	var t := {"type": type, "x": 0.0, "z": 0.0, "rot": 0.0, "l": plan["l"][0], "p": plan["p"][0], "etages": plan["etages"][0], "graine": g, "style": PlanVille._style(type, g), "nom": plan["nom"], "logement": false}
	var b := {"t": t, "pos": p, "rot": rot, "etat": etat}
	batiments.append(b)
	return b


## Point du sol d'une maison, près d'un mur du fond : on y laisse une caisse.
func _caisse_dedans(b: Dictionary, table: String, etage := 0) -> void:
	var t: Dictionary = b["t"]
	var q := Vector3(_alea.randf_range(0.0, t["l"] / 2 - 1.3), Batiment.SOL + etage * Batiment.PLANS[t["type"]].get("haut", Batiment.H) + 0.02, _alea.randf_range(0.6, t["p"] / 2 - 1.4))
	q = Batiment.connu(t).degager(q, b["etat"])
	caisses.append({"pos": Transform3D(Basis(Vector3.UP, b["rot"]), b["pos"]) * q, "rot": _alea.randf() * TAU, "table": table})


## Ce qu'on trouve dans chaque bâtiment : [table de butin, nombre de caisses].
const RESERVES := {"immeuble": ["ruine", 3], "mairie": ["ville", 2], "taverne": ["ruine", 2], "infirmerie": ["ville", 2], "caserne": ["camp", 2], "forge": ["hangar", 1], "entrepot": ["hangar", 2],
	"petite_maison": ["ruine", 1], "ecole": ["ruine", 1], "chapelle": ["ruine", 1], "grange": ["hangar", 1], "tour": ["ruine", 3],
	"cabane": ["ruine", 1], "manoir": ["ruine", 3], "hotel": ["ruine", 4], "epicerie": ["ville", 2], "armurerie": ["camp", 2], "commissariat": ["camp", 2], "hopital": ["ville", 3], "bureaux": ["ruine", 3], "atelier": ["hangar", 2], "ferme": ["hangar", 1]}

## Laisse des caisses dans un bâtiment : une au moins partout, plusieurs dans ceux que l'on pose soi-même. Renvoie les nouvelles.
func equiper(b: Dictionary) -> Array:
	var tour: bool = b.has("etages")
	var genre: String = "tour" if tour else b["t"]["type"]
	var etages: int = b["etages"] if tour else b["t"]["etages"]
	var repere := Transform3D(Basis(Vector3.UP, b["rot"]), b["pos"])
	var taille := Vector2(Tour.L, Tour.P) if tour else Vector2(b["t"]["l"], b["t"]["p"])
	var pose: bool = b.has("source")
	if pose and not b["source"].get("loot", true):
		return []
	if not pose:
		for c in caisses:
			var q: Vector3 = repere.affine_inverse() * c["pos"]
			if absf(q.x) < taille.x / 2 and absf(q.z) < taille.y / 2:
				return []
	var reserve: Array = RESERVES.get(genre, ["ruine", 2])
	var n: int = reserve[1] if pose or tour else 1
	var neuves := []
	for i in n:
		var e := i % etages if not tour else int((i + 0.5) * etages / n)
		var q := Vector3(-5.8, 0.1 + e * Tour.H, 3.0 - i * 1.7)
		if not tour:
			var plan := Batiment.connu(b["t"])
			var pieces := maxi(int((plan.l - 2.0 * Batiment.EP) / 3.9), 1)
			var piece := (pieces - 1 - i / etages) % pieces      # une autre pièce à chaque tour
			q = plan.degager(Vector3(((piece + 0.5) / pieces - 0.5) * (plan.l - 2.0), plan.y_etage(e) + 0.02, 1.3), b["etat"])
		var c := {"pos": repere * q, "rot": b["rot"], "table": reserve[0], "dans": true}
		if retouches == null or not retouches.retires.has(Retouches.cle_objet("caisse", c["pos"])):
			caisses.append(c)
			neuves.append(c)
	b["caisses"] = neuves
	return neuves


func _refuge(l: Dictionary) -> void:
	var avant := decors.size()
	_village(l)
	# Les maisons pleines laissent la place à de vraies maisons
	for i in range(decors.size() - 1, avant - 1, -1):
		if decors[i]["modele"].begins_with("maisons/"):
			decors.remove_at(i)
	var c: Vector3 = l["pos"]
	for i in 6:
		var a := i * TAU / 6 + 0.32
		_maison(["maison", "petite_maison", "maison", "grange", "petite_maison", "taverne"][i], c + Vector3(cos(a), 0, sin(a)) * 27.0, -a - PI / 2, "habitee")


func _hameau(l: Dictionary) -> void:
	var c: Vector3 = l["pos"]
	var n := _alea.randi_range(2, 4)
	var debut := _alea.randf() * TAU
	for i in n:
		var a := debut + i * TAU / n
		var type: String = ["maison", "petite_maison", "maison", "grange", "immeuble", "petite_maison", "chapelle", "entrepot"][_alea.randi() % 8]
		var b := _maison(type, c + Vector3(cos(a), 0, sin(a)) * _alea.randf_range(15.0, 18.0), -a - PI / 2 + _alea.randf_range(-0.2, 0.2))
		if _alea.randf() < 0.8:
			_caisse_dedans(b, "ruine", _alea.randi() % int(b["t"]["etages"]))
	_poser(["props/sedan", "props/van", "props/truck"][_alea.randi() % 3], c, Vector2(2, 1), _alea.randf() * TAU, 1.0)
	_poser("decor/barrel-large", c, Vector2(-4, 4), 0.0, 1.0)
	_poser("decor/crates-stacked", c, Vector2(-5.2, 3), 0.7, 1.0)
	for i in _alea.randi_range(1, 2):
		_caisse(c, Vector2.from_angle(_alea.randf() * TAU) * _alea.randf_range(4.0, 7.0), "ruine")


func _grotte(l: Dictionary) -> void:
	var plan := PlanGrotte.new(hash([graine, l["id"]]), l["pos"], l["milieu"], l["boss"], l["id"], l["nom"])
	l["plan"] = plan
	grottes.append(l)
	for q: Array in plan.tresors:
		caisses.append({"pos": q[0], "rot": _alea.randf() * TAU, "table": q[1]})


## La ville morte : un quadrillage de rues, des immeubles ouverts et des tours éventrées.
func _metropole(l: Dictionary) -> void:
	_alea.seed = graine * 7 + 5
	var c: Vector3 = l["pos"]
	var ilot := 58.0
	for k in 7:
		var d := (k - 3) * ilot
		for sens in 2:
			var bout := sqrt(maxf(185.0 * 185.0 - d * d, 0.0))
			var a := Vector2(d, -bout) if sens == 0 else Vector2(-bout, d)
			var b := Vector2(d, bout) if sens == 0 else Vector2(bout, d)
			_poser_route(PackedVector2Array([Vector2(c.x, c.z) + a, Vector2(c.x, c.z) + b]), 4.6)
	# Entre les rues, le sol est un vieux trottoir crevé par la terre
	var tache := _bruit(9, 0.05, 3)
	var demi_ville := int(178.0 / PAS)
	var ci := int((c.x + demi) / PAS)
	var cj := int((c.z + demi) / PAS)
	for dz in range(-demi_ville, demi_ville + 1):
		for dx in range(-demi_ville, demi_ville + 1):
			var loin := Vector2(dx, dz).length() * PAS
			var i := (cj + dz) * points + ci + dx
			var t := (0.42 + tache.get_noise_2d(dx * PAS, dz * PAS) * 0.55) * (1.0 - smoothstep(130.0, 178.0, loin))
			masque_route[i] = maxi(masque_route[i], int(255.0 * clampf(t, 0.0, 0.62)))
	for iz in 6:
		for ix in 6:
			var m := c + Vector3((ix - 2.5) * ilot, 0, (iz - 2.5) * ilot)
			if Vector2(m.x - c.x, m.z - c.z).length() > 165.0:
				continue
			var genre := _alea.randf()
			if genre < 0.42:
				tours.append({"pos": m + Vector3(-7, 0, -6), "rot": (_alea.randi() % 4) * PI / 2, "etages": _alea.randi_range(4, 9), "graine": _alea.randi() % 5})
				for k in 2:
					var b := _maison("immeuble", m + Vector3(14.5, 0, -11 + k * 19), PI / 2)
					_caisse_dedans(b, "ruine", _alea.randi() % 3)
				_poser("rue/dumpster", m, Vector2(-14, 12), _alea.randf() * TAU, 1.0)
			elif genre < 0.85:
				for k in 4:
					var a := k * PI / 2
					var type: String = ["immeuble", "immeuble", "maison", "boulangerie", "entrepot", "taverne", "ecole", "infirmerie"][_alea.randi() % 8]
					var b := _maison(type, m + Vector3(sin(a), 0, cos(a)) * 15.0 + Vector3(cos(a), 0, -sin(a)) * 4.0, a)
					if _alea.randf() < 0.6:
						_caisse_dedans(b, "ville", _alea.randi() % int(b["t"]["etages"]))
			else:                 # square à l'abandon
				_poser("nature/statue-obelisk", m, Vector2.ZERO, 0.0, 1.0)
				_poser("rue/car-taxi", m, Vector2(8, 5), _alea.randf() * TAU, 1.0)
				_caisse(m, Vector2(3, -3), "ville")
			# Gravats tombés des façades, au bord des rues
			for k in 3:
				var bord := _alea.randf_range(-22, 22)
				var ou := Vector2(bord, -23.0) if _alea.randf() < 0.5 else Vector2(-23.0, bord)
				_poser(["decor/rubble-half", "decor/rubble-large", "rue/dumpster"][_alea.randi() % 3], m, ou, _alea.randf() * TAU, _alea.randf_range(0.5, 0.8))
			_poser("rue/trafficlight-a", m, Vector2(-23.2, -23.2), PI / 4, 1.0)
			_poser("rue/firehydrant", m, Vector2(23.0, _alea.randf_range(-18, 18)), 0.0, 1.0)
			for k in 2:
				_poser("rue/streetlight", m, Vector2(-23.5 + k * 47, _alea.randf_range(-16, 16)), PI / 2 if k == 0 else -PI / 2, 1.0)
			for k in _alea.randi_range(0, 2):
				_poser(["rue/car-hatchback", "rue/car-stationwagon", "props/van", "props/police_car", "props/sedan"][_alea.randi() % 5], m, Vector2(_alea.randf_range(-20, 20), 27.0), PI / 2 + _alea.randf_range(-0.7, 0.7), 1.0)


## Une piste plate, un hangar ouvert et de quoi faire le plein. L'axe de la piste est noté dans le lieu.
func _aerodrome(i: int) -> void:
	var a: Array = AERODROMES[i]
	_alea.seed = hash([graine, a[0]])
	var k := MILIEUX.find(a[2])
	var autour: Vector2 = ANCRES[k]
	if i == 0:
		var r: Vector3 = lieu_id("refuge")["origine"]
		autour = Vector2(r.x, r.z)
	var c := Vector3.ZERO
	var note_min := INF
	for essai in 14:         # le meilleur terrain qui ne coupe aucune route
		var p := _site(autour, 620.0, 92.0, 60.0, k)
		var note := autour.distance_to(Vector2(p.x, p.z)) * 0.002
		for q in 60:
			var o := Vector2.from_angle(q * 2.4) * sqrt(q / 60.0) * 105.0
			note += route_en(p.x + o.x, p.z + o.y) + absf(hauteur(p.x + o.x, p.z + o.y) - p.y) * 0.05
		if note < note_min:
			note_min = note
			c = p
	_inscrire("aerodrome", a[0], a[1], c, 88.0, "")
	var l: Dictionary = lieux[-1]
	c = l["pos"]
	var axe := _alea.randf() * TAU
	l["axe"] = axe
	var b := Basis(Vector3.UP, axe)
	var bout := func(x: float, z: float) -> Vector2:
		var p := c + b * Vector3(x, 0, z)
		return Vector2(p.x, p.z)
	var voies := routes.size()
	_poser_route(PackedVector2Array([bout.call(0, -PISTE), bout.call(0, PISTE)]), 8.0)
	_poser_route(PackedVector2Array([bout.call(0, -20), bout.call(24, -20)]), 7.0)
	_poser_route(PackedVector2Array([bout.call(0, 34), bout.call(23, 34)]), 7.0)
	routes.resize(voies)        # ni épaves ni panneaux sur la piste
	var ici := func(x: float, z: float) -> Vector2: return bout.call(x, z) - Vector2(c.x, c.z)
	var h := _maison("entrepot", c + b * Vector3(44, 0, -20), axe - PI / 2)
	_caisse_dedans(h, "hangar")
	_caisse_dedans(h, "hangar")
	_maison("petite_maison", c + b * Vector3(42, 0, 8), axe - PI / 2)
	for q: Array in [["decor/barrel-large", 31, -31], ["decor/barrel-large", 32.2, -31.4], ["decor/barrel-large", 31.6, -32.4], ["decor/crates-stacked", 33, -8], ["props/truck", 34, 20], ["props/van", -24, 52], ["rue/watertower", 52, 30]]:
		_poser(q[0], c, ici.call(q[1], q[2]), axe + _alea.randf_range(-0.5, 0.5), 1.0)
	for z: float in [-1.0, 1.0]:
		for x: float in [-1.0, 1.0]:
			_poser("rue/streetlight", c, ici.call(x * 12.5, z * (PISTE + 2.0)), axe + (PI / 2 if x < 0.0 else -PI / 2), 1.0)
	_caisse(c, ici.call(30, -5), "hangar")
	_caisse(c, ici.call(29, 41), "hangar")


# ============================================================ Végétation

## Chaque carré de 64 m est semé avec sa propre graine : on peut les traiter tous en même temps.
func _semer() -> void:
	var cote := int(taille / BLOC)
	var carres := _repartir(cote * cote, func(i: int) -> Array: return _semer_carre(i % cote, i / cote))
	for r: Array in carres:
		nat_type.append_array(r[0])
		nat_modele.append_array(r[1])
		nat_pos.append_array(r[2])
		nat_rot.append_array(r[3])
		nat_ech.append_array(r[4])


func _semer_carre(cx: int, cz: int) -> Array:
	var r := [PackedStringArray(), PackedStringArray(), PackedVector3Array(), PackedFloat32Array(), PackedFloat32Array()]
	var x0 := cx * BLOC - demi
	var z0 := cz * BLOC - demi
	if hauteur(x0 + 32, z0 + 32) < -9.0:
		return r
	var a := RandomNumberGenerator.new()
	a.seed = hash([graine, cx, cz])
	var pres := lieux.filter(func(l): return Vector2(l["pos"].x - x0 - 32, l["pos"].z - z0 - 32).length() < l["rayon"] * 1.3 + 50.0)
	var ajouter := func(type: String, modele: String, x: float, y: float, z: float, ech: float) -> void:
		r[0].append(type)
		r[1].append(modele)
		r[2].append(Vector3(x, y, z))
		r[3].append(a.randf() * TAU)
		r[4].append(ech)
	var libre := func(x: float, z: float, marge: float) -> bool:
		if route_en(x, z) > 0.05:
			return false
		for l in pres:
			var d := Vector2(x - l["pos"].x, z - l["pos"].z)
			if d.length() < l["rayon"] + marge:
				if l["type"] == "ville":
					for v in villes:
						if v.centre.distance_to(l["pos"]) < 5.0 and not v.occupe(d) and d.length() > 80.0:
							return true
				return false
		return true
	var pas := 5.8
	var n := int(BLOC / pas)
	for iz in n:
		for ix in n:
			var x := x0 + (ix + a.randf_range(0.1, 0.9)) * pas
			var z := z0 + (iz + a.randf_range(0.1, 0.9)) * pas
			var tirage := a.randf()
			var choix := a.randf()
			var h := hauteur(x, z)
			if h < -1.2:
				continue
			var m := milieux(x, z)
			var f := _foret.get_noise_2d(x, z)
			var dense := smoothstep(-0.25, 0.4, f)
			# Le milieu est tiré au sort selon sa part : les lisières se mélangent
			var t := a.randf()
			var k := 0
			for i in 4:
				t -= m[i]
				if t < 0.0:
					k = i + 1
					break
			var chance: float = [dense * 0.55 + 0.04, dense * 0.36 + 0.03, 0.035 + dense * 0.03, dense * 0.34 + 0.08, 0.06][k]
			if k == 1 and h > 62.0:
				chance *= 0.15
			if tirage > chance or (h < 1.4 and k != 3) or normale(x, z).y < 0.78 or not libre.call(x, z, 3.0):
				continue
			match k:
				0:
					if choix < 0.05:
						ajouter.call("arbre_mort", MORTS[a.randi() % 3], x, h - 0.1, z, a.randf_range(0.9, 1.4))
					else:
						var sapin := f + h * 0.012 + a.randf_range(-0.35, 0.35) > 0.1
						ajouter.call("arbre", SAPINS[a.randi() % 5] if sapin else FEUILLUS[a.randi() % 3], x, h - 0.1, z, a.randf_range(0.9, 1.55))
				1:
					ajouter.call("arbre" if choix > 0.08 else "arbre_mort", (SAPINS[a.randi() % 5] if choix > 0.08 else MORTS[a.randi() % 3]) + "@neige", x, h - 0.1, z, a.randf_range(0.85, 1.6))
				2:
					if choix < 0.55:
						ajouter.call("cactus", ["nature/cactus-tall", "nature/cactus-short"][a.randi() % 2], x, h - 0.1, z, a.randf_range(0.7, 1.5))
					elif choix < 0.75 and h < 7.0:
						ajouter.call("arbre", ["nature/tree-palm", "nature/tree-palm-bend", "nature/tree-palm-tall"][a.randi() % 3], x, h - 0.15, z, a.randf_range(0.9, 1.4))
					else:
						ajouter.call("arbre_mort", MORTS[a.randi() % 3], x, h - 0.1, z, a.randf_range(0.7, 1.1))
				3:
					if h > -0.5:
						ajouter.call("arbre_mort" if choix < 0.45 else "arbre", MORTS[a.randi() % 3] if choix < 0.45 else ["foret/tree-7-a", "foret/tree-1-b"][a.randi() % 2] + "@marais", x, h - 0.15, z, a.randf_range(0.9, 1.6))
				4:
					ajouter.call("arbre_mort" if choix < 0.6 else "arbre", MORTS[a.randi() % 3] if choix < 0.6 else FEUILLUS[a.randi() % 3], x, h - 0.1, z, a.randf_range(0.7, 1.1))
	# Tout ce qui se ramasse ou se mine : [type, modèles, nombre par carré dans chaque milieu, échelle, enfoncement, hauteur mini]
	for s: Array in SEMIS:
		var m := milieux(x0 + 32, z0 + 32)
		var nb: float = s[2][0] * (1.0 - m.x - m.y - m.z - m.w) + s[2][1] * m.x + s[2][2] * m.y + s[2][3] * m.z + s[2][4] * m.w
		for i in int(nb + a.randf()):
			var x := x0 + a.randf() * BLOC
			var z := z0 + a.randf() * BLOC
			var h := hauteur(x, z)
			if s[0] == "nenuphar":
				if h < -0.35 and h > -2.0:
					ajouter.call(s[0], s[1][a.randi() % s[1].size()], x, 0.0, z, a.randf_range(s[3].x, s[3].y))
				continue
			if h < s[5] or normale(x, z).y < 0.75 or not libre.call(x, z, -4.0 if s[0] == "gravats" else 0.0):
				continue
			var modele: String = s[1][a.randi() % s[1].size()]
			if s[0] in ["rocher", "buisson", "gravats"] and milieux(x, z).x > 0.5:
				modele += "@neige"
			elif s[0] == "rocher" and milieux(x, z).y > 0.5:
				modele += "@gres"
			ajouter.call(s[0], modele, x, h - s[4], z, a.randf_range(s[3].x, s[3].y))
	return r


const SEMIS := [
	["rocher", ["foret/rock-3-a", "foret/rock-3-b", "foret/rock-3-c", "foret/rock-3-d", "foret/rock-1-a", "foret/rock-2-a", "foret/rock-6-g"], [1.6, 2.4, 2.2, 0.5, 0.4], Vector2(0.8, 1.7), 0.25, 1.4],
	["filon_fer", ["ressources/iron-nugget-large"], [0.35, 0.9, 0.7, 0.15, 0.1], Vector2(0.9, 1.3), 0.15, 1.4],
	["gravats", ["decor/rubble-half", "decor/rubble-large"], [0.0, 0.0, 0.08, 0.0, 3.2], Vector2(0.7, 1.1), 0.05, 1.4],
	["branche", ["nature/branches"], [5.0, 2.5, 0.8, 5.0, 1.2], Vector2(0.8, 1.2), 0.0, 1.4],
	["caillou", ["ressources/stone-chunks-small"], [3.4, 3.4, 4.4, 1.2, 3.5], Vector2(0.8, 1.2), 0.0, 0.7],
	["herbe", ["foret/grass-2-c-singlesided"], [5.0, 0.3, 0.5, 5.5, 2.6], Vector2(0.9, 1.4), 0.0, 1.2],
	["buisson", ["foret/bush-1-e"], [2.1, 0.7, 0.2, 1.5, 0.5], Vector2(0.8, 1.2), 0.05, 1.4],
	["champignon", ["nature/mushroom-tan-group"], [1.2, 0.2, 0.0, 3.2, 0.0], Vector2(0.9, 1.4), 0.0, 0.6],
	["fleur", ["nature/flower-purple-a"], [1.2, 0.3, 0.3, 1.0, 0.4], Vector2(0.9, 1.3), 0.0, 1.4],
	["nenuphar", ["nature/lily-small", "nature/lily-large"], [0.5, 0.0, 0.0, 9.0, 0.0], Vector2(0.8, 1.8), 0.0, 0.0],
]


# ============================================================ Retouches de l'éditeur

func _retoucher() -> void:
	peint = Peinture.new(-Vector2.ONE * demi, demi * 2.0)
	peint.importer(retouches.sols.get("surface", {}))
	var avant := hauteurs
	hauteurs = hauteurs.duplicate()
	sol = sol.duplicate()
	masque_route = masque_route.duplicate()
	# Les lieux ajoutés nivellent leur terrain et chassent les arbres
	for i in retouches.lieux.size():
		var l: Dictionary = retouches.lieux[i]
		if l.get("retire", false):
			continue
		ajouter_lieu(l, i)
	for c: Vector2i in retouches.relief:
		var t: PackedFloat32Array = retouches.relief[c]
		for k in t.size():
			var ix := c.x * Retouches.BLOC + k % Retouches.BLOC
			var iz := c.y * Retouches.BLOC + k / Retouches.BLOC
			if ix < points and iz < points:
				hauteurs[iz * points + ix] += t[k]
	for c: Vector2i in retouches.sol:
		var t: PackedByteArray = retouches.sol[c]
		for k in t.size() / 4:
			var ix := c.x * Retouches.BLOC + k % Retouches.BLOC
			var iz := c.y * Retouches.BLOC + k / Retouches.BLOC
			if ix < cote_sol and iz < cote_sol:
				for v in 4:
					sol[(iz * cote_sol + ix) * 4 + v] = t[k * 4 + v]
	for c: Vector2i in retouches.routes:
		var t: PackedByteArray = retouches.routes[c]
		for k in t.size():
			var ix := c.x * Retouches.BLOC + k % Retouches.BLOC
			var iz := c.y * Retouches.BLOC + k / Retouches.BLOC
			if ix < points and iz < points:
				masque_route[iz * points + ix] = t[k]
	var neuf := hauteurs
	for i in nat_pos.size():
		var p := nat_pos[i]
		if nat_type[i] == "":
			continue
		if retouches.arraches.has(Retouches.cle(p)):
			nat_type[i] = ""
			nat_pos[i].y = -1000.0
			continue
		if nat_type[i] != "nenuphar":
			hauteurs = avant
			var h := hauteur(p.x, p.z)
			hauteurs = neuf
			nat_pos[i].y += hauteur(p.x, p.z) - h
	for p: Array in retouches.plantes:
		nat_type.append(p[0] if not retouches.arraches.has(Retouches.cle(Vector3(p[2], 0, p[3]))) else "")
		nat_modele.append(p[1])
		nat_pos.append(Vector3(p[2], hauteur(p[2], p[3]) - 0.1 if nat_type[-1] != "" else -1000.0, p[3]))
		nat_rot.append(p[4])
		nat_ech.append(p[5])
	for l in lieux:
		if l["type"] in ["camp", "ruine", "isole", "infeste", "repaire", "bivouac"]:
			l["pos"].y = hauteur(l["pos"].x, l["pos"].z)
	# Le décor posé par le jeu suit le terrain modifié
	for i in cages.size():
		hauteurs = avant
		var h := hauteur(cages[i].x, cages[i].z)
		hauteurs = neuf
		cages[i].y += hauteur(cages[i].x, cages[i].z) - h
	for q: Array in [["decor", decors], ["maison", batiments], ["tour", tours], ["caisse", caisses]]:
		for k in range(q[1].size() - 1, -1, -1):
			if retouches.retires.has(Retouches.cle_objet(q[0], q[1][k]["pos"])):
				q[1].remove_at(k)
		for d: Dictionary in q[1]:
			var p: Vector3 = d["pos"]
			hauteurs = avant
			var h := hauteur(p.x, p.z)
			hauteurs = neuf
			d["pos"].y += hauteur(p.x, p.z) - h
	for o in retouches.objets:
		if o != null:
			poser_objet(o)


## Camp, hameau ou grotte ajouté dans l'éditeur.
func ajouter_lieu(l: Dictionary, i: int) -> void:
	var c := Vector3(l["x"], 0, l["z"])
	c.y = l["y"]
	var rayon: float = {"camp": 34.0, "ruine": 30.0, "grotte": PlanGrotte.RAYON}[l["type"]]
	var id := "%s_plus_%d" % [l["type"], i]
	_niveler(c, rayon * 1.05, rayon + 50.0)
	for liste: Array in [batiments, tours]:
		for k in range(liste.size() - 1, -1, -1):
			if Vector2(liste[k]["pos"].x - c.x, liste[k]["pos"].z - c.z).length() < rayon:
				for q in liste[k].get("caisses", []):
					caisses.erase(q)
				liste.remove_at(k)
	var neuf := {"type": l["type"], "id": id, "nom": l["nom"], "pos": c, "rayon": rayon, "faction": "", "origine": c}
	if l["type"] == "grotte":
		var m := milieu_en(c.x, c.z)
		neuf["milieu"] = m
		neuf["boss"] = GROTTES[MILIEUX.find(m)][3]
	lieux.append(neuf)
	for k in nat_pos.size():
		if nat_type[k] != "" and Vector2(nat_pos[k].x - c.x, nat_pos[k].z - c.z).length() < rayon + 2.0:
			nat_type[k] = ""
			nat_pos[k].y = -1000.0
	_garnir(neuf)


## Chose placée à la main : bâtiment, caisse, décor, véhicule ou créature. Renvoie [genre, données].
func poser_objet(o: Dictionary) -> Array:
	var d := {"pos": o["pos"], "rot": o["rot"], "source": o}
	match o["genre"]:
		"maison":
			var g: int = o.get("graine", 0) + 1000 * Batiment.PLANS.keys().find(o["modele"])
			var plan: Dictionary = Batiment.PLANS[o["modele"]]
			d["t"] = {"type": o["modele"], "x": 0.0, "z": 0.0, "rot": 0.0, "l": plan["l"][0], "p": plan["p"][0], "etages": plan["etages"][0], "graine": g, "style": PlanVille._style(o["modele"], g), "nom": plan["nom"], "logement": false}
			d["etat"] = o.get("etat", "habitee")
			batiments.append(d)
			return ["maison", d]
		"tour":
			d["etages"] = o.get("etages", 6)
			d["graine"] = o.get("graine", 0)
			tours.append(d)
			return ["tour", d]
		"caisse":
			d["table"] = o["modele"]
			caisses.append(d)
			return ["caisse", d]
		"vehicule":
			d["type"] = o["modele"]
			d["etat"] = o.get("etat", "bon")
			vehicules_poses.append(d)
			return ["vehicule", d]
		"presence":
			d["type"] = o["modele"]
			d["nombre"] = o.get("nombre", 1)
			presences.append(d)
			return ["presence", d]
		"entree":
			d["niveau"] = o["modele"]
			entrees.append(d)
			return ["entree", d]
	d["modele"] = o["modele"]
	d["ech"] = o["ech"]
	d["solide"] = not Labo.traversable(o["modele"])
	decors.append(d)
	_nb_dalles = -1
	return ["decor", d]
