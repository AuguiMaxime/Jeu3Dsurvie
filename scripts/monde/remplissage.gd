class_name Remplissage
extends RefCounted
## Remplit la grande carte : villages habités, villages de zombies, nids, repaires de pillards, bivouacs et maisons seules.
## Tout s'ajoute à la fin des listes du générateur : les parties déjà commencées gardent leurs numéros.
## Pour ajouter un genre de maison isolée, il suffit d'une ligne dans GENRES et de son nom dans PAR_MILIEU.

const VILLAGES := [["libres_3", "Bois-Perché", "foret"], ["libres_4", "Fontbrune", "foret"], ["givre_3", "Le Vieux-Névé", "neige"], ["givre_4", "Pierre-Gelée", "neige"],
	["sables_3", "Les Trois-Palmiers", "desert"], ["sables_4", "Sel-Amer", "desert"], ["vase_3", "L'Échouée", "marais"], ["vase_4", "Trou-d'Eau", "marais"]]
const NIDS := [["Le Terrier", "foret"], ["La Cave aux Racines", "foret"], ["La Crevasse", "neige"], ["Le Ventre Blanc", "neige"], ["La Mine Sèche", "desert"], ["Le Four", "desert"],
	["La Bouche de Vase", "marais"], ["La Tanière Inondée", "marais"], ["Les Égouts", "ruine"], ["Le Parking Souterrain", "ruine"]]
const INFESTES := [["Villemorte", "foret"], ["Les Dévorés", "foret"], ["Le Bourg-Muet", "foret"], ["Malebrume", "foret"], ["Les Gelés", "neige"], ["Froide-Fosse", "neige"], ["Le Hameau Blanc", "neige"],
	["Soif-la-Morte", "desert"], ["Os-Secs", "desert"], ["La Halte Vide", "desert"], ["Basse-Fange", "marais"], ["Les Enlisés", "marais"], ["L'Eau-Noire", "marais"], ["La Banlieue", "ruine"]]
const REPAIRES := [["Le Coupe-Gorge", "foret"], ["Le Nid de Corbeaux", "foret"], ["Fort-Glaçon", "neige"], ["Le Péage", "desert"], ["Les Vautours", "desert"], ["L'Embuscade", "marais"], ["La Contrebande", "marais"], ["Les Ferrailleurs", "ruine"]]
# Bivouac : [nom, milieu, celui qui propose du travail, son modèle]
const BIVOUACS := [["Bivouac des Éclaireurs", "foret", "Lison", 0], ["Bivouac du Vieux Chêne", "foret", "Anselme", 2], ["Halte des Chasseurs", "foret", "Tristan", 1], ["Bivouac de la Source", "foret", "Mirabelle", 0],
	["Bivouac du Col", "neige", "Sven", 1], ["Halte des Trappeurs", "neige", "Edda", 0], ["Bivouac des Engelures", "neige", "Marius", 2],
	["Bivouac des Dunes", "desert", "Samira", 0], ["Halte des Caravaniers", "desert", "Idris", 1], ["Bivouac du Puits", "desert", "Rosalie", 0],
	["Bivouac des Joncs", "marais", "Firmin", 2], ["Halte des Passeurs", "marais", "Odile", 0], ["Bivouac des Brumes", "marais", "Gaspard", 1], ["Bivouac du Périphérique", "ruine", "Noé", 1]]
const MODELES := ["personnages/hooded_adventurer", "personnages/adventurer", "personnages/worker"]

const PAR_MILIEU := {"foret": [24, ["bucheron", "ferme", "camping", "chapelle", "garage", "chalet"]], "neige": [13, ["refuge", "trappeur", "poste"]], "desert": [13, ["station", "ranch", "oasis", "mine"]],
	"marais": [12, ["pecheur", "masure", "distillerie"]], "ruine": [8, ["epicerie", "residence", "police", "dispensaire"]]}
const FAMILLES := ["Lambert", "Moreau", "Vidal", "Roussel", "Garnier", "Chevalier", "Perrin", "Marchand", "Dufour", "Blanchard", "Joly", "Rivière", "Brunet", "Gaillard", "Barbier", "Renard", "Colin", "Picard", "Leclerc", "Aubert",
	"Carpentier", "Maillard", "Bourgeois", "Poirier"]

# Repère de la maison : x à droite, z devant la porte. maisons : [type, x, z, rotation] ; caisses : [x, z, table] ; dedans : table des caisses à l'intérieur
const GENRES := {
	"bucheron": {"nom": "Cabane", "maisons": [["petite_maison", 0, -4, 0.0]], "dedans": "ruine", "caisses": [[5.2, 3.0, "ruine"]],
		"decors": [["nature/log-stack-large", -7.4, -2.0, 0.1], ["ressources/wood-planks-stack-large", -7.2, 1.6, 0.3], ["ressources/wood-log-stack", 7.0, -2.0, 1.5], ["nature/log", 2.5, 5.5, 1.2], ["nature/log", -2.2, 6.4, 0.4]]},
	"ferme": {"nom": "Ferme", "rayon": 17.0, "maisons": [["maison", -6.8, -5.0, 0.0], ["grange", 7.0, -5.4, 0.0]], "dedans": "ruine", "caisses": [[-0.2, 1.4, "ruine"]], "champ": ["nature/crops-corn-stage-d", "nature/crop-pumpkin", "nature/crops-wheat-stage-b"],
		"decors": [["props/truck", 11.5, 4.0, 0.3], ["decor/barrel-large", -12.4, -1.0, 0.0], ["ressources/food-crate-large-empty", -12.0, 1.2, 0.5]]},
	"camping": {"nom": "Camping", "maisons": [], "caisses": [[-6.5, -1.0, "ruine"], [6.6, 1.6, "ruine"]],
		"decors": [["nature/tent-detailed-open", -6.0, -5.0, 0.6], ["nature/tent-detailed-closed", 0.0, -7.6, 0.0], ["nature/tent-small-open", 6.0, -4.6, -0.7], ["nature/tent-small-closed", 8.0, 0.0, -1.5], ["rue/car-stationwagon", -7.0, 5.6, 0.9],
			["nature/log", -1.8, 1.4, 0.2], ["nature/log", 2.0, 0.2, 1.4], ["decor/table-medium", 3.0, 5.2, 0.3], ["decor/barrel-large", 6.4, 6.4, 0.0]]},
	"chapelle": {"nom": "Chapelle", "maisons": [["chapelle", 0, -4.6, 0.0]], "dedans": "ruine", "caisses": [],
		"decors": [["nature/statue-column-damaged", -5.6, 4.4, 0.4], ["nature/statue-column-damaged", 5.6, 4.4, 1.9], ["foret/rock-1-a", 9.0, -1.0, 0.0]]},
	"garage": {"nom": "Garage", "rayon": 15.0, "maisons": [["entrepot", 0, -5.4, 0.0]], "dedans": "hangar", "caisses": [[8.6, -3.0, "ruine"]],
		"decors": [["props/sedan", -6.0, 5.0, 0.4], ["rue/car-hatchback", 5.6, 6.2, 2.6], ["rue/dumpster", 9.2, 0.4, 1.5], ["ressources/fuel-a-barrels", -8.4, -2.0, 0.3], ["ressources/parts-pile-large", -8.6, 0.6, 1.0], ["ressources/pallet-wood", 9.0, 3.4, 0.6]]},
	"chalet": {"nom": "Maison", "maisons": [["maison", 0, -4.4, 0.0]], "dedans": "ruine", "caisses": [[-6.0, 1.0, "ruine"]],
		"decors": [["rue/car-stationwagon", 7.4, 2.4, 0.2], ["decor/bench", -2.8, 1.8, 0.0], ["decor/barrel-large", 6.0, -6.0, 0.0], ["ressources/wood-log-stack", -6.4, -4.0, 1.5]]},
	"refuge": {"nom": "Refuge", "maisons": [["maison", 0, -4.4, 0.0]], "dedans": "ruine", "caisses": [[6.4, 0.6, "ruine"]],
		"decors": [["ressources/wood-log-stack", -6.4, -4.6, 1.5], ["ressources/wood-log-stack", -6.4, -2.8, 1.5], ["nature/log-stack-large", -6.8, 0.2, 0.0], ["decor/banner-red", 3.6, 1.2, 0.0], ["nature/log", 0.0, 6.0, 1.4]]},
	"trappeur": {"nom": "Cabane", "maisons": [["petite_maison", 0, -4, 0.0]], "dedans": "camp", "caisses": [],
		"decors": [["ressources/food-barrel-fish", -6.0, -1.0, 0.0], ["decor/barrel-large", -6.2, 0.6, 0.0], ["nature/tent-small-closed", 7.0, 2.6, -1.0], ["ressources/wood-log-stack", 6.4, -3.6, 1.5], ["foret/rock-6-g", -8.6, 4.4, 0.6]]},
	"poste": {"nom": "Poste de garde", "maisons": [["petite_maison", 0, -4.4, 0.0]], "dedans": "camp", "caisses": [[-5.4, -0.4, "camp"]], "palissade": [10.6, 0.75],
		"decors": [["decor/banner-red", -2.8, 1.0, 0.0], ["decor/banner-red", 2.8, 1.0, 0.0], ["decor/crates-stacked", 5.8, 0.4, 0.4], ["props/police_car", 4.6, 5.0, 2.2]]},
	"station": {"nom": "Station", "rayon": 15.0, "maisons": [["petite_maison", 0, -6.0, 0.0]], "dedans": "hangar", "caisses": [[6.0, -4.0, "ruine"]],
		"decors": [["ressources/fuel-a-barrel", -2.4, 2.4, 0.0], ["ressources/fuel-a-barrel", 2.4, 2.4, 0.0], ["ressources/fuel-c-barrels", -6.4, -4.4, 0.0], ["rue/car-taxi", -5.0, 5.8, 1.7], ["props/van", 6.4, 5.4, 1.3], ["rue/streetlight", 0.0, 9.0, 0.0], ["rue/dumpster", 7.2, -7.4, 1.5]]},
	"ranch": {"nom": "Ranch", "rayon": 17.0, "maisons": [["petite_maison", -6.8, -5.0, 0.0], ["grange", 6.6, -5.4, 0.0]], "dedans": "ruine", "caisses": [[-0.6, 0.0, "ruine"]], "enclos": [0.0, 8.6],
		"decors": [["nature/cactus-tall", -12.6, 2.0, 0.0], ["nature/cactus-short", 12.8, 3.0, 0.0], ["props/truck", -9.6, 5.4, 0.9]]},
	"oasis": {"nom": "Oasis", "maisons": [], "caisses": [[2.4, -4.6, "camp"], [-4.0, 4.6, "ruine"]],
		"decors": [["nature/tree-palm", -6.0, -4.0, 0.3], ["nature/tree-palm-tall", 5.6, -6.6, 1.3], ["nature/tree-palm", 7.4, 3.0, 2.4], ["nature/tree-palm-bend", -7.0, 4.0, 4.0], ["nature/tent-detailed-open", 0.0, -5.4, 0.0], ["nature/pot-large", 2.0, 0.6, 0.0], ["nature/log", 0.2, 3.2, 1.5]]},
	"mine": {"nom": "Mine", "rayon": 15.0, "maisons": [["entrepot", 0, -5.4, 0.0]], "dedans": "hangar", "caisses": [[-8.4, -3.0, "camp"]],
		"decors": [["ressources/iron-nugget-large", -7.6, 3.4, 0.2], ["ressources/stone-chunks-large", -5.6, 5.0, 1.0], ["ressources/stone-chunks-large", -8.8, 5.6, 2.0], ["ressources/pallet-wood-covered-a", 5.4, 3.8, 0.3], ["ressources/pallet-wood", 7.0, 3.2, 0.7], ["props/truck", 9.0, -1.4, 0.2]]},
	"pecheur": {"nom": "Cabane", "maisons": [["petite_maison", 0, -4, 0.0]], "dedans": "ruine", "caisses": [[-5.6, 1.0, "ruine"]],
		"decors": [["ressources/food-barrel-fish", 5.4, 0.6, 0.0], ["ressources/food-barrel-fish", 6.4, -0.4, 0.0], ["decor/bucket", 3.6, 2.0, 0.0], ["nature/log", -2.0, 4.6, 0.8], ["ressources/wood-planks-stack-large", -6.4, -3.0, 1.5]]},
	"masure": {"nom": "Masure", "maisons": [["petite_maison", 0, -4, 0.0]], "dedans": "ville", "caisses": [],
		"decors": [["foret/tree-bare-1-a", -7.0, 2.0, 0.0], ["foret/tree-bare-1-a", 6.6, 4.4, 2.0], ["nature/statue-column-damaged", 7.4, -3.6, 0.6], ["nature/pot-large", 2.8, 1.8, 0.0], ["decor/barrel-large", -5.6, -1.4, 0.0]]},
	"distillerie": {"nom": "Distillerie", "rayon": 14.0, "maisons": [["grange", 0, -5.0, 0.0]], "dedans": "ruine", "caisses": [[7.0, -1.0, "ruine"]],
		"decors": [["decor/barrel-large", -7.0, -3.0, 0.0], ["decor/barrel-large", -7.0, -1.8, 0.0], ["decor/barrel-large", -8.1, -2.4, 0.0], ["ressources/fuel-c-barrel-dirty", -6.8, 0.4, 0.0], ["decor/crates-stacked", 7.2, -3.4, 0.2], ["props/van", 6.0, 5.0, 0.7]]},
	"epicerie": {"nom": "Épicerie", "maisons": [["boulangerie", 0, -5.0, 0.0]], "dedans": "ville", "caisses": [[-6.8, 0.6, "ville"]],
		"decors": [["rue/dumpster", 7.4, -4.0, 1.5], ["rue/car-hatchback", 6.0, 4.6, 1.8], ["rue/streetlight", -6.6, 5.6, 0.0], ["ressources/containers-pile-large", -7.2, -3.0, 0.4]]},
	"residence": {"nom": "Résidence", "maisons": [["immeuble", 0, -4.8, 0.0]], "dedans": "ville", "caisses": [[8.0, -1.0, "ruine"]],
		"decors": [["rue/car-stationwagon", -6.0, 4.6, 1.4], ["rue/dumpster", 8.4, -4.4, 1.5], ["decor/rubble-half", -8.6, 0.0, 0.7], ["rue/streetlight", 6.6, 5.6, 0.0]]},
	"police": {"nom": "Commissariat", "maisons": [["caserne", 0, -5.0, 0.0]], "dedans": "camp", "caisses": [[8.0, -2.0, "camp"]],
		"decors": [["props/police_car", -5.6, 4.6, 1.2], ["props/police_car", 4.8, 5.8, 2.0], ["rue/streetlight", 0.0, 8.0, 0.0], ["decor/rubble-half", -8.8, -1.0, 0.2]]},
	"dispensaire": {"nom": "Dispensaire", "maisons": [["infirmerie", 0, -5.0, 0.0]], "dedans": "ville", "caisses": [[-7.6, -1.0, "ruine"]],
		"decors": [["props/van", 5.4, 4.8, 1.5], ["rue/dumpster", 8.2, -3.8, 1.5], ["rue/streetlight", -6.0, 5.6, 0.0]]},
}
# Maisons des villages morts, selon la région
const RUES := {"foret": ["maison", "petite_maison", "maison", "grange", "taverne", "petite_maison", "chapelle"], "neige": ["petite_maison", "maison", "petite_maison", "chapelle", "entrepot"], "desert": ["petite_maison", "petite_maison", "maison", "entrepot", "taverne"],
	"marais": ["petite_maison", "grange", "petite_maison", "maison", "chapelle"], "ruine": ["immeuble", "maison", "immeuble", "boulangerie", "ecole", "infirmerie"]}

const PAISIBLES := ["ville", "village", "bivouac"]
const HOSTILES := ["camp", "grotte", "nid", "infeste", "repaire"]
const VOISINS := 55.0                      # mètres au moins entre les uns et les autres

var g: GenerateurMonde
var _al: RandomNumberGenerator
var _interdits: Array[Vector3] = []        # x, z, rayon : ce que les joueurs ont bâti ou posé
var _routes := {}                          # case de 64 m -> points de route
var _neufs: Array = []                     # [centre, rayon dégagé, rayon nivelé]
var _a_l_ecart: Array = []                 # genres de lieux dont celui qu'on place s'éloigne
var _sentiers := PackedVector2Array()


func _init(gen: GenerateurMonde) -> void:
	g = gen
	_al = gen._alea


func faire() -> void:
	_al.seed = hash([g.graine, "vie"])
	_interdits.assign(g.menagees)
	if g.retouches and g.version < 4:       # carte dessinée par un joueur avant tout ceci : on ne pose rien sur son travail
		for o in g.retouches.objets:
			if o != null:
				_interdits.append(Vector3(o["pos"].x, o["pos"].z, 14.0))
	for r in g.routes:
		for p in r:
			var c := Vector2i(floori(p.x / 64.0), floori(p.z / 64.0))
			if not _routes.has(c):
				_routes[c] = []
			_routes[c].append(Vector2(p.x, p.z))
	var avant := g.hauteurs
	g.hauteurs = g.hauteurs.duplicate()
	_poser_villages()
	for i in NIDS.size():
		var l := _lieu("nid", "nid_%d" % i, NIDS[i][0], NIDS[i][1], 820.0, PlanGrotte.RAYON, 46.0)
		if not l.is_empty():
			_nid(l)
	for i in INFESTES.size():
		var l := _lieu("infeste", "infeste_%d" % i, INFESTES[i][0], INFESTES[i][1], 900.0, 42.0, 34.0)
		if not l.is_empty():
			_infeste(l)
	for i in REPAIRES.size():
		var l := _lieu("repaire", "repaire_%d" % i, REPAIRES[i][0], REPAIRES[i][1], 900.0, 24.0, 26.0)
		if not l.is_empty():
			_repaire(l)
	for i in BIVOUACS.size():
		var b: Array = BIVOUACS[i]
		var l := _lieu("bivouac", "bivouac_%d" % i, b[0], b[1], 420.0 if i == 0 else 900.0, 11.0, 14.0, true, g.lieu_id("refuge") if i == 0 else {})
		if not l.is_empty():
			_bivouac(l, b)
	_poser_isoles()
	_suivre_le_sol(avant)


# ============================================================ Choisir un endroit

func _degage(x: float, z: float, r: float) -> bool:
	for l in g.lieux:
		for cle: String in ["pos", "origine"]:
			var p: Vector3 = l.get(cle, l["pos"])
			var d: float = r + l["rayon"] + (VOISINS if l["type"] in _a_l_ecart else 6.0)
			if (x - p.x) * (x - p.x) + (z - p.z) * (z - p.z) < d * d:
				return false
	for i in _interdits:
		var d := r + i.z
		if (x - i.x) * (x - i.x) + (z - i.y) * (z - i.y) < d * d:
			return false
	return true


## Le point de route le plus proche, ou Vector2.INF au-delà d'une centaine de mètres.
func _route(p: Vector2) -> Vector2:
	var c := Vector2i(floori(p.x / 64.0), floori(p.y / 64.0))
	var r := Vector2.INF
	var mieux := INF
	for z in range(c.y - 2, c.y + 3):
		for x in range(c.x - 2, c.x + 3):
			for q: Vector2 in _routes.get(Vector2i(x, z), []):
				var d := q.distance_squared_to(p)
				if d < mieux:
					mieux = d
					r = q
	return r


## Le meilleur terrain de cette région, ou Vector3.INF. Jamais sur une route, un autre lieu ou la base d'un joueur.
func _site(autour: Vector2, portee: float, r: float, bord: float, k: int, pres_route: bool) -> Vector3:
	var meilleur := Vector3.INF
	var note_min := INF
	var bas_permis := 0.0 if k == 3 else 1.0
	for essai in 240:
		var p := autour + Vector2.from_angle(_al.randf() * TAU) * sqrt(_al.randf()) * portee
		if p.length() > g.demi * 0.82:
			continue
		var m := g.milieux(p.x, p.y)
		if (1.0 - m.x - m.y - m.z - m.w if k == 0 else m[k - 1]) < 0.6 or not _degage(p.x, p.y, r + bord):
			continue
		var bas := g.hauteur(p.x, p.y)
		var haut := bas
		var somme := bas
		var gene := false
		for i in 16:
			var q := p + Vector2.from_angle(i * TAU / 8) * r * (1.0 if i < 8 else 0.5)
			var h := g.hauteur(q.x, q.y)
			bas = minf(bas, h)
			haut = maxf(haut, h)
			somme += h
			gene = gene or g.route_en(q.x, q.y) > 0.2
		if gene or g.route_en(p.x, p.y) > 0.2 or bas < bas_permis or haut - bas > 6.0 + r * 0.3:
			continue
		var note := (haut - bas) * 2.0 + _al.randf() * 4.0
		if pres_route:
			var q := _route(p)
			note += minf(q.distance_to(p), 160.0) * 0.12 if q != Vector2.INF else 20.0
		if note < note_min:
			note_min = note
			meilleur = Vector3(p.x, maxf(somme / 17.0, 1.7), p.y)
	return meilleur


## Trouve un terrain, l'aplanit et inscrit le lieu. Vide si la région est pleine.
func _lieu(type: String, id: String, nom: String, milieu: String, portee: float, r: float, bord: float, pres_route := false, pres := {}) -> Dictionary:
	_a_l_ecart = PAISIBLES if type in HOSTILES else (HOSTILES if type in PAISIBLES else [])
	var k := GenerateurMonde.MILIEUX.find(milieu)
	var autour: Vector2 = GenerateurMonde.ANCRES[k]
	if not pres.is_empty():
		autour = Vector2(pres["origine"].x, pres["origine"].z)
	var c := _site(autour, portee, r, bord, k, pres_route)
	if c == Vector3.INF and not _a_l_ecart.is_empty():       # région trop pleine : tant pis pour l'écart
		_a_l_ecart = []
		c = _site(autour, portee, r, bord, k, pres_route)
	if c == Vector3.INF:
		return {}
	var origine := c
	if g.retouches and g.retouches.deplaces.has(id):
		var v: Vector2 = g.retouches.deplaces[id]
		c = Vector3(v.x, maxf(g.hauteur(v.x, v.y), 3.0), v.y)
	g._niveler(c, r * 1.05, r + bord)
	# Face à la route la plus proche
	var vers := _route(Vector2(c.x, c.z))
	var rot := _al.randf() * TAU
	if vers != Vector2.INF and vers.distance_to(Vector2(c.x, c.z)) < 120.0:
		rot = atan2(vers.x - c.x, vers.y - c.z)
		if type != "village":
			_sentier(Vector2(c.x, c.z) + Vector2(sin(rot), cos(rot)) * r * 0.5, vers)
	var l := {"type": type, "id": id, "nom": nom, "pos": c, "rayon": r, "faction": "", "origine": origine, "rot": rot, "milieu": milieu}
	g.lieux.append(l)
	_neufs.append([Vector2(c.x, c.z), r + (2.0 if type != "isole" else 0.0), r + bord])
	return l


## Un simple chemin de terre jusqu'à la route : le sol n'est pas creusé, juste usé.
func _sentier(a: Vector2, b: Vector2) -> void:
	var n := maxi(int(a.distance_to(b) / 1.5), 1)
	var cote := (b - a).orthogonal().normalized() * minf(a.distance_to(b) * 0.12, 6.0) * (1.0 if _al.randf() < 0.5 else -1.0)
	var pts := PackedVector2Array()
	for i in n + 1:
		var t := float(i) / n
		var p := a.lerp(b, t) + cote * sin(t * PI)
		for q in _interdits:
			if p.distance_to(Vector2(q.x, q.y)) < q.z:
				return
		pts.append(p)
	for p in pts:
		for iz in range(int((p.y - 3.0 + g.demi) / g.PAS), int((p.y + 3.0 + g.demi) / g.PAS) + 2):
			for ix in range(int((p.x - 3.0 + g.demi) / g.PAS), int((p.x + 3.0 + g.demi) / g.PAS) + 2):
				var d := Vector2(ix * g.PAS - g.demi, iz * g.PAS - g.demi).distance_to(p)
				var c := iz * g.points + ix
				g.masque_route[c] = maxi(g.masque_route[c], int(170.0 * (1.0 - smoothstep(0.6, 2.6, d))))
	_sentiers.append_array(pts)


# ============================================================ Contenu des lieux

## Un point du lieu, de son repère à celui du monde.
func _ici(l: Dictionary, x: float, z: float) -> Vector3:
	return l["pos"] + Basis(Vector3.UP, l["rot"]) * Vector3(x, 0, z)


func _decor(l: Dictionary, modele: String, x: float, z: float, rot := 0.0, ech := 1.0, solide := true) -> void:
	var p := _ici(l, x, z)
	g._poser(modele, Vector3(p.x, 0, p.z), Vector2.ZERO, l["rot"] + rot, ech, solide)


func _maison(l: Dictionary, type: String, x: float, z: float, rot := 0.0) -> Dictionary:
	return g._maison(type, _ici(l, x, z), l["rot"] + rot)


func _caisse(l: Dictionary, x: float, z: float, table: String) -> void:
	var p := _ici(l, x, z)
	g._caisse(Vector3(p.x, 0, p.z), Vector2.ZERO, table)


func _poser_villages() -> void:
	for i in VILLAGES.size():
		var v: Array = VILLAGES[i]
		var l := _lieu("village", v[0], v[1], v[2], 950.0, PlanVille.RAYON_VILLAGE, 50.0)
		if l.is_empty():
			continue
		l["faction"] = GenerateurMonde.FACTIONS[v[2]]
		var plan := PlanVille.new(g.graine + 60 + i, l["pos"], "village")
		g._nommer(plan, v[0], v[1], l["faction"])
		g.villes.append(plan)


func _nid(l: Dictionary) -> void:
	var plan := PlanGrotte.new(hash([g.graine, l["id"]]), l["pos"], l["milieu"], "", l["id"], l["nom"])
	l["plan"] = plan
	g.grottes.append(l)
	for q: Array in plan.tresors:
		g.caisses.append({"pos": q[0], "rot": _al.randf() * TAU, "table": q[1]})


## Une rue, des maisons de chaque côté, et plus personne de vivant.
func _infeste(l: Dictionary) -> void:
	var types: Array = RUES[l["milieu"]]
	var maisons := []
	var decale := _al.randi() % types.size()
	for i in 8:
		var x := -27.0 + (i % 4) * 18.0 + _al.randf_range(-0.8, 0.8)
		var fond := i < 4
		var z := (-14.0 if fond else 14.0) + _al.randf_range(-1.0, 1.0)
		if _al.randf() < 0.15 and maisons.size() > 2:       # il ne reste que des gravats
			_decor(l, "decor/rubble-large", x, z, _al.randf() * TAU, 1.1)
			_decor(l, "decor/rubble-half", x + 3.0, z * 0.8, _al.randf() * TAU, 0.9)
			continue
		var b := _maison(l, types[(decale + i * 2) % types.size()], x, z, (0.0 if fond else PI) + _al.randf_range(-0.06, 0.06))
		maisons.append(b)
		if _al.randf() < 0.7:
			g._caisse_dedans(b, "ville" if _al.randf() < 0.35 else "ruine", _al.randi() % int(b["t"]["etages"]))
	var coffre: Dictionary = maisons[_al.randi() % maisons.size()]
	g._caisse_dedans(coffre, "nid", int(coffre["t"]["etages"]) - 1)
	for i in 3:
		_decor(l, ["props/sedan", "props/van", "props/truck", "rue/car-hatchback", "rue/car-stationwagon", "rue/car-taxi"][_al.randi() % 6], -20.0 + i * 19.0 + _al.randf_range(-4, 4), _al.randf_range(-3.0, 3.0), _al.randf() * TAU)
	for cote: float in [-1.0, 1.0]:                       # restes de barricades aux deux bouts de la rue
		for k in 3:
			if _al.randf() < 0.75:
				_decor(l, "#palissade", cote * (37.0 + _al.randf()), (k - 1) * 3.1 + (2.2 if k > 0 else -2.2), PI / 2 + _al.randf_range(-0.25, 0.25))
		_decor(l, "rue/streetlight", cote * 18.0, cote * 5.6, 0.0 if cote < 0 else PI)
	for k in 5:
		_decor(l, ["decor/barrel-large", "decor/crates-stacked", "rue/dumpster", "ressources/containers-pile-large", "decor/rubble-half"][k], -32.0 + k * 15.5, 5.8 if k % 2 == 0 else -5.8, _al.randf() * TAU, 0.9)
	_caisse(l, _al.randf_range(-24, -8), 5.0, "ruine")
	_caisse(l, _al.randf_range(8, 24), -5.0, "ruine")


## Camp de pillards derrière des pieux, avec le magot dans la cabane.
func _repaire(l: Dictionary) -> void:
	for i in 37:
		var a := i * TAU / 37
		if absf(angle_difference(a, PI / 2)) < 0.26 or absf(angle_difference(a, -2.4)) < 0.12:      # entrée face à la route, et une brèche derrière
			continue
		_decor(l, "#palissade", cos(a) * 19.0, sin(a) * 19.0, -a - PI / 2 + _al.randf_range(-0.06, 0.06))
	var b := _maison(l, "petite_maison", 0.0, -11.0)
	g._caisse_dedans(b, "nid")
	for q: Array in [["nature/tent-detailed-closed", -11.0, -4.0, 1.2], ["nature/tent-detailed-open", -10.0, 3.6, 1.8], ["nature/tent-small-open", 11.0, -3.6, -1.4], ["props/van", 10.0, 6.0, 0.5],
			["decor/crates-stacked", 6.6, -7.0, 0.3], ["decor/barrel-large", -6.8, -8.4, 0.0], ["ressources/fuel-a-barrels", 7.0, 10.6, 0.0], ["nature/log", -2.6, 2.2, 0.4], ["nature/log", 2.4, 0.4, 1.7], ["decor/table-medium", -5.4, 8.4, 0.3],
			["decor/banner-red", -5.8, 16.4, 0.0], ["decor/banner-red", 5.8, 16.4, 0.0]]:
		_decor(l, q[0], q[1], q[2], q[3])
	_decor(l, "nature/campfire-stones", 0.0, 2.0, 0.0, 1.3, false)
	_caisse(l, 8.6, -8.0, "camp")
	_caisse(l, -8.4, -8.8, "camp")
	_caisse(l, 12.0, 1.6, "camp")


## Quelques tentes autour d'un feu : des voyageurs qui proposent du travail.
func _bivouac(l: Dictionary, b: Array) -> void:
	_decor(l, "nature/campfire-stones", 0.0, 0.0, 0.0, 1.2, false)
	for q: Array in [["nature/tent-detailed-open", -5.6, -4.4, 0.8], ["nature/tent-small-open", 5.2, -4.8, -0.8], ["nature/log", -2.4, 1.2, 0.5], ["nature/log", 2.4, 1.4, -0.5], ["decor/crates-stacked", 7.0, 1.0, 0.4], ["decor/barrel-large", -7.0, 1.6, 0.0]]:
		_decor(l, q[0], q[1], q[2], q[3])
	if _al.randf() < 0.5:
		_decor(l, ["props/van", "rue/car-stationwagon"][_al.randi() % 2], 0.0, -8.4, PI / 2)
	l["gens"] = [{"nom": b[2], "modele": MODELES[b[3]], "pos": _ici(l, 0.6, -2.2), "rot": l["rot"], "annexe": l["id"]},
		{"nom": "Voyageur", "modele": MODELES[(int(b[3]) + 1) % 3], "pos": _ici(l, -4.0, 2.8), "rot": l["rot"] + 2.2}]


func _poser_isoles() -> void:
	var n := 0
	var servis := {}
	for milieu: String in PAR_MILIEU:
		var genres: Array = PAR_MILIEU[milieu][1]
		for i in int(PAR_MILIEU[milieu][0]):
			var genre: String = genres[i % genres.size()]
			var def: Dictionary = GENRES[genre]
			var nom: String = def["nom"]
			var rang: int = servis.get(nom, 0)
			var famille: String = FAMILLES[(rang * 5 + nom.length()) % FAMILLES.size()]
			var l := _lieu("isole", "isole_%d" % n, "%s %s" % [nom, famille], milieu, 1050.0, def.get("rayon", 12.5), 15.0, i % 3 != 2)
			n += 1
			if l.is_empty():
				continue
			servis[nom] = rang + 1
			_isole(l, def)


func _isole(l: Dictionary, def: Dictionary) -> void:
	for m: Array in def["maisons"]:
		var b := _maison(l, m[0], m[1], m[2], m[3])
		g._caisse_dedans(b, def["dedans"], _al.randi() % int(b["t"]["etages"]))
		if int(b["t"]["etages"]) > 1 and _al.randf() < 0.5:
			g._caisse_dedans(b, "ruine", 0)
	for q: Array in def["decors"]:
		if _al.randf() < 0.88:          # pas deux fois tout à fait la même
			_decor(l, q[0], q[1] + _al.randf_range(-0.3, 0.3), q[2] + _al.randf_range(-0.3, 0.3), q[3] + _al.randf_range(-0.2, 0.2))
	for q: Array in def["caisses"]:
		_caisse(l, q[0], q[1], q[2])
	if def.has("champ"):
		var plante: String = def["champ"][_al.randi() % def["champ"].size()]
		for iz in 4:
			for ix in 8:
				if _al.randf() < 0.75:
					_decor(l, plante, -6.0 + ix * 1.5, 7.5 + iz * 1.5, _al.randf() * TAU, 1.0, false)
	if def.has("enclos"):
		var c: Array = def["enclos"]
		for q: Array in [[-3.0, -3.0, 0.0], [0.0, -3.0, 0.0], [3.0, -3.0, 0.0], [-3.0, 3.0, 0.0], [3.0, 3.0, 0.0], [-4.5, -1.5, PI / 2], [-4.5, 1.5, PI / 2], [4.5, -1.5, PI / 2], [4.5, 1.5, PI / 2]]:
			_decor(l, "#cloture", c[0] + q[0], c[1] + q[1], q[2])
	if def.has("palissade"):
		var r: float = def["palissade"][0]
		var n := roundi(TAU * r / 3.2)
		for i in n:
			var a := i * TAU / n
			if absf(angle_difference(a, PI / 2)) > def["palissade"][1]:
				_decor(l, "#palissade", cos(a) * r, sin(a) * r, -a - PI / 2)


# ============================================================ La nature s'adapte

## Arbres et rochers quittent les nouveaux lieux sans changer de numéro ; le reste suit le sol qu'on vient d'aplanir.
func _suivre_le_sol(avant: PackedFloat32Array) -> void:
	var cases := {}
	for i in _neufs.size():
		var c: Vector2 = _neufs[i][0]
		var r: float = _neufs[i][2] + 3.0
		for z in range(floori((c.y - r) / 32.0), floori((c.y + r) / 32.0) + 1):
			for x in range(floori((c.x - r) / 32.0), floori((c.x + r) / 32.0) + 1):
				cases.get_or_add(Vector2i(x, z), []).append(i)
	var chemins := {}
	for p in _sentiers:
		for z in range(floori((p.y - 2.0) / 4.0), floori((p.y + 2.0) / 4.0) + 1):
			for x in range(floori((p.x - 2.0) / 4.0), floori((p.x + 2.0) / 4.0) + 1):
				chemins[Vector2i(x, z)] = true
	var apres := g.hauteurs
	var ecart := func(p: Vector3) -> float:
		g.hauteurs = avant
		var h := g.hauteur(p.x, p.z)
		g.hauteurs = apres
		return g.hauteur(p.x, p.z) - h
	for i in g.nat_pos.size():
		var p := g.nat_pos[i]
		var type := g.nat_type[i]
		if type == "":
			continue
		var q := Vector2(p.x, p.z)
		var retire: bool = chemins.has(Vector2i(floori(p.x / 4.0), floori(p.z / 4.0))) and DB.NATURE[type]["outil"] != "main"
		var bouge := false
		for k: int in cases.get(Vector2i(floori(p.x / 32.0), floori(p.z / 32.0)), []):
			var d := q.distance_to(_neufs[k][0])
			retire = retire or d < _neufs[k][1]
			bouge = bouge or d < _neufs[k][2] + 3.0
		if retire:
			g.nat_type[i] = ""
			g.nat_pos[i].y = -1000.0
		elif bouge and type != "nenuphar":
			g.nat_pos[i].y += ecart.call(p)
	# Les épaves et les caisses du bord des routes voisines
	for l: Array in [[g.decors, g.nb_avant["decors"]], [g.caisses, g.nb_avant["caisses"]]]:
		for i in int(l[1]):
			var p: Vector3 = l[0][i]["pos"]
			if not cases.get(Vector2i(floori(p.x / 32.0), floori(p.z / 32.0)), []).is_empty():
				l[0][i]["pos"].y += ecart.call(p)
