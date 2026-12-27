class_name Hordes
extends Node
## Hordes errantes : elles traversent la carte sans but précis. L'hôte décide.
## Loin des joueurs, une horde n'est qu'un point qui avance ; ses zombies n'existent que quand quelqu'un approche.

const NOMBRE := 34                # sur la grande carte
const NOMBRE_ILE := 2
const ALLURE := 0.8               # m/s, le pas traînant des rôdeurs
const CHASSE := 1.8               # quand elle a flairé des marcheurs
const APPARAIT := 160.0           # à cette distance d'un joueur, ses zombies prennent corps
const DISPARAIT := 230.0
const PREVIENT := 85.0
const TAILLE := [8, 12]
const TAILLE_MAX := 18
const GRANDE := 0.15              # part des hordes moitié plus nombreuses
const TRAINE := 14.0              # la tête de la horde attend les siens au-delà
const PAS := 40.0                 # écart entre deux points vérifiés sur sa route

var monde: Monde
var liste: Array[Dictionary] = []  # {pos, but, n: zombies restants, ids: ses zombies s'ils sont là, vue: un joueur est prévenu}
var maximum := NOMBRE              # les essais automatiques le mettent à 0 pour ne pas être dérangés
var _remplie := false


## Appelé toutes les deux secondes.
func battement() -> void:
	var voulu := mini(NOMBRE if monde.grand else NOMBRE_ILE, maximum)
	if not _remplie:
		_remplie = true
		for i in voulu - liste.size():
			_former()
	elif liste.size() < voulu and randf() < 0.008:      # une horde détruite est remplacée ailleurs, plus tard
		_former()
	for h in liste.duplicate():
		_avancer(h, 2.0)


func _former() -> void:
	var bord := monde.gen.demi - 60.0
	for essai in 40:
		var p := Vector3(randf_range(-bord, bord), 0, randf_range(-bord, bord))
		if passe(p) and not monde.joueur_proche(p, DISPARAIT + 20.0):
			var n := mini(randi_range(TAILLE[0], TAILLE[1]) + monde.ciel.jour / 3, TAILLE_MAX)
			ajouter(p, n * 3 / 2 if randf() < GRANDE else n)
			return


func ajouter(p: Vector3, n: int) -> Dictionary:
	p.y = monde.gen.hauteur(p.x, p.z)
	var h := {"pos": p, "but": _destination(p), "n": n, "ids": [], "vue": false}
	liste.append(h)
	return h


## Ni dans l'eau, ni sur les sommets, ni dans un village.
func passe(p: Vector3) -> bool:
	var g := monde.gen
	var h := g.hauteur(p.x, p.z)
	return absf(p.x) < g.demi - 40.0 and absf(p.z) < g.demi - 40.0 and h > 1.0 and h < 60.0 \
		and not g.grottes.any(func(q): return Vector2(q["pos"].x - p.x, q["pos"].z - p.z).length() < PlanGrotte.RAYON) \
		and not monde.zone_sure(Vector3(p.x, h, p.z))


## Un point au hasard que l'on rejoint à pied, tout droit.
func _destination(p: Vector3) -> Vector3:
	for essai in 14:
		var d := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		var pas := randi_range(4, 12)
		var libre := 0
		while libre < pas and passe(p + d * PAS * (libre + 1)):
			libre += 1
		if libre >= 2:
			return p + d * PAS * libre
	return p


func _avancer(h: Dictionary, dt: float) -> void:
	var p: Vector3 = h["pos"]
	if not h["ids"].is_empty():
		h["ids"] = h["ids"].filter(func(i): return monde.entites.liste.has(i) and not monde.entites.liste[i].mort)
		h["n"] = h["ids"].size()
		if h["n"] == 0:
			liste.erase(h)
			return
		if not monde.joueur_proche(p, DISPARAIT):
			dissoudre(h)
		elif not h["vue"]:
			_annoncer(h)
	elif monde.joueur_proche(p, APPARAIT):
		_prendre_corps(h)
	var retard := 0
	for i: int in h["ids"]:
		var z: Entite = monde.entites.liste[i]
		if Vector2(z.global_position.x - p.x, z.global_position.z - p.z).length() > TRAINE:
			retard += 1
	var pas := ALLURE
	var appel: bool = h.get("appel", 0.0) > monde.temps_jeu
	if appel:                            # un bruit l'attire
		pas = CHASSE
		retard = 0
	if not h["ids"].is_empty():          # elle sent les marcheurs du chemin voisin
		var gibier: Vector3 = monde.convois.flairer(p)
		if gibier != Vector3.INF and passe(gibier):
			h["but"] = gibier
			pas = CHASSE
			retard = 0
			for i: int in h["ids"]:
				monde.entites.liste[i].entendre(gibier, Convois.ECART + 20.0)
	if retard * 2 > h["ids"].size():
		return
	var v: Vector3 = (h["but"] - p) * Vector3(1, 0, 1)
	if appel and v.length() >= 6.0:
		var cap := v.normalized()
		for a: float in [0.0, 0.6, -0.6, 1.2, -1.2]:      # elle contourne une grotte, un lac, un village
			if passe(p + cap.rotated(Vector3.UP, a) * 12.0):
				v = cap.rotated(Vector3.UP, a) * v.length()
				break
		for i: int in h["ids"]:
			monde.entites.liste[i].entendre(p + v.normalized() * minf(18.0, v.length()), DISPARAIT)
	if v.length() < 6.0 or not passe(p + v.normalized() * 5.0):
		h["but"] = _destination(p)
		return
	p += v.normalized() * pas * dt
	p.y = monde.gen.hauteur(p.x, p.z)
	h["pos"] = p


func _prendre_corps(h: Dictionary) -> void:
	for i in h["n"]:
		var q: Vector3 = h["pos"] + Vector3.FORWARD.rotated(Vector3.UP, i * 2.4) * (1.5 + 1.7 * sqrt(i))
		q.y = monde.gen.hauteur(q.x, q.z) + 0.2
		var z := monde.entites.creer("zombie", {"type": monde._type_zombie(q, ["rampant"]), "horde": true}, q, randf() * TAU) as Zombie
		h["ids"].append(z.eid)


## Ses zombies redeviennent un simple point sur la carte.
func dissoudre(h: Dictionary) -> void:
	for i: int in h["ids"]:
		if monde.entites.liste.has(i) and not monde.entites.liste[i].mort:
			monde.entites.retirer(i)
	h["ids"] = []
	h["vue"] = false


func _annoncer(h: Dictionary) -> void:
	for j in monde.entites.joueurs():
		if j.global_position.distance_to(h["pos"]) < PREVIENT and not j.en_cage and not j.mort:
			if not h["vue"]:
				monde.entites._son.rpc("horde", h["pos"])
			h["vue"] = true
			monde.actions.prevenir(j, "Une horde de zombies traverse les environs. Fais-toi discret.")


## Un bruit fort : chaque horde à portée peut décider de venir voir.
func appeler(ou: Vector3, rayon: float, chance: float) -> int:
	var nb := 0
	for h in liste:
		var d: float = h["pos"].distance_to(ou)
		if d < rayon and randf() < chance:
			h["but"] = ou
			h["appel"] = monde.temps_jeu + d / CHASSE * 1.4 + 20.0
			nb += 1
	return nb


## La place d'un zombie dans sa horde, ou rien s'il y est déjà.
func place(z: Zombie) -> Vector3:
	for h in liste:
		var rang: int = h["ids"].find(z.eid)
		if rang >= 0:
			var q: Vector3 = h["pos"] + Vector3.FORWARD.rotated(Vector3.UP, rang * 2.4) * (1.5 + 1.7 * sqrt(rang))
			return q if Vector2(q.x - z.global_position.x, q.z - z.global_position.z).length() > 2.5 else Vector3.INF
	return Vector3.INF


## Un joueur se relève ici : les hordes voisines sont déjà passées.
func eloigner(ou: Vector3, rayon: float) -> void:
	for h in liste.duplicate():
		if h["but"].distance_to(ou) < rayon * 1.5:
			h["appel"] = 0.0                 # elle venait par ici
			for essai in 6:
				h["but"] = _destination(h["pos"])
				if h["but"].distance_to(ou) > rayon * 1.5:
					break
			for i: int in h["ids"]:
				if monde.entites.liste.has(i):
					monde.entites.liste[i].oublier()
		if h["pos"].distance_to(ou) > rayon:
			continue
		if not h["ids"].is_empty():
			h["ids"] = h["ids"].filter(func(i): return monde.entites.liste.has(i) and not monde.entites.liste[i].mort)
			h["n"] = h["ids"].size()
			if h["n"] == 0:                  # tous morts : elle ne renaît pas ailleurs
				liste.erase(h)
				continue
		dissoudre(h)
		var trouve := false
		for essai in 24:
			var q := ou + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(DISPARAIT, DISPARAIT * 2.0)
			if passe(q) and not monde.joueur_proche(q, APPARAIT):
				q.y = monde.gen.hauteur(q.x, q.z)
				h["pos"] = q
				h["but"] = _destination(q)
				trouve = true
				break
		if not trouve:
			liste.erase(h)


func exporter() -> Array:
	return liste.map(func(h): return {"pos": h["pos"], "but": h["but"], "n": h["n"]})


func importer(l: Array) -> void:
	liste.clear()
	for h: Dictionary in l:
		liste.append({"pos": h["pos"], "but": h["but"], "n": h["n"], "ids": [], "vue": false})
	_remplie = l.size() * 3 > NOMBRE * 2       # une partie d'avant en a bien moins : on complète tout de suite
