class_name Errants
extends Node
## Zombies épars de la grande carte. L'hôte décide.
## Chaque carré de terrain a les siens, toujours au même endroit pour une même carte. Ils n'existent que quand un joueur approche.
## Ceux qu'on tue manquent pendant un jour de jeu. Un bruit fort met en marche ceux des carrés voisins.

const COTE := 100.0               # côté d'un carré
const APPARAIT := 150.0
const DISPARAIT := 185.0
const HORS_VUE := 105.0           # on ne les voit pas surgir : plus près, ils attendent que le joueur s'éloigne
const MINIMUM := 55.0             # sauf quand le joueur vient d'arriver d'un coup (réveil, chargement)
const MAX_CARRE := 9
const PLAFOND := 26               # corps présents autour d'un joueur : le processeur limite
const PLAFOND_ALERTE := 42        # quand un bruit en a fait venir d'autres
const MAX_APPELES := 24           # par bruit
const ALLURE_APPEL := 2.0         # m/s
const RETOUR := 1.0               # jours de jeu avant que les morts soient remplacés
const CALME := 180.0              # secondes sans personne autour d'un joueur qui se relève

var monde: Monde
var actifs := true                 # les essais automatiques les éteignent
var liste: Array[Dictionary] = []  # groupes en chemin ou présents : {cle, pos, but, n, ids}
var tues := {}                     # cle -> [nombre, jour]
var _carres := {}                  # cle -> [position, nombre de base], calculé une fois
var _calmes: Array[Dictionary] = []
var _derniere := {}                # position de chaque joueur au dernier passage


## Appelé toutes les deux secondes.
func battement() -> void:
	if not actifs or not monde.grand:
		return
	_calmes = _calmes.filter(func(c): return c["fin"] > monde.temps_jeu)
	for g in liste.duplicate():
		_suivre(g, 2.0)
	for j in monde.entites.joueurs():
		var p: Vector3 = j.global_position
		var arrive: bool = not _derniere.has(j.eid) or _derniere[j.eid].distance_to(p) > 90.0
		_derniere[j.eid] = p
		if j.protege() or monde.paysage.grotte_en(p) != null:
			_derniere.erase(j.eid)       # à sa sortie, le pays sera déjà peuplé
			continue
		_peupler(p, MINIMUM if arrive else HORS_VUE)


func _peupler(p: Vector3, mini_d: float) -> void:
	var place := PLAFOND - presents(p)
	var r := ceili(APPARAIT / COTE)
	var ici := _carre(p)
	var voisins: Array[Vector2i] = []
	for x in range(-r, r + 1):
		for z in range(-r, r + 1):
			voisins.append(ici + Vector2i(x, z))
	voisins.shuffle()                     # si la place manque, pas toujours du même côté
	for cle in voisins:
		if place <= 0:
			return
		var c := carre(cle)
		if c[1] == 0 or c[0].distance_to(p) > APPARAIT or monde.joueur_proche(c[0], mini_d) or _pris(cle) or not _permis(c[0]):
			continue
		var n := mini(reste(cle), place)
		if n > 0:
			var g := {"cle": cle, "pos": c[0], "but": Vector3.INF, "n": n, "ids": []}
			liste.append(g)
			_prendre_corps(g)
			place -= n
			if mini_d == HORS_VUE:
				return                       # un groupe à la fois, pour ne pas saccader


static func _carre(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / COTE), floori(p.z / COTE))


## Où se tiennent ceux de ce carré, et combien ils sont un jour ordinaire.
func carre(cle: Vector2i) -> Array:
	if not _carres.has(cle):
		_carres[cle] = _tirer(cle)
	return _carres[cle]


func _tirer(cle: Vector2i) -> Array:
	var alea := RandomNumberGenerator.new()
	alea.seed = hash(Vector3i(cle.x, cle.y, monde.gen.graine))
	var tirage := alea.randf()
	var n := 0 if tirage < 0.12 else (alea.randi_range(1, 2) if tirage < 0.40 else (alea.randi_range(3, 4) if tirage < 0.78 else alea.randi_range(5, 7)))
	for essai in 5:
		var p := Vector3((cle.x + alea.randf()) * COTE, 0, (cle.y + alea.randf()) * COTE)
		if n == 0 or not monde.hordes.passe(p) or monde.gen.batiments.any(func(b): return Vector2(b["pos"].x - p.x, b["pos"].z - p.z).length() < 9.0):
			continue
		p.y = monde.gen.hauteur(p.x, p.z)
		if monde.gen.milieu_en(p.x, p.z) == "ruine":
			n = ceili(n * 1.6)
		elif Vector2(p.x - monde.gen.depart.x, p.z - monde.gen.depart.z).length() < 220.0 or monde.gen.route_en(p.x, p.z) > 0.3:
			n = ceili(n * 0.5)            # on débute près du Refuge, et l'on doit pouvoir voyager
		return [p, n]
	return [Vector3.ZERO, 0]


## Ceux qui restent dans ce carré, à cette heure-ci. Plus nombreux la nuit et au fil des jours.
func reste(cle: Vector2i) -> int:
	var n: float = carre(cle)[1] * (1.0 + mini(monde.ciel.jour, 15) * 0.03) * (1.5 if monde.ciel.nuit() else 1.0)
	if tues.has(cle):
		if _date() - tues[cle][1] >= RETOUR:
			tues.erase(cle)
		else:
			n -= tues[cle][0]
	return clampi(roundi(n), 0, MAX_CARRE)


func _date() -> float:
	return monde.ciel.jour + monde.ciel.heure / 24.0


func _pris(cle: Vector2i) -> bool:
	return liste.any(func(g): return g["cle"] == cle)


## Ni dans une base, ni autour d'un joueur qui se relève. Une ville a pu être fondée depuis.
func _permis(p: Vector3) -> bool:
	return not _calmes.any(func(c): return c["pos"].distance_to(p) < c["rayon"]) and not monde.structures.proche(p, 30.0) and not monde.zone_sure(p)


## Combien de zombies vivants, de toute sorte, autour de ce point.
func presents(p: Vector3) -> int:
	return monde.entites.de_genre("zombie").filter(func(z): return not z.mort and not z.captif and z.global_position.distance_to(p) < DISPARAIT).size()


func _suivre(g: Dictionary, dt: float) -> void:
	if g["ids"].is_empty():
		var v: Vector3 = (g["but"] - g["pos"]) * Vector3(1, 0, 1)
		var p: Vector3 = g["pos"] + v.normalized() * minf(ALLURE_APPEL * dt, v.length())
		p.y = monde.gen.hauteur(p.x, p.z)
		if v.length() < 4.0 or not monde.hordes.passe(p) or not _permis(p):
			liste.erase(g)               # arrivés ou arrêtés sans témoin : ils rentrent chez eux
			return
		g["pos"] = p
		if monde.joueur_proche(p, APPARAIT) and presents(p) + g["n"] <= PLAFOND_ALERTE:
			_prendre_corps(g)
		elif monde.joueur_proche(p, HORS_VUE * 0.8):
			liste.erase(g)               # plus de place : ils ne surgiront pas sous ses yeux
		return
	for i: int in g["ids"].duplicate():
		var z: Zombie = monde.entites.liste.get(i)
		if z == null or z.mort:
			g["ids"].erase(i)
			var deja: int = tues[g["cle"]][0] if tues.has(g["cle"]) else 0
			tues[g["cle"]] = [deja + 1, _date()]
		elif z.assomme <= 0.0 and not monde.joueur_proche(z.global_position, DISPARAIT):
			g["ids"].erase(i)
			monde.entites.retirer(i)
	if g["ids"].is_empty():
		liste.erase(g)


func _prendre_corps(g: Dictionary) -> void:
	for i in g["n"]:
		var q: Vector3 = g["pos"] + Vector3.FORWARD.rotated(Vector3.UP, i * 2.4 + g["cle"].x) * (1.5 + 3.6 * sqrt(i))
		q.y = monde.gen.hauteur(q.x, q.z) + 0.2
		var z := monde.entites.creer("zombie", {"type": monde._type_zombie(q), "errant": true}, q, randf() * TAU) as Zombie
		g["ids"].append(z.eid)
		if g["but"] != Vector3.INF:
			z.entendre(g["but"], INF)


## Un bruit fort : ceux qui ne sont encore que des points sur la carte se mettent en marche. Ceux qui sont là l'ont entendu par Monde.bruit.
func appeler(ou: Vector3, rayon: float) -> int:
	if not actifs or not monde.grand:
		return 0
	var r := ceili(rayon / COTE)
	var ici := _carre(ou)
	var voisins: Array[Vector2i] = []
	for x in range(-r, r + 1):
		for z in range(-r, r + 1):
			voisins.append(ici + Vector2i(x, z))
	voisins.shuffle()
	var total := 0
	for cle in voisins:
		var c := carre(cle)
		var d: float = c[0].distance_to(ou)
		if c[1] == 0 or d > rayon or randf() < 0.6 * d / rayon or monde.joueur_proche(c[0], HORS_VUE) or _pris(cle):
			continue
		var n := mini(reste(cle), MAX_APPELES - total)
		if n > 0:
			total += n
			liste.append({"cle": cle, "pos": c[0], "but": ou, "n": n, "ids": []})
	return total


## Un joueur se relève ici : personne aux alentours, et plus personne en chemin vers lui.
func eloigner(ou: Vector3, rayon: float) -> void:
	_calmes.append({"pos": ou, "rayon": rayon, "fin": monde.temps_jeu + CALME})
	for g in liste.duplicate():
		if g["ids"].is_empty():
			if g["pos"].distance_to(ou) < rayon or g["but"].distance_to(ou) < rayon * 1.5:
				liste.erase(g)
			continue
		for i: int in g["ids"].duplicate():
			var z: Zombie = monde.entites.liste.get(i)
			if z and not z.mort and z.global_position.distance_to(ou) < rayon:
				g["ids"].erase(i)
				monde.entites.retirer(i)
			elif z and g["but"] != Vector3.INF:
				z.oublier()
		g["but"] = Vector3.INF
		if g["ids"].is_empty():
			liste.erase(g)


## Seuls les morts sont à retenir : le reste se retrouve à partir de la carte.
func exporter() -> Dictionary:
	return tues.duplicate(true)


func importer(d: Dictionary) -> void:
	tues = d.duplicate(true)
	liste.clear()
	_derniere.clear()
