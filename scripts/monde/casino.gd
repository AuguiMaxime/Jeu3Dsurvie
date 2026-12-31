class_name Casino
extends Node
## Les tables de jeu du monde : celles de la ville du casino et celles que Max pose dans l'éditeur.
## L'hôte garde la partie de chaque joueur, tient les comptes et tire tout ; l'écran du joueur ne fait que montrer.
## On ne joue que les éclats du jeu, jamais d'argent réel.

const PORTEE := 1.5

var monde: Monde
var _tables := []            # {jeu, inverse, pos, demi}
var _connues := -1
var _salles := []            # transforms inverses des grandes salles
var _parties := {}           # pair -> {ou, partie}


func tables() -> Array:
	var n := monde.gen.decors.size() + monde.villes.size() * 100000
	if n != _connues:
		_connues = n
		_tables.clear()
		_salles.clear()
		for d: Dictionary in monde.gen.decors:
			_ajouter(d["modele"], Transform3D(Basis(Vector3.UP, d["rot"]), d["pos"]), d["ech"])
		for v: Ville in monde.villes.values():
			for d: Dictionary in v.plan.decor:
				if MobilierCasino.connait(d["modele"]):
					_ajouter(d["modele"], Transform3D(Basis(Vector3.UP, d["rot"]), v.plan.monde(Vector2(d["x"], d["z"]), 0.03 + d.get("y", 0.0))), d["ech"])
	return _tables


func _ajouter(modele: String, t: Transform3D, ech: float) -> void:
	if modele == "#c_salle":
		_salles.append(t.affine_inverse().scaled(Vector3.ONE / ech))
	if MobilierCasino.JEU.has(modele):
		_tables.append({"jeu": MobilierCasino.JEU[modele], "inverse": t.affine_inverse(), "pos": t.origin, "demi": MobilierCasino.demi(modele) * ech})


## Dans une grande salle, on est au chaud.
func dedans(p: Vector3) -> bool:
	tables()
	return _salles.any(func(s: Transform3D):
		var q := s * p
		return absf(q.x) < MobilierCasino.SALLE.x / 2 and absf(q.z) < MobilierCasino.SALLE.z / 2 and q.y > -1.0 and q.y < MobilierCasino.SALLE.y)


## Du joueur au bord de la table, à plat ; infini s'il n'est pas à la même hauteur.
func _vers(t: Dictionary, p: Vector3) -> Vector3:
	if t["pos"].distance_squared_to(p) > 90.0:
		return Vector3.INF
	var q: Vector3 = t["inverse"] * p
	if absf(q.y) > 1.8:
		return Vector3.INF
	var d: Vector2 = t["demi"]
	var bord := Vector3(clampf(q.x, -d.x, d.x), q.y, clampf(q.z, -d.y, d.y))
	return (t["inverse"] as Transform3D).basis.inverse() * (bord - q)


## La table devant le joueur. Tourne chez lui, pour l'affichage.
func cible(p: Vector3, dir: Vector3, _j: Joueur) -> Dictionary:
	var pres := PORTEE
	var r := {}
	for t: Dictionary in tables():
		var v := _vers(t, p)
		if v.is_finite() and v.length() < pres and (v.length() < 0.15 or dir.angle_to(v) < 0.95):
			pres = v.length()
			r = {"genre": "casino", "id": t["pos"], "texte": "Jouer : " + PartieCasino.JEUX[t["jeu"]][0]}
	return r


func _table(j: Joueur, ou: Vector3) -> Dictionary:
	for t: Dictionary in tables():
		if t["pos"].distance_squared_to(ou) < 0.01:
			var v := _vers(t, j.global_position)
			return t if v.is_finite() and v.length() < PORTEE + 2.0 else {}
	return {}


# ============================================================ Chez l'hôte

func utiliser(j: Joueur, ou: Vector3) -> void:
	var t := _table(j, ou)
	if t.is_empty():
		return
	var v := monde.ville_en(j.global_position)
	if v and v.ennemi_public(j):
		monde.actions.prevenir(j, "Personne ne te laissera jouer ici.")
		return
	var s: Dictionary = _parties.get(j.pair, {})
	if s.is_empty() or s["ou"] != t["pos"]:          # une main laissée à une autre table est perdue
		var p := PartieCasino.new(t["jeu"])
		p.bourse = func() -> int: return j.fiche["argent"]
		p.payer = func(n: int) -> void: _payer(j, n)
		s = {"ou": t["pos"], "partie": p}
		_parties[j.pair] = s
	_repondre(j, s["partie"].vue(), true)


func _payer(j: Joueur, n: int) -> void:
	j.fiche["argent"] = maxi(j.fiche["argent"] - n, 0)
	var v := monde.ville_en(j.global_position)
	if n > 0 and v:
		monde.nations.commercer(v.plan.id, n / 10)
	monde.actions.salir(j)


@rpc("any_peer", "call_local", "reliable")
func jouer(acte: String, arg: Variant) -> void:
	var j := monde.actions._joueur()
	if not multiplayer.is_server() or j == null or j.mort or not _parties.has(j.pair):
		return
	var s: Dictionary = _parties[j.pair]
	if _table(j, s["ou"]).is_empty():
		monde.actions.prevenir(j, "Tu es trop loin de la table.")
		return
	_repondre(j, s["partie"].agir(acte, arg), false)


func _repondre(j: Joueur, v: Dictionary, ouvre: bool) -> void:
	v["argent"] = j.fiche["argent"]
	if j.local:
		_montrer(v.duplicate(true), ouvre)
	else:
		_montrer.rpc_id(j.pair, v, ouvre)


func oublier(pair: int) -> void:
	_parties.erase(pair)


@rpc("authority", "call_remote", "reliable")
func _montrer(v: Dictionary, ouvre: bool) -> void:
	monde.interface.casino.montrer(v, ouvre)
