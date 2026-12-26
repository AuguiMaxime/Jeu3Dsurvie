class_name Zombie
extends Entite
## Zombie. Voit mal, entend bien, frappe tout ce qui bloque son chemin.

var def := {}
var type := ""
var camp := Vector3.INF     # résident d'un camp : il y retourne
var raid := Vector3.INF     # but d'une attaque de base
var _cible: Entite
var _but := Vector3.INF
var _curieux := 0.0
var _penser := 0.0
var _attaque := 0.0
var _oubli := 0.0
var _flanc := 0.0


func initialiser() -> void:
	type = donnees["type"]
	def = DB.ZOMBIES[type]
	nom = def["nom"]
	pv_max = def["pv"]
	pv = donnees.get("pv", pv_max)
	camp = donnees.get("camp", Vector3.INF)
	raid = donnees.get("raid", Vector3.INF)
	collision_layer = 8
	collision_mask = 1 | 2 | 4 | 8
	var homme: bool = def["modele"] == "personnages/worker"
	if homme:
		clips = {"repos": "Man_Idle", "marche": "Man_Walk", "course": "Man_Run", "mort": "Man_Death", "attaque": "Man_Punch", "touche": ""}
	else:
		clips = {"repos": "Idle", "marche": "Walk", "course": "Run", "mort": "Death", "attaque": "Punch_Right", "touche": "HitRecieve"}
	charger_modele(def["modele"], def["hauteur"])
	pas_cales = true
	taille = def["hauteur"]
	if def.has("largeur"):
		modele.scale.x *= def["largeur"]
		modele.scale.z *= def["largeur"]
	_teindre(modele)
	capsule(0.35 * def.get("largeur", 1.0), def["hauteur"])
	_flanc = randf_range(-1.0, 1.0)


func _teindre(n: Node) -> void:
	if n is MeshInstance3D and n.mesh:
		for s in n.mesh.get_surface_count():
			var m: Material = n.mesh.surface_get_material(s)
			if m is BaseMaterial3D:
				var nom_m := m.resource_name.to_lower()
				var c: Color = def["habits"]
				if nom_m.contains("skin"):
					c = def["peau"]
				elif nom_m.contains("eye") and not nom_m.contains("brow"):
					n.set_surface_override_material(s, Modeles.materiau(Color(0.80, 0.72, 0.38), 0.25))
					continue
				elif nom_m.contains("hair") or nom_m.contains("black"):
					c = Color(0.09, 0.08, 0.07)
				elif nom_m.contains("pants") or nom_m.contains("brown"):
					c = c.darkened(0.35)
				n.set_surface_override_material(s, Modeles.materiau(c))
	for e in n.get_children():
		_teindre(e)


func entendre(pos: Vector3, rayon: float) -> void:
	if _cible == null and raid == Vector3.INF and global_position.distance_to(pos) < rayon:
		_but = pos + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
		_curieux = 14.0


func _physics_process(delta: float) -> void:
	if not simule():
		suivre_reseau(delta)
		animer(delta)
		return
	animer(delta)
	if mort:
		return
	_attaque -= delta
	_penser -= delta
	if _penser <= 0.0:
		_penser = 0.35
		_reflechir()
	if _cible:
		_poursuivre(delta)
	elif raid != Vector3.INF:
		_assaillir(delta)
	elif _but != Vector3.INF:
		_curieux -= delta
		etat = "marche"
		avancer(_but, def["vitesse"] * (1.4 if _curieux > 0.0 else 0.7), delta)
		if Vector2(global_position.x - _but.x, global_position.z - _but.z).length() < 1.5 or bloque > 2.5:
			_but = Vector3.INF
	else:
		etat = "repos"
		avancer(global_position, 0.0, delta)
		if randf() < delta * 0.15:
			var centre := camp if camp != Vector3.INF else global_position
			_but = centre + Vector3(randf_range(-14, 14), 0, randf_range(-14, 14))
			if monde.gen.hauteur(_but.x, _but.z) < 0.5:
				_but = Vector3.INF


func _reflechir() -> void:
	if _cible and (not is_instance_valid(_cible) or _cible.mort or not _attaquable(_cible)):
		_cible = null
	var nuit := monde.ciel.nuit()
	var vue := 24.0 if nuit else 15.0
	var meilleur: Entite = null
	var dmin := INF
	for e: Entite in monde.entites.proies():
		if not _attaquable(e):
			continue
		var d := global_position.distance_to(e.global_position)
		var portee := vue
		if e is Joueur:
			portee *= e.visibilite()
		if avant().dot((e.global_position - global_position).normalized()) < 0.1:
			portee *= 0.4
		if d < portee and d < dmin and (d < 3.0 or voit(e)):
			dmin = d
			meilleur = e
	if meilleur:
		if _cible == null:
			monde.entites.crier(self, "zombie_repere")
			# L'alerte se propage aux zombies tout proches
			monde.bruit(global_position, 9.0)
		_cible = meilleur
		_oubli = 0.0
	elif _cible:
		_oubli += 0.35
		if _oubli > 6.0 or global_position.distance_to(_cible.global_position) > 45.0:
			_but = _cible.global_position
			_curieux = 8.0
			_cible = null


func _attaquable(e: Entite) -> bool:
	return not (e is Joueur and e.en_cage)


func oublier() -> void:
	_cible = null
	_but = Vector3.INF


func _poursuivre(delta: float) -> void:
	var d := global_position.distance_to(_cible.global_position)
	var portee := 1.5 * maxf(def.get("largeur", 1.0), 1.0) + 0.3
	if d < portee:
		etat = "repos"
		avancer(global_position, 0.0, delta)
		tourner_vers(_cible.global_position - global_position, delta, 10.0)
		_frapper(func():
			if is_instance_valid(_cible) and global_position.distance_to(_cible.global_position) < portee + 0.7:
				_cible.blesser(def["degats"], self, {"infection": def["infection"]}))
		return
	etat = "course" if _attaque <= 0.35 else "marche"
	var vers := _cible.global_position
	if d > 5.0:
		vers += (vers - global_position).normalized().cross(Vector3.UP) * _flanc * 2.5
	var v: float = def["course"] * (1.15 if monde.ciel.nuit() else 1.0)
	avancer(vers, v if _attaque <= 0.35 else 0.5, delta)
	_casser_obstacle()


func _assaillir(delta: float) -> void:
	etat = "course"
	avancer(raid, def["course"] * 0.75, delta)
	_casser_obstacle()
	if global_position.distance_to(raid) < 4.0 or bloque > 1.0:
		var sid := monde.structures.plus_proche(global_position, 14.0)
		if sid < 0:
			raid = Vector3.INF
		else:
			raid = monde.structures.pieces[sid]["t"].origin


## Bloqué contre une construction : il cogne dessus.
func _casser_obstacle() -> void:
	if bloque < 0.5 and raid == Vector3.INF:
		return
	for i in get_slide_collision_count():
		var c := get_slide_collision(i).get_collider()
		if c and c.has_meta("sid"):
			var sid: int = c.get_meta("sid")
			etat = "repos"
			_frapper(func(): monde.structures.blesser(sid, def["degats"]))
			return


func _frapper(effet: Callable) -> void:
	if _attaque > 0.0:
		return
	_attaque = def["cadence"]
	monde.entites.montrer_action(self, "attaque")
	await get_tree().create_timer(0.4).timeout
	if is_instance_valid(self) and not mort and is_inside_tree():
		effet.call()


func blesser(degats: float, source: Entite, _infos := {}) -> void:
	if mort:
		return
	pv -= degats
	monde.entites.montrer_coup(self, degats)
	if source and _attaquable(source):
		_cible = source
		_oubli = 0.0
	if type != "brute":
		_attaque = maxf(_attaque, 0.45)
	if pv <= 0.0:
		mort = true
		etat = "mort"
		collision_layer = 0
		collision_mask = 1
		monde.entites.mort_zombie(self, source)
