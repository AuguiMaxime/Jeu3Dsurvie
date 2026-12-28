class_name Convois
extends Node
## Groupes en marche sur les chemins de la grande carte : voyageurs neutres et brigands. L'hôte décide.
## Loin des joueurs, un groupe n'est qu'un point qui suit sa route ; ses gens n'existent que quand quelqu'un approche.

const VOYAGEURS := 11
const BRIGANDS := 9
const ALLURE := 1.5               # m/s, au pas
const APPARAIT := 150.0
const DISPARAIT := 220.0
const TRAINE := 13.0              # la tête du groupe attend les siens au-delà
const LONGUEUR := 280.0           # une route plus courte n'est pas empruntée
const ECART := 80.0               # une horde les sent d'aussi loin (voir Hordes)
const RELEVE := [2.0, 4.0]        # jours de jeu avant qu'un autre groupe, ailleurs, remplace un groupe perdu
const RELEVE_LOIN := 900.0        # il se forme au moins à cette distance de tout joueur
const ATTENTE := 40.0             # secondes à attendre des traînards avant de les reprendre en route
const PAROLES := ["On marche de jour, on dort peu. Les chemins ne sont plus sûrs.", "On cherche un endroit où il reste des portes qui ferment.", "Si tu entends grogner derrière la colline, ne va pas voir.",
	"Il y a des brigands sur les chemins. Ils prennent tout, même les chaussures.", "Bonne route. Et regarde derrière toi.", "On était neuf en partant."]

var monde: Monde
var liste: Array[Dictionary] = []  # {genre, route, k: avancée en points, sens, pos, n, ids: ses gens s'ils sont là}
var actifs := true                 # les essais automatiques l'éteignent pour ne pas être dérangés
var _remplie := false
var _releves: Array[Dictionary] = []   # groupes à remplacer : {genre, date en jours de jeu}
var _voies: Array[int] = []


## Appelé toutes les deux secondes.
func battement() -> void:
	if not monde.grand or not actifs:
		return
	for t: Array in [["voyageurs", VOYAGEURS], ["brigands", BRIGANDS]]:
		var du_genre := func(c): return c["genre"] == t[0]
		var manque: int = t[1] - liste.filter(du_genre).size() - _releves.filter(du_genre).size()
		for i in manque:
			if _remplie:
				_releves.append({"genre": t[0], "date": _date() + randf_range(RELEVE[0], RELEVE[1])})
			else:
				former(t[0])
	_remplie = true
	for r in _releves.duplicate():
		if _date() >= r["date"] and not former(r["genre"], RELEVE_LOIN).is_empty():
			_releves.erase(r)
	for c in liste.duplicate():
		_avancer(c, 2.0)


func _date() -> float:
	return monde.ciel.jour + monde.ciel.heure / 24.0


func _trace(c: Dictionary) -> PackedVector3Array:
	return monde.gen.routes[c["route"]]


func _long(r: PackedVector3Array) -> float:
	return r.size() * 3.4


## Une route au hasard, les longues plus souvent.
func _tirer_route() -> int:
	if _voies.is_empty():
		for i in monde.gen.routes.size():
			for k in int(_long(monde.gen.routes[i]) / LONGUEUR):
				_voies.append(i)
	return _voies.pick_random() if not _voies.is_empty() else -1


## Les villes et le Refuge ne sont pas traversés ; les brigands évitent aussi les bivouacs.
func passe(genre: String, p: Vector3) -> bool:
	return monde.ville_en(p, 30.0) == null and not (monde.zone_sure(p) if genre == "brigands" else _refuge(p))


func _refuge(p: Vector3) -> bool:
	var r := monde.lieu("village")
	return not r.is_empty() and Vector2(p.x - r["pos"].x, p.z - r["pos"].z).length() < r["rayon"] + 14.0


func former(genre: String, loin := DISPARAIT + 20.0) -> Dictionary:
	for essai in 30:
		var i := _tirer_route()
		if i < 0:
			return {}
		var r: PackedVector3Array = monde.gen.routes[i]
		var k := randi() % r.size()
		if passe(genre, r[k]) and not monde.joueur_proche(r[k], loin):
			var n := randi_range(3, 5) if genre == "voyageurs" else mini(randi_range(3, 4) + monde.ciel.jour / 5, 6)
			return ajouter(genre, i, k, 1 if randf() < 0.5 else -1, n)
	return {}


func ajouter(genre: String, route: int, k: float, sens: int, n: int) -> Dictionary:
	var c := {"genre": genre, "route": route, "k": k, "sens": sens, "n": n, "ids": [], "attente": 0.0, "dit": false, "combat": 0.0, "aides": {}}
	c["pos"] = _point(c, k)
	liste.append(c)
	return c


func _point(c: Dictionary, k: float) -> Vector3:
	var r := _trace(c)
	var i := clampi(floori(k), 0, r.size() - 1)
	var p := r[i].lerp(r[mini(i + 1, r.size() - 1)], clampf(k - i, 0.0, 1.0))
	p.y = monde.gen.hauteur(p.x, p.z)
	return p


func _avancer(c: Dictionary, dt: float) -> void:
	var presents: bool = not c["ids"].is_empty()      # à lire avant _gens, qui oublie les morts
	var gens := _gens(c)
	if presents:
		c["n"] = gens.size()
		if gens.is_empty():
			liste.erase(c)
			return
		if not monde.joueur_proche(c["pos"], DISPARAIT):
			dissoudre(c)
			gens = []
	elif monde.joueur_proche(c["pos"], APPARAIT):
		_prendre_corps(c)
		gens = _gens(c)
	if monde.evenements.occupe(c):              # ils rançonnent quelqu'un
		return
	if gens.any(func(e): return e._ennemi != null):
		c["combat"] = monde.temps_jeu
		return
	if not c["aides"].is_empty() and monde.temps_jeu - c["combat"] > 5.0:
		_remercier(c, gens)
	if gens.any(func(e): return e is Voyageur and e.ecoute()):
		return
	var loin := gens.filter(func(e): return e._a_plat(c["pos"]) > TRAINE)
	if loin.size() * 2 > gens.size():
		c["attente"] += dt
		if c["attente"] < ATTENTE:
			_placer(c, gens)
			return
		for e: Soldat in loin:            # coincés derrière un obstacle : ils rejoignent la route hors de vue
			if not monde.joueur_proche(e.global_position, 35.0) and not monde.joueur_proche(c["pos"], 35.0):
				e.placer(c["pos"] + Vector3(randf_range(-1.5, 1.5), 0.3, randf_range(-1.5, 1.5)), e.rotation.y)
	c["attente"] = 0.0
	var r := _trace(c)
	var i := clampi(floori(c["k"]), 0, r.size() - 2)
	var k: float = c["k"] + c["sens"] * ALLURE * dt / maxf(Vector2(r[i + 1].x - r[i].x, r[i + 1].z - r[i].z).length(), 0.5)
	if k < 0.0 or k > r.size() - 1:
		_bifurquer(c)
	elif not passe(c["genre"], _point(c, k + c["sens"] * 3)) and passe(c["genre"], c["pos"]):
		c["sens"] = -c["sens"]
	else:
		c["k"] = k
	c["pos"] = _point(c, c["k"])
	_placer(c, gens)


## Au bout de sa route : une autre qui part d'ici, ou demi-tour.
func _bifurquer(c: Dictionary) -> void:
	var suites := []
	for i in monde.gen.routes.size():
		var r: PackedVector3Array = monde.gen.routes[i]
		if i == c["route"] or r.size() < 2 or _long(r) < LONGUEUR:
			continue
		if r[0].distance_to(c["pos"]) < 15.0:
			suites.append([i, 0.0, 1])
		elif r[-1].distance_to(c["pos"]) < 15.0:
			suites.append([i, float(r.size() - 1), -1])
	if suites.is_empty():
		c["sens"] = -c["sens"]
	else:
		var s: Array = suites.pick_random()
		c["route"] = s[0]
		c["k"] = s[1]
		c["sens"] = s[2]


func _gens(c: Dictionary) -> Array:
	c["ids"] = c["ids"].filter(func(i): return monde.entites.liste.has(i) and not monde.entites.liste[i].mort)
	return c["ids"].map(func(i): return monde.entites.liste[i])


## Deux par deux, un peu en avant de la tête : ils marchent sans s'arrêter à chaque pas.
func _place(c: Dictionary, rang: int, avance: float) -> Vector3:
	var a := _point(c, c["k"] - c["sens"])
	var b := _point(c, c["k"] + c["sens"])
	var dir := ((b - a) * Vector3(1, 0, 1)).normalized()
	var q: Vector3 = c["pos"] + dir * (avance - (rang / 2) * 2.2) + dir.cross(Vector3.UP) * (0.9 if rang % 2 == 0 else -0.9)
	q.y = monde.gen.hauteur(q.x, q.z)
	return q


func _placer(c: Dictionary, gens: Array) -> void:
	for i in gens.size():
		gens[i].suivre(_place(c, i, 7.0))


func _prendre_corps(c: Dictionary) -> void:
	c["dit"] = false
	c["aides"] = {}
	for i in c["n"]:
		var q := _place(c, i, 0.0) + Vector3.UP * 0.2
		var e: Entite
		if c["genre"] == "brigands":
			e = monde.annexes.bandit(q, i == 0 and c["n"] >= 5, {"allure": ALLURE})
		else:
			var f := Societe.fiche_neuve()
			e = monde.entites.creer("voyageur", {"faction": "voyageurs", "fiche": f, "apparence": f["apparence"], "taille": f["taille"], "allure": ALLURE}, q, randf() * TAU)
		c["ids"].append(e.eid)
	_placer(c, _gens(c))


## Ses gens redeviennent un simple point sur la route.
func dissoudre(c: Dictionary) -> void:
	for e: Entite in _gens(c):
		monde.entites.retirer(e.eid)
	c["ids"] = []


func de(e: Entite) -> Dictionary:
	for c in liste:
		if e.eid in c["ids"]:
			return c
	return {}


## Le groupe présent le plus proche d'ici, ou rien : ce que flaire une horde.
func flairer(p: Vector3) -> Vector3:
	var r := Vector3.INF
	for c in liste:
		if not c["ids"].is_empty() and c["pos"].distance_to(p) < (ECART if r == Vector3.INF else r.distance_to(p)):
			r = c["pos"]
	return r


# ============================================================ Avec les joueurs

func parler(j: Joueur, v: Voyageur) -> void:
	if v is Esclave:
		monde.bagnes.parler(j, v)
		return
	if v is Passant:
		monde.evenements.parler(j, v)
		return
	if v.mort or v._ennemi != null:
		return
	if v.coleres.get(j.ident, 0) > 0:
		monde.actions.montrer_dialogue(j, v.nom, ["Garde tes distances."])
		return
	v.ecouter(j)
	monde.entites.montrer_action(v, "salut")
	var c := de(v)
	if not c.is_empty() and not c["dit"]:
		c["dit"] = true
		monde.annexes._reveler(j, v.nom)
	else:
		monde.actions.montrer_dialogue(j, v.nom, [PAROLES.pick_random()])


## Un coup malheureux passe ; au deuxième, tout le groupe riposte.
func facher(v: Voyageur, source: Entite) -> void:
	if v is Esclave:
		return
	var ident := ""
	if source is Joueur:
		ident = source.ident
	elif source is Animal and not source.sauvage():
		ident = source.maitre
	if ident == "":
		return
	var c := de(v)
	var n: int = v.coleres.get(ident, 0) + 1
	for e in (_gens(c) if not c.is_empty() else [v]):
		e.coleres[ident] = n
	if n == 1:
		monde.entites.prevenir(ident, "%s : « Hé ! Baisse ton arme ! »" % v.nom)
	elif n == Voyageur.PATIENCE:
		monde.entites.prevenir(ident, "Les voyageurs se défendent !")
	c.get("aides", {}).erase(ident)


## Un joueur vient d'abattre ce zombie ou ce brigand : les voyageurs tout proches s'en souviendront.
func secourus(e: Entite, j: Joueur) -> void:
	if j == null or e is Voyageur:
		return
	for c in liste:
		if c["genre"] == "voyageurs" and not c["ids"].is_empty() and c["pos"].distance_to(e.global_position) < 40.0 and monde.temps_jeu - c["combat"] < 6.0:
			c["aides"][j.ident] = c["aides"].get(j.ident, 0) + 1


func _remercier(c: Dictionary, gens: Array) -> void:
	for ident: String in c["aides"]:
		var j := monde.entites.joueur_par_id(ident)
		if j == null or j.mort or gens.is_empty() or not gens[0].paisible() or j.global_position.distance_to(c["pos"]) > 60.0:
			continue
		var prime := randi_range(10, 20) + 6 * mini(c["aides"][ident], 6)
		j.fiche["argent"] += prime
		monde.actions.donner(j, ["bandage", "viande_cuite", "balle_pistolet", "cartouche"].pick_random(), randi_range(2, 4))
		monde.actions.salir(j)
		monde.entites.montrer_action(gens[0], "salut")
		monde.actions.prevenir(j, "%s : « Sans toi, on y passait. Prends ça. »  +%d %s" % [gens[0].nom, prime, DB.MONNAIE])
	c["aides"] = {}


## Un joueur se relève ici : les brigands voisins sont déjà loin.
func eloigner(ou: Vector3, rayon: float) -> void:
	for c in liste.duplicate():
		if c["pos"].distance_to(ou) > rayon or c["genre"] != "brigands":
			continue
		var tous_morts: bool = not c["ids"].is_empty() and _gens(c).is_empty()
		dissoudre(c)
		liste.erase(c)
		if not tous_morts:
			former("brigands")


func exporter() -> Array:
	var l := []
	for c in liste:
		var n: int = c["n"] if c["ids"].is_empty() else _gens(c).size()
		if n > 0:
			l.append({"genre": c["genre"], "route": c["route"], "k": c["k"], "sens": c["sens"], "n": n})
	return l + _releves.duplicate(true)


func importer(l: Array) -> void:
	liste.clear()
	_releves.clear()
	if not monde.grand:
		return
	for c: Dictionary in l:
		if c.has("date"):
			_releves.append(c.duplicate())
		elif c["route"] < monde.gen.routes.size() and c["k"] < monde.gen.routes[c["route"]].size():
			ajouter(c["genre"], c["route"], c["k"], c["sens"], c["n"])
	_remplie = not l.is_empty()
